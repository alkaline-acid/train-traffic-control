# Train Traffic Control

<p align="center">
  <a href="README.md"><kbd>简体中文</kbd></a> · <strong>English</strong>
</p>

<p align="center">
  <a href="#whats-new">What's new</a> · <a href="#first-time-setup">Setup</a> · <a href="#playing-and-saving">Playing and saving</a>
</p>

An unofficial browser patch for Games2win's railway dispatch game. Control signals and switches to guide trains through stations without collisions. The patch keeps the five original levels and their maps. After a one-time build, it runs offline in your browser with the bundled Ruffle player. [Original game on Kongregate](https://www.kongregate.com/en/games/games2win/train-traffic-control)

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

## First-time setup

### 1. Get the required files

1. Clone this repository or select **Code → Download ZIP** and extract it.
2. Install Python 3 and Java. Extract [FFDec 26.5.0](https://github.com/jindrapetrik/jpexs-decompiler/releases/tag/version26.5.0) and locate `ffdec.jar`.
3. Download `NotoSansSC[wght].ttf`. [Google Fonts source directory](https://github.com/google/fonts/tree/main/ofl/notosanssc)
4. Supply a local copy of the **archived Kongregate SWF**. If searching an archive, use the browser's **Network** panel to find the SWF and check its SHA-256 before building. [Flash Games Online archive page](https://flashgames.cx/game/train-traffic-control)

The build accepts a SWF with this SHA-256.

```text
070c8e3a06a2728938f2af4eac84f024001452ae938087c42ebfbfdc0c4f7b53
```

On Windows, use `Get-FileHash -Algorithm SHA256 -LiteralPath ".\original.swf"` in PowerShell.

### 2. Build the local game files

Open a terminal in the project folder. Replace the three file paths with the ones on your computer.

```powershell
python -m pip install -r requirements-build.txt
python localization/build.py --source ".\original.swf" --java java --ffdec ".\ffdec\ffdec.jar" --font ".\NotoSansSC[wght].ttf"
```

You can pass the full Java executable path to `--java`. On Windows, `py -3` also works in place of `python`. On macOS or Linux, use `python3` and forward slashes for the file paths. The build generates both localized SWFs, the web fonts, and artwork for the sides of the home screen in the project root.

### 3. Launch

- **Windows** Double-click `Start-Game.cmd`, or run `python serve-game.py` from the project folder.
- **macOS / Linux** Run `python3 serve-game.py` from the project folder.

The launcher opens your browser. You can also open the `http://127.0.0.1:<port>/` address printed in the terminal. Keep the terminal open while playing. Press **Ctrl+C** or close it to stop the local server.

## Playing and saving

1. Choose **Start** for the tutorial, or **Select level** to jump directly into an original level.
2. Click **Map** at the bottom to close the route diagram and start the clock. Use red signals to stop trains, green signals to release them, and switches to route them.
3. Move the pointer to either edge or use the arrow keys to pan across a long map. Check the arrival queue and pause when you need time to plan.
4. **Save** writes to one local slot and overwrites the previous save. Load it from the home screen or from a level, then click **Resume**.

To move your progress, close the game and copy `.rail-save` to the new project folder. Git ignores local saves and generated game files.

## Credits and licenses

- The original game, audio, maps, and embedded typefaces belong to their respective rights holders. The screenshots document the patched interface. The game SWFs and extracted runtime assets are generated locally. [Games2win game portfolio](https://www.games2win.com/corporate/Games2win-Content-and-Audience-Overview.pdf)
- The bundled Ruffle 0.8.0 runtime is licensed under MIT or Apache-2.0. Both license texts are in `ruffle/`. [Ruffle source and licenses](https://github.com/ruffle-rs/ruffle)
- Noto Sans SC is licensed under the SIL Open Font License 1.1. See [the included license text](localization/OFL.txt). [Upstream font and license](https://github.com/google/fonts/tree/main/ofl/notosanssc)
