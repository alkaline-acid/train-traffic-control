# Train Traffic Control · 铁路交通调度

<p align="center">
  <strong>简体中文</strong> · <a href="README_EN.md"><kbd>English</kbd></a>
</p>

<p align="center">
  <a href="#版本新增与修复">新增与修复</a> · <a href="#快速启动">启动教程</a> · <a href="#游玩与存档">游玩与存档</a>
</p>

这是 Games2win 经典铁路调度游戏的非官方浏览器适配补丁。你需要用信号灯和道岔安排列车会车、停站和驶离。保留原版五关及地图，可通过随包提供的 Ruffle 在浏览器离线游玩。 [Kongregate 原作页面](https://www.kongregate.com/en/games/games2win/train-traffic-control)

![中文版实机画面，含顶栏、全景轨道、来车队列与小地图](docs/gameplay-zh.png)

## 版本新增与修复

| 改动 | 内容 |
| --- | --- |
| 新增宽屏与全屏适配 | 首页、加载、关卡和结算共用等比画框。支持全景、近景和长地图横向平移。 |
| 新增暂停和倍速 | 支持 0.5×、1× 和 2×，暂停时仍可切换信号灯与道岔。 |
| 新增来车队列 | 显示上一趟及接下来两趟列车。主画面和小地图显示来车提示，队列列出来向、轨道和剩余时间。 |
| 新增本地存档和选关 | 可以在首页或关卡内读档，并直接选择原版五关。首页支持切换简体中文和 English。 |
| 修复画面和操作问题 | 修复火车和图标拉伸、半速画面跳动，以及来车图标挡住道岔或信号灯的问题。 |
| 修复变道碰撞误判 | 按各节车厢实际占用的线路判定碰撞，列车安全驶入邻轨时可以通过。 |

## 快速启动

1. 在 GitHub 选择 **Code → Download ZIP**，解压整个目录。
2. **Windows 64 位（x64）** 双击 `Start-Game.cmd`。游戏会自动在浏览器打开。
3. **macOS / Linux** 在解压目录运行 `python3 serve-game.py`（需要 Python 3）。

游玩时保持启动窗口开启。浏览器未自动打开时，访问窗口里显示的本机地址。

## 游玩与存档

1. 首页点 **开始** 进入教学，或点 **关卡选择** 直接进入原版关卡。
2. 进入关卡后点下方 **地图** 关闭线路图、开始计时。红灯拦停列车，绿灯放行，道岔决定接下来的行车方向。
3. 在长图中，把鼠标移到画面两侧或按左右方向键平移。观察来车队列，必要时用顶栏 **暂停** 调整线路。
4. 顶栏 **存档** 写入本地唯一的存档槽，再次存档会覆盖该槽。首页或关卡内均可读档，恢复后点 **继续** 开始调度。

存档为项目目录下的 `.rail-save`。要迁移进度，关闭游戏后把该文件复制到新目录。个人存档已列入 `.gitignore`。

## 来源与许可

- 原游戏、音频、地图和内嵌字形归各自权利人所有。截图用于展示适配后的界面。本仓库附带运行所需的中英文补丁版 SWF 和配套资源。 [Games2win 游戏目录](https://www.games2win.com/corporate/Games2win-Content-and-Audience-Overview.pdf)
- 随包提供的 Ruffle 0.8.0 按 MIT 或 Apache-2.0 授权，许可文件在 `ruffle/` 目录。 [Ruffle 源码及项目许可](https://github.com/ruffle-rs/ruffle)
- Noto Sans SC 使用 SIL Open Font License 1.1，许可文件为 [localization/OFL.txt](localization/OFL.txt)。 [上游字体及许可](https://github.com/google/fonts/tree/main/ofl/notosanssc)
- Windows 启动器附带 Python 3.13.17 免安装运行时，许可见 [vendor/python-win-x64/LICENSE.txt](vendor/python-win-x64/LICENSE.txt)。 [Python 官方发布页](https://www.python.org/downloads/release/python-31317/)
