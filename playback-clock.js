// Only Ruffle's animation callback uses this clock. The browser keeps real time.
window.railPlaybackClock = (() => {
  let previousFrame;
  let virtualTime;
  let rate = 1;

  return {
    requestFrame(frameWindow, callback) {
      return frameWindow.requestAnimationFrame((timestamp) => {
        if (previousFrame === undefined) virtualTime = timestamp;
        else virtualTime += (timestamp - previousFrame) * rate;
        previousFrame = timestamp;
        callback(virtualTime);
      });
    },
    observeTrace(message) {
      // Half speed advances the SWF in smaller steps at its normal frame cadence.
      const command = /^rail-playback-rate:(1|2|12)$/.exec(message);
      if (command) rate = Number(command[1]);
    },
  };
})();
