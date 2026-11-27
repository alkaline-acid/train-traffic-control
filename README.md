# Train Traffic Control · 铁路交通调度

<p align="center">
  <strong>简体中文</strong> · <a href="README_EN.md"><kbd>English</kbd></a>
</p>

<p align="center">
  <a href="#版本新增与修复">新增与修复</a> · <a href="#首次构建">启动教程</a> · <a href="#游玩与存档">游玩与存档</a>
</p>

这是 Games2win 经典铁路调度游戏的非官方浏览器适配补丁。你需要用信号灯和道岔安排列车会车、停站和驶离。保留原版五关及地图，首次构建后可通过 Ruffle 在浏览器离线游玩。 [Kongregate 原作页面](https://www.kongregate.com/en/games/games2win/train-traffic-control)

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

## 首次构建

### 1. 准备文件

1. 在 GitHub 仓库页面选择 **Code → Download ZIP** 并解压，或克隆仓库。
2. 安装 Python 3 和 Java，解压 [FFDec 26.5.0](https://github.com/jindrapetrik/jpexs-decompiler/releases/tag/version26.5.0)，找到其中的 `ffdec.jar`。
3. 下载 `NotoSansSC[wght].ttf`。 [Google Fonts 的 Noto Sans SC 源文件](https://github.com/google/fonts/tree/main/ofl/notosanssc)
4. 准备你本地持有的 **Kongregate 存档版 SWF**。如果是从游戏存档页查找，可以在浏览器的开发者工具 **Network** 面板中筛选 `swf`，保存对应游戏文件后核对下面的 SHA-256。 [Flash Games Online 游戏存档页](https://flashgames.cx/game/train-traffic-control)

构建只接受下面这个 SHA-256。其他同名发行版需要使用各自对应的补丁。

```text
070c8e3a06a2728938f2af4eac84f024001452ae938087c42ebfbfdc0c4f7b53
```

Windows PowerShell 可用 `Get-FileHash -Algorithm SHA256 -LiteralPath ".\original.swf"` 核对。

### 2. 生成游戏文件

在项目目录打开 PowerShell，安装构建依赖。把下面的三个文件路径替换成你本地的路径。

```powershell
python -m pip install -r requirements-build.txt
python localization/build.py --source ".\original.swf" --java java --ffdec ".\ffdec\ffdec.jar" --font ".\NotoSansSC[wght].ttf"
```

`--java` 也可以指向 Java 可执行文件的完整路径。如果系统用 `py` 启动 Python，把命令开头的 `python` 改成 `py -3`。构建会在项目根目录生成中英文 SWF、网页字体和首页侧边图。

### 3. 启动

- **Windows** 双击 `Start-Game.cmd`，或在项目目录运行 `python serve-game.py`。
- **macOS / Linux** 在终端运行 `python3 serve-game.py`。构建命令同样使用 `python3`，并把路径分隔符改成 `/`。

启动器会打开浏览器。若没有自动打开，复制终端显示的 `http://127.0.0.1:端口/` 到浏览器。游玩时保留终端窗口，关闭窗口或按 **Ctrl+C** 即可退出。

本地服务负责游戏资源和存档。请通过启动器运行，也可以直接用浏览器打开上面的本机地址。

## 游玩与存档

1. 首页点 **开始** 进入教学，或点 **关卡选择** 直接进入原版关卡。
2. 进入关卡后点下方 **地图** 关闭线路图、开始计时。红灯拦停列车，绿灯放行，道岔决定接下来的行车方向。
3. 在长图中，把鼠标移到画面两侧或按左右方向键平移。观察来车队列，必要时用顶栏 **暂停** 调整线路。
4. 顶栏 **存档** 写入本地唯一的存档槽，再次存档会覆盖该槽。首页或关卡内均可读档，恢复后点 **继续** 开始调度。

存档为项目目录下的 `.rail-save`。要迁移进度，关闭游戏后把该文件复制到新目录。发布时只上传源码包，个人存档和构建产物已列入 `.gitignore`。

## 来源与许可

- 原游戏、音频、地图和内嵌字形归各自权利人所有。截图用于展示适配后的界面。游戏 SWF 及由其提取的运行资源由读者在本地生成。 [Games2win 游戏目录](https://www.games2win.com/corporate/Games2win-Content-and-Audience-Overview.pdf)
- 随包提供的 Ruffle 0.8.0 按 MIT 或 Apache-2.0 授权，许可文件在 `ruffle/` 目录。 [Ruffle 源码及项目许可](https://github.com/ruffle-rs/ruffle)
- Noto Sans SC 使用 SIL Open Font License 1.1，许可文件为 [localization/OFL.txt](localization/OFL.txt)。 [上游字体及许可](https://github.com/google/fonts/tree/main/ofl/notosanssc)
