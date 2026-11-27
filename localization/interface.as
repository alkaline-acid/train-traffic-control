_root._x = 160;
_root.railHudOffset = 108;
_root.railStep = 1;
_root.railManualPause = false;
_root.railMapOpen = false;

_root.railNames = {};
_root.railNames["Liverpool Street"] = "利物浦街";
_root.railNames["Waterloo"] = "滑铁卢";
_root.railNames["Newcastle"] = "纽卡斯尔";
_root.railNames["Lancun Road"] = "蓝村路";
_root.railNames["Fujin Road"] = "富锦路";
_root.railNames["Beijing"] = "北京";
_root.railNames["Millennium"] = "千禧站";
_root.railNames["Union Station"] = "联合车站";
_root.railNames["Pennsylvania"] = "宾夕法尼亚站";
_root.railNames["Grand Central Terminal"] = "中央车站";
_root.railNames["Marine Lines"] = "滨海线";
_root.railNames["Marine Lnes"] = "滨海线";
_root.railNames["Churchgate"] = "教堂门";
_root.railNames["Bombay Central"] = "孟买中央站";
_root.railNames["Grant Road"] = "格兰特路";
_root.railNames["Victoria Terminus"] = "维多利亚总站";
_root.railNames["Vila Madalena"] = "马达莱娜";
_root.railNames["Estacion Retiro"] = "雷蒂罗站";
_root.railNames["Estacion Once"] = "翁塞站";
_root.railNames["Eldorado"] = "埃尔多拉多";
_root.railNames["San Pedro"] = "圣佩德罗";
_root.railNames["Las Adjuntas"] = "拉斯洪塔斯";
_root.railNames["Cantagalo"] = "坎塔加洛";
_root.railNames["Donapaula"] = "多纳保拉";

_root.railStationName = function(value)
{
   if(value == undefined || value == "") { return ""; }
   var key = String(value);
   while(key.charAt(key.length - 1) == " " || key.charAt(key.length - 1) == "\t")
   {
      key = key.substr(0, key.length - 1);
   }
   if(_root.railEnglish) { return key; }
   return _root.railNames[key] == undefined ? key : _root.railNames[key];
};

var panel = _root.createEmptyMovieClip("railPanel", 32000);
panel._visible = false;
panel.overview = true;
panel.playbackRate = 1;
var matte = _root.createEmptyMovieClip("railMatte", 31998);
var hudLabels = _root.createEmptyMovieClip("railHudLabels", 31999);
hudLabels._visible = false;

panel.addLabel = function(name, x, y, width, size)
{
   var field = this.createTextField(name, this.getNextHighestDepth(), x, y, width, size + 7);
   var format = new TextFormat();
   format.font = "Rail Chinese";
   format.size = size;
   format.color = 0xF1F0E6;
   field.embedFonts = true;
   field.selectable = false;
   field.setNewTextFormat(format);
   return field;
};

panel.fillRect = function(x, y, w, h, color)
{
   this.beginFill(color, 100);
   this.moveTo(x, y);
   this.lineTo(x + w, y);
   this.lineTo(x + w, y + h);
   this.lineTo(x, y + h);
   this.lineTo(x, y);
   this.endFill();
};

panel.addButton = function(name, caption, x, y, width)
{
   var button = this.createEmptyMovieClip(name, this.getNextHighestDepth());
   button.fillRect = this.fillRect;
   button.paintPlate = this.paintPlate;
   button.drawSign = this.drawSign;
   button.paintPlate(width, false);
   button.plateWidth = width;
   button.onRollOver = function() { this.paintPlate(this.plateWidth, this.plateActive, true); };
   button.onRollOut = function() { this.paintPlate(this.plateWidth, this.plateActive); };
   button.onReleaseOutside = button.onRollOut;
   button._x = x;
   button._y = y;
   button.addLabel = this.addLabel;
   button.addLabel("caption", 0, 0, width, 14);
   var captions = new TextFormat();
   captions.align = "center";
   button.caption.setNewTextFormat(captions);
   button.caption.text = caption;
   button.caption._y = (23 - button.caption.textHeight) / 2 - 2;
   return button;
};

panel.drawSign = function(x, y, width, height, color)
{
   this.beginFill(color, 100);
   this.moveTo(x + 4, y);
   this.lineTo(x + width - 4, y);
   this.lineTo(x + width, y + 4);
   this.lineTo(x + width, y + height - 4);
   this.lineTo(x + width - 4, y + height);
   this.lineTo(x + 4, y + height);
   this.lineTo(x, y + height - 4);
   this.lineTo(x, y + 4);
   this.lineTo(x + 4, y);
   this.endFill();
};

panel.paintPlate = function(width, active, hovering)
{
   this.plateActive = active;
   this.clear();
   this.drawSign(1, 2, width, 23, 0x11171B);
   this.drawSign(0, 0, width, 23, active || hovering ? 0xAD303B : 0x435058);
   this.fillRect(5, 1, width - 10, 1, active || hovering ? 0xD3666B : 0x718089);
};

panel.drawConsole = function(x, y, width, height)
{
   this.drawSign(x, y, width, height, 0x363F44);
   this.drawSign(x + 1, y + 1, width - 2, height - 2, 0x191B1C);
};

panel.fillRect(-160, 0, 1120, 60, 0x151C20);
var queue = panel.createEmptyMovieClip("queue", panel.getNextHighestDepth());
queue._x = -151;
queue._y = 496;
var queueWindow = queue.createEmptyMovieClip("window", 1);
queueWindow.fillRect = panel.fillRect;
queueWindow.addLabel = panel.addLabel;
queueWindow.fillRect(13, 10, 220, 79, 0x0A0A0A);
queueWindow.fillRect(17, 14, 212, 71, 0x1D1D1D);
queueWindow.fillRect(23, 33, 200, 1, 0x50595A);
panel.queueTitle = queueWindow.addLabel("heading", 23, 13, 200, 14);
panel.queueTitle.text = "来车队列";
panel.queueTitle.textColor = 0x75EA54;
panel.queueRows = [];
for(var row = 0; row < 3; row++)
{
   panel.queueRows.push(queueWindow.addLabel("row" + row, 23, 33 + 16 * row, 200, 14));
}

panel.mountQueueFrame = function()
{
   if(this.queue.skin != undefined) { return; }
   this.queue.attachMovie("railNativeHudFrame", "skin", 0);
};
var saveBar = panel.createEmptyMovieClip("saveBar", panel.getNextHighestDepth());
saveBar.fillRect = panel.fillRect;
saveBar.addLabel = panel.addLabel;
saveBar.addButton = panel.addButton;
saveBar.paintPlate = panel.paintPlate;
saveBar.drawConsole = panel.drawConsole;
saveBar.drawSign = panel.drawSign;
saveBar._y = 14;
saveBar.drawConsole(-4, -4, 362, 32);
saveBar.saveButton = saveBar.addButton("saveControl", "存档", 0, 0, 56);
saveBar.saveButton.onRelease = function() { _root.railSaves.save(); };
saveBar.loadButton = saveBar.addButton("loadControl", "读档", 60, 0, 56);
saveBar.loadButton.onRelease = function() { trace("rail-load"); };
saveBar.levelButton = saveBar.addButton("levelControl", "选关", 120, 0, 56);
saveBar.levelButton.onRelease = function() { trace("rail-select"); };
saveBar.homeButton = saveBar.addButton("homeControl", "回到首页", 180, 0, 86);
saveBar.homeButton.onRelease = function() { trace("rail-home"); };

var timeBar = panel.createEmptyMovieClip("timeBar", panel.getNextHighestDepth());
timeBar.fillRect = panel.fillRect;
timeBar.addLabel = panel.addLabel;
timeBar.addButton = panel.addButton;
timeBar.paintPlate = panel.paintPlate;
timeBar.drawConsole = panel.drawConsole;
timeBar.drawSign = panel.drawSign;
timeBar._y = 14;
timeBar.drawConsole(396, -4, 398, 32);
timeBar.drawSign(423, 0, 48, 23, 0x222627);
timeBar.addLabel("rateLabel", 423, 0, 48, 14);
var centeredRate = new TextFormat();
centeredRate.align = "center";
timeBar.rateLabel.setNewTextFormat(centeredRate);
timeBar.rateLabel.text = "时间";
timeBar.rateLabel._y = (23 - timeBar.rateLabel.textHeight) / 2 - 2;
timeBar.rateLabel.textColor = 0x75EA54;
timeBar.pauseButton = timeBar.addButton("pauseControl", "暂停", 473, 0, 58);
timeBar.pauseButton.onRelease = function()
{
   if(_root.gameOver) { return; }
   _root.railManualPause = !_root.railManualPause;
   _root.isPause = _root.railManualPause || _root.railMapOpen;
};
panel.rateButtons = [
   timeBar.addButton("halfSpeed", "0.5×", 534, 0, 47),
   timeBar.addButton("normalSpeed", "1×", 584, 0, 47),
   timeBar.addButton("doubleSpeed", "2×", 634, 0, 47)
];
timeBar.viewButton = timeBar.addButton("viewControl", "切换到近景", 686, 0, 103);
timeBar.viewButton.onRelease = function()
{
   _root.railPanel.overview = !_root.railPanel.overview;
};

panel.setPlaybackRate = function(rate)
{
   if(this.playbackRate != rate)
   {
      this.playbackRate = rate;
      _root.railStep = rate == 0.5 ? 0.5 : 1;
      if(!_root.railSaves.restoring) { trace("rail-playback-rate:" + (rate == 2 ? 2 : 1)); }
   }
   this.paintRate(rate);
};

panel.paintRate = function(rate)
{
   for(var i = 0; i < this.rateButtons.length; i++)
   {
      var button = this.rateButtons[i];
      button.paintPlate(47, button.rate == rate);
   }
};

for(var i = 0; i < panel.rateButtons.length; i++)
{
   var speedControl = panel.rateButtons[i];
   speedControl.rate = [0.5, 1, 2][i];
   speedControl.onRelease = function()
   {
      _root.railSaves.enqueue("r" + this.rate);
   };
}
panel.setPlaybackRate(1);

panel.findControlBounds = function(board)
{
   var left = 10000;
   var right = -10000;
   this.railControls = [];
   for(var track = 1; track <= board.tracks; track++)
   {
      for(var type = 0; type < 2; type++)
      {
         var prefix = type == 0 ? "track" : "shaft";
         var count = type == 0 ? board.signalsOnTrk : board.shaftsOnTrk;
         for(var slot = 1; slot <= count; slot++)
         {
            var control = board[prefix + track + slot + "_mc"];
            if(control != undefined && (!_root.railCustom || control.railEnabled))
            {
               var padding = Math.max(36, Math.min(76, control._width / 2 + 16));
               left = Math.min(left, control._x - padding);
               right = Math.max(right, control._x + padding);
               this.railControls.push(control);
            }
         }
      }
   }
   if(_root.railCustom)
   {
      left = Math.min(left, board.railPlatformLeft);
      right = Math.max(right, board.railPlatformRight);
   }
   if(right <= left) { return [-1010, 1050]; }
   return [left, right];
};

panel.marker = panel.createEmptyMovieClip("marker", panel.getNextHighestDepth());
matte.fillRect = panel.fillRect;
matte.drawEdges = function(inLevel)
{
   this.clear();
   this.fillRect(-4500, -900, 4500, 2440, 0x151C20);
   this.fillRect(800, -900, 4500, 1396, 0x151C20);
   this.fillRect(800 + (inLevel ? _root.railHudOffset : 0), 496, 4500, 1044, 0x151C20);
};
matte.drawEdges(false);
hudLabels.fillRect = panel.fillRect;
hudLabels.fillRect(258, 522, 28, 15, 0xAC202A);
hudLabels.fillRect(247, 550, 32, 13, 0x263341);
hudLabels.addLabel = panel.addLabel;
hudLabels.addLabel("mapLabel", 258, 520, 40, 10);
hudLabels.mapLabel.text = "地图";
hudLabels.addLabel("dayLabel", 247, 549, 40, 10);
hudLabels.dayLabel.text = "日程";
var income = hudLabels.createEmptyMovieClip("income", hudLabels.getNextHighestDepth());
income.fillRect = panel.fillRect;
income.addLabel = panel.addLabel;
income.fillRect(316, 506, 118, 22, 0x1D1D1D);
income.addLabel("caption", 323, 506, 104, 14);
income.caption.textColor = 0x75EA54;

panel.placeCityMap = function(hud)
{
   var map = _root.railCityMap;
   if(map == undefined) { return; }
   var bounds = map.getBounds(map);
   var width = bounds.xMax - bounds.xMin;
   var height = bounds.yMax - bounds.yMin;
   if(width <= 0 || height <= 0) { return; }
   var fit = Math.min(1, Math.min(680 / width, 235 / height));
   var hudScale = hud._yscale / 100;
   var scale = fit / hudScale;
   map._xscale = map._yscale = scale * 100;
   map._x = (400 - hud._x) / hudScale - (bounds.xMin + bounds.xMax) / 2 * scale;
   map._y = (250 - hud._y) / hudScale - bounds.yMin * scale;
};

panel.onEnterFrame = function()
{
   var frame = _root._currentframe;
   var screen = frame == 10 ? "home" : frame >= 10 ? "ready" : "loading";
   if(this.screen != screen)
   {
      this.screen = screen;
      trace("rail-screen:" + screen);
   }
   if(frame == 13) { _root.railCustom = false; }
   _root.railSaves.boot(frame);
   var level = _root.level;
   var board = _root["Lvl" + level];
   var clock = _root.clock_mc;
   var minimap = _root.minimap;
   var spawner = board["trainSpawn" + level + "_mc"];
   _root.mc_fbshare._visible = false;

   this._visible = frame >= 14 && frame <= 18 && minimap != undefined;
   var sound = _root.railSound;
   if(sound.railHomeX == undefined && sound != undefined)
   {
      sound.railHomeX = sound._x;
      sound.railHomeY = sound._y;
      sound.railHomeDepth = sound.getDepth();
   }
   if(!this._visible && sound != undefined)
   {
      if(sound.getDepth() != sound.railHomeDepth) { sound.swapDepths(sound.railHomeDepth); }
      sound._x = sound.railHomeX;
      sound._y = sound.railHomeY;
   }
   if(clock != undefined) { clock._visible = !this._visible; }
   if(this.hasLevelControls != this._visible)
   {
      this.hasLevelControls = this._visible;
      trace(this._visible ? "rail-controls:level" : "rail-controls:menu");
      _root.railMatte.drawEdges(this._visible);
   }
   _root.railHudLabels._visible = frame >= 13 && frame <= 18;
   _root.railHudLabels._x = this._visible ? _root.railHudOffset : 0;
   _root.railHudLabels.income._visible = this._visible;
   var wide = this._visible && this.overview && !_root.gameOver;
   _root.railMatte._visible = !wide;
   if(!this._visible)
   {
      if(_root.railSaves.restoring && frame >= 19) { _root.railSaves.abort(); }
      if(this.playbackRate != 1) { this.setPlaybackRate(1); }
      if(frame < 14 || frame > 18)
      {
         _root.railManualPause = false;
         _root.railMapOpen = false;
      }
      return;
   }

   if(this.board != board)
   {
      this.board = board;
      this.originalScaleX = board._xscale;
      this.originalScaleY = board._yscale;
      this.originalY = board._y;
      this.wasWide = false;
      this.pan = 0.5;
      _root.railSaves.enter(board);
      this.controlBounds = this.findControlBounds(board);
   }
   _root.railSaves.updateReplay();
   this.mountQueueFrame();
   this.placeCityMap(_root.Hud_mc);
   _root.railHudLabels.income.caption.text = "收入：" + (Number(_root.userAmount) || 0);

   if(wide || _root.railCustom)
   {
      var left = this.controlBounds[0];
      var right = this.controlBounds[1];
      var width = wide ? 1120 : 800;
      var margin = (800 - width) / 2;
      var scale = !wide ? 1 : (level == 1 ? Math.min(1, width / (right - left)) : 0.733);
      board._xscale = this.originalScaleX * scale;
      board._yscale = this.originalScaleY * scale;
      var range = (right - left) * scale - width;
      if(range > 0)
      {
         var onField = _root._ymouse > 75 && _root._ymouse < 474;
         var direction = 0;
         if(Key.isDown(Key.LEFT) || (onField && _root._xmouse < margin + 43)) { direction = -1; }
         if(Key.isDown(Key.RIGHT) || (onField && _root._xmouse > 800 - margin - 43)) { direction = 1; }
         this.pan = Math.max(0, Math.min(1, this.pan + direction * 16 / range));
         board._x = board.xpos = margin - left * scale - range * this.pan;
      }
      else
      {
         board._x = board.xpos = 400 - (left + right) * scale / 2;
      }
      var centerY = 246;
      board._y = centerY + (this.originalY - centerY) * scale;
   }
   else if(this.wasWide)
   {
      board._xscale = this.originalScaleX;
      board._yscale = this.originalScaleY;
      board._x = board.xpos = 400;
      board._y = this.originalY;
   }
   this.placeWarnings(board, wide);
   if(this.toolbarWide != wide)
   {
      this.toolbarWide = wide;
      trace(wide ? "rail-toolbar:wide" : "rail-toolbar:near");
   }
   this.wasWide = wide;
   this.timeBar._x = wide ? 154 : 0;
   this.saveBar._x = wide ? -151 : 8;
   if(sound != undefined)
   {
      if(sound.getDepth() != 32003) { sound.swapDepths(32003); }
      sound._x = this.timeBar._x + 410;
      if(sound.railIconCenter == undefined)
      {
         var icon = sound.getBounds(sound);
         sound.railIconCenter = (icon.yMin + icon.yMax) * sound._yscale / 200;
      }
      sound._y = this.timeBar._y + 12.3 - sound.railIconCenter;
   }
   this.timeBar.pauseButton.caption.text = _root.railManualPause ? "继续" : "暂停";
   if(this.pausePlateActive != _root.railManualPause)
   {
      this.pausePlateActive = _root.railManualPause;
      this.timeBar.pauseButton.paintPlate(58, this.pausePlateActive);
   }
   this.timeBar.viewButton.caption.text = wide ? "切换到近景" : "切换到全景";
   if(_root.railCustom) { _root.railUpdateScenario(board); }

   var origin = _root.railStationName(_root.aInfo);
   var destination = _root.railStationName(_root.dInfo);
   _root.railOrigin = origin;
   _root.railDestination = destination;
   _root.railTrainName = origin == "" || destination == "" ? "" : origin + " → " + destination;
   for(var key in board.trainName_mc)
   {
      var label = board.trainName_mc[key];
      if(typeof label == "movieclip")
      {
         label.railDestName = _root.railStationName(label.destName);
         label.railDestNameLast = _root.railStationName(label.destName_Last);
      }
   }

   var next = spawner.trainArray[clock.count];
   var due = clock.globltArry[clock.count];
   this.updateQueue(spawner, clock);
   this.marker.clear();
   if(next == undefined || due == undefined)
   {
      return;
   }

   var fromLeft = Number(next[4]) > 0;
   // The original 25 fps clock advances by speed per frame.
   var remaining = due * 25 - clock.intialTime;
   var imminent = remaining <= 75;
   var color = imminent ? 0xFFD176 : 0xBBE77A;

   var track = minimap["track" + next[8]];
   if(track != undefined)
   {
      var x = minimap._x + (fromLeft ? -92 : 92);
      var y = minimap._y + track._y;
      var direction = fromLeft ? 1 : -1;
      var alpha = imminent && !_root.isPause && Math.floor(clock.intialTime / 6) % 2 ? 45 : 100;
      this.marker.beginFill(color, alpha);
      this.marker.moveTo(x - direction * 4, y - 4);
      this.marker.lineTo(x + direction * 4, y);
      this.marker.lineTo(x - direction * 4, y + 4);
      this.marker.lineTo(x - direction * 4, y - 4);
      this.marker.endFill();
   }
};

panel.placeWarnings = function(board, wide)
{
   for(var track = 1; track <= board.tracks; track++)
   {
      var lane = board["track" + track];
      if(lane == undefined) { continue; }
      var y = board._y + lane._y * board._yscale / 100;
      for(var side = 0; side < 2; side++)
      {
         var warning = _root["track" + (side == 0 ? "L" : "R") + track + "_mc"];
         if(warning == undefined || warning._currentframe == 1) { continue; }
         var edge = wide ? -136 : 24;
         var x = side == 0 ? edge : 800 - edge;
         var increment = side == 0 ? 12 : -12;
         var candidates = wide ? 90 : 63;
         for(var slot = 0; slot < candidates; slot++)
         {
            var free = true;
            for(var i = 0; i < this.railControls.length; i++)
            {
               var control = this.railControls[i];
               var controlY = board._y + control._y * board._yscale / 100;
               var controlX = board._x + control._x * board._xscale / 100;
               var clearance = 30 + Math.min(56, control._width / 2) * board._xscale / 100;
               if(Math.abs(controlY - y) < 64 && Math.abs(controlX - x) < clearance)
               {
                  free = false;
                  break;
               }
            }
            if(free) { break; }
            x += increment;
         }
         warning._x = x;
         warning._y = y;
      }
   }
};

panel.updateQueue = function(spawner, clock)
{
   this.queueTitle.text = _root.isPause ? "来车队列 · 暂停" : "来车队列";
   var labels = _root.railEnglish ? ["Last", "Next", "Then"] : ["已来", "下一", "再下一"];
   for(var i = 0; i < 3; i++)
   {
      var index = clock.count + i - 1;
      var train = spawner.trainArray[index];
      var due = clock.globltArry[index];
      var row = this.queueRows[i];
      if(train == undefined || due == undefined)
      {
         row.text = labels[i] + "    —";
         row.textColor = 0x9BA3A0;
         continue;
      }
      var fromLeft = Number(train[4]) > 0;
      var remaining = due * 25 - clock.intialTime;
      var seconds = Math.max(0, Math.ceil(remaining / (25 * this.playbackRate)));
      if(_root.railCustom)
      {
         var station = ["西场","中央","东场"][train[10] - 1];
         row.text = labels[i] + "  " + (fromLeft ? "→ " : "← ") +
            "T" + train[8] + "  " + station + (i == 0 ? "" : "  " + seconds + (_root.railEnglish ? "s" : "秒"));
      }
      else if(_root.railEnglish)
      {
         row.text = labels[i] + "  " + (fromLeft ? "→ Left" : "← Right") +
            "  T" + train[8] + (i == 0 ? "" : "  " + seconds + "s");
      }
      else
      {
         row.text = labels[i] + "  " + (fromLeft ? "→ 左侧" : "← 右侧") + "  " +
            train[8] + "号轨" + (i == 0 ? "" : "  " + seconds + "秒");
      }
      row.textColor = i == 0 ? 0x9BA3A0 : (remaining <= 75 ? 0xFFD176 : 0xB2EE94);
   }
};
