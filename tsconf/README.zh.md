# River Raid：TS-Conf 移植

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | 中文 | [日本語](README.ja.md)

移植到 TS-Conf（ZX Evolution / Pentevo）：一个独立的项目，有自己的构建，与 ZX Spectrum Next 版分开（[NEXT.zh.md](../NEXT.zh.md)；两者见[主页](../README.zh.md)）。只共用 `../deps`（sjasmplus、C++ 移植、Xpeccy+：在根目录 `make deps`）。

游戏的运行与 Next 上相同（同样的游戏逻辑、display 和河流生成器，复制到 `src/`），按 TS-Conf 的方式显示。只有 50 Hz（PAL）：主板的帧。

它在两台机器上如何工作（面向所有人）：[../docs/HOW_IT_WORKS.zh.md](../docs/HOW_IT_WORKS.zh.md)。

在这块主板上是怎样做的、发现了什么，附数据：[NOTES.zh.md](NOTES.zh.md)。

逐个例程的源码、对 Next 共用代码的改动，以及两台机器区别的对照表：[CODE.zh.md](CODE.zh.md)。

- 河流：16 色模式，320x240，一行画面 256 字节（开头 160 字节），512 行成环，由硬件卷动（GYOFFS）；新的一行河流直接写进它所在的行（`render.asm`），不做复制。
- 河岸颜色逐行变化：一个调色板（PALSEL 0）存放河岸的颜色，即两种绿色和桥边道路的颜色（第 1 项和第 9-15 项，启动时设一次），第 2、3 项是岸边和水；每个新行的河岸点画成其颜色对应的那一项（`line_bank`，只在桥边计算；每行不切换任何东西），所以颜色跟着行走：不需要每次变化一个中断，画面显示时也无需设置什么。
- 物体、飞机、它的子弹、坦克、导弹和装饰（河岸上的房子、道路、山）：精灵（`sprites.asm`），每个在 SFILE 中有自己的条目，每帧写入并由 DMA 复制；它们的画面在启动时由卡带的形状做成，每个物体有 16、32 和 64 点宽三种（精灵不能缩放），每个装饰是两个精灵（64 点和其余部分）。
- 面板和滚动字幕（`panel_ts.asm`）：第 184-239 行是图块层 1，与 Next 的 tilemap 一样：每个字符两个图块，启动时画一次（第一行和滚动字幕还各有下移 4 点和 1 点画的图块，所以图块层的 Y 偏移永不改变）；游戏只写地图，颜色位作为图块的调色板。滚动字幕是一个横跨地图 512 点的 32 个字符的环，从 T1XOFFS 开始显示，由帧 INT 在它那一行设置；图块层 0 是字符下面的灰色（在那里遮住河流的精灵）；指针和标志是叠在上面的精灵。
- 图块层 0 也是河流上方的黑色。
- 操作：Q A O P，空格或 M 开火，Enter 为 START，G 为 SELECT，H 暂停，T 在边框上显示一帧的工作（每部分一种颜色，与 Next 相同），CAPS + 3 切换处理器频率：14、7、3.5 MHz 轮流；Kempston。
- 声音：有 General Sound（原版卡或 NeoGS）时全部由它播放：声卡自己的 Z80 像 Next 的 DAC 那样播放 POKEY（`gs/`：Next 的 `pokey_frame` 及其脉冲，17 位计数器的比特由声卡根据其递推公式自己生成），单声道（相同的采样送到全部四个声道：1 和 2 左，3 和 4 右），每秒 15 820 个采样（它的中断每秒 37 500 次，256 次中取 108 次）。启动时通过声卡固件把程序装进声卡（`gs_load.asm`；再次运行时会发现程序仍在那里）；之后 apply 每帧发送一次 POKEY 的寄存器（`sound_gs.asm`）。没有声卡（或声卡不应答）时：只有纯音（引擎、提示音、射击、奖励、炮弹的呼啸）由 TurboSound 的两个 AY 播放，与 Next 的方式相同（`sound_ay.asm`）：POKEY 的声道 1 和 2 用第二块芯片的 A 和 B，3 和 4 用第一块的 B 和 C。在 Xpeccy 中：打开 General Sound（AY 需要 TurboSound NedoPC）。

14 MHz 下一帧的工作在演示模式中平均约 41 000 个时钟（最多约 60 000），从第 80 座桥起全速并一直开火（-stress）约 64 000，最多约 93 000，满额约 287 000；7 MHz 下从第 80 座桥起的 -stress 约 54 000 / 约 79 000，满额约 143 400（没有迟到的帧）；3.5 MHz 下（CAPS + 3）无论普通游戏还是从开始全速都没有帧迟到（机器人 1，-stress：最多约 50 000，满额约 71 700）；只有从第 80 座桥起全速、所有槽位占满时，大约每四十帧有一帧迟到。

内存（16K 窗口）：$0000 Atari 的 RAM（第 1 页；启动工作期间为第 3 页），$4000 缓冲区，$7D00 处的 OS 字体（第 5 页；`render_line` 画的时候把画面的一页放在那里），$8000 程序，卡带在 $A000（第 2 页），$C000 程序、缓冲区和栈（第 6 页）；河流的画面从第 32 页开始，图块地图在第 7 页，图块的点在第 8 页，精灵的从第 24 页开始。

    make          build/river_raid.spg：给 Wild Commander 用的程序（SPG 1.0）；它自己在 SD 卡上
                  找到 River_Raid.rom（见下文）
    make sna      build/river_raid.sna：内含你的 ROM 的 128K 快照（../rom/River_Raid.rom）
    make check    在 Xpeccy+ 的 TSConf 内核上运行测试版本，并与 C++ 移植逐帧比较：状态以及
                  每一帧的画面（FRAMES=... 帧数，默认 3000）；有 General Sound（Xpeccy+ 的，
                  固件 gs105b.rom）时还比较声卡收到的寄存器
    make palette  重新生成 src/palette_ts.inc（C++ 移植的颜色，换算成主板的电平）

`build/tools/tscheck` 也能自己玩：`-bot N`（nxcheck 的虚构玩家）、`-stress`、`-start N`；TSBRIDGE、TSGHOST、NXGAME 与 nxcheck 相同；TSSPEED=1 为 7 MHz；TSBORDER=1 打开 T（TSFULL=1 加 TSSHOT=k：带边框的帧）；TSGS=neo 为 NeoGS，TSGS=0 为没有声卡（检查 AY 的纯音）；TSWAV=文件、TSWAVCPP=文件：声卡的采样和 C++ 移植的 POKEY（同样的采样率，WAV 文件，可以听）。

.spg 也会在 GitHub 上构建（workflow `tsconf` 的构件）。把 River_Raid.rom（卡带映像，8192 字节）放在 SD 卡上任意位置：程序启动时会搜索整张卡（`load_rom.asm`：第一个分区或整张卡，FAT16 或 FAT32，先根目录，再其下的文件夹，最深 8 层；长文件名不区分大小写，或短文件名 RIVER_~1.ROM）。找不到时：边框变红。启动工作期间屏幕是黑的（`screen_black`：一次性把整个 CRAM 设为黑色，不管 Wild Commander 留下的是什么模式：它的 ZX 屏幕在第 5 页，正是启动写缓冲区的地方）。

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd 文件夹` 用主机上的文件夹充当 SD 卡运行 .spg（`-img 文件`：卡的映像）；`-sna build/river_raid.sna 600 out.ppm` 运行快照。
