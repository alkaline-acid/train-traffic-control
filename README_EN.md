# Train Traffic Control

<p align="center">
  <a href="README.md"><kbd>简体中文</kbd></a> · <strong>English</strong>
</p>

<p align="center">
  <a href="#whats-new">What's new</a> · <a href="#quick-start">Setup</a> · <a href="#playing-and-saving">Playing and saving</a>
</p>

An unofficial browser patch for Games2win's railway dispatch game. Control signals and switches to guide trains through stations without collisions. The patch keeps the five original levels and their maps. It runs offline in your browser with the bundled Ruffle player. [Original game on Kongregate](https://www.kongregate.com/en/games/games2win/train-traffic-control)

![English gameplay showing the toolbar, tracks, arrival queue, and minimap](docs/gameplay-en.png)

## What's new

| Change | Details |
| --- | --- |
| Widescreen and fullscreen | The home, loading, gameplay, and results screens scale proportionally. Switch between overview and close-up views and pan across long maps. |
| Pause and speed controls | Play at 0.5×, 1×, or 2×. Signals and switches remain usable while the simulation is paused. |
| Train-arrival queue | See the previous arrival and the next two trains, with direction, track, and countdown. Incoming-train warnings appear on the main view and minimap. |
| Local saves, level selection, and languages | Load a save from the home screen or during a level. Jump directly to any of the five original levels and switch between Simplified Chinese and English on the home screen. |
| Display and interaction fixes | Fixed stretched trains and icons, uneven half-speed movement, and incoming-train warnings that covered track controls. |
| Collision fix | Collision checks follow the track occupied by each car, preventing false collisions when a train safely switches to a neighboring track. |

## Quick start

1. Choose **Code → Download ZIP** on GitHub and extract the entire folder.
2. **Windows x64** Double-click `Start-Game.cmd`. The game opens in your browser.
3. **macOS / Linux** Run `python3 serve-game.py` from the extracted folder. Python 3 is required.

Keep the launcher window open while playing. If the browser does not open, use the local address printed in the window.

## Playing and saving

1. Choose **Start** for the tutorial, or **Select level** to jump directly into an original level.
2. Click **Map** at the bottom to close the route diagram and start the clock. Use red signals to stop trains, green signals to release them, and switches to route them.
3. Move the pointer to either edge or use the arrow keys to pan across a long map. Check the arrival queue and pause when you need time to plan.
4. **Save** writes to one local slot and overwrites the previous save. Load it from the home screen or from a level, then click **Resume**.

To move your progress, close the game and copy `.rail-save` to the new project folder. Git ignores local saves.

## Credits and licenses

- The original game, audio, maps, and embedded typefaces belong to their respective rights holders. The screenshots document the patched interface. This repository includes the patched Chinese and English SWFs and their runtime assets. [Games2win game portfolio](https://www.games2win.com/corporate/Games2win-Content-and-Audience-Overview.pdf)
- The bundled Ruffle 0.8.0 runtime is licensed under MIT or Apache-2.0. Both license texts are in `ruffle/`. [Ruffle source and licenses](https://github.com/ruffle-rs/ruffle)
- Noto Sans SC is licensed under the SIL Open Font License 1.1. See [the included license text](localization/OFL.txt). [Upstream font and license](https://github.com/google/fonts/tree/main/ofl/notosanssc)
- The Windows launcher bundles the Python 3.13.17 embeddable runtime. See [its license](vendor/python-win-x64/LICENSE.txt). [Official Python release](https://www.python.org/downloads/release/python-31317/)
