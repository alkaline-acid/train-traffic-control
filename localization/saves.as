// A save records the level seed and player commands at exact simulation ticks.
var saves = {};
_root.railSaves = saves;
saves.events = [];
saves.position = 0;
saves.tick = 0;
saves.restoring = false;
var selectedLevel = Number(_root.railLevel);

if(typeof _root.railRestore == "string" && _root.railRestore.length > 0)
{
   var fields = _root.railRestore.split("|");
   saves.replay = {
      level: Number(fields[1]), seed: Number(fields[2]), tick: Number(fields[3]),
      score: Number(fields[4]), rate: Number(fields[5]), overview: fields[6] == "1",
      pan: Number(fields[7]), events: fields[8] == "" ? [] : fields[8].split(",")
   };
   _root.railRestore = undefined;
}

_root.railSeedBoard = function(board)
{
   if(board.railSeed == undefined)
   {
      var replay = _root.railSaves.replay;
      board.railSeed = replay == undefined ? Math.floor(Math.random() * 2147483646) + 1 : replay.seed;
      board.railRandomState = board.railSeed;
   }
};

_root.railRandom = function(board, min, max)
{
   _root.railSeedBoard(board);
   board.railRandomState = board.railRandomState * 48271 % 2147483647;
   return min + Math.floor(board.railRandomState / 2147483647 * (max - min + 1));
};

saves.boot = function(frame)
{
   if(this.restoring || frame != 10) { return; }
   var level = this.replay == undefined ? selectedLevel : this.replay.level;
   if(!(level >= 1 && level <= 5)) { return; }
   selectedLevel = 0;
   this.restoring = this.replay != undefined;
   _root.railCustom = level == 6;
   _root.gotoAndStop(13 + (_root.railCustom ? 2 : level));
};

saves.enter = function(board)
{
   this.board = board;
   this.tick = 0;
   this.position = 0;
   this.events = [];
   this.score = Number(_root.score) || 0;
   _root.railSeedBoard(board);
   _root.railSetupScenario(board);
   if(!this.restoring) { return; }

   this.events = this.replay.events;
   this.score = this.replay.score;
   _root.score = this.score;
   _root.railPanel.overview = this.replay.overview;
   _root.railPanel.pan = this.replay.overview || _root.railCustom ? this.replay.pan : 0.5;
   _root.railManualPause = false;
   if(_root.railMapOpen) { _root.Hud_mc.map_btn.onRelease(); }
   _root.isPause = false;
   trace("rail-restore:running");
   trace("rail-playback-rate:12");
};

saves.enqueue = function(command)
{
   if(this.restoring || _root.gameOver || this.board == undefined) { return; }
   this.events.push((this.tick + 1) + ":" + command);
   if(_root.isPause) { this.applyCommands(this.tick + 1); }
};

saves.applyCommands = function(throughTick)
{
   while(this.position < this.events.length)
   {
      var action = this.events[this.position].split(":");
      if(Number(action[0]) > throughTick) { break; }
      this.position++;
      var command = action[1];
      if(command.charAt(0) == "r")
      {
         _root.railPanel.setPlaybackRate(Number(command.substr(1)));
      }
      else
      {
         this.board[command].railAct();
      }
   }
};

saves.step = function(board)
{
   if(this.board != board || (this.restoring && this.tick >= this.replay.tick)) { return false; }
   this.tick++;
   if(this.restoring && this.tick % 125 == 0) { trace("rail-restore:running"); }
   this.applyCommands(this.tick);
   return true;
};

saves.updateReplay = function()
{
   if(!this.restoring || this.tick < this.replay.tick) { return; }
   _root.railPanel.setPlaybackRate(this.replay.rate);
   this.applyCommands(this.tick + 1);
   var rate = _root.railPanel.playbackRate;
   if(!this.replay.overview && !_root.railCustom)
   {
      this.board._x = this.board.xpos = this.replay.pan * 4000 - 2000;
   }
   _root.railManualPause = true;
   _root.isPause = true;
   this.restoring = false;
   this.replay = undefined;
   _root.railPanel.setPlaybackRate(rate);
   trace("rail-playback-rate:" + (rate == 2 ? 2 : 1));
   trace("rail-restore:ready");
};

saves.abort = function()
{
   this.restoring = false;
   this.replay = undefined;
   trace("rail-playback-rate:1");
   trace("rail-restore:failed");
};

saves.save = function()
{
   if(this.restoring || _root.gameOver || this.board == undefined) { return; }
   var panel = _root.railPanel;
   var camera = panel.overview || _root.railCustom ? panel.pan : (this.board._x + 2000) / 4000;
   var record = [_root.railCustom ? 2 : 1, _root.railCustom ? 6 : _root.level, this.board.railSeed, this.tick, this.score,
      panel.playbackRate, panel.overview ? 1 : 0, camera, this.events.join(",")];
   trace("rail-save:" + record.join("|"));
};
