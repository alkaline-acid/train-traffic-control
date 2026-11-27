from argparse import ArgumentParser
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from io import BytesIO
from math import isfinite
from pathlib import Path
import re
from tempfile import NamedTemporaryFile
import threading
from urllib.parse import urlsplit
import webbrowser


GAME_ASSETS = frozenset((
    "index.html", "player.js", "playback-clock.js", "train-loading.webp",
    "train-cover.webp", "rail-ui-latin.woff", "rail-ui-zh.woff",
    "train-traffic-control-zh.swf", "train-traffic-control-en.swf",
    "ruffle/ruffle.js", "ruffle/ruffle_web_bg.QDRSAAAZ.wasm",
    "ruffle/ruffle_web-wasm_mvp_bg.UMWKJ7EM.wasm",
))


class GameHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".swf": "application/x-shockwave-flash",
    }

    def __init__(self, *args, ruffle_script, **kwargs):
        self.ruffle_script = ruffle_script
        super().__init__(*args, **kwargs)

    def send_head(self):
        path = urlsplit(self.path).path
        if path == "/rail-save":
            return self.read_save()
        if path == "/ruffle/ruffle.js":
            return self.send_bytes(self.ruffle_script, "text/javascript; charset=utf-8")
        if path != "/" and path[1:] not in GAME_ASSETS:
            self.send_error(404)
            return None
        return super().send_head()

    def send_bytes(self, data, content_type):
        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        if content_type.startswith("text/plain"):
            self.send_header("Cache-Control", "no-store")
        self.end_headers()
        return BytesIO(data)

    @property
    def save_path(self):
        return Path(self.directory) / ".rail-save"

    def read_save(self):
        try:
            data = self.save_path.read_bytes()
            validate_save(data)
        except FileNotFoundError:
            self.send_error(404)
            return None
        except (OSError, ValueError):
            self.send_error(422, "Invalid or unreadable save")
            return None
        return self.send_bytes(data, "text/plain; charset=utf-8")

    def do_POST(self):
        if urlsplit(self.path).path != "/rail-save":
            self.send_error(404)
            return
        if self.headers.get("X-Rail-Save") != "1":
            self.send_error(403)
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            if not 0 < length <= 65536:
                raise ValueError("Invalid save length")
            data = self.rfile.read(length)
            validate_save(data)
        except ValueError:
            self.send_error(422, "Invalid save")
            return

        temporary = None
        try:
            with NamedTemporaryFile(dir=self.save_path.parent, prefix=".rail-save-",
                                    delete=False) as destination:
                temporary = Path(destination.name)
                destination.write(data)
            temporary.replace(self.save_path)
        except OSError:
            self.send_error(500, "Unable to write save")
            return
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)
        self.send_response(204)
        self.end_headers()


def validate_save(data):
    if len(data) > 65536:
        raise ValueError("Invalid save length")
    version, level, seed, frame, score, rate, view, pan, actions = data.decode("ascii").split("|")
    pan = float(pan)
    if (version not in ("1", "2") or (version == "2" and level != "6")
            or not 1 <= int(level) <= 6 or not 1 <= int(seed) < 2147483647
            or not 0 <= int(frame) <= 20000 or not 0 <= int(score) <= 10**9
            or rate not in ("0.5", "1", "2") or view not in ("0", "1")
            or not isfinite(pan) or not 0 <= pan <= 1):
        raise ValueError("Invalid save state")
    previous = 0
    for action in actions.split(",") if actions else ():
        tick, command = action.split(":")
        if (not previous <= int(tick) <= int(frame) + 1 or int(tick) < 1
                or not re.fullmatch(r"(?:r(?:0\.5|1|2)|(?:track|shaft)[1-9][1-9]_mc)", command)):
            raise ValueError("Invalid saved action")
        previous = int(tick)


def load_ruffle_script(path):
    # The two bindings in Ruffle 0.8.0 serve the standard and MVP WASM modules.
    script = path.read_bytes()
    bindings = (
        (b"A.requestAnimationFrame(e)", b"globalThis.railPlaybackClock.requestFrame(A,e)"),
        (b"a(A).requestAnimationFrame(a(e))",
         b"globalThis.railPlaybackClock.requestFrame(a(A),a(e))"),
    )
    for original, replacement in bindings:
        if script.count(original) != 1:
            raise ValueError("Unsupported Ruffle animation binding")
        script = script.replace(original, replacement)
    return script


def main():
    parser = ArgumentParser(description="Launch Train Traffic Control locally.")
    parser.add_argument("--no-browser", action="store_true", help="Print the local address without opening a browser.")
    options = parser.parse_args()
    directory = Path(__file__).resolve().parent
    missing = sorted(name for name in GAME_ASSETS if not (directory / name).is_file())
    if missing:
        raise SystemExit("Game files are missing. Extract the entire game archive before starting.\n"
                         + "\n".join(missing))
    handler = partial(GameHandler, directory=directory,
                      ruffle_script=load_ruffle_script(directory / "ruffle" / "ruffle.js"))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        url = f"http://127.0.0.1:{server.server_port}/"
        print(f"Train Traffic Control: {url}", flush=True)
        print("Keep this window open while playing. Close it to quit.", flush=True)
        if not options.no_browser:
            threading.Thread(target=webbrowser.open, args=(url,), daemon=True).start()
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
