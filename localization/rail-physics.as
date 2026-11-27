// All train geometry is in the spawner's local coordinates, independent of camera zoom.
_root.railGuideCar = function(car, engine, direction, tail)
{
   var spawner = car._parent;
   var board = spawner._parent;
   var lane = board["track" + car.track];
   if(lane == undefined || direction == 0) { return; }

   var body = _root.railBody(car, direction);
   var nose = direction > 0 ? body.right : body.left;
   var rear = direction > 0 ? body.left : body.right;
   var cleared = car.railTrail;
   if(cleared != undefined && (rear - cleared.end) * direction >= 0)
   {
      car.railTrail = undefined;
      if(tail)
      {
         var usedShaft = cleared.shaft;
         usedShaft.railUsers = Math.max(0, usedShaft.railUsers - 1);
         usedShaft.lockTurn = usedShaft.railUsers > 0;
         delete engine.railRoutes[usedShaft._name];
      }
   }

   if(engine.railRoutes == undefined) { engine.railRoutes = {}; }
   var route = car.railRoute;
   if(route == undefined)
   {
      for(var slot = 1; slot <= board.shaftsOnTrk; slot++)
      {
         var shaft = board["shaft" + car.track + slot + "_mc"];
         if(shaft == undefined || shaft.dir != direction || shaft.myShaft != 2) { continue; }
         var chosen = engine.railRoutes[shaft._name];
         if(car == engine && chosen == undefined && shaft.railPath != undefined)
         {
            chosen = shaft.railPath;
         }
         else if(car == engine && chosen == undefined && shaft.curve01_mc != undefined && shaft.curve03_mc != undefined)
         {
            var first = shaft.curve01_mc.getBounds(spawner);
            var last = shaft.curve03_mc.getBounds(spawner);
            var start = (first.xMin + first.xMax) / 2;
            var end = (last.xMin + last.xMax) / 2;
            if((end - start) * direction < 0)
            {
               var exchange = start;
               start = end;
               end = exchange;
            }
            var destination = car.track - shaft.trackTurn * direction;
            var otherLane = board["track" + destination];
            if(otherLane != undefined && Math.abs(end - start) >= 12)
            {
               chosen = {start:start, end:end, fromY:lane._y, toY:otherLane._y,
                         target:destination, shaft:shaft};
            }
         }
         if(chosen == undefined || (nose - chosen.start) * direction < 0 ||
            (car._x - chosen.end) * direction > 12) { continue; }
         route = car.railRoute = chosen;
         if(car == engine)
         {
            engine.railRoutes[shaft._name] = route;
            shaft.railUsers = (Number(shaft.railUsers) || 0) + 1;
            shaft.lockTurn = true;
         }
         break;
      }
   }

   if(route == undefined)
   {
      car._y = lane._y;
      car.angle = car._rotation = 0;
      return;
   }

   var t = _root.railProgress(route, car._x);
   var dy = route.toY - route.fromY;
   car._y = _root.railPathY(route, car._x);
   car.angle = car._rotation = Math.atan(6 * dy * t * (1 - t) / (route.end - route.start)) * 180 / Math.PI;
   if(t == 1)
   {
      car.angle = car._rotation = 0;
      car.track = route.target;
      car.railTrail = route;
      car.railRoute = undefined;
      if(car == engine)
      {
         engine.miniT.minTrack = car.track;
         engine.miniT._y = board.minMap["track" + car.track]._y;
      }
   }
};

_root.railProgress = function(route, x)
{
   return Math.max(0, Math.min(1, (x - route.start) / (route.end - route.start)));
};

_root.railPathY = function(route, x)
{
   var t = _root.railProgress(route, x);
   return route.fromY + (route.toY - route.fromY) * t * t * (3 - 2 * t);
};

_root.railBody = function(car, direction)
{
   var bounds = car.railBounds;
   if(bounds == undefined)
   {
      var art = car.railArt == undefined ? car.target_mc : car.railArt;
      bounds = car.railBounds = art.getBounds(car);
   }
   var sx = Math.abs(car._xscale) / 100 * direction;
   var a = bounds.xMin * sx;
   var b = bounds.xMax * sx;
   return {left:car._x + Math.min(a, b) + 2, right:car._x + Math.max(a, b) - 2,
           y:car._y, halfWidth:Math.max(1, (bounds.yMax - bounds.yMin) * Math.abs(car._yscale) / 200 - 2),
           route:car.railRoute, trail:car.railTrail};
};

_root.railBodyY = function(body, x)
{
   var trail = body.trail;
   if(trail != undefined && (x - trail.end) * (trail.end - trail.start) < 0)
   {
      return _root.railPathY(trail, x);
   }
   return body.route != undefined ? _root.railPathY(body.route, x) : body.y;
};

_root.railBodiesOverlap = function(a, b)
{
   var left = Math.max(a.left, b.left);
   var right = Math.min(a.right, b.right);
   if(left >= right) { return false; }
   var width = a.halfWidth + b.halfWidth;
   if(a.route == undefined && a.trail == undefined && b.route == undefined && b.trail == undefined)
   {
      return Math.abs(a.y - b.y) < width;
   }
   // At each shared x, compare the occupied rail paths. A rotated
   // rectangle can extend into the old track after the nose has left it.
   var steps = Math.ceil((right - left) / 4);
   var difference = _root.railBodyY(a, left) - _root.railBodyY(b, left);
   if(Math.abs(difference) < width) { return true; }
   for(var i = 1; i <= steps; i++)
   {
      var x = left + (right - left) * i / steps;
      var current = _root.railBodyY(a, x) - _root.railBodyY(b, x);
      if(Math.abs(current) < width || current * difference < 0) { return true; }
      difference = current;
   }
   return false;
};

_root.railCheckCollisions = function(spawner)
{
   var previous = [];
   for(var train = 0; train < spawner.train.length; train++)
   {
      var names = spawner.train[train];
      if(names == undefined || spawner[names[0]] == undefined) { continue; }
      var direction = spawner[names[0]].Dirc;
      var cars = [];
      for(var i = 0; i < names.length; i++)
      {
         var car = spawner[names[i]];
         if(car == undefined) { continue; }
         var body = _root.railBody(car, direction);
         for(var j = 0; j < previous.length; j++)
         {
            if(_root.railBodiesOverlap(body, previous[j]))
            {
               spawner.crashTrnName = car;
               var smoke = spawner._parent.attachMovie("Crash_Smoke", "Crash_Smoke", 2000);
               smoke._xscale = smoke._yscale = 50;
               smoke._x = car._x;
               smoke._y = car._y;
               _root.gameOver = true;
               _root.isPause = true;
               return true;
            }
         }
         cars.push(body);
      }
      previous = previous.concat(cars);
   }
   return false;
};
