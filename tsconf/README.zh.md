# River Raid：TS-Conf 移植

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | 中文 | [日本語](README.ja.md)

移植到 TS-Conf（ZX Evolution / Pentevo）：它自己的文件、Makefile 和构建在 `src/tsconf/` 中，游戏本身（逻辑、显示、河流生成器、面板的字符、声音驱动）是与 ZX Spectrum Next 移植共用的代码，在 `src/` 中（[next/README.zh.md](../next/README.zh.md)；两者见[主页](../README.zh.md)），按 TS-Conf 的方式显示。只有 50 Hz（PAL）：主板的帧。

一个程序 `river_raid.spg`，给 Wild Commander 用（SPG 1.0）。纯音在 TurboSound 的 AY 上；噪声在 General Sound（原版卡或 NeoGS）上，如果启动时找到了它：14、7 或 3.5 MHz（CAPS + 3）。没有它时噪声在 Covox（端口 $FB）上，由主 CPU 生成采样：14 或 7 MHz（3.5 MHz 时全部声音在第一个 AY 上，与 Pentagon 相同）。

它在两台机器上如何工作（面向所有人）：[docs/HOW_IT_WORKS.zh.md](../docs/HOW_IT_WORKS.zh.md)。

在这块主板上是怎样做的、发现了什么，附数据：[NOTES.zh.md](NOTES.zh.md)。

逐个例程的源码、对 Next 共用代码的改动，以及两台机器区别的对照表：[CODE.zh.md](CODE.zh.md)。

- 河流：16 色模式，320x240，一行画面 256 字节（开头 160 字节），512 行成环，由硬件卷动（GYOFFS）；新的一行河流直接写进它所在的行（`render.asm`），不做复制。
- 河岸颜色逐行变化：一个调色板（PALSEL 0）存放河岸的颜色，即两种绿色和桥边道路的颜色（第 1 项和第 9-15 项，启动时设一次），第 2、3 项是岸边和水；每个新行的河岸点画成其颜色对应的那一项（`line_bank`，只在桥边计算；每行不切换任何东西），所以颜色跟着行走：不需要每次变化一个中断，画面显示时也无需设置什么。
- 物体、飞机、它的子弹、坦克、导弹和装饰（河岸上的房子、道路、山）：精灵（`sprites.asm`），每个在 SFILE 中有自己的条目，每帧写入并由 DMA 复制；它们的画面在启动时由卡带的形状做成，每个物体有 16、32 和 64 点宽三种（精灵不能缩放），每个装饰是两个精灵（64 点和其余部分）。
- 面板和滚动字幕（`panel_ts.asm`）：第 184-239 行是图块层 1，与 Next 的 tilemap 一样：每个字符两个图块，启动时画一次（第一行和滚动字幕还各有下移 4 点和 1 点画的图块，所以图块层的 Y 偏移永不改变）；游戏只写地图，颜色位作为图块的调色板。滚动字幕是一个横跨地图 512 点的 32 个字符的环，从 T1XOFFS 开始显示，由帧 INT 在它那一行设置；图块层 0 是字符下面的灰色（在那里遮住河流的精灵）；指针和标志是叠在上面的精灵。 飞机等待或河流重新铺满时，玩家的字符会闪烁，与 Atari 相同（它们的颜色每帧设置）。
- 图块层 0 也是河流上方的黑色。
- 操作：Q A O P，空格或 M 开火，Enter 为 START，G 为 SELECT，H 暂停，T 在边框上显示一帧的工作（每部分一种颜色，与 Next 相同），CAPS + 3 切换处理器频率：14、7、3.5 MHz 轮流（用 Covox 时在 3.5 全部声音在第一个 AY 上）；Kempston。 C 切换 NTSC 或 PAL 的颜色，V 切换 Altirra 或 atari800 的颜色模型（与 C++ 移植版相同；启动时为 PAL 和 Altirra）。
- 声音：纯音像 Next 一样在 TurboSound 的两个 AY 上（`sound_ay.asm`；与 Next 共用的 AY 代码，`src/ay_tones.asm`）；其余（噪声、爆炸、导弹）有 General Sound（原版卡或 NeoGS）时在它上面：卡自己的 Z80 像 Next 的 DAC 那样播放（`src/tsconf/gs/`，Next 的 `pokey_frame` 及其脉冲，17 位计数器的位由卡按递推式生成），单声道（同样的采样送到全部四个通道：1 和 2 在左，3 和 4 在右），每秒 15 820 个采样（卡的 INT 每秒 37 500 次，每 256 次取 108 次）。启动时通过卡的固件把程序放进卡里（`gs_load.asm`；再次运行时程序还在）；之后 apply 每帧发送一次 POKEY 的寄存器（`sound_gs.asm`），卡随即生成这一帧的采样，比它的 INT 提前 2 帧；apply 之后立即把这一帧的纯音交给 AY。没有卡：Covox（见下）；卡不再应答：没有声音。在 Xpeccy 中：打开 General Sound。
- 没有 General Sound 时（启动时 `covox_init`）：主 CPU 在 apply 之后立即运行卡的代码（`src/pokey_ring.asm`，与卡的程序相同），写入 $F800 处的环，提前 2 帧，纯音像有卡时一样在 AY 上；主板的行中断在每一行（每帧 320 次）把下一个采样送到端口 $FB：每秒 15 812 个。行中断占 14 MHz 一帧的约 16%，7 MHz 一帧的约 31%：两者都来得及，即使从第 80 座桥起全速也没有迟到；在 3.5 MHz 下它会占约 60%，所以那时采样停止，全部声音在第一个 AY 上播放，与 Pentagon 相同：噪声通过低音（`sound_covox.asm` 的 `ay_frame35`、`src/ay_one.asm`、`src/sound_ay_noise.asm`）。环由主板的 DMA 填充。在 Xpeccy 中：打开 Covox（Xpeccy+ 的 Covox 在 AY 旁边只有应有响度的四分之一：它的 issue 24，已修复）。各声道每帧的脉冲数取自商表（第 48-79 页，启动时生成：约 0.3 秒），不做除法。

在 14 MHz 下，一帧的工作（从 apply 到下一帧做好，除了等待都算）在演示模式中平均约 36 500 个时钟（最多约 50 300），从第 80 座桥起全速一直开火（-stress）约 58 800，最多约 77 900，一帧共约 287 000；7 MHz 下从第 80 座桥的 -stress 约 47 600 / 约 66 400，共约 143 400；3.5 MHz（CAPS + 3）下约 47 200 / 约 65 800，共约 71 700。任何速度下都没有迟到的帧，即使从第 80 座桥起全速、所有位置都占满。用 Covox 时，含它的中断：14 MHz 下演示模式约 53 500 / 约 69 800，从第 80 座桥起全速约 101 000 / 约 131 500；7 MHz 下约 101 700 / 约 135 400，共约 143 400；3.5 MHz 下（没有采样）约 46 400 / 约 60 200。没有迟到。

内存（16K 窗口）：$0000 Atari 的 RAM（第 1 页；启动工作期间为第 3 页），$4000 缓冲区，$7D00 处的 OS 字体（第 5 页；`render_line` 画的时候把画面的一页放在那里），$8000 程序，卡带在 $A000（第 2 页），$C000 程序、缓冲区和栈（第 6 页）；河流的画面从第 32 页开始，图块地图在第 7 页，图块的点在第 8 页，精灵的从第 24 页开始。

这些命令在 `src/tsconf/` 中运行（从顶层：`make -C src/tsconf …`；`make deps` 在顶层）：

    make            build/river_raid.spg：给 Wild Commander 用的程序（SPG 1.0）；它自己在 SD 卡上
                    找到 River_Raid.rom（见下文）
    make sna        build/river_raid.sna：内含你的 ROM 的 128K 快照（rom/River_Raid.rom）
    make check      在 Xpeccy+ 的 TSConf 内核上运行测试版本，并与 C++ 移植逐帧比较：状态以及
                    每帧的画面（FRAMES=... 帧数，默认 3000）；运行两次：有 General Sound（Xpeccy+
                    的，固件 gs105b.rom：比较声卡收到的寄存器）和没有（Covox：它的采样，数量与
                    中断取走的相同，音量与 C++ 移植的 POKEY 相比）；以及 .spg 的解包
    make palette    重新生成 palette_ts.inc, palettes_ts.inc（C++ 移植的颜色，换算成主板的电平）

`build/tools/tscheck` 也能自己玩：`-bot N`（nxcheck 的虚构玩家）、`-stress`、`-start N`；TSBRIDGE、TSGHOST、NXGAME 与 nxcheck 相同；TSSPEED=1 为 7 MHz，0 为 3.5；TSTRACE=n：第 n − 1 和 n 帧里每条指令的时钟和 PC 以及 DMA 的传输（一帧的时间线，写到 TSTRACEOUT 或 /tmp/tstrace.txt）；TSBORDER=1 打开 T（TSFULL=1 加 TSSHOT=k：带边框的帧）；TSGS=neo 为 NeoGS，TSGS=0 为没有声卡（Covox：它的采样）；TSWAV=文件、TSWAVCPP=文件：声卡的采样和 C++ 移植的 POKEY（同样的采样率，WAV 文件，可以听）。

.spg 也会在 GitHub 上构建（workflow `build` 的构件）。把 River_Raid.rom（卡带映像，8192 字节）放在 SD 卡上任意位置：程序启动时会搜索整张卡（`load_rom.asm`：第一个分区或整张卡，FAT16 或 FAT32，先根目录，再其下的文件夹，最深 8 层；长文件名不区分大小写，或短文件名 RIVER_~1.ROM）。找不到时：屏幕中央显示一条消息直到按键，然后再搜索一次卡。启动工作期间屏幕是黑的（`screen_black`：一次性把整个 CRAM 设为黑色，不管 Wild Commander 留下的是什么模式：它的 ZX 屏幕在第 5 页，正是启动写缓冲区的地方）。

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd 文件夹` 用主机上的文件夹充当 SD 卡运行 .spg（`-img 文件`：卡的映像）；`-sna build/river_raid.sna 600 out.ppm` 运行快照。
