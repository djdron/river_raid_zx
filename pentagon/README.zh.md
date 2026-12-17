# Pentagon 128 版 River Raid

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | 中文 | [日本語](README.ja.md)

Pentagon 128 移植版：3.5 MHz Z80、128K、一个 AY、TR-DOS。它自己的文件、Makefile 和构建在
`src/pentagon/` 中。游戏本身（逻辑、显示、河流生成器、面板字符、声音驱动）与 ZX Spectrum Next
和 TS-Conf 移植版共用 `src/` 中的代码（[主页](../README.zh.md)），以 Pentagon 的方式显示：在普通的
Spectrum 屏幕上，彩色（用属性）或黑白。50 Hz：机器的帧。

一张磁盘，`river_raid.scl`（TR-DOS）：`RUN "RIVERRAI"`。程序会自己找到你的卡带：A 或 B 驱动器上的
`RIVERRAI.D` 文件（见下文）。

一盘磁带 `river_raid.tap`，用于 ZX Spectrum 128K 和 +2（128 菜单中的 Tape Loader）：同一个程序，
启动时按帧长认出机器，并按它的电子束绘制画面。卡带作为 CODE 文件放在磁带上游戏之后
（`tools/rom2tap.py` 追加它；`tools/rom2trd.py` 把它放到磁盘上）。

实现方式和发现的结论（附数据）：[NOTES.zh.md](NOTES.zh.md)。逐个例程的源代码说明：
[CODE.zh.md](CODE.zh.md)。游戏在所有机器上如何运作（面向所有人）：
[docs/HOW_IT_WORKS.zh.md](../docs/HOW_IT_WORKS.zh.md)。

- 画面：一个屏幕（A）。彩色和黑白下的点相同：河岸少量的点（按其色调），边缘隔一点画一点，水面
  空白。彩色时（C 切换；程序启动时为彩色）由属性给出纸色：河岸格子为绿色，有水的格子为青色，桥上
  的路为白色，墨色为黑；不用 BRIGHT；河流最上面 16 行保持黑色。河流宽 240 点（Atari 的 160 个颜色
  时钟宽 1.5 倍：一个时钟 2 点，下一个 1 点）、高 160 行；下面是 32 行面板。每 2 个游戏帧一幅画面，每秒 25 幅；2 帧放不下时每 3 帧一幅（每秒 16.7 幅）：游戏保持 Atari 的速度。
  比 3.5 MHz 快时（Pentagon 1024 的 7 MHz 加速、ZX Evolution 的 14 MHz）每帧一幅画面，每秒 50 幅；1 帧放不下时每 2 帧一幅。
- 没有第二个屏幕：每幅画面都直接画在正在显示的屏幕上，紧跟在光束之后（一行只在光束读过之后写，并
  且在光束一帧之后再读它之前写完），中断关闭：先是颜色行，然后是河流行，然后是精灵。没有撕裂，没有
  闪烁。
- 河流：每一行在游戏生成它时，一次性变成写出它 30 个字节的代码（`LD DE,nn` / `PUSH DE`，黑色用
  `PUSH BC`）；这些代码放在 bank 6 的环形缓冲中。一幅画面就是 160 段这样的代码，每个屏幕行一段。颜色
  行（每 8 行一行）也是同样的代码。
- 物体、飞机、它的子弹、坦克和导弹用 OR 叠加在河流上（喷气机用 XOR，坦克用掩码：在任何图案上都看得
  见）。它们的图像在启动时生成，已经拉宽并向右移动 0-7 点（bank 7、3 和 4），逐行绘制，从左到右和
  从右到左交替。油库和飞机总用较粗的版本，热气球两侧的绳子都是细的，子弹总是 2 点宽，桥用抖动图案
  （比路暗）而不是黑色。
- 装饰（房屋、道路、山）直接在河流行的图像里。
- 面板：分数、油量表及其指针、生命和桥，3 行字符，变化时才写。没有滚动文字和彩虹标志。
- 声音：全部在 AY 上。纯音（出发信号、引擎、射击、导弹）和其他机器一样；POKEY 的噪声（引擎的轰鸣、
  坠毁、爆炸、炮弹爆裂）用 AY 的噪声通过一个低音来发出，直升机的导弹嗡嗡作响（音和噪声）。同一段代码
  也负责 TS-Conf 和 Next 在 3.5 MHz 下的声音。
- 操作：Q A O P，空格或 M 开火，Enter START，G SELECT，H 暂停，C 彩色或黑白，T 在边框上显示帧的
  工作；Kempston 摇杆（端口 $1F）。

在 Xpeccy+ 的 Pentagon 和 ZX Spectrum 128K 上的速度，彩色（每秒游戏帧数，Atari 为 50；每秒画面数，满为
25；前两行包含启动时间；虚拟玩家不会坠毁）：

| 运行 | Pentagon：游戏 | 画面 | 128K：游戏 | 画面 |
|---|---|---|---|---|
| 演示模式，3 000 帧 | 47.5 | 24.8 | 47.3 | 24.9 |
| 全速、一直开火、从开始（`-stress`），3 000 帧 | 47.5 | 24.7 | 47.3 | 24.7 |
| 虚拟玩家从第 1 座桥起，9 000 帧 | 49.1 | 24.9 | 49.0 | 24.6 |
| 虚拟玩家从第 5 座桥起，15 000 帧 | 49.4 | 24.7 | 49.3 | 24.1 |
| 虚拟玩家从第 80 座桥起，30 000 帧 | 49.6 | 23.1 | 49.5 | 21.4 |
| `-stress` 从第 80 座桥起，30 000 帧 | 49.3 | 19.5 | 49.5 | 17.6 |

一幅画面的工作放不进 2 帧时，只要工作仍然繁重，后面的周期每个用 3 帧：游戏保持 Atari 的速度，只是画的画面
少了。第 1-20 座桥的 24 条路线（虚拟玩家的种子 1-24，每条 18 500 帧）：Pentagon 上 220 211 个周期中 3 828 个
为 3 帧，总共丢失 173 个游戏帧；128K 上为 13 240 和 603。一个周期的工作中，河流行的代码占四分之一（约 37 000
个周期），画精灵约 13 400。

7 MHz 下（Xpeccy+ 的 Pentagon 打开加速，`PNTURBO=2`），各 3 000 帧，每秒画面数（满分 50）：演示模式 50.0；虚拟玩家从第 1 座桥起 49.8，从第 20 座桥起 49.3；`-stress` 从第 20 座桥起 49.2，从第 50 座桥起 47.8；游戏全都是 48.6（计入启动时间）。14 MHz 下（`PNTURBO=4`）这些运行全是 50.0，从第 50 座桥起的 `-stress` 也是（虚拟玩家 49.8–49.9：每次重置用一帧测速）；游戏 49.1–49.3。每幅画面都在光束之后，128K 上也是。处理器速度在启动时测量，每次重置（坠毁、新游戏）再测一次，2 帧的循环（14 MHz 下为 1 帧）接连迟到时也测，7 MHz 下 1 帧的循环比它的帧还长时也测：加速调低或从 7 调到 14 几帧内就能发现，从 3.5 MHz 打开加速则在下一次坠毁时发现。在 Xpeccy+ 的 Scorpion ZS 256 Turbo+ 上 7 MHz 下（`PNMACHINE=SCORPTP`）这些运行全是 49.4–50.0。

内存：$4000 为屏幕 A、变量和栈；$6000 为 Atari 的 RAM（$0000-$1FFF），移植版的表放在它的空隙里；
$8000 为程序（bank 2；启动不需要的代码在启动结束时复制到启动代码之上，精灵绘制在 $A000，卡带在
$A000-$BFFF，从 $B48D 起使用它的数据）；$C000 处是游戏（bank 0）、河流行和颜色行的代码（bank 6）、
精灵图像（bank 7 和 3）、坦克的帧和启动时复制的代码（bank 4）、装饰（bank 1）。

这些命令在 `src/pentagon/` 中运行（在顶层：`make -C src/pentagon …`；`make deps` 在根目录）：

    make            build/river_raid.scl：TR-DOS 磁盘映像上的游戏（RUN "RIVERRAI"），不含卡带
    make trd-rom    build/river_raid_rom.trd：同样，但磁盘上带有你的 ROM（RIVERRAI.D）：
                    只属于你，请勿分发
    make check      在 Xpeccy+ 的 Pentagon 上运行测试构建，每帧之后与 C++ 移植版比较
                    （FRAMES=... 帧数，默认 3000），然后用你的 ROM 引导磁盘（Xpeccy+ 的
                    Pentagon ROM 和 TR-DOS 5.04T）
    make tap        build/river_raid.tap：磁带上的游戏（ZX Spectrum 128K、+2），不含卡带
    make tap-rom    build/river_raid_rom.tap：同上，带上你的 ROM：只供你自己用
    make check128   在 Xpeccy+ 的 ZX Spectrum 128K 上运行测试构建并与 C++ 移植比较，然后在那里
                    播放带你 ROM 的磁带（它的 128K ROM）

.scl 也在 GitHub 上构建（workflow `build`：它的 artifact）。卡带：把 River_Raid.rom（8192 字节）以
`RIVERRAI.D` 文件名放到 A 或 B 驱动器的磁盘上（名字和类型大小写均可；`make trd-rom` 会这样做）。
没有它时会显示一条消息（"Put the cartridge file River_Raid.rom onto disk A or B as RIVERRAI.D"），
按键后重新查找驱动器。在第一幅画面之前屏幕是黑的。

`build/tools/pncheck` 也能玩：`-bot N`（虚拟玩家）、`-stress`、`-start N`；PNBRIDGE=n（每局从第 n
座桥开始）、PNGHOST=1（飞机不会坠毁）、NXGAME=n；PNPROF、PNSLOW、PNOVER=file（时间花在哪里：
`tools/slow.py`、`tools/over.py`）、PNCYC=file（每个循环的帧数和工作量：`tools/cycles.py` 逐个循环
比较两个构建）、PNBEAM=file（每幅画面相对光束的写入：`tools/beam.py`）、PNCOLOUR=n（每 n 帧在彩色和
黑白之间切换）、PNLINES=file、PNWAV/PNWAVCPP=file（AY 和 C++ 移植版的声音，用来听）、PNSPR（结束
时的精灵条目）。`pncheck -trd disk build frames out.ppm` 引导一张磁盘。`PNMACHINE=ZX128` 让这一切在 128K 上运行；`pncheck -tap 磁带 构建 帧数 out.ppm` 在那里播放磁带。

PNTURBO=2：打开加速（处理器快一倍，帧不变）；PNTURBOAT=f:m：在游戏第 f 帧切换到 m，程序看到的速度和循环一变就打印出来。PNMACHINE=P1024 或 SCORPTP：Xpeccy+ 的 Pentagon 1024 SL 或 Scorpion ZS 256 Turbo+，加速用主板自己的（重置后打开）。

PNOVLO/PNOVHI（PNOVER 中更多画面），PNPHASE=1（PNOVER 的周期还按循环的各部分拆开），PNSPRB=1、PNSND=1、PNSKIP=1（跳过某项工作最多能省多少：空字节上的精灵字节，POKEY 不变时的 AY，屏幕上已有的字）；`tools/routes.sh`（FRAMES=n）用虚拟玩家的种子 1-27 从第 1 座桥开始玩，统计全部的慢画面。
