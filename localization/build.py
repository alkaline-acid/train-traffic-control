"""Apply interface changes to the existing SWF. Run with Python and FontTools."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import tempfile
import zlib

from fontTools import subset
from fontTools.pens.basePen import BasePen
from fontTools.ttLib import TTFont
from PIL import Image


HERE = Path(__file__).resolve().parent
FONT_ID = 30000
FONT_NAME = b"Rail Chinese"
HUD_FRAME_ID = 30001
HUD_FACE_ID = 30002
SOURCE = HERE.parent / "train-traffic-control-browser.swf"
SOURCE_SHA256 = "070c8e3a06a2728938f2af4eac84f024001452ae938087c42ebfbfdc0c4f7b53"


def signed_width(*values):
    return max((value if value >= 0 else ~value).bit_length() + 1 for value in values)


class Bits:
    def __init__(self):
        self.value = 0
        self.size = 0

    def put(self, value, size):
        self.value = (self.value << size) | (value & ((1 << size) - 1))
        self.size += size

    def bytes(self):
        pad = -self.size % 8
        return (self.value << pad).to_bytes((self.size + pad) // 8, "big")


class Reader:
    def __init__(self, data, offset=0):
        self.data = data
        self.position = offset * 8

    def read(self, width, signed=False):
        value = 0
        for _ in range(width):
            index, bit = divmod(self.position, 8)
            value = value * 2 + ((self.data[index] >> (7 - bit)) & 1)
            self.position += 1
        if signed and width and value >= 1 << (width - 1):
            return value - (1 << width)
        return value

    def offset(self):
        return (self.position + 7) // 8


def swf_rect(*bounds):
    result = Bits()
    width = signed_width(*bounds)
    result.put(width, 5)
    for bound in bounds:
        result.put(bound, width)
    return result.bytes()


def rect_end(data, offset=0):
    return offset + (5 + 4 * (data[offset] >> 3) + 7) // 8


def matrix_end(data, offset):
    bits = Reader(data, offset)
    for _ in range(2):
        if bits.read(1):
            bits.read(2 * bits.read(5))
    bits.read(2 * bits.read(5))
    return bits.offset()


def tag(kind, payload=b""):
    if len(payload) < 63:
        return struct.pack("<H", (kind << 6) | len(payload)) + payload
    return struct.pack("<HI", (kind << 6) | 63, len(payload)) + payload


def tags(data):
    offset = 0
    while offset < len(data):
        word, = struct.unpack_from("<H", data, offset)
        offset += 2
        kind, size = word >> 6, word & 63
        if size == 63:
            size, = struct.unpack_from("<I", data, offset)
            offset += 4
        yield kind, data[offset:offset + size]
        offset += size
        if kind == 0:
            break


def read_swf(filename):
    content = filename.read_bytes()
    if content[:3] == b"CWS":
        return content[3], zlib.decompress(content[8:])
    if content[:3] == b"FWS":
        return content[3], content[8:]
    raise ValueError(f"Unsupported SWF compression: {filename}")


def write_swf(filename, version, body):
    filename.write_bytes(b"CWS" + bytes([version]) + struct.pack("<I", len(body) + 8) +
                         zlib.compress(body, level=9))


class GlyphPen(BasePen):
    def __init__(self, glyph_set, units_per_em):
        super().__init__(glyph_set)
        self.scale = 1024 / units_per_em
        self.shape = Bits()
        self.shape.put(0x10, 8)
        self.current = (0, 0)
        self.start = (0, 0)

    def point(self, value):
        x, y = value
        return round(x * self.scale), round(-y * self.scale)

    def _moveTo(self, point):
        self.current = self.start = self.point(point)
        w = signed_width(*self.current)
        self.shape.put(0b000011, 6)
        self.shape.put(w, 5)
        for value in self.current:
            self.shape.put(value, w)
        self.shape.put(1, 1)

    def edge(self, straight, deltas):
        w = max(2, signed_width(*deltas))
        self.shape.put(1, 1)
        self.shape.put(straight, 1)
        self.shape.put(w - 2, 4)
        if straight:
            self.shape.put(1, 1)
        for value in deltas:
            self.shape.put(value, w)

    def line(self, to):
        x, y = self.current
        if to != self.current:
            self.edge(True, (to[0] - x, to[1] - y))
        self.current = to

    def _lineTo(self, point):
        self.line(self.point(point))

    def _qCurveToOne(self, control, to):
        x, y = self.current
        cx, cy = self.point(control)
        tx, ty = self.point(to)
        self.edge(False, (cx - x, cy - y, tx - cx, ty - cy))
        self.current = (tx, ty)

    def _closePath(self):
        self.line(self.start)

    def _endPath(self):
        self._closePath()

    def finish(self):
        self.shape.put(0, 6)
        return self.shape.bytes()


def build_font(font_path, native_path, characters):
    with TTFont(font_path) as font, TTFont(native_path) as native:
        scale = 1024 / font["head"].unitsPerEm
        glyphs = font.getGlyphSet(location={"wght": 650})
        cmap = font.getBestCmap()
        native_cmap = native.getBestCmap()
        native_glyphs = native.getGlyphSet()
        mapping = {}
        widths = []
        shapes = []
        offsets = []
        offset = (len(characters) + 1) * 4
        for char in sorted(characters):
            code = ord(char)
            if code in native_cmap:
                glyph = native_glyphs[native_cmap[code]]
                pen = GlyphPen(native_glyphs, native["head"].unitsPerEm)
                width = glyph.width * 1024 / native["head"].unitsPerEm
            else:
                glyph = glyphs[cmap[code]]
                pen = GlyphPen(glyphs, font["head"].unitsPerEm)
                width = glyph.width * scale
            glyph.draw(pen)
            shape = pen.finish()
            mapping[char] = len(shapes)
            widths.append(round(width))
            shapes.append(shape)
            offsets.append(offset)
            offset += len(shape)
        metrics = (round(font["hhea"].ascent * scale),
                   round(abs(font["hhea"].descent) * scale), 0)
    payload = struct.pack("<HBBB", FONT_ID, 0x8C, 0, len(FONT_NAME)) + FONT_NAME
    payload += struct.pack("<H", len(shapes))
    payload += struct.pack(f"<{len(offsets) + 1}I", *offsets, offset)
    payload += b"".join(shapes)
    payload += struct.pack(f"<{len(mapping)}H", *(ord(char) for char in mapping))
    payload += struct.pack(f"<{3 + len(widths)}h", *metrics, *widths)
    payload += swf_rect(0, 1024, -1024, 300) * len(widths) + b"\0\0"
    return tag(48, payload), mapping, widths


def text_records(data, kind, offset):
    glyph_bits, advance_bits = data[offset:offset + 2]
    offset += 2
    color_size = 3 if kind == 11 else 4
    x, y, height = 0, 0, 200
    color = bytes([255] * color_size)
    lines = {}
    while flags := data[offset]:
        offset += 1
        if flags & 8:
            offset += 2
        if flags & 4:
            color = data[offset:offset + color_size]
            offset += color_size
        if flags & 1:
            x, = struct.unpack_from("<h", data, offset)
            offset += 2
        if flags & 2:
            y, = struct.unpack_from("<h", data, offset)
            offset += 2
        if flags & 8:
            height, = struct.unpack_from("<H", data, offset)
            offset += 2
        glyph_count = data[offset]
        bits = Reader(data, offset + 1)
        start_x = x
        for _ in range(glyph_count):
            bits.read(glyph_bits)
            x += bits.read(advance_bits, signed=True)
        offset = bits.offset()
        if glyph_count:
            old_start, old_end, _, _ = lines.get(y, (start_x, x, height, color))
            lines[y] = (min(old_start, start_x), max(old_end, x), height, color)
    return sorted(lines.items())


def translate_text(character, data, kind, translations, font_map, font_widths):
    matrix_stop = matrix_end(data, rect_end(data, 2))
    lines = text_records(data, kind, matrix_stop)
    encoded = bytearray(data[:matrix_stop])
    glyph_bits = max(font_map.values()).bit_length()
    advance_bits = 16
    encoded.extend((glyph_bits, advance_bits))
    left = min(line[1][0] for line in lines)
    right = max(line[1][1] for line in lines)
    for index, text in enumerate(translations):
        if len(lines) > 1 and len(translations) != len(lines):
            last_y, (_, _, _, _) = lines[-1]
            y = round(lines[0][0] + (last_y - lines[0][0]) * index /
                      max(1, len(translations) - 1))
            _, (x, end, height, color) = lines[min(index, len(lines) - 1)]
        else:
            y, (x, end, height, color) = lines[min(index, len(lines) - 1)]
        glyphs = [font_map[char] for char in text]
        ratio = sum(font_widths[glyph] for glyph in glyphs) / 1024
        available = max(end - x, height)
        if len(lines) > 1 and len(translations) != len(lines):
            x, available = left, right - left
        height_scale = 0.82 if character == 381 else 1.15
        size = max(1, min(round(height * height_scale), int(available / max(ratio, 1))))
        used = round(ratio * size)
        if len(lines) > 1:
            x = left + max(0, (right - left - used) // 2)
        elif end - x > used and len(text) <= 5:
            x += (end - x - used) // 2
        encoded.extend(b"\x8f" + struct.pack("<H", FONT_ID) + color)
        encoded.extend(struct.pack("<hhHB", x, y, size, len(glyphs)))
        bits = Bits()
        for glyph in glyphs:
            bits.put(glyph, glyph_bits)
            bits.put(round(font_widths[glyph] * size / 1024), advance_bits)
        encoded.extend(bits.bytes())
    encoded.append(0)
    return bytes(encoded)


DYNAMIC_NAMES = {
    358: (b"destName", b"railDestName"),
    359: (b"destName_Last", b"railDestNameLast"),
    493: (b"_root.nInfo", b"_root.railTrainName"),
    495: (b"_root.aInfo", b"_root.railOrigin"),
    497: (b"_root.dInfo", b"_root.railDestination"),
}


def dynamic_font_offset(character, data):
    offset = rect_end(data, 2)
    flags, = struct.unpack_from(">H", data, offset)
    assert flags & 0x0100, f"Missing font field on text {character}"
    return offset + 2


def translate_dynamic(character, data):
    old_name, new_name = DYNAMIC_NAMES[character]
    start = dynamic_font_offset(character, data)
    suffix = data[start + 2:].replace(old_name + b"\0", new_name + b"\0", 1)
    return data[:start] + struct.pack("<H", FONT_ID) + suffix


def translate_initial_text(character, data, text):
    start = dynamic_font_offset(character, data)
    text_start = data.rfind(b"\0", start, len(data) - 1) + 1
    return (data[:start] + struct.pack("<H", FONT_ID) + data[start + 2:text_start] +
            text.encode("utf-8") + b"\0")


def compile_interface(java, ffdec, script):
    with tempfile.TemporaryDirectory() as directory:
        temporary = Path(directory)
        carrier = temporary / "carrier.swf"
        compiled = temporary / "compiled.swf"
        source = temporary / "interface.as"
        source.write_text(script, encoding="utf-8")
        header = swf_rect(0, 16000, 0, 12800) + struct.pack("<HH", 25 * 256, 1)
        write_swf(carrier, 8, header + tag(12, b"\x96\x02\x00\x02\x00\x17\x00") +
                  tag(1) + tag(0))
        subprocess.run([java, "-Dfile.encoding=UTF-8", "-jar", ffdec, "-replace",
                        str(carrier), str(compiled), r"\frame_1\DoAction", str(source)],
                       check=True)
        _, data = read_swf(compiled)
        actions = [value for kind, value in tags(data[rect_end(data) + 4:]) if kind == 12]
        if len(actions) != 1 or len(actions[0]) < 100:
            raise ValueError("Interface did not compile to the expected AVM1 action block")
        return tag(12, actions[0])


def compile_gameplay(java, ffdec, source_movie):
    """Keep the original frame cadence at half speed and advance in half steps."""
    sprites = {
        (272, "_Engine"): (
            ("* _root.speed * Math", "* _root.railStep * Math"),
            ("speed * 0.8 > 1", "speed * Math.pow(0.8, _root.railStep) > 1"),
            ("speed *= 0.8;", "speed *= Math.pow(0.8, _root.railStep);"),
            ("speed -= 0.2;", "speed -= 0.2 * _root.railStep;"),
            ("speed += 0.2;", "speed += 0.2 * _root.railStep;"),
            ("trainMoney >= 1", "trainMoney > 0"),
            ("var percent;", "var percent = 100;"),
            ("isStation == true && speed == 0", "isStation == true && speed == 0 && "
             "(!_root.railCustom || (mySignal == _parent._parent[\"track\" + track + j + \"_mc\"] && "
             "mySignal.railStation == this.dest))"),
            ("trainMoney -= 4;", "var earnings = Math.min(trainMoney, 4 * _root.railStep);\n"
             "                           trainMoney -= earnings;\n"
             "                           if(_root.railCustom && trainMoney == 0) { this.railLoaded = this.dest; }"),
            ("uMoney += 4;", "uMoney += earnings;"),
            ("_root.userAmount += 4;", "if(!_root.railCustom) { _root.userAmount += earnings; }"),
            ("i = 1;\n      while(i <= 2)", "i = _root.railCustom ? 3 : 1;\n      while(i <= 2)"),
        ),
        (228, "_compartment"): (("* _root.speed * Math", "* _root.railStep * Math"),),
        (351, "_minimapTrain"): (("* _root.speed * Math", "* _root.railStep * Math"),),
        (482, ""): (
            ("time += _root.speed;", "time += _root.railStep;"),
            ("percent = time / totlTime * 100;",
             "percent = time / (_root.railCustom ? _root.railEndTime * 25 : totlTime) * 100;"),
        ),
        (607, ""): (
            ("var cityMap;", "var cityMap;\nthis._x += _root.railHudOffset;"),
            ("cityMap._x = _parent.Hud_mc._x - 400;",
             "_root.railCityMap = cityMap;\n"
             "         cityMap._visible = !_root.railCustom;"),
            ("cityMap._y = _parent.Hud_mc._y - 840;", "cityMap._y = -1000;"),
            ("cityMap.removeMovieClip();", "cityMap.removeMovieClip();\n         _root.railCityMap = undefined;"),
            ("if(!_root.isPause)", "if(!_root.railMapOpen)"),
            ("_root.isPause = true;", "_root.railMapOpen = true;\n         _root.isPause = true;"),
            ("_root.isPause = false;", "_root.railMapOpen = false;\n"
             "         _root.isPause = _root.railManualPause;"),
        ),
        (457, ""): (
            ("this.onRelease = function()", "this.railAct = function()"),
            ("if(_root.isPause == false)", "if(!_root.gameOver)"),
            ("signal_mc.gotoAndPlay(this._currentframe + 1);",
             "var frame = signal_mc._currentframe == 1 ? 2 : 1;\n      signal_mc.gotoAndStop(frame);"),
            ("_root.minimap[newName].gotoAndPlay(_root.minimap[newName]._currentframe + 1);",
             "_root.minimap[newName].gotoAndStop(frame);"),
        ),
        (582, ""): (
            ("shaftHit_mc.onRelease = function()", "this.railAct = function()"),
            ("if(_root.isPause == false)", "if(!_root.gameOver)"),
        ),
    }
    for character in (606, 618, 622, 632, 653):
        sprites[character, ""] = (
            ("if(_root.isPause == false)\n   {",
             'if(_root.isPause == false)\n   {\n      '
             'if(!_root.railSaves.step(_root["Lvl" + _root.level])) { return; }'),
            ("intialTime += _root.speed;", "intialTime += _root.railStep;"),
            ("intialTime == _root.globalTime * 25", "intialTime >= globltArry[count] * 25"),
        )
    sprites[618, ""] += (
        ("if(globltArry[count] <= _root.globalTime)",
         "if(count < globltArry.length && globltArry[count] <= _root.globalTime)"),
        ("if(globltArry[count] - 3 == _root.globalTime)",
         "if(count < globltArry.length && globltArry[count] - 3 == _root.globalTime)"),
        ("_root.globalTime >= 335", "_root.globalTime >= (_root.railCustom ? _root.railEndTime : 335)"),
        ('_root.gotoAndStop("levelComplete");',
         '_root.gotoAndStop(_root.railCustom ? (_root.railScenarioPassed() ? "win" : "gameOver") : "levelComplete");'),
    )
    spawners = (584, 616, 620, 630, 645)
    for character in spawners:
        sprites[character, ""] = ()
    for character in (592, 617, 621, 631, 651):
        sprites[character, ""] = (
            ("var _loc1_ = Math.floor(Math.random() * (max - min + 1)) + min;\n   return _loc1_;",
             "return _root.railRandom(this, min, max);"),
            ("minMap._x = 125;", "minMap._x = 125 + _root.railHudOffset;"),
        )

    command = [java, "-Dfile.encoding=UTF-8", "-jar", ffdec]
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        subprocess.run(command + ["-export", "script", str(work), str(source_movie)],
                       check=True, stdout=subprocess.DEVNULL)
        replacement = work / "gameplay.swf"
        arguments = command + ["-replace", str(source_movie), str(replacement)]
        for (character, suffix), edits in sprites.items():
            sprite = f"DefineSprite_{character}{suffix}"
            original = work / "scripts" / sprite / "frame_1" / "DoAction.as"
            source = original.read_text(encoding="utf-8")
            for old, new in edits:
                if old not in source:
                    raise ValueError(f"Missing gameplay expression in {sprite}: {old}")
                source = source.replace(old, new)
            if character in (228, 272):
                if character == 228:
                    start, end = "      c = 1;", "      if(this.engine.Dirc == 1)"
                    call = ("_root.railGuideCar(this, this.engine, dir, lastComp);\n"
                            "         if(_root.railCustom) { _root.railCustomExit(this); return; }")
                    speed = "this.engine.speed"
                else:
                    start, end = "      a = 1;", "      i = _root.railCustom ? 3 : 1;"
                    call = "_root.railGuideCar(this, this, Dirc, this.length == 0);"
                    speed = "speed"
                moving = source.index("      this._x +=")
                moved = source.index("      this._rotation = angle;\n", moving) + len("      this._rotation = angle;\n")
                source = (source[:moving] + "      if(_root._currentframe >= 14 && _root._currentframe <= 18)\n"
                          "      {\n         this._x += " + speed + " * _root.railStep;\n      }\n"
                          "      else\n      {\n" + source[moving:moved] + "      }\n" + source[moved:])
                first = source.index(start)
                last = source.index(end, first)
                # The tutorial keeps its original scripted example.
                old = source[first:last]
                source = (source[:first] + "      if(_root._currentframe >= 14 && _root._currentframe <= 18)\n"
                          "      {\n         " + call + "\n      }\n      else\n      {\n" +
                          old + "      }\n" + source[last:])
            if character in spawners:
                source, count = re.subn(
                    r"      k = 0;\n.*?(?=      num = _parent\._parent\.clock_mc\.count;)",
                    "      if(_root.railCheckCollisions(this)) { return; }\n", source, flags=re.S,
                )
                if count != 1:
                    raise ValueError(f"Missing train collision loop in {sprite}")
            if character == 457:
                source += "\nthis.onRelease = function() { _root.railSaves.enqueue(this._name); };\n"
            if character == 582:
                source += ("\nshaftHit_mc.onRelease = function() "
                           "{ _root.railSaves.enqueue(this._parent._name); };\n")
            original.write_text(source, encoding="utf-8")
            arguments.extend([f"\\{sprite}\\frame_1\\DoAction", str(original)])
        subprocess.run(arguments, check=True, stdout=subprocess.DEVNULL)
        _, compiled = read_swf(replacement)
        target_ids = {character for character, _ in sprites}
        actions = {}
        for kind, data in tags(compiled[rect_end(compiled) + 4:]):
            if kind != 39:
                continue
            character, = struct.unpack_from("<H", data)
            if character in target_ids:
                actions[character] = next(value for code, value in tags(data[4:]) if code == 12)
        if set(actions) != target_ids:
            raise ValueError("Missing compiled gameplay actions")
        return actions


def replace_sprite_action(data, action, character):
    output = bytearray(data[:4])
    replaced = False
    for kind, value in tags(data[4:]):
        if kind == 12 and not replaced:
            value = action
            replaced = True
        # Every train livery places its visible body at depth 1. Give it an
        # instance name so collision checks exclude other children.
        if character in (228, 272) and kind == 26 and value[1:3] == b"\x01\x00" and not value[0] & 0x20:
            value = bytes([value[0] | 0x20]) + value[1:] + b"railArt\0"
        output.extend(tag(kind, value))
    if not replaced:
        raise ValueError("Missing original sprite action")
    return bytes(output)


def remove_home_promotion(data):
    # Home sprite 412 places the complete App Store badge at depth 20.
    return data[:4] + b"".join(tag(kind, value) for kind, value in tags(data[4:])
                               if not (kind == 70 and value[2:6] == b"\x14\x00\x9b\x01"))


def remove_native_income(data):
    replaced = {489, 490, 502}
    return data[:4] + b"".join(
        tag(kind, value) for kind, value in tags(data[4:])
        if not (kind == 26 and value[0] & 2 and int.from_bytes(value[3:5], "little") in replaced)
    )


def queue_face():
    """Crop the original instrument-panel texture while keeping both metal end caps."""
    def bitmap_fill(source_offset):
        matrix = Bits()
        scale = 20 << 16
        scale_bits = signed_width(scale)
        matrix.put(1, 1)
        matrix.put(scale_bits, 5)
        matrix.put(scale, scale_bits)
        matrix.put(scale, scale_bits)
        matrix.put(0, 1)
        translation = signed_width(source_offset)
        matrix.put(translation, 5)
        matrix.put(source_offset, translation)
        matrix.put(0, translation)
        return struct.pack("<BH", 0x42, 476) + matrix.bytes()

    edges = Bits()
    edges.put(2, 4)  # Fill style index width
    edges.put(0, 4)
    for style, start, width in ((1, 0, 4520), (2, 4520, 400)):
        edges.put(0b000101, 6)  # Move and select the right-side fill.
        move_bits = signed_width(start)
        edges.put(move_bits, 5)
        edges.put(start, move_bits)
        edges.put(0, move_bits)
        edges.put(style, 2)
        for delta, vertical in ((width, 0), (2000, 1), (-width, 0), (-2000, 1)):
            edge_bits = signed_width(delta)
            edges.put(0b11, 2)
            edges.put(edge_bits - 2, 4)
            edges.put(vertical, 2)
            edges.put(delta, edge_bits)
    edges.put(0, 6)
    shape = struct.pack("<H", HUD_FACE_ID) + swf_rect(0, 4920, 0, 2000)
    shape += b"\x02" + bitmap_fill(0) + bitmap_fill(-11080) + b"\0" + edges.bytes()
    return tag(2, shape)


def build(args):
    source = args.source.resolve()
    if not source.is_file() or hashlib.sha256(source.read_bytes()).hexdigest() != SOURCE_SHA256:
        raise SystemExit("Supply the matching original SWF with --source. See the README for its SHA-256.")

    version, data = read_swf(source)
    gameplay = compile_gameplay(args.java, args.ffdec, source)
    with tempfile.TemporaryDirectory() as directory:
        ffdec = [args.java, "-Dfile.encoding=UTF-8", "-jar", args.ffdec]
        subprocess.run(ffdec + ["-selectid", "3", "-export", "font", directory, str(source)],
                       check=True, stdout=subprocess.DEVNULL)
        native_font = Path(directory) / "rail-ui.ttf"
        with TTFont(Path(directory) / "3_Zurich Cn BT.ttf") as font:
            # The timeline supplied its own spacing. Give dynamic labels a
            # readable word space while preserving the original glyph outlines.
            space = font.getBestCmap()[ord(" ")]
            advance, bearing = font["hmtx"][space]
            font["hmtx"][space] = (max(advance, round(font["head"].unitsPerEm * 0.22)), bearing)
            font.save(native_font)
        for language in ("zh", "en"):
            build_language(args, version, data, gameplay, native_font, language)
        web_text = "".join((HERE.parent / name).read_text(encoding="utf-8")
                           for name in ("index.html", "player.js"))
        options = subset.Options()
        options.flavor = "woff"
        with TTFont(native_font) as font:
            font.flavor = "woff"
            font.save(HERE.parent / "rail-ui-latin.woff")
        with TTFont(args.font) as font:
            chinese = subset.Subsetter(options=options)
            chinese.populate(text="".join(char for char in web_text if ord(char) > 127))
            chinese.subset(font)
            font.flavor = "woff"
            font.save(HERE.parent / "rail-ui-zh.woff")
        # Frame 15 contains the original title artwork before its menu and banners.
        subprocess.run(ffdec + ["-selectid", "412", "-select", "15", "-format", "sprite:png",
                                "-export", "sprite", directory, str(source)],
                       check=True, stdout=subprocess.DEVNULL)
        title_frame = Path(directory) / "DefineSprite_412" / "15.png"
        with Image.open(title_frame) as image:
            if image.size != (2361, 1226):
                raise ValueError(f"Unexpected title frame dimensions: {image.size}")
            image.crop((594, 138, 1394, 738)).convert("RGB").save(
                HERE.parent / "train-cover.webp", quality=90, method=6)


def build_language(args, version, data, gameplay_actions, native_font, language):
    translations = {}
    if language == "zh":
        translations = {int(key): value for key, value in
                        json.loads((HERE / "strings.json").read_text(encoding="utf-8")).items()}
    script = "\n".join((HERE / file).read_text(encoding="utf-8") for file in
                       ("interface.as", "saves.as", "scenario.as", "rail-physics.as"))
    script = f"_root.railEnglish = {'true' if language == 'en' else 'false'};\n" + script
    if language == "en":
        labels = json.loads((HERE / "english.json").read_text(encoding="utf-8"))
        for chinese, english in labels.items():
            script = script.replace(f'"{chinese}"', f'"{english}"')
    chars = set("".join(text for lines in translations.values() for text in lines))
    chars.update(char for char in script if ord(char) >= 128)
    chars.update(map(chr, range(32, 127)))
    font_tag, font_map, widths = build_font(args.font, native_font, chars)
    actions = compile_interface(args.java, args.ffdec, script)

    size_end = rect_end(data)
    header = swf_rect(0, 22400, 0, 12000) + data[size_end:size_end + 4]
    output = bytearray(header)
    output.extend(font_tag)
    output.extend(tag(56, struct.pack("<HH", 1, FONT_ID) + FONT_NAME + b"\0"))
    patched_texts = set()
    first_frame = True
    for kind, value in tags(data[size_end + 4:]):
        # This white timeline shape covered the space outside the original 800px viewport.
        if kind == 26 and value[:5] == b"\x06\xfe\x06\xa6\x00":
            continue
        if kind == 26 and value[0] & 2 and value[1:5] == b"\x57\x06\xb2\x00":
            continue
        # The publisher badge was placed separately at depth 1744.
        if kind == 26 and value[0] & 2 and value[1:5] == b"\xd0\x06\xa5\x00":
            continue
        if kind == 26 and value[1:5] == b"\xd2\x06\xa0\x00":
            value = bytes([value[0] | 0x20]) + value[1:] + b"railSound\0"
        if kind == 9:
            value = b"\x15\x1c\x20"
        if kind == 2 and value[:2] == b"\x01\x00":
            # Match the backing rectangle to the viewport where the zoomed-out track ends.
            fill_offset = rect_end(value, 2) + 2
            value = value[:fill_offset] + b"\x15\x1c\x20" + value[fill_offset + 3:]
        if kind in (11, 33, 37):
            char, = struct.unpack_from("<H", value)
            if char in translations:
                lines = translations[char]
                if kind == 37:
                    value = translate_initial_text(char, value, lines[0])
                else:
                    value = translate_text(char, value, kind, lines, font_map, widths)
                patched_texts.add(char)
            if language == "zh" and char in DYNAMIC_NAMES and kind == 37:
                value = translate_dynamic(char, value)
        if kind == 39:
            char, = struct.unpack_from("<H", value)
            if char in gameplay_actions:
                value = replace_sprite_action(value, gameplay_actions[char], char)
            if char == 412:
                value = remove_home_promotion(value)
            if char == 607:
                value = remove_native_income(value)
        if kind == 1 and first_frame:
            output.extend(actions)
            first_frame = False
        output.extend(tag(kind, value))
        if kind == 2 and value[:2] == struct.pack("<H", 477):
            output.extend(queue_face())
            place = tag(26, struct.pack("<BHHB", 6, 1, HUD_FACE_ID, 0))
            output.extend(tag(39, struct.pack("<HH", HUD_FRAME_ID, 1) + place + tag(1) + tag(0)))
            output.extend(tag(56, struct.pack("<HH", 1, HUD_FRAME_ID) + b"railNativeHudFrame\0"))
    if patched_texts != set(translations):
        raise ValueError(f"Missing English text tags: {set(translations) - patched_texts}")
    write_swf(HERE.parent / f"train-traffic-control-{language}.swf", version, output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", default=SOURCE, type=Path)
    parser.add_argument("--java", required=True)
    parser.add_argument("--ffdec", required=True)
    parser.add_argument("--font", required=True, type=Path)
    build(parser.parse_args())
