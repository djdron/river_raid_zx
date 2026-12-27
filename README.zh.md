# River Raid：现代 ZX Spectrum 移植

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | 中文 | [日本語](README.ja.md)

River Raid（Activision，Atari 8 位机，1983，作者 Carol Shaw）在今天的 ZX Spectrum 机器上：
**ZX Spectrum Next** 和 **TS-Conf**（ZX Evolution / Pentevo），以及 **Pentagon 128** 和 **ZX Spectrum 128K**、**48K**。所有移植都基于
[djdron/river_raid](https://github.com/djdron/river_raid) 中的 C++ 移植：它弄清了原版如何完成每一件事，并与原版逐帧核对。游戏逻辑与原版一致，逐帧相同，使用同样的 RAM、同样的地址；每台机器用自己的硬件把它显示出来。

非官方的爱好者项目，用于学习目的，与 Activision 和 Microsoft 无关。项目中不包含游戏本身：程序在运行时读取你自己的卡带映像。

## 各移植

| | [ZX Spectrum Next](next/README.zh.md) | [TS-Conf](tsconf/README.zh.md)（ZX Evolution / Pentevo） | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.zh.md) | [ZX Spectrum 48K](pentagon/README.zh.md)（进行中） |
|---|---|---|---|---|
| 文件 | `river_raid.nex`（在 Browser 中打开） | `river_raid.spg`（从 Wild Commander 启动） | `river_raid.scl`，一张 TR-DOS 磁盘（`RUN "RIVERRAI"`）；128K 上为 `river_raid.tap`（Tape Loader）；两者都带有 128K 构建和加速构建，由速度测试选择 | `river_raid48.tap`（`LOAD ""`） |
| ROM | `River_Raid.rom` 与 .nex 放在同一文件夹 | `River_Raid.rom` 放在 SD 卡上任意位置（FAT16/32） | 驱动器 A 或 B 中磁盘上的 `RIVERRAI.D`；磁带上为游戏之后的 CODE 文件 | 磁带上游戏之后的一个 CODE 文件 |
| 河流 | Layer 2，每行的河岸点用其颜色的调色板项绘制（一套调色板） | 16 色模式，硬件卷动，每行的河岸点用其颜色的调色板项绘制（一套调色板） | Spectrum 自己的屏幕，用属性着色（或黑白，C）：每一行只转换一次，成为输出它的代码；每 2 帧一幅画面（放不下时 3 帧），跟在扫描线后面画；加速构建每帧一幅，画进未显示的屏幕 | Spectrum 的屏幕，黑白：每一行一次性变成输出它的代码（比 128K 的更短），每幅画面跟在光束后面重画，每个精灵的行每次两行，紧接在河流的行之后 |
| 敌人、飞机、导弹 | 精灵 | 精灵 | 画在河流上（它们的图像在启动时做好；128K 构建做成已移位的，加速构建在绘制时移位） | 画在河流上面，绘制时移位（与涡轮构建相同） |
| 面板、滚动字幕 | tilemap | 图块层 1（与 Next 的 tilemap 一样）、精灵 | 面板的字符；没有滚动字幕和标志 | 面板的字符 |
| 声音 | 程序模拟 POKEY 输出到 DAC（zxnDMA），纯音在 AY 上 | 纯音在 AY 上，其余（噪声、爆炸、导弹）有 General Sound 时在它上面（由卡自己的 Z80 模拟 POKEY），否则在 Covox 上（由主 CPU 像声卡那样模拟）；单声道 | 全部在 AY 上：纯音，噪声用 AY 的噪声通过低音发出 | 全部用 AY，与 128K 相同（有 AY 时） |
| CPU | 28 MHz（14 MHz 也够，7 MHz 几乎够；3.5 MHz 时全部声音在第一个 AY 上，与 Pentagon 相同） | 14 MHz（用 Covox 时 7 MHz 也够，有 General Sound 时 3.5 MHz 也够；用 Covox 时在 3.5 MHz 全部声音在第一个 AY 上，与 Pentagon 相同） | 3.5 MHz：每秒 25 幅画面，最繁忙的地方 21–24 幅（第 80 座桥起）；加速构建在 7 或 14 MHz（Pentagon 1024 SL、Scorpion ZS 256 Turbo+、ZX Evolution）：两个屏幕，每秒 50 幅画面 | 3.5 MHz：每秒 12–20 幅画面，游戏保持 Atari 的速度 |
| 电视制式 | PAL 50 Hz 或 NTSC 60 Hz（CAPS + 1） | PAL 50 Hz | PAL 50 Hz | PAL 50 Hz |
| 详细说明 | [next/README.zh.md](next/README.zh.md) | [tsconf/README.zh.md](tsconf/README.zh.md) | [pentagon/README.zh.md](pentagon/README.zh.md) | [pentagon/README.zh.md](pentagon/README.zh.md) |

三个移植的游戏都已完整：演示模式（attract mode）、游戏 1-8（从第 1、5、20 或 50 座桥开始；单人或双人轮流）、飞机、燃料与补给站、敌人、坦克、直升机的导弹、桥、得分、生命、最高分、暂停、面板；Next 和 TS-Conf 上还有带彩虹标志的滚动字幕。三者都是彩色的，并播放全部声音。它们都还没有在真机上运行过：都在模拟器 [Xpeccy+](https://github.com/dotkoval/xpeccy-plus)（它的 Next、TSConf 和 Pentagon 内核）上核对。48K 构建（在 Pentagon 移植中，进行中）是黑白的。

## 获取

每次 push 时程序都会在 GitHub 上构建：
[Actions](https://github.com/djdron/river_raid_zx/actions)，workflow `build`，它的四个产物：`river_raid.nex`、
`river_raid.spg`、`river_raid.scl` 和 `river_raid.tap`。需要你自己的 `River_Raid.rom`：卡带镜像，8192
字节，无文件头（与 C++ 移植所用的相同）。没有它时会显示一条消息请你放入，按任意键后程序再次查找。

## 操作

| | 键盘 | 摇杆 |
|---|---|---|
| 飞行 | Q A O P | Kempston |
| 开火 | 空格或 M | 开火 |
| START | Enter | （Next：Mega Drive 手柄的 START） |
| SELECT（游戏 1-8） | G | （Next：Mega Drive 手柄的 A） |
| 暂停 | H | |

Next 还有几个按键（PAL/NTSC、声音、CPU 速度、在边框上显示一帧的时间）：[next/README.zh.md](next/README.zh.md)。在 TS-Conf 和 Pentagon 上，T 在边框上显示一帧的工作；在 TS-Conf 上 CAPS + 3 切换 CPU 速度；在 Pentagon 上 C 切换彩色或黑白。
在 Next 和 TS-Conf 上，C 切换 NTSC 或 PAL 的颜色，V 切换 Altirra 或 atari800 的颜色模型，与 C++ 移植版相同。

## 如何核对

凡是改变游戏行为的改动，都先在 C++ 移植中完成，再写进各移植共用的代码（`src/`）。每个移植都有自己的核对：程序在 Xpeccy+ 的内核上无窗口运行，旁边是 C++ 移植，输入相同、POKEY 计数器相同，每帧之后比较两者：游戏状态、河流生成器、面板，以及逐像素的画面（`make check` 核对全部，或 `make -C src/next check`、`make -C src/tsconf check`、`make -C src/pentagon check`；一个虚构的玩家玩几十万帧）。Next 的程序还与在 libatari800 上运行的原版卡带本身做了比较（`make -C src/next check-original`）。

## 构建

```
make deps          # sjasmplus, C++ 移植和 Xpeccy+ 下载到 deps/（需要 git、C/C++ 编译器、make、cmake、zlib）
make               # 全部：src/next/build/river_raid.nex、src/tsconf/build/river_raid.spg、src/pentagon/build/river_raid.scl、river_raid.tap
make -C src/next   # 只构建 Next 的（make -C src/tsconf、make -C src/pentagon：只构建它们的）
```

构建只需要 sjasmplus；核对需要其余的工具以及放在 `rom/River_Raid.rom` 的 ROM。

## 仓库

| 路径 | 内容 |
|---|---|
| `src/` | 各移植共用的代码：游戏逻辑、河流生成器、对象的放置与碰撞、面板的字符、声音驱动和 POKEY 的模拟（机器之间的差别放在 `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD` 下） |
| `src/next/` | ZX Spectrum Next 自己的代码、它的 Makefile、工具和核对（[next/README.zh.md](next/README.zh.md)） |
| `src/tsconf/` | TS-Conf 自己的代码、它的 Makefile、工具和核对，General Sound 的程序在 `gs/` 中（[tsconf/README.zh.md](tsconf/README.zh.md)） |
| `src/pentagon/` | Pentagon 自己的代码、它的 Makefile、工具和核对（[pentagon/README.zh.md](pentagon/README.zh.md)） |
| `Makefile`、`tools/` | 所有移植的 `make` 和 `make check`，`make deps`（`tools/get_deps.sh`），`tools/doc_languages.py` |
| `.github/workflows/build.yml` | GitHub 上的构建：.nex、.spg、.scl、.tap 和 48K 的 .tap |
| [docs/HOW_IT_WORKS.zh.md](docs/HOW_IT_WORKS.zh.md) | Atari 的画面、碰撞和声音在 Next、TS-Conf 和 Pentagon 上是怎样做出来的，面向所有人 |
| [next/NOTES.zh.md](next/NOTES.zh.md) | Next 的程序是怎样做的、发现了什么，附数字 |
| [tsconf/NOTES.zh.md](tsconf/NOTES.zh.md) | TS-Conf 移植自己的部分：主板、中断、General Sound 和 Covox、启动，附数字 |
| [pentagon/NOTES.zh.md](pentagon/NOTES.zh.md) | Pentagon 移植自己的部分：跟在扫描线后面画的画面、河流各行的代码、精灵、磁盘，附数字 |
| [CODE.zh.md](CODE.zh.md) | 各移植共用的代码，逐个例程：游戏、河流、碰撞、声音 |
| [next/CODE.zh.md](next/CODE.zh.md) | Next 自己的文件，逐个例程，附在它上面测得的数字 |
| [tsconf/CODE.zh.md](tsconf/CODE.zh.md) | TS-Conf 移植的汇编源代码，逐个例程，以及两台机器的区别 |
| [pentagon/CODE.zh.md](pentagon/CODE.zh.md) | Pentagon 移植的汇编源代码，逐个例程 |
| [HANDOFF.zh.md](HANDOFF.zh.md) | 项目状态，用于接手工作 |

## 许可证

本项目自己的代码和文档采用 MIT 许可证，见 [LICENSE](LICENSE)。`src/next/palette.inc`, `palettes.inc` 和 `src/tsconf/palette_ts.inc`, `palettes_ts.inc` 由 C++ 移植的调色板模型（MIT）生成。`src/font.inc` 是 AltirraOS 的字体（Copyright (C) 2008-2018 Avery Lee；可附带其声明自由复制和分发，文件保留了该声明），与 C++ 移植中的相同：Atari 操作系统的 ROM 不属于卡带。核对使用 [Xpeccy+](https://github.com/dotkoval/xpeccy-plus)（MIT）和汇编器 [sjasmplus](https://github.com/z00m128/sjasmplus)（BSD-3）；它们都不包含在仓库中，由 `make deps` 下载。River Raid 本身（ROM、其代码、图形和声音）归其权利人所有，不在本许可证范围内。
