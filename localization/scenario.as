// Three platforms on two directional main lines and a reversible station siding.
_root.railSetupScenario = function(board)
{
   if(!_root.railCustom) { return; }
   var clock = _root.clock_mc;
   var spawner = board.trainSpawn2_mc;
   clock.globltArry = [8,23,41,65,86,98,112,126,146,158];
   _root.railEndTime = 198;
   var names = ["西场站台","中央站台","东场站台"];
   var schedule = [[1,3,6],[-1,1,6],[1,2,7],[-1,2,7],[1,3,6],
                   [-1,1,6],[1,2,8],[-1,2,7],[1,3,8],[-1,1,8]];
   var timetable = [];
   board.railService = [0,0,0];
   for(var i = 0; i < schedule.length; i++)
   {
      var row = schedule[i];
      var dir = row[0];
      var origin = dir > 0 ? "西入口" : "东入口";
      timetable.push([origin + " → " + names[row[1] - 1], origin, names[row[1] - 1],
                     row[2], dir, -1360 * dir, 2 + i % 2, i % 9 + 1,
                     dir > 0 ? 1 : 3, 240 + 30 * (i % 3), row[1]]);
   }
   spawner.trainArray = timetable;

   var surface = board.createEmptyMovieClip("railYard", 1200);
   surface.fillRect = _root.railPanel.fillRect;
   var controls = board.createEmptyMovieClip("railSwitchControls", 1203);
   controls.addButton = _root.railPanel.addButton;
   controls.addLabel = _root.railPanel.addLabel;
   controls.fillRect = _root.railPanel.fillRect;
   controls.paintPlate = _root.railPanel.paintPlate;
   controls.drawSign = _root.railPanel.drawSign;
   spawner.swapDepths(1201);
   board.trainName_mc.swapDepths(1202);
   var y = [0, board.track1._y, board.track2._y, board.track3._y];
   var top = Math.min(y[1], y[3]);
   var bottom = Math.max(y[1], y[3]);
   surface.fillRect(-2000, top - 500, 4000, bottom - top + 1000, 0x827C62);
   surface.fillRect(-1700, top - 62, 3400, bottom - top + 124, 0xADA387);
   surface.fillRect(-1700, top - 82, 3400, 15, 0x91896E);
   surface.fillRect(-1700, bottom + 67, 3400, 19, 0x91896E);
   for(var i = 0; i < 5; i++)
   {
      surface.fillRect(-1700, top - 95 + i * 5, 3400, 1, 0x968C6C);
      surface.fillRect(-1700, bottom + 62 + i * 5, 3400, 1, 0x696850);
   }
   for(var i = 0; i < 300; i++)
   {
      var noiseX = i * 947 % 3340 - 1670;
      var noiseY = (i * 173 % 155) + 89;
      surface.fillRect(noiseX, i % 2 == 0 ? top - noiseY : bottom + noiseY,
                       2 + i % 7, 2 + i % 3, i % 3 == 0 ? 0x76725B : 0x8C8569);
   }
   for(var lane = 1; lane <= board.tracks; lane++)
   {
      _root.railDrawTrack(surface, {start:-1650,end:1650,fromY:y[lane],toY:y[lane]});
      for(var slot = 1; slot <= 4; slot++)
      {
         var signal = board["track" + lane + slot + "_mc"];
         if(signal != undefined)
         {
            signal._visible = false;
            signal.isStation = false;
            signal.dir = 0;
         }
         var shaft = board["shaft" + lane + slot + "_mc"];
         if(shaft != undefined) { shaft._visible = false; shaft.dir = 0; }
      }
   }

   var routes = [["shaft11_mc",1,2,-690,-510],["shaft21_mc",2,1,300,480],
                 ["shaft31_mc",3,2,690,510],["shaft23_mc",2,3,-300,-480]];
   board.railShaftButtons = [];
   for(var i = 0; i < routes.length; i++)
   {
      var row = routes[i];
      var shaft = board[row[0]];
      shaft.dir = row[4] > row[3] ? 1 : -1;
      shaft._x = row[3];
      shaft._y = y[row[1]];
      shaft.railEnabled = true;
      shaft.railPath = {start:row[3],end:row[4],fromY:y[row[1]],toY:y[row[2]],target:row[2],shaft:shaft};
      _root.railDrawTrack(surface, shaft.railPath);
      var key = controls.addButton("junction" + i, "" + row[1] + "→" + row[2], row[3] - 29,
                                  shaft._y + (row[1] == 3 || row[1] == 2 && shaft.dir > 0 ? 24 : -46), 58);
      key.shaft = shaft;
      key.routeHighlight = surface.createEmptyMovieClip("route" + i, surface.getNextHighestDepth());
      key.onRelease = function() { _root.railSaves.enqueue(this.shaft._name); };
      board.railShaftButtons.push(key);
   }

   _root.railDrawPlatform(surface, -500, y[3] + 38, names[0], 0x71624B);
   _root.railDrawPlatform(surface, 0, y[2] - 70, names[1], 0x6B6A51);
   _root.railDrawPlatform(surface, 500, y[1] - 70, names[2], 0x7A624B);
   var signals = [["track31_mc",3,-500,-1,names[0]],["track22_mc",2,0,1,names[1]],
                  ["track23_mc",2,0,-1,names[1]],["track11_mc",1,500,1,names[2]],
                  ["track12_mc",1,-873,1,""],["track32_mc",3,873,-1,""]];
   for(var i = 0; i < signals.length; i++)
   {
      var row = signals[i];
      var signal = board[row[0]];
      signal._x = row[2] + 138 * row[3];
      signal._y = y[row[1]] + (row[3] > 0 ? 21 : -21);
      signal.dir = row[3];
      signal.railEnabled = true;
      signal.isStation = row[4] != "";
      signal.railStation = row[4];
      signal._visible = true;
      signal.signal_mc.gotoAndStop(2);
      signal.swapDepths(1250 + i);
   }
   board.railPlatformLeft = -1125;
   board.railPlatformRight = 1125;
   _root.railDrawMiniMap(board, routes);
   _root.railDrawScenarioGuide();
};

_root.railDrawTrack = function(clip, path)
{
   var steps = Math.ceil(Math.abs(path.end - path.start) / 14);
   for(var layer = 0; layer < 5; layer++)
   {
      var widths = [29,3,3,1,1];
      var colors = [0x5E5A4E,0x2B3030,0x2B3030,0xC2BCAD,0xC2BCAD];
      var offsets = [0,-8,8,-7,9];
      clip.lineStyle(widths[layer], colors[layer], 100);
      clip.moveTo(path.start, path.fromY + offsets[layer]);
      for(var i = 1; i <= steps; i++)
      {
         var x = path.start + (path.end - path.start) * i / steps;
         clip.lineTo(x, _root.railPathY(path, x) + offsets[layer]);
      }
      if(layer == 0)
      {
         clip.lineStyle(5,0x43443C,100);
         for(var i = 0; i <= steps; i++)
         {
            var x = path.start + (path.end - path.start) * i / steps;
            var y = _root.railPathY(path, x);
            clip.moveTo(x, y - 13);
            clip.lineTo(x, y + 13);
         }
      }
   }
   clip.lineStyle();
};

_root.railDrawPlatform = function(surface, x, y, label, color)
{
   x -= 112;
   surface.fillRect(x + 4,y + 4,224,33,0x68634E);
   surface.fillRect(x,y,224,32,0xC1B393);
   surface.fillRect(x,y,224,4,0xF3D267);
   surface.fillRect(x + 9,y + 8,206,17,color);
   var text = _root.railPanel.addLabel.call(surface, "p" + x, x, y + 5, 224, 18);
   var format = new TextFormat();
   format.align = "center";
   text.setNewTextFormat(format);
   text.text = label;
};

_root.railDrawMiniMap = function(board, routes)
{
   var map = board.minMap;
   var clip = map.createEmptyMovieClip("railMini", 7100);
   clip.fillRect = _root.railPanel.fillRect;
   clip.fillRect(-92,-24,184,48,0x1E2120);
   for(var lane = 1; lane <= 3; lane++)
   {
      var y = map["track" + lane]._y;
      clip.lineStyle(2,0x99988A,100);
      clip.moveTo(-89,y);
      clip.lineTo(88,y);
   }
   for(var i = 0; i < routes.length; i++)
   {
      var row = routes[i];
      clip.lineStyle(1,0xC9BD95,100);
      clip.moveTo(row[3] * 0.08144 - 5, map["track" + row[1]]._y);
      clip.lineTo(row[4] * 0.08144 - 5, map["track" + row[2]]._y);
   }
   map.mTrain_mc.swapDepths(7101);
};

_root.railDrawScenarioGuide = function()
{
   var guide = _root.railPanel.createEmptyMovieClip("railGuide", 400);
   guide.fillRect = _root.railPanel.fillRect;
   guide.addLabel = _root.railPanel.addLabel;
   guide.fillRect(185,348,430,113,0x252A2A);
   guide.fillRect(185,348,430,3,0xAD303B);
   guide.addLabel("title",198,356,402,20).text = "三站联运";
   guide.addLabel("rule1",198,383,407,15).text = "按列车目的站在站台前亮红灯，货物装满后放行。";
   guide.addLabel("rule2",198,406,407,15).text = "中央站台双向共用。停靠后变回原方向主线驶出。";
   guide.addLabel("rule3",198,429,407,15).text = "每座站台至少完成一趟。点击下方「地图」开始。";
   var status = _root.railPanel.addLabel("serviceStatus", 346, 16, 170, 14);
   status.textColor = 0xB2EE94;
};

_root.railUpdateScenario = function(board)
{
   var panel = _root.railPanel;
   panel.railGuide._visible = _root.railMapOpen;
   panel.serviceStatus._y = panel.overview ? 16 : 44;
   var counts = board.railService;
   panel.serviceStatus.text = "完成 · 西 " + counts[0] + " / " + "中 " + counts[1] + " / " + "东 " + counts[2];
   for(var i = 0; i < board.railShaftButtons.length; i++)
   {
      var button = board.railShaftButtons[i];
      var active = button.shaft.myShaft == 2;
      if(button.plateActive != active)
      {
         button.paintPlate(button.plateWidth, active);
         var highlight = button.routeHighlight;
         highlight.clear();
         if(active)
         {
            var route = button.shaft.railPath;
            highlight.lineStyle(2,0xF1C86D,90);
            highlight.moveTo(route.start, route.fromY);
            for(var j = 1; j <= 12; j++)
            {
               var x = route.start + (route.end - route.start) * j / 12;
               highlight.lineTo(x, _root.railPathY(route, x));
            }
         }
      }
   }
};

_root.railFinishService = function(engine)
{
   var board = engine._parent._parent;
   if(engine.track != (engine.Dirc > 0 ? 1 : 3) || engine.railLoaded != engine.dest) { return; }
   var names = ["西场站台","中央站台","东场站台"];
   for(var i = 0; i < names.length; i++)
   {
      if(names[i] == engine.dest)
      {
         board.railService[i]++;
         _root.userAmount += 500;
         return;
      }
   }
};

_root.railCustomExit = function(car)
{
   var engine = car.engine;
   if(car._x * engine.Dirc < 1490) { return; }
   if(car.lastComp)
   {
      _root.railFinishService(engine);
      var spawner = car._parent;
      for(var i = 0; i < spawner.train.length; i++)
      {
         if(spawner.train[i][0] == engine._name)
         {
            spawner.train.splice(i, 1);
            break;
         }
      }
      engine.txtDest.removeMovieClip();
      engine.miniT.removeMovieClip();
      engine.removeMovieClip();
   }
   car.removeMovieClip();
};

_root.railScenarioPassed = function()
{
   var served = _root.Lvl2.railService;
   return served[0] > 0 && served[1] > 0 && served[2] > 0;
};
