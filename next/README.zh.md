# River Raid：ZX Spectrum Next 移植

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | 中文 | [日本語](README.ja.md)

[River Raid：现代 ZX Spectrum 移植](../README.zh.md)的一部分；另一个移植：[TS-Conf](../tsconf/README.zh.md)。许可证：[README.zh.md](../README.zh.md#许可证)。

River Raid（Activision，Atari 8 位机，1983，作者 Carol Shaw）到 ZX Spectrum Next 的移植，基于 [djdron/river_raid](https://github.com/djdron/river_raid) 中的 C++ 移植：它弄清了原版如何完成每一件事，并与原版逐帧核对。

非官方的爱好者项目，用于学习目的，与 Activision 和 Microsoft 无关。项目中不包含游戏本身：程序在运行时读取你自己的卡带映像。

它在 Next 上如何工作（面向所有人）：[docs/HOW_IT_WORKS.zh.md](../docs/HOW_IT_WORKS.zh.md)。接手工作：[HANDOFF.zh.md](../HANDOFF.zh.md)；具体做法和数据：[NOTES.zh.md](NOTES.zh.md)；逐个例程的汇编源码：[CODE.zh.md](CODE.zh.md)。

## 状态

游戏完整，带声音。启动时运行演示模式（attract mode）；START 开始游戏：飞机飞行、转向、加速和减速、开火、消耗燃料并在补给站上空加油；敌人、桥和补给站会爆炸并得分；坦克向飞机开炮，直升机发射导弹；坠毁、从上一座桥出发的新飞机、每 10 000 分奖励一架飞机、游戏结束和最高分；SELECT 切换游戏（1-8：四个起始桥，单人或双人轮流），任意键暂停。河流下方是面板（得分、游戏编号、燃料表、生命、最高分或另一位玩家的得分、桥）以及带彩虹标志的滚动字幕，不在游戏时它滚动显示制作人员名单。每一帧都做原版所做的事（游戏逻辑、河流生成器，以及显示列表中断所显示的内容和它读取的碰撞，不运行它而直接算出），并与 C++ 移植逐帧核对。

声音：原版的声音驱动每帧设置 POKEY 的四个声道（与 C++ 移植核对）；POKEY 本身由软件仿真，它的输出写进一个采样环，由 zxnDMA 自行送往 DAC（每秒 15 909 个）。还没在真正的 Next 上听过：在 Xpeccy+ 的内核上能播放，检查程序会把它写成 WAV（`-wav`）。在 Xpeccy+ 中把 DAC 和 PSG 的音量设为 100（默认 80）：DAC 播放噪声，PSG（AY）播放纯音。

PAL 或 NTSC：程序以 PAL 版 Atari 启动（Next 为 50 Hz），CAPS + 1 切换到 NTSC 版（60 Hz）并可切回，就像重新开机一样。它们的差别与原版相同：NTSC 游戏快 17%（每秒 60 帧而不是 50 帧），面板和滚动字幕位置更高，坠毁后清理内存需要 13 帧而不是 8 帧，PAL 上从 $2F 级起补给站略少，等等（C++ 移植的 PAL 和 NTSC 变体）。

速度：在 28 MHz 下，一帧的工作（从画面上屏到下一帧做好，除了等待都算）在游戏开始时平均约占 50 Hz 帧的 14%，最重的场景（所有敌人位置都被占满、全速、一直开火，从第 80 座桥开始）最多约 30%；PAL 和 NTSC 下都没有迟到的帧。所以它在 14 MHz 下也能运行：即使最重的帧也只占 50 Hz 帧的约 50%、60 Hz 帧的约 58%。其中声音约 22 000 个周期（一帧的 4%），有爆炸和直升机导弹时最多约 51 000；它在画面上屏后立即为这个画面生成。

## 运行

把 `build/river_raid.nex` 和你的 `River_Raid.rom`（卡带映像：8192 字节，无文件头，与 C++ 移植所用的相同）放在 Next 的 SD 卡的同一个文件夹中，在 Browser 中打开 .nex。没有 ROM（或文件不是这个卡带）时会显示一条消息，请把它放到 .nex 所在的文件夹，按任意键后程序会再找一次。ROM 先按长文件名查找，再按短文件名 `RIVER_~1.ROM` 查找。

| | 键盘 | 摇杆 |
|---|---|---|
| 飞行 | Q A O P | Kempston 1（双人游戏中的第二位玩家：Kempston 2，或同一个） |
| 开火 | 空格或 M | 开火 |
| START | Enter | Mega Drive 手柄的 START |
| SELECT（游戏 1-8） | G | Mega Drive 手柄的 A |
| 暂停 | H（按下并松开；再按一次继续） | |
| PAL / NTSC | CAPS + 1（重新开始） | |
| 声音关 / 开 | CAPS + 2 | |
| 颜色：NTSC 或 PAL，Altirra 或 atari800 模型，与 C++ 移植版的 C 和 V 相同（启动时为 PAL 和 Altirra） | C、V | |
| 28、14、7、3.5 MHz 轮换（只要跟得上，游戏速度不变：7 MHz 和 3.5 MHz 下只有启动时的几帧迟到；3.5 MHz 下 DAC 的采样停止，全部声音在第一个 AY 上播放，与 Pentagon 相同） | CAPS + 3 | |
| 在边框上显示一帧的工作，每部分一种颜色：橙色 apply，灰色 prepare（以及复位期间的 clear_layer2_page），红色 display，黄色 build_sprites，蓝色 main_loop，品红 push_line（一行新的河流，在 main_loop 内），白色 vbi，青色 pokey_frame，黑色为剩余时间 | T（开 / 关） | |

游戏 1-8 与 Atari 上相同：从第 1、5、20 或 50 座桥开始，奇数为单人，偶数为双人（轮流进行；键盘为两人操控）。

POKEY 的计数器决定哪个敌人何时苏醒，每次运行时它都从不同的值开始，和真机一样。

## 构建

这些命令在 `src/next/` 中运行（从顶层：`make -C src/next …`）；`make deps` 在顶层运行，顶层的 `make` 构建两个移植。

```
make deps    # 把 sjasmplus、C++ 移植和 Xpeccy+ 取到 deps/（需要 git、C/C++ 编译器、make、cmake、zlib）
make         # build/river_raid.nex
```

单独 `make` 只需要 sjasmplus（装在别处时用 `make SJASMPLUS=...`）。`palette.inc`, `palettes.inc`（C++ 移植的调色板模型）、`src/random.inc`、`src/font.inc` 和 `src/poly.inc`（POKEY 的噪声）由 `make palette` 生成。

## 检查

```
make check     # FRAMES=... 帧（默认 3000）；你的 ROM 放在 rom/River_Raid.rom
make profile   # 一帧的时间花在哪里（FRAMES 之后的那一帧）
```

`make check-original` 把程序与原版卡带本身进行比较，就像当初比较 C++ 移植那样：`rr_oracle`（来自 C++ 移植的仓库，由这个目标构建：在 libatari800 上运行的原版，需要 git、C 编译器、make、autoconf、automake）记录原版的运行（每帧之后它的 RAM、它的游戏逻辑从 RANDOM 读到的值、输入），而 `nxcheck -oracle DIR` 用同样的输入和同样的 RANDOM 值运行程序，并在每帧之后把它的 RAM 与原版的比较（`Game::diffWithRam`：河流生成器、物体、游戏状态、碰撞、player-missile 内存、屏幕的最上一行），出现差异后从原版的状态继续。八次运行，37 000 帧：演示模式、一局机器人游戏直到游戏结束并重新开始、一局双人游戏、飞行、加油、NTSC 和 PAL。结果相同，只是两次 NTSC 运行中游戏结束的那一帧不同：在那里原版把帧计数器设在它的 VBI 之前或之后，取决于那一帧的工作用了多久（C++ 移植以及程序取较常见的情况）。

`make check` 在 PAL 和 NTSC 上运行它（`-pal`、`-ntsc`；`-switch N`：在第 N 帧之前按 CAPS + 1）。`tools/nxcheck` 在 [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) 的 ZX Spectrum Next 核心上无窗口地运行程序，并在旁边运行 C++ 移植（`rr::Game::frame`，使用同样的 POKEY 计数器和同样的操作）。操作来自一个虚构的玩家：它在演示模式中等待，有时选择另一局游戏，按 START，飞向水的中间，躲开前面的敌人，燃料不足时飞过油库，开火，不时暂停（`-bot N` 换别的选择，`-stress` 全速且一直开火，`-seed N` 换别的 POKEY 计数器，`-attract` 不要玩家）。每帧之后它比较河流生成器的状态（`RiverGen::diffWithRam`）、游戏状态（包括滚动字幕的）、最高分和面板的字符、Layer 2 中每个河流行对照 C++ 移植该行的河岸、每行的河岸条目对照 C++ 移植的 `lineBank`、Copper 的内存对照它的列表，以及每一帧的完整画面逐像素比较：河流、精灵、面板和滚动字幕（`Game::drawRiver` 和 `drawStatusBar`，用 Next 的颜色，Next 两帧之后显示的那一帧）。它还报告玩了什么以及各帧花了多少时间。4 x 40 000 帧、不同的玩家（游戏 1-8，约 70 局、300 次坠毁）结果相同。破坏了什么的改动会显示第一个不同的帧和字段。

## 工作原理

| Z80 | 8K 页 | 内容 |
|---|---|---|
| $0000-$3FFF | 30, 31 | Atari 的 RAM：游戏状态在原版的地址上，碰撞的表（$0A00、$1100–$1FFF；player-missile 内存和屏幕内存都不写）；转储与原版和 C++ 移植逐字节比较 |
| $4000-$5FFF | 18-27 | Layer 2 的窗口 |
| $6000-$7FFF | 12 | 精灵列表、表、Copper 的列表、每个河流行的数字 |
| $8000-$9FFF | 4 | 程序：帧、河流生成器、游戏主循环 |
| $A000-$BFFF | 5 | 卡带映像，在它自己的地址上：表在原版读取它们的地方读取 |
| $C000-$DFFF | 6 | 程序：游戏、显示、精灵、面板 |
| ($6000-$7FFF) | 7 | 仅在启动时：字符集、图块、燃料指针和标志的精灵 |
| $E000-$FFFF | 1 | 缓冲区、表和栈 |

每一帧（`river_raid.asm`）：

1. `src/game.asm`，`prepare`：移出屏幕下方的坦克和它的炮弹，炮弹的颜色，把生命、桥和得分写进面板字符（`Game::prepare`）。Next 不写 player-missile 内存：精灵的图像和碰撞的行都来自 ROM 中的形状。
2. `src/display_simple.asm`、`src/display_hits.asm`：DLI 的工作，但没有 DLI（`Game::collide`，C++ 移植唯一的显示方式）。每个物体位于它槽位的高度，按河流裁剪；它的两个精灵写在它槽位的位置（`ds_obj`）。游戏读取的碰撞是简单的几何：先是矩形（对照每行水的空隙、彼此之间），然后是点，在任何相碰的地方。原版按窗口、一个物体一个物体地读取它们：0.01–0.25% 的帧判定不同，是早一帧的接触。
3. `sprites.asm`：Atari 显示的东西变成 Next 的硬件。精灵列表始终是同样的精灵，每个在自己的位置：装饰（房子、道路、山：每个 6 个，一个锚点和 5 个相对于它的）、物体（每个槽位 2 个）、飞机、它的子弹、坦克、导弹、炮弹；隐藏的不可见。每个物体（player 3，它的颜色每行都变）是一个做好的精灵，各行是它们的颜色，按种类、类型和镜像选取。所有画面都是启动时从 ROM 中的形状做好一次的 4 位图案（`obj_pics.asm`），所以一帧只写精灵的属性（一个 Atari 像素是两个精灵像素；双倍和四倍宽度是精灵的缩放）。河岸的颜色在桥旁边改变：每个新行的河岸用它的颜色在 Layer 2 调色板中的条目来画。
4. `src/play.asm`，`main_loop`：主循环（`Game::mainLoop`）：操作（键盘和摇杆，按 Atari 的方式读取）、暂停、每 16 帧由 POKEY 的 RANDOM 唤醒一个敌人、坦克、物体、飞机（燃料、转向、速度、子弹、撞到了什么）、导弹、炮弹、START 和 SELECT、新游戏、坠毁和新飞机，以及按速度生成并写入 Layer 2 的河流行（`src/river_gen.asm`，逐行对应 `river_gen.cpp`）。原版在坠毁或 START 后清理内存（13 帧）期间，只运行显示和 VBI，Layer 2 每帧清理两页，从复位的第二帧开始，清理期间被隐藏（它的裁剪窗口只保留面板的行）：河流立刻变黑，与 C++ 移植一样，没有横扫屏幕的条带。
5. `src/game.asm`，`vbi`：声音驱动（`src/sound.asm`：POKEY 的寄存器）、帧计数器、下一帧的颜色（桥被击中时水面闪红）、POKEY 计数器前进一帧（一个矩阵，`src/random.inc`）。
6. 在滚动字幕下方（光栅行 208）新画面生效：Layer 2 的卷动和颜色、精灵属性、面板和滚动字幕、Copper 的列表。紧接着 `pokey_frame`（`sound_frame.asm`）为 DMA 生成这一帧 POKEY 输出的采样，并把它的音调交给 AY。

面板和滚动字幕使用 tilemap（40 x 32，8x8 图块，每像素 4 位）：Atari 的每个字符（8x8，每像素一个色钟）是两个图块，在启动时由游戏开机时构建的字符集生成（OS 字体的字母和数字、卡带自己的符号）；只写入发生变化的字符。Copper 把 tilemap 移到每一行字符；滚动字幕是它那一行地图中的一个环，用 X 卷动横向移动，两侧边缘都能看到的那半个字符在右侧被 tilemap 的裁剪窗口切掉，并由一个精灵在那里显示。面板的灰色来自 Layer 2（Copper 在面板的行上把它的颜色变成灰色），所以燃料指针（一个精灵）在它上面、在字符下面，与 Atari 上一样。标志由五个精灵组成。

Layer 2（320x256，256 色）保存 playfield 的 2 位颜色索引；显示一行 192 个色钟中的 160 个（从第 20 个开始；水面从不更靠近边缘），每个色钟两个点，所以比例与 Atari 相差不到 2%。颜色是 C++ 移植的 PAL 颜色（Altirra 的模型），作为 Next 的 8 位调色板项。 C 和 V 切换到 NTSC 的颜色和 atari800 的模型，与 C++ 移植版相同。飞机等待或河流重新铺满时，面板上玩家的字符会闪烁，与 Atari 相同（面板的颜色每帧设置）。
