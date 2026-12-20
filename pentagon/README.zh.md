# Pentagon 128 版 River Raid

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | 中文 | [日本語](README.ja.md)

Pentagon 128 移植版：3.5 MHz Z80、128K、一个 AY、TR-DOS。它自己的文件、Makefile 和构建在
`src/pentagon/` 中。游戏本身（逻辑、显示、河流生成器、面板字符、声音驱动）与 ZX Spectrum Next
和 TS-Conf 移植版共用 `src/` 中的代码（[主页](../README.zh.md)），以 Pentagon 的方式显示：在普通的
Spectrum 屏幕上，彩色（用属性）或黑白。50 Hz：机器的帧。

有两个构建：128K 构建（3.5 MHz：Pentagon 128、ZX Spectrum 128K 和 +2）把画面画进唯一的屏幕，紧跟在光束之后；
加速构建（7 或 14 MHz：Pentagon 1024 SL、Scorpion ZS 256 Turbo+、ZX Evolution）画进未显示的屏幕，从下一个 INT
起显示它，每帧一幅画面（见下文）。两者都在磁盘和磁带上：启动时的速度测试加载合适的那个。请在加载前打开加速。

一张磁盘，`river_raid.scl`（TR-DOS）：`RUN "RIVERRAI"`。BASIC 加载 `RIVERRAS`（速度测试：在 $8000 处计数一帧），
然后在 7 MHz 及以上加载 `RIVERRAT`（加速构建），否则加载 `RIVERRAI`（128K 构建）。程序会自己找到你的卡带：
A 或 B 驱动器上的 `RIVERRAI.D` 文件（见下文）。

一盘磁带 `river_raid.tap`，用于 ZX Spectrum 128K 和 +2（128 菜单中的 Tape Loader）以及加速机器：先是速度测试，
然后是 128K 构建，然后是加速构建，在 7 MHz 及以上时加载在 128K 构建之上（模拟器的快速加载，或打开加速加载的
主板）；在 3.5 MHz 时 128K 构建跳过加速构建的数据块（在真正的 128K 上多约 100 秒磁带）。128K 构建启动时按帧长
认出机器，并按它的电子束绘制画面。卡带作为 CODE 文件放在磁带上游戏之后（`tools/rom2tap.py` 追加它；
`tools/rom2trd.py` 把它放到磁盘上）。

第三个构建，面向 ZX Spectrum 48K，正在进行中（在 `z48` 分支上）：`river_raid48.tap`（`make tap48`），目前是黑白的、
没有声音。用 `LOAD ""` 加载，它会像 128K 构建一样，从它之后的磁带上要卡带。没有换 bank、只有一个屏幕，它每次都从河流
各行画面的环形缓冲重新画整幅画面，一直往下画到每个精灵，紧接着画这个精灵，跟在光束之后；一幅画面比一帧长，所以底部的
行常常晚一帧显示（那里会闪烁），游戏每秒约 35–40 帧（见下文；[NOTES.zh.md](NOTES.zh.md)，*ZX Spectrum 48K 构建*）。

实现方式和发现的结论（附数据）：[NOTES.zh.md](NOTES.zh.md)。逐个例程的源代码说明：
[CODE.zh.md](CODE.zh.md)。游戏在所有机器上如何运作（面向所有人）：
[docs/HOW_IT_WORKS.zh.md](../docs/HOW_IT_WORKS.zh.md)。

- 画面：彩色和黑白下的点相同：河岸少量的点（按其色调），边缘隔一点画一点，水面空白。彩色时（C 切换；
  程序启动时为彩色）由属性给出纸色：河岸格子为绿色，有水的格子为青色，桥上的路为白色，墨色为黑；不用
  BRIGHT；河流最上面 16 行保持黑色。河流宽 240 点（Atari 的 160 个颜色时钟宽 1.5 倍：一个时钟 2 点，下一个
  1 点）、高 160 行；下面是 32 行面板。每 2 个游戏帧一幅画面，每秒 25 幅；2 帧放不下时每 3 帧一幅（每秒
  16.7 幅）：游戏保持 Atari 的速度。加速构建：每帧一幅画面，每秒 50 幅（迟到的一幅晚一帧显示，
  下一幅不画）。
- 128K 构建没有第二个屏幕：每幅画面都直接画在正在显示的屏幕上，紧跟在光束之后（一行只在光束读过之后写，
  并且在光束一帧之后再读它之前写完），中断关闭：先是颜色行，然后是河流行，然后是精灵。没有撕裂，没有闪烁。
- 加速构建有两个：画面画进未显示的那个（显示 A 时为屏幕 B，即 bank 7，然后是 A），顺序相同，在周期中最先画、INT
  一到就画、中断关闭，从下一个 INT 起显示；不必等待光束。面板画在 A 中，按变化了的字符复制到 B。
- 河流：每一行在游戏生成它时，一次性变成写出它 30 个字节的代码（`LD DE,nn` / `PUSH DE`，黑色用
  `PUSH BC`）；这些代码放在环形缓冲中（bank 6；加速构建放在 $8000 页，无论 $C000 处是哪个屏幕都看得见）。
  一幅画面就是 160 段这样的代码，每个屏幕行一段。颜色行（每 8 行一行）也是同样的代码。
- 物体、飞机、它的子弹、坦克和导弹用 OR 叠加在河流上（喷气机用 XOR，坦克用掩码：在任何图案上都看得
  见）。它们的图像在启动时拉宽生成；128K 构建还把它们预先向右移动 0-7 点（bank 7、3 和 4），逐行绘制，
  从左到右和从右到左交替；加速构建把它们不移动地放在 bank 7 中屏幕 B 旁边，绘制时再移动每一行（在寄存器里，
  用 `POP` 读取），不画到屏幕边缘以外。油库和飞机总用较粗的版本，热气球两侧的绳子都是细的，子弹总是 2 点宽，
  桥用抖动图案（比路暗）而不是黑色。
- 装饰（房屋、道路、山）直接在河流行的图像里。
- 面板：分数、油量表及其指针、生命和桥，3 行字符，变化时才写。没有滚动文字和彩虹标志。
- 声音：全部在 AY 上。纯音（出发信号、引擎、射击、导弹）和其他机器一样；POKEY 的噪声（引擎的轰鸣、
  坠毁、爆炸、炮弹爆裂）用 AY 的噪声通过一个低音来发出，直升机的导弹嗡嗡作响（音和噪声）。同一段代码
  也负责 TS-Conf 和 Next 在 3.5 MHz 下的声音。
- 操作：Q A O P，空格或 M 开火，Enter START，G SELECT，H 暂停，C 彩色或黑白，T 在边框上显示帧的
  工作；Kempston 摇杆（端口 $1F）。

128K 构建在 Xpeccy+ 的 Pentagon 和 ZX Spectrum 128K 上的速度，彩色（每秒游戏帧数，Atari 为 50；每秒画面数，
满为 25；前两行包含启动时间；虚拟玩家不会坠毁）：

| 运行 | Pentagon：游戏 | 画面 | 128K：游戏 | 画面 |
|---|---|---|---|---|
| 演示模式，3 000 帧 | 47.5 | 24.8 | 47.3 | 24.9 |
| 全速、一直开火、从开始（`-stress`），3 000 帧 | 47.4 | 24.7 | 47.1 | 24.1 |
| 虚拟玩家从第 1 座桥起，9 000 帧 | 49.1 | 24.8 | 49.0 | 24.6 |
| 虚拟玩家从第 5 座桥起，15 000 帧 | 49.4 | 24.7 | 49.3 | 23.9 |
| 虚拟玩家从第 80 座桥起，30 000 帧 | 49.6 | 23.1 | 49.5 | 21.1 |
| `-stress` 从第 80 座桥起，30 000 帧 | 49.3 | 19.5 | 49.5 | 17.6 |

一幅画面的工作放不进 2 帧时，只要工作仍然繁重，后面的周期每个用 3 帧：游戏保持 Atari 的速度，只是画的画面
少了。第 1-20 座桥的 24 条路线（虚拟玩家的种子 1-24，每条 18 500 帧）：Pentagon 上 220 211 个周期中 3 828 个
为 3 帧，总共丢失 173 个游戏帧；128K 上为 13 240 和 603。一个周期的工作中，河流行的代码占四分之一（约 37 000
个周期），画精灵约 13 400。

加速构建（每秒画面数，满为 50；虚拟玩家不会坠毁；各 3 000 帧，游戏计入启动时间为 49.1–49.5；从第 80 座桥起
20 000 帧）：

| 运行 | Pentagon 1024 SL，7 MHz | 14 MHz | Scorpion ZS 256 Turbo+，7 MHz |
|---|---|---|---|
| 演示模式 | 50.0 | 50.0 | 50.0 |
| 虚拟玩家从第 1 座桥起 | 50.0 | 50.0 | 50.0 |
| 虚拟玩家从第 20 座桥起 | 50.0 | 50.0 | 50.0 |
| `-stress` 从第 20 座桥起 | 50.0 | 50.0 | 50.0 |
| `-stress` 从第 50 座桥起 | 50.0 | 50.0 | 48.1 |
| 虚拟玩家从第 80 座桥起 | 50.0 | 50.0 | 49.0 |

在 7 MHz 的 Pentagon 1024 SL 上没有一个周期迟到：一帧的工作平均约 82 000–107 000 周期（共 143 360），从第 80 座桥起
全速 60 000 帧（到第 136 座桥）中最重的一帧为 139 700。Scorpion 的加速在光束扫过屏幕时每次访问 RAM 都要等待（它的
PLD：见下文），因此那里的工作多约 12%，最重的帧放不下：从第 80 座桥起 20 000 帧中有 157 个 1 帧周期迟到。迟到
周期的画面晚一帧显示，下一个周期不画画面，所以游戏保持速度：从第 80 座桥起每秒 49.8 个游戏帧，从第 50 座桥起的
`-stress` 中 48.9（计入启动时间；以前是 44.6，那时迟到的 INT 在绘制精灵时到来而丢失）。

48K 构建（进行中）在 Xpeccy+ 的 ZX Spectrum 48K 上（虚拟玩家不会坠毁，从头开始的那次除外；撕裂的画面：底部的行
晚一帧显示）：

| 运行 | 游戏 | 画面 | 撕裂 | 从第几行起（平均） |
|---|---|---|---|---|
| 演示模式，3 000 帧 | 39.2 | 15.7 | 74% | 140 |
| 虚拟玩家从第 1 座桥起，9 000 帧 | 35.8 | 15.1 | 97% | 135 |
| `-stress` 从头开始，20 000 帧 | 40.8 | 16.6 | 63% | 141 |
| 虚拟玩家从第 80 座桥起，20 000 帧 | 34.7 | 14.7 | 99% | 121 |
| `-stress` 从第 50 座桥起，20 000 帧 | 35.1 | 12.9 | 97% | 120 |

那里一幅画面约 101 000–120 000 个周期（河流的 160 行每行约 556，精灵约 13 000–29 000），一帧是 69 888：画面在关中断时画，
所以其中的 INT 会丢失，游戏比 Atari 的慢。按 Pentagon 的时序，同一构建从第 80 座桥起：每秒 15.1 幅画面，游戏 34.8 帧。

处理器速度在启动时测量，每次重置（坠毁、新游戏）再测一次，2 帧的周期（14 MHz 下为 1 帧）接连迟到时也测：加速调低
或从 7 调到 14 几帧内就能发现，从 3.5 MHz 打开加速则在下一次坠毁时发现。加速构建一直使用 1 帧的周期：迟到周期的画面在
下一个 INT 显示，连续 3 次迟到则重新测速。

“7 MHz”在每台机器上并不相同：Pentagon 1024 SL（按 Xpeccy+ 的实现）加速时没有等待；Scorpion ZS 256 Turbo+（它的 PLD
`turbo.jed`，15.3）在访问 RAM 时保持 WAIT，直到视频让出内存：屏幕行上四个点中有一个，边框上两个中有一个；ATM Turbo 2+
（按 v7.10 的电路图）等待其内存的下一个周期（每 2 点一次），等几个周期由门电路的延迟决定（`PNMACHINE=ATMTP`，见下文）；
它的帧也最短，3.5 MHz 下 69 888 周期。各机器的帧：Pentagon 71 680，Scorpion Turbo+ 70 784（316 行）。

内存（128K 构建）：$4000 为屏幕 A、变量和栈；$6000 为 Atari 的 RAM（$0000-$1FFF），移植版的表放在它的空隙里；
$8000 为程序（bank 2；启动不需要的代码在启动结束时复制到启动代码之上，精灵绘制在 $A000，卡带在
$A000-$BFFF，从 $B48D 起使用它的数据）；$C000 处是游戏（bank 0）、河流行和颜色行的代码（bank 6）、
精灵图像（bank 7 和 3）、坦克的帧和启动时复制的代码（bank 4）、装饰（bank 1）。加速构建：IM 2 表在 $5B00；
河流行的环形缓冲在 $8000 页（$8A77-$B3FF），与程序并列；bank 7 为屏幕 B、精灵图像和它们的映射表、坦克的帧、
精灵绘制、颜色代码（其行的块有两份，每个屏幕一份）；bank 4 为行构建器，bank 3 为面板的代码和字符，bank 1 为装饰。
48K 构建：不换 bank（bank 5、2、0 在 $4000、$8000、$C000）；程序在 $8000 页和 bank 0 中；河流各行的画面放在 172
个 32 字节的槽里，哪里有空放哪里（$8000 页直到 $B48D 处卡带的数据，覆盖启动代码；bank 0 的末尾；$5B00；Atari RAM 中的
$6F40）；卡带在 $A000-$B48C 的 6502 代码不用，程序放在它上面。

这些命令在 `src/pentagon/` 中运行（在顶层：`make -C src/pentagon …`；`make deps` 在根目录）：

    make            build/river_raid.scl：TR-DOS 磁盘映像上的游戏（RUN "RIVERRAI"），两个构建和
                    速度测试，不含卡带；以及 make tap 的磁带
    make trd-rom    build/river_raid_rom.trd：同样，但磁盘上带有你的 ROM（RIVERRAI.D）：
                    只属于你，请勿分发
    make check      在 Xpeccy+ 的 Pentagon 上运行测试构建，每帧之后与 C++ 移植版比较
                    （FRAMES=... 帧数，默认 3000），然后用你的 ROM 引导磁盘（Xpeccy+ 的
                    Pentagon ROM 和 TR-DOS 5.04T），在 Pentagon 上和 7 MHz 的 Pentagon 1024 SL 上
                    （后者为加速构建）
    make tap        build/river_raid.tap：磁带上的游戏（ZX Spectrum 128K、+2 和加速机器），不含卡带
    make tap-rom    build/river_raid_rom.tap：同上，带上你的 ROM：只供你自己用
    make check128   在 Xpeccy+ 的 ZX Spectrum 128K 上运行测试构建并与 C++ 移植比较，然后在那里
                    播放带你 ROM 的磁带（它的 128K ROM），然后在 7 MHz 下快速加载（加速构建）
    make turbo      只构建加速构建及其测试构建（build/turbo/build）
    make check-turbo  在 7 MHz 的 Xpeccy+ Pentagon 1024 SL 和 Scorpion ZS 256 Turbo+ 上运行它
    make tap48      build/river_raid48.tap：磁带上的 48K 构建（LOAD ""），不含卡带
    make tap48-rom  build/river_raid48_rom.tap：同上，附带你的 ROM：仅供你自己使用
    make z48        48K 构建的测试构建（build/z48/build）
    make check48    在 Xpeccy+ 的 ZX Spectrum 48K 上运行它并与 C++ 移植比对，然后在那里播放带你的 ROM 的
                    48K 磁带（自动输入 LOAD ""）

.scl 也在 GitHub 上构建（workflow `build`：它的 artifact）。卡带：把 River_Raid.rom（8192 字节）以
`RIVERRAI.D` 文件名放到 A 或 B 驱动器的磁盘上（名字和类型大小写均可；`make trd-rom` 会这样做）。
没有它时会显示一条消息（"Put the cartridge file River_Raid.rom onto disk A or B as RIVERRAI.D"），
按键后重新查找驱动器。在第一幅画面之前屏幕是黑的。

`build/tools/pncheck` 也能玩：`-bot N`（虚拟玩家）、`-stress`、`-start N`；PNBRIDGE=n（每局从第 n
座桥开始）、PNGHOST=1（飞机不会坠毁）、NXGAME=n；PNPROF、PNSLOW、PNOVER=file（时间花在哪里：
`tools/slow.py`、`tools/over.py`；PNLONG=n：长于 n 帧的周期，加速构建用 1）、PNCYC=file（每个周期的帧数和
工作量：`tools/cycles.py` 逐个周期比较两个构建）、PNBEAM=file（每幅画面相对光束的写入：`tools/beam.py`）、
PNCOLOUR=n（每 n 帧在彩色和黑白之间切换）、PNLINES=file、PNWAV/PNWAVCPP=file（AY 和 C++ 移植版的声音，
用来听）、PNSPR（结束时的精灵条目）。`pncheck -trd disk build frames out.ppm` 引导一张磁盘。
`PNMACHINE=ZX128` 让这一切在 128K 上运行；`pncheck -tap 磁带 构建 帧数 out.ppm` 在那里播放磁带
（PNTAPEFLASH=1：立即加载，从一开始就打开加速）。

PNTURBO=2：打开加速（处理器快一倍，帧不变；4：14 MHz）；PNTURBOAT=f:m：在游戏第 f 帧切换到 m，程序看到的
速度和周期一变就打印出来。PNMACHINE=P1024 或 SCORPTP：Xpeccy+ 的 Pentagon 1024 SL 或 Scorpion ZS 256 Turbo+，
加速用主板自己的（重置后打开）；PNMACHINE=ATMTP：在 Pentagon 内核上模拟 ATM Turbo 2+ 的帧和加速等待
（PNATMWAIT=bv：b 为每次访问多等 0 或 1 个周期，v 为 1 时视频在屏幕行上占用四个周期中的一个；n 为不等待）。
对加速构建，pncheck 还检查每次精灵写入都在它的位置上，以及屏幕 B 显示时它的面板与 A 相同。

每帧的工作：PNFRAMES=file（每帧一行：工作量、河流行代码的周期数、画面、周期；PNCOUNT=名称@bank,...：还有
各自的调用次数），PNHEAVY=n 配合 PNFRAMEPROF=file（n 周期及以上的帧中每个地址的周期数，与其余帧分开；
PNFRAMEFROM=n 从第 n 帧起）。屏幕：PNSHOT=前缀（每 PNSHOTN 帧保存显示的屏幕），PNSHOTHASH=file（每帧它的
哈希；PNHASH31=1：不含黑色下的第 31 列），PNTAPSHOT=前缀（磁带加载期间）。

PNOVLO/PNOVHI（PNOVER 中更多画面），PNPHASE=1（PNOVER 的周期还按循环的各部分拆开），PNSPRB=1、PNSND=1、
PNSKIP=1（跳过某项工作最多能省多少：空字节上的精灵字节，POKEY 不变时的 AY，屏幕上已有的字）；
`tools/routes.sh`（FRAMES=n）用虚拟玩家的种子 1-27 从第 1 座桥开始玩，统计全部的慢画面。

48K 构建：`PNMACHINE=ZX48`（Xpeccy+ 的 ZX Spectrum 48K 核心：它的布局、$4000-$7FFF 的争用、不换 bank；配合 `-tap`
播放 48K 磁带，自动输入 `LOAD ""`）；pncheck 按画面的带检查每行的槽以及每幅画面的每一行是否与它的行一致，并按行检查光束
（撕裂的画面、撕裂的行）。PNSPAN=a,b（从 INT 到标号 a、从 a 到标号 b 的周期数），PNSPR=1（按种类统计精灵的时间、准备和
各行），PNSHOTTANK=1（只在坦克碰到物体的地方做 PNSHOT），PNBMDBG=1（第一条撕裂行的时间），PNWATCH=hex（一个字节的变化
和 PC），PNROWS=1（错误的行及其上的精灵），PNDUMP=file（结束时的 64K）。
