# Pentagon 128 版 River Raid

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | 中文 | [日本語](README.ja.md)

Pentagon 128 移植版：3.5 MHz Z80、128K、一个 AY、TR-DOS。它自己的文件、Makefile 和构建在
`src/pentagon/` 中。游戏本身（逻辑、显示、河流生成器、面板字符、声音驱动）与 ZX Spectrum Next
和 TS-Conf 移植版共用 `src/` 中的代码（[主页](../README.zh.md)），以 Pentagon 的方式显示：黑白，
在普通的 Spectrum 屏幕上。50 Hz：机器的帧。

一张磁盘，`river_raid.scl`（TR-DOS）：`RUN "RIVERRAI"`。程序会自己找到你的卡带：A 或 B 驱动器上的
`RIVERRAI.D` 文件（见下文）。

实现方式和发现的结论（附数据）：[NOTES.zh.md](NOTES.zh.md)。逐个例程的源代码说明：
[CODE.zh.md](CODE.zh.md)。游戏在所有机器上如何运作（面向所有人）：
[docs/HOW_IT_WORKS.zh.md](../docs/HOW_IT_WORKS.zh.md)。

- 画面：一个屏幕（A），黑白：黑色河岸，隔点的河岸边缘，白色的水。河宽 240 点（Atari 的 160 个
  色钟放宽 1.5 倍：一个色钟 2 点，下一个 1 点），高 160 行；下方是 32 行的面板。每 2 个游戏帧
  一张画面：每秒 25 张。
- 没有第二个屏幕：每张画面在正在显示的屏幕上、在光束之后绘制（某一行只在光束读过它之后写，
  并在一帧后光束再次读它之前写完），期间中断关闭。没有撕裂，也没有闪烁。
- 河流：每一行在游戏生成它时被转换一次为推入其 30 字节的代码（`LD DE,nn` / `PUSH DE`，黑色用
  `PUSH BC`），保存在 bank 3 的环形缓冲区中。一张画面执行 160 行的代码，每个屏幕行一段。
- 物体、飞机、子弹、坦克和导弹以 OR 叠加在河流上（喷气机和坦克用 XOR：在黑色河岸上为白色）。
  它们的图像在启动时生成，已放宽并右移 0-7 点（bank 7 和 6），并按其行从上到下绘制。
- 装饰（房屋、道路、山）就在河流行的图像中。
- 面板：分数、燃料表及其指针、生命数和桥，3 行字符，变化时写入。没有滚动文字，也没有彩虹
  标志。
- 声音：AY 上的纯音（启动时的哔声、引擎、射击、导弹：一个芯片，三个声道）。噪声（爆炸、河流
  的轰鸣）没有。
- 操作：Q A O P，空格或 M 射击，回车 START，G SELECT，H 暂停，T 在边框上显示每帧的工作量；
  Kempston 摇杆（端口 $1F）。

速度，在 Xpeccy+ 的 Pentagon 上（每秒游戏帧数，满分 Atari 的 50；每秒画面数，满分 25）：

| 测试 | 游戏 | 画面 |
|---|---|---|
| attract 模式，3 000 帧 | 48.7 | 25.0 |
| 虚拟玩家，从头开始 | 48.3 | 24.8 |
| 全速、一直射击，从头开始（`-stress`） | 47.8 | 24.6 |
| 虚拟玩家从第 5 座桥开始，不会坠毁，15 000 帧 | 44.9 | 22.6 |
| 虚拟玩家从第 80 座桥开始，15 000 帧 | 44.5 | 22.4 |
| `-stress` 从第 80 座桥开始，15 000 帧 | 43.6 | 21.9 |
| 虚拟玩家从第 80 座桥开始，不会坠毁，30 000 帧（到第 106 座桥） | 36.8 | 18.4 |
| `-stress` 从第 80 座桥开始，不会坠毁，30 000 帧（到第 125 座桥） | 33.7 | 16.9 |

当一张画面的工作超过 2 帧时，它占 3 帧，游戏相应变慢。从第 80 座桥起虚拟玩家经常坠毁（15 000 帧中约 45 次），而重开时的画面很轻；不坠毁、所有槽位都满时，是最后两行。

内存：$4000 屏幕 A、变量和栈；$6000 Atari 的 RAM（其 $0000-$1FFF），移植版的表放在空隙中；
$8000 程序（bank 2；精灵绘制在 $9E00，卡带在 $A000，从 $B48D 起使用其数据）；$C000 处是游戏
（bank 0）、河流行的代码（bank 3）、精灵图像（bank 7 和 6）。bank 1 和 4 空闲。

这些命令在 `src/pentagon/` 中运行（在根目录：`make -C src/pentagon …`；根目录中 `make deps`）：

    make            build/river_raid.scl：游戏的 TR-DOS 磁盘镜像（RUN "RIVERRAI"），不含卡带
    make trd-rom    build/river_raid_rom.trd：同上，附带你的 ROM（RIVERRAI.D）：仅供你自己，
                    请自行保管
    make check      在 Xpeccy+ 的 Pentagon 上运行测试构建，并在每帧后与 C++ 移植版比较
                    （FRAMES=... 帧数，默认 3000），然后用你的 ROM 启动磁盘
                    （Xpeccy+ 的 Pentagon ROM 和 TR-DOS 5.04T）

.scl 也在 GitHub 上构建（`build` workflow：其产物）。卡带：把 River_Raid.rom（8192 字节）作为
`RIVERRAI.D` 文件放到 A 或 B 驱动器的磁盘上（文件名和类型大小写均可；`make trd-rom` 就是这样
做的）。没有它：显示一条消息（"Put the cartridge file River_Raid.rom onto disk A or B as
RIVERRAI.D"），按任意键后重新查看驱动器。在第一张画面之前屏幕是黑的。

`build/tools/pncheck` 也能玩：`-bot N`（虚拟玩家）、`-stress`、`-start N`；PNBRIDGE=n（每局从第
n 座桥开始）、PNGHOST=1（飞机不会坠毁）、NXGAME=n；PNPROF、PNSLOW、PNOVER=文件（时间花在哪里：
`tools/slow.py`、`tools/over.py`），PNBEAM=文件（每张画面的写入与光束的对照：`tools/beam.py`），
PNLINES=文件，PNWAV/PNWAVCPP=文件（AY 和 C++ 移植版的音调，用于试听）。`pncheck -trd 磁盘 构建
帧数 out.ppm` 启动一张磁盘。
