# River Raid（Atari 8 位机）→ ZX Spectrum Next（TS-Conf、Pentagon）：项目状态

[English](HANDOFF.md) | [Русский](HANDOFF.ru.md) | [Українська](HANDOFF.uk.md) | [Deutsch](HANDOFF.de.md) | [Polski](HANDOFF.pl.md) | [Italiano](HANDOFF.it.md) | [Español](HANDOFF.es.md) | 中文 | [日本語](HANDOFF.ja.md)

这个文件用于在任何电脑上或新的对话中接手工作。新会话请以“阅读 HANDOFF.zh.md 和 next/NOTES.zh.md”开始（TS-Conf 移植还要读 tsconf/README.zh.md, tsconf/NOTES.zh.md）。Pentagon 移植版另读 pentagon/README.zh.md、pentagon/NOTES.zh.md。

## 目标
River Raid（Activision，Atari 800，1983，作者 Carol Shaw）在 ZX Spectrum Next 上运行，基于 [djdron/river_raid](https://github.com/djdron/river_raid) 中的 C++ 移植：
- 游戏逻辑与原版一致，逐帧相同：同样的 RAM、同样的地址，与 C++ 移植及原版本身核对；
- 画面使用 Next 的硬件（Layer 2、精灵、tilemap、Copper），与 C++ 移植画出的逐像素相同；
- 时间上：一帧的工作在 28 MHz 下放进一个 50 Hz 帧之内；
- 不分发任何原版资源：程序在运行时读取用户的 ROM。

## 状态
游戏已完整，带声音：演示模式（attract mode）、游戏 1–8、单人和双人、飞机、燃料、敌人、坦克、导弹、桥、得分、生命、最高分、暂停、面板以及带彩虹标志的滚动字幕。默认 PAL（50 Hz），CAPS + 1 切换为 NTSC（60 Hz）。已与 C++ 移植逐帧核对（机器人游戏，几十万帧，PAL 和 NTSC，第 1–200 座桥），并在 libatari800 上与原版核对。尚未在真正的 Next 上运行：只在 Xpeccy+ 的 Next 内核上运行过。

DLI 已经完全没有了，它的时钟周期和它的循环都没有了：每个物体位于它自己槽位（slot）的 y 上，按河流裁剪，碰撞是简单的几何（先矩形，再看点），每次都在精灵和物体的行真正相碰的地方。这让游戏有一点点不同：原版按窗口读取碰撞寄存器（从一次 HITCLR 到一次读取，一个物体接一个物体），会漏掉一些接触或晚一帧才看到；在长时间的机器人运行中测得 0.01–0.25% 的帧判定不同，总是原版晚一帧看到或根本看不到的接触（子弹在物体的最后一行，飞机或坦克在最后一次读取之下的行）。先在 C++ 移植中完成（`collide`，现在是它唯一的显示方式，在它的 `main` 分支上），然后在这里完成，并与之逐帧核对。原版的读取方式保留在 C++ 移植的 `dli_removal` 分支和本项目的 git 历史中。

速度（一帧的工作量，以核心的时钟计；60 Hz 的一帧在 28 MHz 下约 481 000，在 14 MHz 下约 240 000；50 Hz 约 567 000 / 约 283 000）：最重的负载，从第 80 座桥开始的 `-stress`（所有槽位占满、全速、一直开火），NTSC 14 MHz 下平均约 100 400，最多约 140 500（没有迟到），PAL 约 103 300 / 约 142 100；28 MHz 下 NTSC 约 122 000 / 约 157 600，PAL 约 124 500 / 约 159 500（28 MHz 的时钟包含内存等待）；演示模式在 28 MHz PAL 下约 74 800 / 约 99 100。最重的一帧：声音最多约 43 000（DAC 上的噪声和导弹，每帧约 180 个脉冲），物体的放置和边缘测试约 36 000，精灵的碰撞约 14 000，河流的新行约 35 000。现在从第 80 座桥到第 173 座（60 000 帧，`-stress`，NTSC，14 MHz）：没有迟到，平均约 101 000，最多约 140 500。

所有移植的概述：[README.zh.md](README.zh.md)；Next 的操作、构建和检查：[next/README.zh.md](next/README.zh.md)。

## TS-Conf 移植（src/tsconf/）
TS-Conf（ZX Evolution / Pentevo）的移植：它自己的文件、Makefile 和构建在 `src/tsconf/` 中（`make -C src/tsconf`），游戏代码与 Next 共用，在 `src/` 中；详情见 [tsconf/README.zh.md](tsconf/README.zh.md)。那里的游戏也是完整的：演示模式、游戏、面板、滚动字幕、声音。用 `src/tsconf/build/tools/tscheck` 在 Xpeccy+ 的 TSConf 核心上与 C++ 移植在每帧之后核对（状态、每行的河岸颜色），并逐像素核对机器每一帧的画面；演示、机器人、14 和 7 MHz 下从第 80 座桥开始的 `-stress`，有和没有 General Sound，以及 NeoGS。还没有在真正的板子上运行过；用户在他的 Xpeccy+ 中从 Wild Commander 启动 SPG。

- **代码**：游戏逻辑、显示、河流生成器、碰撞、面板的字符、声音驱动和 POKEY 的模拟都是 Next 的，共用于 `src/` 中（不同之处放在 `ifdef NEXTBUILD` / `TSBUILD` 下：`mul` 或加法、速度键、内存页）；行为的改动先进入 C++ 移植，再进入 `src/`，所有移植都要核对。TS-Conf 自己的，在 `src/tsconf/` 中：`river_raid.asm` (内存、帧循环、`apply`、`irq`), `render.asm`, `sprites.asm`, `display_objs.asm`, `sprite_pics.asm`, `panel_ts.asm`, `load_rom.asm`, `unpack.asm`, `sound_gs.asm`, `gs_load.asm`, `gs/` (General Sound 的程序), `sound_covox.asm`、`sound_ay.asm`（[tsconf/CODE.zh.md](tsconf/CODE.zh.md)）。
- **内存**（16K 窗口，MEMCONFIG $0E：$0000 处为 RAM）：$0000 Atari 的 RAM（第 1 页；启动工作期间为第 3 页），$4000 缓冲区（第 5 页），$8000 代码，卡带在 $A000（第 2 页），$C000 代码、缓冲区、栈（第 6 页）；河流的画面从第 32 页开始（16 色，一行 256 字节，512 行成环，用 GYOFFS 滚动），图块地图第 7 页，图块第 8 页，精灵从第 24 页开始。14 MHz 带缓存（SYSCONFIG $06）。Covox 上 `pk_channel` 的商：第 48–79 页。
- **按行的河岸颜色**：一个调色板（PALSEL 0），其中河岸的颜色是固定的（两种绿色和桥上道路的颜色：条目 1、9-15）；每个新行的河岸用它的颜色所在的条目来画（`line_bank`，与 C++ 移植的 `lineBankColour` 相同，只在桥附近计算：`road_row`；不按行切换任何东西），所以颜色随行走，INT 每帧只来两次（滚动字幕的 X、帧）。这是用户的主意。以前：每种颜色一个调色板，INT 沿着帧往下走并设置 PALSEL（更早是每行写 CRAM，在 7 MHz 下会出错）。
- **精灵**：SFILE 的条目始终相同，每个精灵有自己的条目（`spr_list`：装饰每个 2 个，物体每个槽位一个，玩家和导弹；隐藏的关掉 ACT），每帧直接写入并用一次 DMA 复制（`sfile_put`）；物体的画面在启动时做成 16、32 和 64 点宽（没有缩放），按种类、类型和镜像查找（`obj_pic`）；S0 在图块层 0 之下，指针和标志（S1）在面板之上。
- **面板**：图块层 1，与 Next 的 tilemap 一样：字符作为图块画一次（第一行和滚动字幕还各有下移 4 点和 1 点画的图块，所以 T1YOFFS 永不改变），游戏只写地图；滚动字幕的 X 是从它那一行起的 T1XOFFS（INT）；图块层 0 是它下面的灰色和河流上方的黑色。 它的颜色每帧设置（`pf_colours`，来自 `src/panel_colours.asm`）：飞机等待或河流重新铺满时玩家的字符闪烁，与 Atari 相同（所有移植版）。
- **调色板**：C 和 V（`pal_toggle`、`pal_switch.asm`）通过 DMA 把四个中的一个（NTSC 或 PAL 的颜色、Altirra 或 atari800 的模型：`palettes_ts.inc`，在启动页中）放进 `palette_lo`，并重新设置启动时由它设置的 CRAM 项；Next 同样（`pal_switch`，表格在第 16 页，即 .nex 的第 8 个库）。`tscheck` TSPALKEY、`nxcheck` NXPALKEY 会按下它们。
- 复位后的**清除**：用 DMA，从复位的第二帧开始，期间河流的颜色为黑色（河流立即变黑，与 C++ 移植一样）。
- **DMA** 还在每帧把精灵的条目复制到 SFILE（`sfile_put`，来自 `spr_list`），并填充新河流行的颜色（`render_line`：整行用河岸颜色，然后是水的空隙，按字）；它忙的时候（重置后的清除）由 CPU 来做。**T** 像在 Next 上一样在边框上显示一帧的工作（BORDER 占用一个 CRAM 条目：第 11 组从 2 开始的空闲条目，`tm_cram`）。**CAPS + 3** 切换 CPU：14、7、3.5 MHz 轮换（SYSCONFIG、`cpu_spd`；程序以 14 启动；用 Covox 时在 3.5 全部声音在第一个 AY 上，与 Pentagon 相同）。
- **SPG**（给 Wild Commander 用的 SPG 1.0，`src/tsconf/tools/mkspg.py`）：一个构建，`river_raid.spg`（有 General Sound 用它，否则用 Covox）；常驻部分在 $5B00（为 0 时 WC 不启动它）；程序自己在 SD 卡上任意位置找到 `River_Raid.rom`（Z-controller，FAT16/32，`load_rom.asm`）。GitHub workflow `build` 构建它（构件）。主块是打包的：第 4 页，`unpack.asm` 和第 5、2、6 页（`src/lz_pack.lua`，与 Next 共用）：19 456 字节；`make check` 用各页核对解包程序（`TSPAGES`）。
- **声音**：纯音像 Next 一样在 TurboSound 的两个 AY 上（`sound_ay.asm`、`src/ay_tones.asm`：POKEY 的 1 是第二个芯片的 A，2 是它的 B，3 是第一个的 B，4 是它的 C；只写四个声道用到的 14 个寄存器）；其余（噪声、爆炸、导弹）有 General Sound 时在它上面：卡的 Z80 运行 Next 的 `pokey_frame` 和脉冲（`src/tsconf/gs/gs_pokey.asm`，约 1.9K 的程序在第 2 页的 $8400，环在 $8000，17 位计数器的 16K 按其递推式 q(k) = q(k−9)^q(k−11)^q(k−12)^q(k−17) 在 $C000 生成），它的 INT（37 500/秒）每 256 次取 108 次采样（15 820/秒）送入全部四个 DAC，1 和 2 在左，3 和 4 在右，每级音量 4（单声道，用户的意愿）；INT 把 DDA 的小数和环中的位置放在自己 LD 指令的操作数里，与 Covox 的行中断相同。`gs_load`（启动）询问卡的状态（$F0：程序回答 $5A，所以再次运行时沿用它），否则通过固件上传（#12 页，#18/#19/#1B 字节，#13 跳转）——不用 $F4 复位：在 Xpeccy+ 的 2M 卡上固件启动需要约 5 秒。`apply` 每帧发送一个命令和 8 个数据字节（AUDF1-4、AUDC1-4），卡随即生成这一帧的采样，比它的 INT 提前 640 个（2 帧）；`apply` 之后立即（`snd_frame`）把这一帧的纯音交给 AY。没有卡时用 Covox（见下）；卡不再应答：没有声音。
- **Covox**（启动时没找到 General Sound：`covox_init`、`cv_on`）：主 CPU 在 `apply` 之后立即（`snd_frame`：`cvx_frame`，也像有卡时一样把纯音交给 AY）运行卡的 `pokey_frame`（`src/pokey_ring.asm`，与卡的程序共用），写入 $F800 处的环（第 6 页，在栈下面；17 位计数器的 16K 在第 4 页，这期间映射到 $0000，表在第 5 页），比行中断提前 640 个采样（2 帧）。行中断（INTMASK 3，向量 $FD：每行一次，每帧 320 次）把一个采样送到端口 $FB，DDA 每 256 次取 253 次（15 812/秒）；采样用 `ld a,(nn)` 读，步进操作数的低字节（高字节每 256 次一次）：约 140 个时钟，每帧约 45 000。环由 DMA 填充（`snd_dma_fill`：每帧那一段用一次突发清零，跨过环尾时用两次，不等它完成：这期间计算 AY 的纯音，`SND_WHILE`；每帧的采样数为偶数，以便按字填充）。想要多于 480 个采样的帧（迟到的帧）只做 320 个，前面填上最后的电平（`SND_SKIP`、`SND_FRAME`）：声音里短短一段空白，而不是下一帧也迟到。Xpeccy+ 的 Covox 在 AY 旁边只有应有响度的四分之一（它的 issue 24，已修复）。CAPS + 3：14 和 7 MHz 有采样；在 3.5 MHz 下 `cvx_frame` 关掉行中断（单这个中断就会占一帧的约 60%），并像 Pentagon 那样把全部声音放到第一个 AY 上（`ay_frame35`：模块 `pn` 中的 `src/ay_one.asm` 和 `src/sound_ay_noise.asm`；进入和离开时 AY 静音，`ay_leave35`），回到 7 或 14 时再从一次帧中断起重新开始环（`cvx_start`，和 `restart` 一样）。`TSGS=0` 核对采样（数量与中断取走的相同，从未被追上）、它们与不含纯音的 C++ 移植 PokeySound 的 RMS（相差约 1% 以内）以及 AY 的寄存器（3.5 MHz 下为单个 AY 的音）。在 7 MHz（TSSPEED=1）下行中断占一帧的约 31%：机器人 1 约 61 100 / 约 93 400（共约 143 400），从第 80 座桥开始的 `-stress` 约 101 700 / 约 135 400，没有迟到；在 3.5 MHz 下（没有采样）机器人 1 约 27 200 / 约 42 300，从第 80 座桥开始的 `-stress` 约 46 400 / 约 60 200（共约 71 700），没有迟到。行中断在帧中断之后立即打开，环和 DDA 从头开始：无论启动用了多久，采样与帧的相对位置都一样（声音逐字节比对）。
- **速度**（14 MHz，每帧约 287 000）：演示平均约 36 500，最多约 50 300；从第 80 座桥的 `-stress` 约 58 800 / 约 77 900；7 MHz 下（每帧约 143 000）从第 80 座桥的 `-stress` 约 47 600 / 约 66 400（没有迟到的帧）；3.5 MHz 下（CAPS + 3，每帧约 71 700）机器人 1 从开始的 `-stress` 约 27 200 / 约 42 500（没有迟到）；从第 80 座桥的 `-stress` 约 47 200 / 约 65 800（没有迟到）。 用 Covox 时（含中断）：演示约 53 500 / 约 69 800，机器人 1 约 61 400 / 约 92 700，从第 80 座桥的 `-stress` 约 101 000 / 约 131 500（没有迟到）。从第 80 座桥到第 169 座（60 000 帧，`-stress`）也没有迟到：3.5 MHz 下约 47 800 / 约 65 100，用 Covox 时 7 MHz 下约 100 600 / 约 138 400（共约 143 400），3.5 MHz 下约 46 900 / 约 64 400。
- **tscheck 环境变量**：TSGS（默认 gs，neo，0）、TSWAV / TSWAVCPP、TSSPEED、TSBRIDGE、TSGHOST、NXGAME、TSSHOT（加 TSFULL 为带边框的整帧）、TSBORDER（打开 T）、TSDIFF、TSTIME、TSBUSY、TSTRACE=n（第 n − 1 和 n 帧里每条指令的时钟和 PC，以及 DMA 的传输：一帧的时间线）；`-spg 文件 帧数 out.ppm -sd 文件夹` 用主机文件夹充当卡运行 SPG。 TSGS=0：没有声卡，用 Covox（核对它的采样）。
- **未决**：还没在真正的 Evo/Pentevo 上运行（键盘、Kempston、SD 读取、GS 和 NeoGS 的真实固件都按 Xpeccy+ 的模拟）；GS 程序一旦装进声卡就一直留到断电（更新的构建不会覆盖上传）；声音已与 C++ 移植做了数值比较（寄存器完全一致，音量包络相似度 0.96），用户在 Xpeccy+ 上试听。DMA 的 SFILE 复制和行填充以及 T 键只在 Xpeccy+ 上试过。 Covox 只在 Xpeccy+ 上听过（它的 Covox 在端口 $FB）。

## Pentagon 移植（src/pentagon/）
移植到 Pentagon 128（3.5 MHz Z80、128K、一个 AY、TR-DOS）：自己的文件、Makefile 和构建在 `src/pentagon/`（`make -C src/pentagon`），游戏代码共用 `src/`（不同之处在 `PNBUILD` 下）；细节见 [pentagon/README.zh.md](pentagon/README.zh.md)、[pentagon/NOTES.zh.md](pentagon/NOTES.zh.md)、[pentagon/CODE.zh.md](pentagon/CODE.zh.md)。除滚动文字和标志外已完成：用属性上色（C：黑白），全部声音在 AY 上。两个构建（`cfg.inc` 选择模块）：128K 构建（3.5 MHz，一个屏幕在光束之后绘制，每 2 个游戏帧一个画面，2 帧放不下时每 3 帧，游戏保持 Atari 的速度）和加速构建（`BUILD_TURBO`：7/14 MHz，两个屏幕，每帧一个画面）。一张磁盘和一盘磁带都带有两者：速度测试（`tools/pndetect.py`）在 7 MHz 及以上时加载加速构建；加速由用户在加载前打开。用 `src/pentagon/build/tools/pncheck` 在 Xpeccy+ 的 Pentagon 核心上每帧与 C++ 移植对照检查（状态、面板、每条河流线的代码与其线）；`make check`：3 000 帧，然后用 ROM 启动磁盘（在 3.5 MHz 以及 7 MHz 的 Pentagon 1024 SL 上）。128K 构建从磁带在 ZX Spectrum 128K 和 +2 上运行（`river_raid.tap`、`make tap`；`-DTAPE` 只改加载器）：启动时按帧长识别机器（`int_init`）；`make check128` 在 Xpeccy+ 的 128K 上运行检查并播放磁带（以及在 7 MHz 下快速加载的加速构建的磁带）。

- **循环**：中断一直关闭，只在开始一幅画面循环的 `EI` / `HALT` 打开（`irq` 从第二帧的逻辑起在 `ints` 中计数，供 `gf_mode` 用）。`main_frame`：HALT、上一帧的 `gf_c`、下一帧的 `gf_a`、按开启的精灵等待、`pic_draw`（上一幅画面，紧跟光束；不接受下一个 INT）、`gf_b`、`gf_c`、下一帧的 `gf_a`、`gf_b`、`pic_start`。
- **一个屏幕**：只用屏幕 A，紧跟光束绘制：第 r 行在 INT 之后 17 990 + 224 r 个周期被读取。彩色时先画颜色行，然后河流的行，然后按固定顺序画精灵（上面的先画）。等待：`PIC_AT` 24 000 − `PIC_BASE` 8 440 − 每个精灵 `PIC_SPRITE` 1 100，每步 26 个周期，0 及以下不等；全黑画面 `PIC_BLACK` 多 2 500。由 `PNBEAM` 和 `tools/beam.py` 检查（光束的 17 989 个周期已与 Xpeccy+ 的布局核对）。接缝：河的顶部几行比其余部分早一帧显示新画面（画面开始得太早）；精灵缺失：光束读到它的行时河已更新而精灵还没画（物体闪烁）。只有画面开始之后的工作才能缩短循环：之前的工作被等待吸收，所以在那里省下的时间可以给等待（更少的接缝和缺失的精灵），也可以给速度（`PIC_BASE`、`PIC_SPRITE`）。现在，从第 50 座桥起的 27 条路线（约 110 000 幅画面）：423 幅有接缝，292 幅缺精灵；第 1-10 座桥一幅都没有。途中的改动：物体条目一遍写出（`render_late.asm` 的 `ds_obj`），`display` 和 `collide` 是汇编两次的同一个循环（`DS_LOOP`：没有画面的那一帧不调用精灵部分），槽号放在 IYL、帧的测试每次调用写进代码一次（每帧约 470 个周期），`move_objects` 按种类的测试（每循环约 120）。全黑画面：没有精灵，然后一个循环拖过一帧（`PIC_BLACK_PAD` 44 000：复位的循环也是 2 帧）。在 128K 上电子束在 14 365 + 228 r 读第 r 行，`PIC_AT` 为 19 000（`PIC_AT_128`）；那里从第 50 座桥起的 27 条路线：2 081 处接缝，288 次缺少精灵，每秒 21.2 幅画面，游戏 49.8。
- **3 帧的循环**：一旦 2 帧的循环越过它的第二个 INT（INT 从第二帧的逻辑开始计数：`irq`、`ints`；画面可能在第一个 INT 之前结束），接下来的循环为 3 帧，画面显示最后一帧（`gf_extra`、`gf_mode`、`GF_THREE` 16）：游戏保持 Atari 的速度，负担重时画面少一些（后面的桥上高速飞行：每个循环 4 条新行，每条约 5 300 个周期）。从第 50 座桥起的 27 条路线：游戏每秒 48.6 → 49.8 帧（丢失的帧 6 482 → 760），画面每秒 24.3 → 23.0 幅；第 1-10 座桥：丢失 22 帧。在第二个 INT 之前完成的 3 帧循环会等它（游戏绝不会比 Atari 快）。
- **河流**：每条新行一次性变成代码（`cl_line`：`LD DE,nn` / `PUSH DE`，$FFFF 用 `PUSH BC`，0 用 `PUSH AF`；简单行直接由岸线生成，`cq_body`，否则由各段生成，`cr_body`，或有装饰时由 `rl_buf` 生成），放在 bank 6 的环形缓冲中（$C000–$EFFF）；一幅画面通过 `pp_rows` 块执行其中 160 段。颜色：每 8 行一行属性（在块的中间行 `at_make`：河岸格子绿，水青，路白），同样变成代码（`at_build`，bank 6 的 $F500 处的 `AT_SLOTS`），在河流之前执行（`at_go`）。
- **精灵**：所有图像在启动时生成，宽 1.5 倍并移位 0–7 点（物体在 bank 7，通过映射表 `sm_map1/2/4`，玩家在 bank 3，带掩码的坦克在 bank 4），奇数行反向存放（`zz_make`）；`spr_draw`（在 $A000，从 bank 4 复制）按 `spr_tab` 的顺序用 OR 画它们（XOR：喷气机；掩码：坦克），各行从左到右和从右到左交替。油库和飞机用较粗的图像，热气球用混合的，子弹 2 点宽，桥用抖动（`bd_make`）。
- **声音**：全部在 AY 上（`src/ay_one.asm`、`src/sound_ay_noise.asm`，与 TS-Conf 和 Next 在 3.5 MHz 下共用）：纯音，POKEY 的噪声作为 AY 的噪声（周期 31）经过 16 × (AUDF + 1) 的低音，导弹为 27 × (AUDF + 1) 的音加噪声；只输出改变的寄存器。
- **Bank**：只切换 $C000；`BANK n` / `BANK_BC n` 就地写入 $7FFD 的完整值，任何地方都不记住 bank。bank 0 是游戏，6 是行代码和颜色代码，7 是物体图像和地图，3 是面板字符和玩家，4 是坦克帧和启动时复制的代码，1 是叠加在 5 种河岸图案上的移位装饰（14 620 字节）。bank 2 中启动用不到的代码（`render_late.asm`）保存在 bank 4，最后覆盖到启动代码上（`lt_install`）：还有约 190 字节的空间（bank 4 的映像），$8000 页约 37 字节。共用代码的变量在 Atari RAM 的第 4 页（$6400：游戏不碰它）。bank 0：先放它的表（$C000-$CFFF，对齐不浪费空间；其下是只在启动时用的 `load_rom` 和 `pn_font`），代码从 $D000 起，空闲约 680 字节。`RIVERRAI.C` 加载在程序末尾之前 $2180 字节处。
- **速度**（每秒游戏帧数 / 画面数，彩色，虚拟玩家不会坠毁；先 Pentagon，后 128K）：演示 47.5 / 24.8、47.3 / 24.9；从第 1 座桥 49.1 / 24.9、49.0 / 24.6；从第 5 座桥 49.4 / 24.7、49.3 / 24.1；从第 80 座桥 49.6 / 23.1、49.5 / 21.4；`-stress` 从第 80 座桥 49.3 / 19.5、49.5 / 17.6。第 1-20 座桥的 24 条路线（种子 1-24，18 500 帧）：Pentagon 220 211 个周期中 3 828 个为 3 帧，丢失 173 帧，30 处接缝；128K 13 240、603、470。3 帧周期就是河流全速，带装饰和许多物体：约 158 700 个周期的工作（行代码约 38 000，`spr_draw` 约 15 600，`collide` 约 8 300，`dh_pf` 约 6 800）；平均一个周期约 145 900，其中约 9 000 是等电子束。时间还可能花在哪里，是测量出来的，不是猜的（pentagon/NOTES.zh.md，*尝试过并放弃的*）：改动要在全部路线上测量（`tools/routes.sh`），而不是一条。
- **加速构建**（`src/pentagon/pic_two.asm`、`spr_plain.asm`、`spr_plain_init.asm`、`sp_tank.asm`、`panel_put.asm`，拆成 `lm_*.asm`、`late_*.asm` 的行构造器）：画面画进未显示的屏幕（屏幕 B 是 bank 7），从下一个 INT 起显示（`gf_mid` 的 `HALT` 之后的 `pic_flip`）；线的环在 $8000 页（$8A77-$B3FF），行构造器在 bank 4，面板代码在 bank 3，精灵图像不移位地放在 bank 7 屏幕 B 之后，绘制时移位（`spr_draw7`：`POP`，在寄存器中移位；四倍的用移位表），屏幕边缘之外不画；两个屏幕的河流行都经 $C000（`pd_rows`：A 的行在那里放 bank 5）；面板画在 A 中，改变的字符复制到 B（`pn_bits`、`pn_copy`）。画面在循环中最先画，INT 一到就画，中断关闭（其中不会有 INT）；迟到的 1 帧循环不等待，下一个循环不画画面，在它的 INT 时显示迟到的画面；连续 `GF_LATE` 次迟到则重新测速；颜色行的块有两份，每个屏幕一份（`at_rows`、`at_rows_b`）。Xpeccy+ 的 Pentagon 1024 SL 在 7 MHz：每次运行都是每秒 50.0 个画面，从第 80 座桥全速 110 000 帧没有一个迟到的循环，最重的帧 139 700 周期（共 143 360）；14 MHz 时 50.0。Scorpion ZS 256 Turbo+ 在 7 MHz：光束在屏幕上时它的加速在每次 RAM 访问时等待（它的 PLD），工作多约 12%，从第 80 座桥每秒 49.0 个画面（20 000 帧中 157 个迟到循环），游戏每秒 49.8 帧；从第 50 座桥用 `-stress` 为 48.1 和 48.9（以前 44.6：它迟到的 INT 在绘制精灵时丢失）。
- **48K 构建**（进行中；`BUILD_48K`、`render48.asm`、`make z48`、`make tap48`：`river_raid48.tap`，workflow 也构建它）：没有分页，一个屏幕，涡轮构建的精灵在绘制时移位；与 128K 一样用属性着色（`colour48.asm`；C 切换黑白），AY 的声音。河流从第 16 行起（最上面的 16 行黑色）；每一行晚 16 行、在来到第 16 行时才做（它的颜色和装饰保存在 `rq` 中），变成环里的代码（`cl_gen`：15 个 `PUSH`，$0000 用 `PUSH AF`，$FFFF 用 `PUSH BC`，第一个其他的字放进 DE，其余经 HL，只变了一个字节时用 `LD H,n` / `LD L,n`，DE 和 HL 的字保存在它自己的 `CP` 里；`cl_make` 放进 `rv_regs` 有空间的片段，`cl_drop`，`CL_AGE`），每幅画面都从中重画（`rv_rows`：它的循环在另一组寄存器里，HL' 屏幕，DE' 行，B' 剩下的行数；经 `JP (IX)` 执行一行的代码，经 `JP (IY)` 返回）。精灵的行每次两行，紧接在河流的行之后（main48.asm 的 `co_run`、`co_mrow`：每个精灵在自己的栈上，同时 `CO_SN` 3 个，在偶数行之前 `co_yield`；`rv_draw` 按 128K 的顺序列出它们，`co_sort` 按它们的第一行排序）：没有成块闪烁，每幅画面约 1 行缺一帧（每个精灵画在它的各行之后时为 3.9，成块）。一幅画面之后 m48 立即执行下一帧，不等它的 INT（`ih_ahead`：那个 INT 就不再执行帧）。游戏每秒 49.5–49.6 个自己的帧，20.4/16.5/14.9/12.5 幅画面（启动、第 1、20、50 座桥；每个精灵画在它的各行之后时为 25.0/22.1/19.9/17.1）。`make check48` 把它的画面与 128K 在同样运行中的画面比较（`PNPICROWS`、`PNPICCMP`），`check-turbo` 比较涡轮构建的：0 处不同。`make check48` 在 Xpeccy+ 的 ZX Spectrum 48K 上运行它（`PNMACHINE=ZX48`），并在那里播放它的磁带。
- **pncheck 变量**：PNBRIDGE、PNGHOST、NXGAME、PNPROF、PNSLOW、PNOVER（`tools/over.py`；PNOVLO/PNOVHI、PNPHASE、PNLONG）、PNCYC（`tools/cycles.py`）、PNBEAM（`tools/beam.py`；画面的 P 行：它的帧、开始、等待、精灵）、PNCOLOUR、PNLINES、PNWAV / PNWAVCPP、PNSPR、PNSPRB、PNSND、PNSKIP；PNFRAMES（PNCOUNT）、PNHEAVY 加 PNFRAMEPROF（PNFRAMEFROM）、PNSHOT / PNSHOTN、PNSHOTHASH（PNHASH31）、PNTAPSHOT、PNTAPEFLASH；`-trd disk build frames out.ppm` 启动磁盘；`tools/routes.sh`：种子 1-27 上的慢画面。`PNMACHINE=ZX128`（128K 的核心：它的布局、争用，计入雪花）；`-tap tape build frames out.ppm` 在 128K 上播放磁带。PNTURBO=2 或 4（7 或 14 MHz）、PNTURBOAT；`PNMACHINE=P1024`、`SCORPTP`（Xpeccy+ 的 Pentagon 1024 SL、Scorpion ZS 256 Turbo+）、`ATMTP`（按 ATM Turbo 2+ 的 v7.10 原理图在 Pentagon 核心上模拟它的帧和加速等待；PNATMWAIT）；`PNMACHINE=ZX48`（48K 核心；`-tap` 在那里输入 `LOAD ""`）、PNSPAN、PNSPR、PNSHOTTANK、PNBMDBG、PNWATCH、PNROWS、PNDUMP、PNSTART；PNFREE（从未被写过的内存）、PNSPLOW（栈的最低点）、PNBORDER（按周期的边框颜色）；PNRANGES、PNPAGES、PNINCL（每幅画面按代码范围、按页、按调用内部的时钟数），PNINTCNT、PNMISS（接收到和丢失的 INT）；PNMOVED（不在 Atari 原位的变量：vars.inc 中它们的 equ 旁边的 NAME_HOME、NAME_SIZE，比较前放回原位），PNINSIDE（在一次调用内按例程统计每幅画面的时钟），PNADDR（按指令），PNCHAIN，PNRING（48K 环中各行的代码及其余量）。
- **未解决**：没有在真正的 Pentagon 上运行过（TR-DOS 加载、真机上光束的时序）；从第 50 座桥起仍然丢失的帧（27 条路线约 760 帧：切换到 3 帧之前放不下的 2 帧循环，以及第二个 INT 在第二帧逻辑之前到来、没有被计数的循环）；提前切换到 3 帧循环，不等失败（按速度：每循环 4 行）；再用两个屏幕：屏幕 B 是 bank 7，只能在 $C000 看到，而 `spr_draw` 在那里读精灵的图像（bank 7、3 和 4，约 27 KB），面板在那里读它的宽字符（bank 3），所以画进 B 时只有 bank 7 屏幕之后的 9 472 字节和 $8000 页能放它们（否则精灵要在画的时候移位，更慢）；行和颜色的代码也要移出 $C000（试过把环放在 $8000 页：33 幅慢画面对 27 幅）；那样就不用等待也不用跟光束，但画面在下一个 INT 才显示，最多晚一帧。也没在真正的 128K 上运行过（磁带、电子束、contention 都是 Xpeccy+ 的样子）；带 Beta Disk 的 128K 上的磁盘和 Pentagon 上的磁带都没试过；128K 上的大部分接缝来自画面被它自己写屏幕拖慢。

## 需要什么
- 整个项目文件夹；`make deps` 把 sjasmplus、C++ 移植和 Xpeccy+ 取到 `deps/`。
- 你自己的 ROM `River_Raid.rom`（8192 字节，无文件头），检查时放在 `rom/River_Raid.rom`；在 Next 上放在 .nex 旁边。

## 结构
| 路径 | 内容 |
|---|---|
| `src/next/river_raid.asm` | 程序：内存映射、启动和重新启动（PAL/NTSC）、帧循环、表、数据页；构建 .nex 或测试页 |
| `src/next/unpack.asm`、`src/lz_pack.lua` | .nex 唯一的 bank：解包器和 Lua 打包器（页 4–7、12–13 在汇编时打包） |
| `src/river_gen.asm` | 河流生成器（逐行对应 `river_gen.cpp`） |
| `src/game.asm` | 演示模式的开始、`prepare`、物体的移动、VBI（颜色、滚动字幕、POKEY 计数器） |
| `src/sound.asm`、`src/next/sound_frame.asm`、`src/sound_pulses.asm`、`src/next/sound_ay.asm`、`src/next/sound_ay_run.asm` | 声音驱动（POKEY 寄存器）、AY 上的纯音、把 POKEY 仿真到 DMA 的环、DMA 和 DAC 的设置（声道的脉冲在第 6 页，AY 的每帧代码和 `pokey_frame` 在第 13 页：DMA 通过 MMU 读取 $7C00 处的环，所以声音播放时不能在 $6000-$7FFF 映射别的页） |
| `src/pokey_ring.asm` | 在另一个 Z80 上把 POKEY 变成采样环：General Sound 的程序和 TS-Conf 在 Covox 上的声音（`pokey_frame`、`snd_fill`、`snd_sum`、`poly_make`、`tables_make`） |
| `src/ay_tones.asm` | POKEY 的纯音放到 AY 上，所有移植共用（`AY_FRAME`、`ay_tables`、`ay_off`；各移植自己说明芯片和寄存器的位置：`src/next/sound_ay_run.asm`、`src/tsconf/sound_ay.asm`、`src/ay_one.asm`） |
| `src/ay_one.asm`、`src/sound_ay_noise.asm` | 全部声音在一个 AY 上，噪声通过低音：Pentagon 的，以及 TS-Conf 和 Next 在 3.5 MHz 下的（那里在模块 `pn` 中） |
| `src/vars_shared.asm`、`src/macros.inc`、`src/tables.inc`、`src/checks.asm`、`src/lz_unpack.asm`、`src/lr_msg.asm`、`src/dh_tables.asm`、`src/game_frame.asm`、`src/pics.asm`、`src/vars_pics.asm`、`src/pl_sprites.asm`、`src/line_bank.asm`、`src/char_sets.asm`、`src/ds_obj.inc`、`src/pokey_make.asm`、`src/snd_sum.asm`、`src/pokey_ch.inc` | 各移植版做法相同的部分，每件事一个文件，包含在移植版有空间的地方（[CODE.zh.md](CODE.zh.md)，*各移植版共用的机器端代码*） |
| `src/next/`、`src/tsconf/`、`src/pentagon/` | 各台机器自己的文件、它的 Makefile、`tools/` 和 `build/`；`src/` 中其余的是共用的 |
| `src/play.asm` | 主循环：操作、暂停、飞机、爆炸、坠毁、复位、新游戏 |
| `src/panel.asm` | 面板字符（第 6 页）：`panel_put` 只在字符变化时写入，并把它记入 `panel_frame` 的列表；`print_bcd`、`show_lives` 不打印已有的内容（`pb_cache`、`sl_last`） |
| `src/display_simple.asm` | 显示：每个物体在它槽位的 y 上（IY 指向游戏保存它字段的地方；它的精灵由 `ds_obj` 写入），物体的碰撞（`dh_obj`），它的边缘（`ds_edge_test`） |
| `src/display_hits.asm` | 碰撞的几何计算：其他精灵的行来自 ROM 中的形状（`dh_lists`），每帧一次与河岸及彼此比较（`dh_sprites`：`dh_pf`、`dh_pair`），物体与子弹、炮弹、飞机比较（`dh_obj`）；两者共用一个测试：先矩形框，再在每一行对现成的移位字节做一次 AND（`hit_setup`、`hit_test`；表由 `hit_init` 生成，放在没有别的用途的 Atari 内存里：$0A00、$1100–$1FFF）；精灵按其各行两端与该行的数字比较河岸或岸边（`dh_pf`：`edge_lo`/`edge_hi`、`edge2_*`） |
| `src/next/display_objs.asm` | `ds_obj`：一个物体的两个精灵写在它槽位的位置（第 4 页，在调色板对齐的空隙中） |
| `src/display.asm` | `RIVER_FIRST` 和 `display_simple.asm`（旧的 DLI 周期模型已删除：检查的参照是 C++ 移植） |
| `src/next/sprites.asm` | 精灵列表，始终是相同的精灵（装饰每个 6 个，物体每个槽位 2 个，玩家和导弹；隐藏的不可见），装饰（`deco_add`、`deco_frame`），玩家（`build_sprites`），Copper 的列表（面板部分），`apply`（整个列表上传），`panel_frame`（面板中改变的字符、滚动字幕的环和精灵、指针和标志） |
| `src/spans.asm` | `spans_clear`（还没有行的数字）；每个河流行的数字，即它的水的空隙（`eg_*`）和河岸的空隙（`bg_*`），由 `draw_line` 直接从生成器写入 |
| `src/next/load_rom.asm` | 启动时读取 `River_Raid.rom`（第 7 页） |
| `src/next/render.asm` | 按河流行的数字一遍把它画进 Layer 2（`rl_row`）：河岸颜色（它的条目，`line_bank`），边缘，水的空隙，小岛的内部，每个时钟只写一次；装饰是精灵 |
| `src/next/bank_colours.asm`、`src/next/copper_panels.asm` | 每个新行的河岸颜色条目（`line_bank`），Layer 2 中的河岸条目（`bank_set`），Copper 的列表（`build_copper`）；两种制式下面板那部分列表（第 7 页，由 `tv_setup` 复制） |
| `src/next/panel_init.asm` | 8K 第 7 页，仅在启动时：字符集、图块、固定的精灵图案、调色板 |
| `src/next/obj_pics.asm` | 第 7 页，只在启动时：物体的画面（`obj_pics`，以及按种类、类型和镜像的 `obj_pic`）、其他玩家和导弹的画面（`pl_pics`）和装饰的画面（`deco_pics`），作为 4 位精灵图案 |
| `src/vars.inc` | 原版的 RAM 地址和 ROM 表 |
| `src/next/palette.inc`、`src/random.inc`、`src/font.inc`、`src/poly.inc` | 由 `make palette` 生成（src/next/tools/mkpalette、mkrandom、mkfont、mkpoly） |
| `src/next/tools/nxcheck.cpp` | 检查：程序在 Xpeccy+ 的 Next 内核上运行，旁边运行 C++ 移植，或与 rr_oracle 的录制比较（`-oracle`） |
| `src/next/tools/check_original.sh` | `make check-original`：原版的八次运行 |
| `src/next/tools/prof.py` | 根据 nxcheck 的直方图统计各例程耗时 |
| [next/NOTES.zh.md](next/NOTES.zh.md) | 做法和发现，附数据 |
| [tsconf/NOTES.zh.md](tsconf/NOTES.zh.md) | TS-Conf 移植自己的部分：主板、中断、General Sound、启动，附数据 |
| [docs/HOW_IT_WORKS.zh.md](docs/HOW_IT_WORKS.zh.md) | Atari 的画面、碰撞和声音如何在 Next、TS-Conf 和 Pentagon 上实现，面向所有人 |
| [CODE.zh.md](CODE.zh.md) | 各移植共用的代码，逐个例程：游戏、河流、碰撞、声音 |
| [next/CODE.zh.md](next/CODE.zh.md) | Next 自己的文件，逐个例程，附在它上面测得的数字 |
| [tsconf/CODE.zh.md](tsconf/CODE.zh.md) | TS-Conf 移植自己的文件（同样的写法）、对共用文件的改动，以及两台机器的区别 |
| [pentagon/NOTES.zh.md](pentagon/NOTES.zh.md) | Pentagon 移植版特有的：循环、在光束之后绘制、河流的代码、精灵，附数据 |
| [pentagon/CODE.zh.md](pentagon/CODE.zh.md) | Pentagon 移植版自己的文件，逐个例程 |

## 已确认的事实（全部核对过）
1. **相同的 RAM。** Atari 的 16 KB RAM 是位于 $0000–$3FFF 的 8K 第 30–31 页：每个变量都在原版的地址上。RAM 转储与原版和 C++ 移植逐字节比较（`Game::diffWithRam`）。
2. **卡带在它自己的地址上。** ROM 是位于 $A000–$BFFF 的第 5 页：表在原版读取它们的地方读取；程序里不含它的任何内容。
3. **没有 DLI。** 每个物体的行从 X = max(y, $5D) + 3（扫描行 X − 69）开始，数量为 X 回绕（河流结束）之前的行数：与 DLI 的循环放置它们的方式相同，而那个循环从未落后于任何物体（在 C++ 移植中核对了 12 万帧）。没有周期、没有读取、没有 HITCLR。
4. **碰撞是几何计算。** 游戏读取的是：P1PF（坦克，岸边）、P2PF（飞机，河岸）、M0PF 和 M2PF（导弹、子弹：河岸或岸边）、P3PF（物体，岸边，只对直升机、气球、船）、P2PL（飞机与炮弹和物体）、P3PL（炮弹，物体；不含桥）、M2PL（子弹，物体）、M0PL（导弹，飞机）。其他精灵的行只在游戏放置它们的地方（炮弹从 shellY 起 16 行，坦克从 tankY 起 11 行，飞机从 $AA 起 14 行，导弹是它那一行，子弹在 bulletY 下方 8 行），它们的位来自 ROM 中的形状（不写 player-missile 内存）；只要在它们的行上任何地方发生就算碰撞；被击中的物体是屏幕上最靠下的那个。所有情况共用一个测试：先比较矩形框的色钟，再在两者都存在的每一行上对现成的字节做一次 AND：精灵的字节按两者之间的色钟数移好（表 `HT_LO`、`HT_HI`），另一方的字节保持原样（加宽的取自 `ov_exp2`、`ov_exp4`）；每一行都不做计算。物体的岸边（P3PF）：每一行先用它的矩形框与该行的水域空隙（`eg_*`）比较，否则用该行的第一个和最后一个点（`edge_lo`、`edge_hi`）与该行的数字比较：不在水中并且落在河岸的空隙上（`ln_edge`），不逐点比较（C++ 移植的 `rowTouches`；2 万帧中从未与逐点测试不同）。其他精灵与河岸或岸边（`dh_pf`）也一样：每一行先用矩形框与空隙比较，否则用该行两端与数字比较（坦克：岸边，飞机：河岸，不在它的空隙内，导弹和子弹：任一，不在水中；C++ 移植的 `rowTouches`）。 爆炸：不做碰撞（与 C++ 移植版相同：游戏对任何爆炸都不反应，而在原版中敌人上方的爆炸会让飞机穿过那个敌人）；物体的边缘（P3PF）只在游戏读取它的帧里计算。
8. **不写 player-missile 内存。** 游戏中没有任何东西读回它：精灵的图像和碰撞的行都来自 ROM 中的形状。
5. **POKEY 的 RANDOM** 是一个 17 位计数器；程序把它保持在游戏逻辑读取的位置（A205），每次 VBI 前进一帧（一个矩阵，NTSC 或 PAL）。
6. **PAL/NTSC** 与 C++ 移植相同：显示列表的结尾（面板行 190/194）、面板和标志的布局、复位帧数 13/8、补给站界限 $2E/$2F、RANDOM 的读取点、滚动字幕的起点、PAL 下游戏结束时 sub $B21A 之前的 VBI。
7. **游戏结束时的竞争。** 游戏结束时，原版的帧计数器落在其 VBI 之前还是之后取决于该帧的长度；C++ 移植以及本程序取通常情况。`make check-original` 中的两处差异就是这个。

## 环境限制
- sjasmplus 1.24.1（提交 5c44bea），Xpeccy+ 提交 0ec06e33，river_raid 提交 36004b2（分支 `main`）：`tools/get_deps.sh`。程序跟随的 C++ 移植的每一次改动，都需要把这个提交也移过去。Xpeccy+ 2026.10.1（用户的那个）会画出可见行以下的行，而无窗口的核心不画（`NXFULL=1` 写出整个帧缓冲）。
- Xpeccy+ 的 Next 内核通过 libxpeccy 无窗口使用：没有固件（调色板从 0 开始），不调用 `comp_power_on`；60 Hz 时画面从 Layer 2 的第 0 行开始，50 Hz 时从第 24 行开始。
- 检查需要 ROM；CI（`.github/workflows/build.yml`）只构建：.nex、.spg、.scl、.tap 和 48K 的 .tap（构件不打成 zip）。
- 代码用制表符缩进。文档：`X.md` 英文，`X.ru.md` 俄文，以及 `X.uk.md`、`X.de.md`、`X.pl.md`、`X.it.md`、`X.es.md`、`X.zh.md`、`X.ja.md`（与 C++ 移植相同）。`tools/doc_languages.py` 在每个标题下写出语言行（新译文中那里写 LANGUAGES 一词）。文档的改动要进入所有语言。
- 提交：作者 `djdron <djdron@gmail.com>`，信息以 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` 结尾，不带会话链接。

## 方法
凡是改变游戏行为的东西，都先在 C++ 移植中完成（现在是 `main` 分支），在那里核对（`port/tools/trace/compare.sh`，以及用 `game_check` 与原版对照），连同文档一起提交；然后移植到这里并用 nxcheck 核对，nxcheck 从 `deps/river_raid` 链接 C++ 移植（`tools/get_deps.sh` 固定提交）。汇编保持简单；C++ 移植给核对提供它们要比较的东西（它的行的河岸和装饰、它画出的物体、它的画面）。只涉及 Next 硬件的东西（精灵、Copper、表）只在这里做。

nxcheck 在每帧之后核对：游戏状态，Layer 2 中每个河流行对照 C++ 移植该行的河岸，每行的河岸条目对照 C++ 移植的 `lineBank`，Copper 的内存对照它的列表，以及每一帧的完整画面（河流、精灵、面板；Next 两帧之后显示的那一帧）与 C++ 移植的画面逐像素对照。完整的一组（2 个核心约 25 分钟）：`-pal` 和 `-ntsc` 各 3 000 帧，`-bot 2` 和 `-bot 3` 各 20 000，`-bot 8` 和 `-bot 9` 各 30 000，`-attract` 20 000，`NXGAME=7` PAL 和 NTSC 以及 `NXGAME=5` 各 10 000。后面的桥：`NXBRIDGE=n NXGHOST=1 NXGAME=1`（每局都从第 n 座桥开始，飞机两边都不会坠毁）。最重的帧：带 `NXBRIDGE=80 NXGHOST=1 NXGAME=1` 的 `-stress`（机器人全速、一直开火、不停顿；所有槽位占满）。速度：`NXHISTALL`（所有帧）或 `NXHIST`（一帧）以及 `src/next/tools/prof.py`、`src/next/tools/prof_local.py`（按局部标签）；`NXSLOW=T` 列出超过 T 个时钟的帧；`NXSPEED=2` 以 14 MHz 运行；`NXPEEK=名字`（`NXPEEKN=n` 个字节）在结束时打印程序的字节。`-DG4CHECK` 配合 `NXG4=1` 检查 `pk_g4` 的计数器和表。一个每帧把新方法和旧方法比较并统计差异的测试构建，是确认一次重写最快的办法。

## 决定
- 规范是 C++ 移植，而不是 6502 的列表：在 Z80 上速度相同、易读、已经核对过。
- 320x256 的 Layer 2 保存游戏场的 2 位颜色索引，192 个颜色时钟中的 160 个，每个两点；边缘和水的颜色是调色板条目 2 和 3，河岸的颜色是条目 1 和 4–10（设置一次：两种绿色和桥上道路的颜色），每行的河岸在它自己颜色的条目中（`line_bank`，只在桥附近计算；不按行切换任何东西）。一行按它的数字来画（整行涂河岸颜色，然后是水的空隙和边缘）；装饰（房子、道路、山）是叠在上面的精灵。Copper 不按行改变颜色（它的列表只在制式改变或颜色关闭或打开时重新生成）。
- 精灵列表始终是同样的 63 个精灵，每个有自己的位置：装饰每个 6 个（一个锚点和 5 个相对于它的：每帧只改变锚点的 Y），物体每个槽位 2 个（每个 16 行），飞机、它的子弹、坦克、导弹、炮弹；隐藏的关掉可见位。每个物体的画面是启动时做好的 4 位图案，各行是它们的颜色（`obj_pics`：一个点是它那一行颜色在精灵调色板第 14 或 15 组中的位置），按种类、类型和镜像查找（`obj_pic`）；河流顶部以上的物体整个画出，由精灵的裁剪窗口裁掉。其他玩家和导弹：它们的每一帧都是启动时做好的图案（`pl_pics`）；装饰的 18 个图案也是（`deco_pics`）。游戏中不往图案内存写任何东西，也不缓存任何东西。
- display 遵循 C++ 移植的 collide()：没有 DLI，碰撞用几何计算（0.01–0.25% 的帧与原版判定不同，早一帧）。为了 14 MHz 下的速度而选择：DLI 的时间表和读取在最重的帧中约 145 000 个周期，现在约 56 000。
- 衡量标准是最坏的一帧，而不是平均值：只在没有变化时跳过工作的捷径（面板的数字）对平均值有帮助；降低最坏一帧的是根本不做的工作（启动时做好的画面、滚动字幕的环、没有屏幕内存、精灵在固定位置），或每次都更省的工作（按数字画一行、用移位的掩码代替逐点）。
- 用到的 Z80N 指令：`nextreg`（到处）、`mul d,e`（DAC 的音量，`g4_crt`）。TS-Conf 的构建用加法代替 `mul`（`ifdef NEXTBUILD`）。
- 滚动字幕是 tilemap 第 26 行中的一个环（半个字符 h 在第 h mod 40 列，X 卷动为 X0 mod 320；只写新的半字符）；回绕到右边缘的那一列在那里被 tilemap 的裁剪窗口切掉（S = X0 & 7 个点，每帧设置），由一个精灵（图案 20，调色板偏移 6）在那里显示下一个半字符，它的 64 字节只在变化时写入。面板字符只在变化时写入 tilemap（`panel_put`、`pf_dirty`）。Copper 在第 200 行之前保持 tilemap 的 Y 卷动为 0（这样无论它何时开始一帧，滚动字幕下方都不会出现面板的任何部分；以前 Xpeccy+ 2026.10.1 会在那里再次显示滚动字幕，现已确认不再出现）。
- 面板和滚动字幕是 tilemap；面板的灰色来自 Layer 2（在面板的行上由 Copper 把它的 0–10 号颜色变成灰色，它的裁剪窗口延伸到面板最后一条灰色行），所以和河流一样宽 320 点；后备颜色（fallback）保持黑色，边框也是。
- 画面是 Next 的 320 个点，色钟 20–179：C++ 移植显示 12–179（滚动字幕是全部 192）；左边的 8 个不显示（边框只能是单一颜色，精灵在它上面会消失）。演示模式中滚动字幕左边少 2 个字符，右边大约少 1 个。
- 像素的形状交给屏幕：Xpeccy+ 是正方形；C++ 移植 0.86（NTSC）/ 1.03（PAL）；真正的 Next 通过 HDMI 在 60 Hz 下约 0.89。
- 声音：DAC 增益为每单位音量 8（电平最高 240；只有音量之和超过 31、电平会回绕的帧才取 7–4），保持 C++ 移植中与 AY 纯音的平衡（在 YM 表的顶端）；单声道，与原版一样。在 Xpeccy+ 中大约是 C++ 移植响度的一半（Next 混音器中每侧一个 DAC；DAC 和 PSG 音量默认 80）。
- 复位后从复位的第二帧开始清除 Layer 2，清除期间用它的裁剪窗口隐藏（`l2_wait`、`l2_hidden`）：河流立即变黑，与 C++ 移植一样，没有横扫的条带。
- 帧在滚动字幕下方生效（光栅行 NTSC 208，PAL 220）。
- 默认 PAL；CAPS + 1 切换并重新开始，就像开机一样（Q A O P 中 P 是“右”）。
- 操作：Q A O P，空格/M 开火，Enter START，G SELECT，H 暂停；Kempston 1 和 2，Mega Drive 手柄的 START 和 A。CAPS + 1 PAL/NTSC，CAPS + 2 声音关/开，CAPS + 3 轮换 28、14、7、3.5 MHz（NR $07：`cpu_down`；程序以 28 启动；在 3.5 时 DAC 的采样停止，全部声音转到第一个 AY，`pn_frame`，与 Pentagon 相同）。纯音在 AY 上播放（sound_ay_run.asm：每个 POKEY 通道有一个 AY 通道：1 是第二个 AY 的 A，2 是第三个的 A，3 是第一个的 B，4 是第一个的 C，在 `apply` 之后立即输出，与生成 DAC 的采样同时）；其余（噪声、导弹、仅音量）在 DAC 上（试过全部用 AY 的模式后放弃了：AY 的噪声不能低于 N = 31，所以引擎只有一个音高，爆炸声嘶嘶作响）。没有屏幕内存：`draw_line` 直接从生成器写出这一行的数字，`render_line` 按它们画出这一行。T 切换在边框上显示一帧的工作：从 `apply` 开始，备用颜色（边框的颜色，以及没有任何层绘制的地方）每个部分一种颜色（橙色 `apply`，灰色 `prepare`（以及重置期间的 `clear_layer2_page`），红色 `display`，黄色 `build_sprites`，蓝色 `main_loop`，品红色 `push_line`（新的河流行，在 `main_loop` 内），白色 `vbi`，青色 `pokey_frame`，黑色是剩余的时间；`TM_*` 在 river_raid.asm 中，`TM_COLOUR`），所以从 `wait_line` 开始的彩色行就是每个部分所花的时间。

## 未决问题
- 没有在真正的 Next 上试过；键盘和摇杆的读取没有检查过（检查程序直接给出操作）。速度是在 Xpeccy+ 的 Next 内核上测量的；真机在 28 MHz 下的内存等待没有检查。
- 声音只在 Xpeccy+ 上听过（那里的噼啪声是 DMA 读到了映射在环上方的另一页：已修复；播放时不能在 $6000-$7FFF 上映射任何东西）。没在真正的 Next 上：zxnDMA（突发模式、预分频 55、自动重启、读回地址）和端口 $DF 上的 DAC 都按 Xpeccy+ 内核对 VHDL 的模拟。
- ROM 现在由第 7 页中的 `load_rom` 读取（为腾出空间而移动）；测试构建中没有它，所以只能在真正的 Next 上检查。
- 作为几何的碰撞（见上）：玩家是否会注意到早一帧的接触还没有试过；原版的读取方式在 C++ 移植的 `dli_removal` 分支和本项目的 git 历史中。
- 演示模式之前的开机过程（最初的 38/25 帧）不显示；程序从演示模式开始。

## 下一步
- DAC 上的声音（平均约 26 000，`-stress` 中最多约 41 000）：把 DAC 的采样率减半，或者把 AY 能准确播放的噪声（AUDF 17 及以下）放到 AY 上。
- `ds_edge_test`：现在只在游戏读取它的地方计算（已完成；Next 的重帧没有重测）。
- 如果需要：AY 的纯音用立体声（NR $09）。
- 在真正的 Next 上运行（键盘、摇杆、DMA 声音、ROM 加载、带内存等待的速度）。
- TS-Conf：在真正的 Evo/Pentevo 上运行 SPG（有 General Sound 或 NeoGS，以及没有声卡时用 Covox）。
- Pentagon 的加速构建：让 Scorpion ZS 256 Turbo+ 达到每秒 50 个画面（它的重帧）；内存等待下稳定的速度测量（在 ATM Turbo 2+ 模型上它选错了档次）；在真正的 Pentagon 1024 SL、Scorpion、ATM 上运行。
- 48K 构建：画面更短。第 50 座桥环只有约 4 行余量（PNRING），所以按 8 行展开河流循环（每幅画面约 2 500 个时钟，约 500 字节）、各行代码连成链（`LD SP,nn` / `JP` 到下一行的代码：约 6 000–7 000，约 750 字节和一张表）以及预先做好每对行的计划（约 4 000，150–300 字节）都需要先找到内存（更短的行代码、更多空闲片段）；与 128K 共用一盘磁带。
- Pentagon：在真正的 Pentagon 和真正的 128K 上运行；仍然丢失的帧（第 1-20 座桥的 24 条路线：Pentagon 上 173，128K 上 603：在切换到 3 帧周期之前放不下的 2 帧周期；按速度在失败之前就切换到 3 帧周期：每周期 4 行）；128K 上的接缝（画面被它自己写屏幕拖慢）。
