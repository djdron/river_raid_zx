# TS-Conf 移植版的汇编源码，逐个文件说明

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | 中文 | [日本語](CODE.ja.md)

写给想阅读 TS-Conf 移植代码或让它更快的 Z80 程序员。游戏本身（逻辑、河流生成器、物体的摆放和碰撞、声音驱动）是两个移植在 `src/`中共用的代码；[../CODE.zh.md](../CODE.zh.md) 描述了这些例程，本文只说明这里有什么不同。TS-Conf 自己的部分，在 `src/tsconf/` 中（画面、按行的河岸颜色、精灵、面板、General Sound 或 Covox 上的声音、从 SD 卡启动），在这里逐个例程描述，并给出各自的开销。概览见 [README.zh.md](README.zh.md)。

## 两台机器的比较

同一个游戏，两种显示方式。区别何在，在代码中的哪里体现：

| | ZX Spectrum Next | TS-Conf（ZX Evolution） |
|---|---|---|
| 处理器 | Z80N 28 MHz（3.5 / 7 / 14 / 28），中断关闭：轮询光栅行来定帧 | Z80 14 MHz（3.5 / 7 / 14），开启缓存；帧中断 IM 2，从一个事件移到下一个事件，沿帧向下推进 |
| Z80N 指令 | `nextreg`、`mul`、`outinb`…… | 没有：写寄存器是 `ld bc,端口 / out (c),a`；不需要 `mul` 不需要 |
| 内存 | 8K 槽（MMU，NR $50–$57） | 16K 窗口（PAGE0–PAGE3）；窗口 0 是可写 RAM（MEMCONFIG），因此 Atari 内存位于 $0000 |
| 河流 | Layer 2，320×256，8 位，按列：一行是沿列向下的 320 次写入，10 页轮换 | 16 色，320×240，一行图像 256 字节（每字节 2 点）：一行是沿行的 160 字节，一页，大部分由 DMA 填充 |
| 滚动 | NR $17，256 行的环 | GYOFFS，512 行的环（`scroll` 9 位） |
| 逐行河岸颜色 | Layer 2 的 1 和 4–10 项，只设一次；一行的河岸点用其颜色的项（`line_bank`） | 一套调色板（PALSEL 0，CRAM）的 1 和 9–15 项，只设一次；一行的河岸点用其颜色的项（`line_bank`） |
| 精灵 | 128 个 16×16 图案，4 或 8 位，缩放 ×2 ×4；一个物体每 16 行一个精灵，一个装饰 6 个精灵；列表中的位置固定 | 单一的 512×512、4 位图像内存（SGPAGE），任意大小至 64×64，不能缩放：每个图像都保存 16、32 和 64 点宽三种；一个物体就是一个精灵，一个装饰两个；SFILE 的各项固定 |
| 颜色 | NR $41 等，9 位 | 经 $E000 处的 FM 窗口访问 CRAM（`CRAM_SHADOW`）：颜色和 $E200 处的精灵列表（SFILE）就是普通的内存写入 |
| 面板和滚动字幕 | tilemap 在最上层，其 Y 和 X 滚动由 Copper 设置；滚动字幕是 tile 环 + 接缝处的一个精灵 | 图块层 1：字符是只画一次的图块（一个字符两个图块），游戏只写地图；它的 Y 从不改变（T1YOFFS 6），X 是面板的，从滚动字幕那一行起是字幕的（T1XOFFS 由帧中断设置）；滚动字幕是地图 512 点上 32 个字符的环；图块层 0 是字符下面的灰色以及河流上方和下方的黑色 |
| 声音 | POKEY 的噪声写入环形缓冲，由 zxnDMA 送到 DAC（`pokey_frame` 在主处理器上紧接 `apply` 之后运行，每帧约 22 000–34 000 个 28 MHz 时钟）；纯音在 3 片 AY 上 | 纯音在 2 片 AY 上（同样的代码，`src/ay_tones.asm`）；其余在 General Sound 自己的 Z80 上（`src/tsconf/gs/`）：主 CPU 每帧发送 8 个字节（连同驱动和 AY 约 5 000）。没有卡时用 Covox：主 CPU 把 `pokey_frame` 运行到一个环中，行中断把它送到端口 $FB（行中断每帧约 48 000 个时钟；环由 DMA 填充）。 |
| 卡带 | esxDOS：从程序目录读取 River_Raid.rom | 自带的 SD 和 FAT16/FAT32 代码：搜索整张卡（Wild Commander 不提供目录） |
| 电视制式 | 50 或 60 Hz（CAPS + 1） | 只有 50 Hz：板子的帧 |
| 清空画面 | PUSH，每帧两页 Layer 2 | DMA 填充，每帧半幅画面 |
| 工具 | `nxcheck`（Next 核心），`NXHISTALL` + `tools/prof.py` | `tscheck`（TSConf 核心），`TSHISTALL` + `src/next/tools/prof.py` |

## 数字

时间是 TSConf 内核在 14 MHz（CPU 的时钟）下的节拍数，一帧约 286 800。来自 tscheck 的直方图（`TSHISTALL=文件`，然后 `python3 src/next/tools/prof.py build/test.sym 文件 60`，除以帧数），在检查用的构建上（`-DTEST`：游戏的代码；两者都没有屏幕内存）。带 General Sound，所以噪声不花主 CPU 任何时间。两次运行：

- **A**：bot 1，从开始起 3 000 帧：工作平均每帧约 35 900，最多约 54 500；
- **B**：从第 80 座桥起 `-stress`，6 000 帧（`TSBRIDGE=80 TSGHOST=1 NXGAME=1 … -bot 1 -stress`：所有槽位占满，全速，一直开火）：平均约 58 800，最多约 77 900。

工作从 `apply` 开始（`wait_frame` 之后）到 `frame_done`：除了等待帧中断都算。下面的各部分来自直方图，它计算每条指令：`apply` 和中断也算在内。

按部分（A / B）：

| 部分 | A | B |
|---|---|---|
| 显示：物体的放置和碰撞、物体的精灵（`display`、`ds_*`、`dh_*`、`hit_*`、`obj_off`） | 15 000 | 29 400 |
| 新的河流行（`river_gen`、`render_line`、`line_done`、`push_line`） | 4 200 | 9 800 |
| 其他精灵（`build_sprites`、`pl_*`、`deco_*`、`sfile_put`） | 2 600 | 3 400 |
| `apply`、面板和中断（`apply`、`panel_frame`、`panel_draw`、`irq`、面板打印） | 5 100 | 5 200 |
| 声音（`sound_driver`、`snd_*`、`gs_*`、`ay_*`） | 4 900 | 5 200 |
| 游戏逻辑及其余（`move_objects`、`main_loop`、`random_step`、`vbi`、…） | 5 600 | 7 200 |

最耗时的例程（A / B）：

| 例程 | A | B | 文件 |
|---|---|---|---|
| `display`（自身代码） | 4 400 | 8 600 | display_simple |
| `ds_obj` | 2 400 | 5 700 | display_objs |
| `ds_edge_test` | 1 700 | 5 400 | display_simple |
| `dh_pf` | 2 100 | 4 500 | dh_pf |
| `render_line` | 1 600 | 3 800 | render |
| `move_objects` | 1 100 | 2 100 | game |
| `gs_send` + `gs_wait_c` + `gs_wait_d` | 2 200 | 2 100 | sound_gs |
| `panel_frame` | 1 600 | 1 600 | panel_ts |
| `dh_lists` | 1 400 | 1 400 | display_hits |
| `scroll_objects` | 500 | 1 100 | river_gen |
| `ay_out` | 1 300 | 1 300 | sound_ay |
| `draw_line` | 500 | 1 200 | river_gen |
| `build_sprites` | 900 | 1 000 | sprites |
| `apply`（自身代码） | 1 000 | 1 000 | river_raid |
| `pl_sprite` | 500 | 1 000 | sprites |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `dh_obj` | 300 | 800 | display_hits |
| `irq` | 800 | 800 | river_raid |
| `deco_frame` | 600 | 800 | sprites |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 800 | ay_tones |
| `obj_off` | 400 | 400 | sprites |
| `hit_setup` | 100 | 300 | display_hits |
| `sfile_put` | 300 | 300 | river_raid |
| `panel_draw` | 200 | 200 | panel_ts |

在 7 MHz（`TSSPEED=1`，每帧约 143 400 节拍）下工作是同样的指令：从第 80 座桥起 `-stress` 平均约 47 600，最多约 66 400，没有迟到；在 3.5 MHz（`TSSPEED=0`，每帧约 71 700）下 bot 1 约 28 000 / 约 43 100，从开始 `-stress` 约 27 200 / 约 42 500，3 000 帧中没有迟到；从第 80 座桥起 `-stress` 约 47 200 / 约 65 800（6 000 帧），同样没有迟到。

（`prof.py` 用地址下方最近的全局标号作为例程名。低于 $4000 的地址是 INIT_PAGE 中的启动工作：不计。）

## 代码运行时的内存

16K 窗口以及其中的页（板子的 16K 页）：

| 窗口 | 地址 | 平时 | 被谁换页 |
|---|---|---|---|
| 0 | $0000–$3FFF | 1（`ATARI_PAGE`）：位于原版地址的 Atari 内存 | 启动时：3（`INIT_PAGE`：`sprite_pics.asm`、`gs_load.asm`、`load_rom.asm` 在那里运行） |
| 1 | $4000–$7FFF | 5（`WORK_PAGE`）：$4000 空闲（`SPANS`：启动时 load_rom 的扇区缓冲），$6000 起是缓冲区（`ov_exp2/4`、`eg_*`、`bg_*`、`edge_lo/hi`、`edge2_*`、`rnd_tab`），$7D00 起是系统字体 | `render_line`：河流图像的一页（32–47）；`panel_draw`：图块地图（7）；启动时还有图块（8）和精灵的图像（24–31）；总是换回 5 |
| 2 | $8000–$BFFF | 2（`CODE_PAGE`）：代码到约 $9C35，卡带在 $A000 | — |
| 3 | $C000–$FFFF | 6（`HIGH_PAGE`）：代码到约 $DFF5，然后 $E000 起是 FM 窗口（`CRAM_SHADOW`：CRAM $E000–$E1FF，SFILE $E200–$E3FF；写入也会写到它下面的 RAM），表和变量到约 $F59A，之后是 `spans.asm`（$E000 以下已没有放代码的空间），栈，$FE00 起是 IM 2 向量 | — |

图像：河流从第 32 页起（`VID_PAGE`，16 页：512 行，每行 512 字节，每行显示 320 点），图块地图（两层）在第 7 页，图块的点（第 0 层的和面板的字符）从第 8 页起，精灵的 512×512 点在第 24–31 页（`SGPAGE`）。，Covox 上 `pk_channel` 的商在第 48–79 页（`DIV_PAGE`）INIT_PAGE 的代码到约 $0D68 为止，工作页的缓冲区到 $7600。FM 窗口一直打开：别的东西都不能用 $E000–$E3FF，而 $E400–$E4FF 是它的寄存器（`palette_lo` 在那里，只读）。

## 一帧

`main_frame`（river_raid.asm），每帧：

1. 记下本帧画面要显示的内容（`scroll`、河岸边缘和水的颜色、当前玩家），`read_input`。
2. 平时：`prepare` → `display` → `build_sprites` → `main_loop` → `vbi`。重置期间（`busy`）：`display` → `build_sprites` → `clear_layer2_page` →（最后一帧 `finish_reset`）→ `vbi`。
3. `wait_frame`：HALT 直到帧中断到来（`frame_flag`），在面板下方的 `FRAME_LINE`。
4. `apply`：所有构建好的东西生效（滚动、声音、颜色、SFILE 以及下一帧的中断事件）。
5. `panel_draw`：面板上变化的字符以及滚动字幕的新字符，在 `apply` 之后立即写进图块层 1 的地图：地图就是正在显示的那张，而帧中断就在面板上方到来，所以必须在电子束到达之前写好（在 3.5 MHz 下先做的 Covox 采样让电子束先到了）。
6. `snd_frame`：现在显示的这一帧的声音，与 Next 的 `pokey_frame` 紧接它的 `apply` 之后一样：AY 的纯音立即输出；用 Covox 时还有它的采样（`cvx_frame`）；有卡时卡在 `apply` 发来寄存器后自己生成采样。

绘制画面时，中断来两次，在 `apply` 设好的列表（`ev_panel`）的事件处：EV_T1X 在滚动字幕那一行（图块层 1 的 X，T1XOFFS），然后是面板下方的帧中断（EV_END）。每次都在前一行的右边框处到来（HSINT = 208），而 T1XOFFS 从下下行起生效，所以在任何 CPU 速度下、无论工作做到哪里，字幕都在正确位置。面板不需要别的中断：图块层 1 的 Y 从不改变，其 X 从帧顶起就是面板的（`river_regs`）。河岸的颜色也不需要：每行的点都在唯一调色板中其颜色的那一项里。

### 一帧中的声音和 INT

一帧的共同顺序见 [../CODE.zh.md](../CODE.zh.md) 的“一帧中的顺序”。TS-Conf 自己的部分：

- 始终在帧代码之上，按事件来 INT：滚动字幕行（EV_T1X），然后是面板下方的帧 INT（EV_END）。Covox 上还有 `line_int`：每帧约 320 次从环形缓冲区输出下一个采样（3.5 MHz 时关闭）。
- `apply`，紧接 `wait_frame`：`river_regs`（本帧的滚动和颜色）、`panel_frame`（面板数字、滚动字幕）、`sfile_put`（用 DMA 把精灵写入 SFILE）；使用 General Sound 时还有 `snd_out`（声卡的寄存器）。
- `panel_draw`：变化的字符写入正在显示的地图，赶在电子束到达之前。
- `snd_frame`。General Sound 上只有 AY 音调。Covox 上 `cvx_frame` → `pokey_frame`：POKEY 各通道（`pk_channel`，然后 `pk_noise` 或 `pk_g4`）把跳变写入环形缓冲区；计算 AY 音调（`ay_frame`）的同时 DMA 清零一段缓冲区；`snd_sum` 把跳变变成电平。

---

## 共用文件（`src/`）

游戏的代码，两台机器用同一个文件；不同之处放在 `ifdef NEXTBUILD`（Next）或 `ifndef NEXTBUILD` 下：

- `river_gen.asm`、`panel.asm`、`display.asm`、`display_simple.asm`、`display_hits.asm`、`dh_pf.asm`、`spans.asm`、`vars.inc`、`font.inc`、`random.inc`、`poly.inc`：两者相同。
- `game.asm`：`tm_colour` 在这里写 BORDER（一个 CRAM 条目：`TM_*` 是第 11 组从 2 开始的空闲条目，颜色由 `tm_cram` 设置），`TM_COLOUR` 只在 T 打开时调用它；`push_line` 在 512 行（9 位）的环中移动 `scroll`，并画进画面的 `scroll + RIVER_TOP` 行。
- `play.asm`：`clear_layer2_page` 每台机器各有自己的（这里在 river_raid.asm 中，用 DMA）；这里的 `read_input` 没有 CAPS + 1（没有 60 Hz）、CAPS + 2（关闭声音）、第二个 Kempston 和 Mega Drive 手柄；它的 CAPS + 3 轮流切换三种速度（14、7、3.5 MHz），用 Covox 时也一样（`cpu_spd`：在 3.5 时 `cvx_frame` 不生成采样，全部声音在第一个 AY 上）。
- `sound.asm`：这里只有 `sound_driver` 和 `sound_random`；Next 的 `pokey_frame` 和 DMA 在 `ifdef NEXTBUILD` 下。
- `sound_pulses.asm`、`sound_handlers.asm`、`pokey_ring.asm`：在另一个处理器上生成 POKEY 的采样：General Sound 的程序（`src/tsconf/gs/gs_pokey.asm`，`-DGSBUILD`）和 Covox 的声音（`sound_covox.asm`）都包含 `pokey_ring.asm`；没有 `mul`（用加法），17 位计数器的指针在声卡上于 $C0 回绕（它的 16K 在 $C000），其他情况下于 $0000 回绕。
- `display_objs.asm`、`render.asm`、`sprites.asm`、`load_rom.asm`、`unpack.asm`、`river_raid.asm`：每台机器有自己的（这里在 `src/tsconf/` 中，见下文），做同样工作的地方沿用 Next 的名字；`ds_obj` 从 `obj_pic` 写它槽位的一个 SFILE 条目（`spr_obj`）（Next 的写槽位的两个精灵）。
- `vars_shared.asm`、`macros.inc`、`tables.inc`、`checks.asm`、`lz_unpack.asm`、`lr_msg.asm`、`dh_tables.asm`、`game_frame.asm`、`pics.asm`、`vars_pics.asm`、`pl_sprites.asm`、`line_bank.asm`、`char_sets.asm`、`ds_obj.inc`、`pokey_make.asm`、`snd_sum.asm`、`pokey_ch.inc`：Next 和 TS-Conf（部分也包括 Pentagon）做法相同的部分，每件事一个文件，这里放在任何有空间的页（[../CODE.zh.md](../CODE.zh.md)，*各移植版共用的机器端代码*）。

共用例程在 [../CODE.zh.md](../CODE.zh.md) 中描述；它们在这里的开销见上面的表。

## river_raid.asm：帧、启动、中断、颜色

主文件：板子的端口、内存、页、`include`、帧、中断、`apply`、河流调色板、变量和缓冲区。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `start` | 加载时 | 14 MHz 和缓存（SYSCONFIG $06），窗口 0 为 RAM（MEMCONFIG $0E），各页，`screen_black`，`load_rom`（SPG 构建），`init_tables`，`init_video`，精灵的图像（`obj_pics`、`pl_pics`、`panel_pics`、`deco_pics`），`gs_load`，然后窗口 0 换成 Atari 的 RAM，`panel_init`，`ay_off`，`ay_tables`，RANDOM 的种子，IM 2（向量在 $FE00），`restart`。 | 一次 |
| `restart` | `start` | `tv_setup`，清除图像（两半都用 DMA，并等待完成），帧中断设在 `FRAME_LINE`，`deco_clear`，`start_attract`，整个面板画好，落入 `main_frame`。 | 一次 |
| `main_frame` | 每帧 | 见 *一帧*。 | 630 / 630 |
| `wait_frame` | `main_frame` | HALT 直到下一次帧中断（先清 `frame_flag`：工作期间来的那次对 `apply` 已太晚；恰在 HALT 之前来的会把它送回判断处，`irq.frame`）：空闲，不是工作。 | — |
| `irq` | 中断 | `ev_ptr` 处的事件：EV_T1X 设 T1XOFFS（滚动字幕的 X）；帧的事件（EV_END）设 `frame_flag`。在帧的事件中它还把 apply 的寄存器和事件放回去（`river_regs`、`ap_pal`、从 `ap_list` 的 `ev_go`）：迟到的帧再显示一次上一帧。每条事件记录里有下一个事件的 VSINT 行。EV_T1X 先写它的端口（锁存到下下行：在 3.5 MHz 下刚好来得及），然后 VSINT，在 pop 之前 EI。在 3.5 MHz（一行 224 节拍）下没有丢失或迟到。每帧两次。 | 800 / 800 |
| `vsint_set` | `irq`、`apply`、`restart` | VSINT = HL（9 位）。 | 140 / 140 |
| `apply` | `wait_frame` 之后 | GYOFFS = `show_scroll`，图块层 1 的 X 为面板的（`river_regs`）；`snd_out`（卡的帧数据）；`panel_frame`（滚动字幕的 X 写入 `ev_panel`）；炮弹和飞机的颜色写入 CRAM；`sfile_put`；PALSEL `PAL_RIVER`，其第 2、3 项为本帧的边缘和水的颜色（还有装饰的，`DECO_PAL`），或者在重置后清除画面期间（从其第二帧起）或颜色关闭时（`show_bank` 为 0）用 `PAL_BLACK`；把中断设在 `ev_panel` 的第一个事件（前后 DI）。 | 1 000 / 1 000 |
| `sfile_put` | `apply` | SFILE 的各项总是相同的（`spr_list`，见 *sprites.asm*）；DMA 把它们全部复制过去（DMACTRL $85，RAM 到 SFILE，一次突发；CPU 只是设置它）。DMA 忙时（重置时的清除），由 CPU 通过 $E200 的 FM 窗口复制。 | 300 / 300 |
| `clear_layer2_page` | `busy` 期间的 `main_frame`、`restart` | 每帧用 DMA 填充清半幅河流图像（256 行 × 160 字节，4 页）（DMACTRL $14，从 `dma_zero` 起 80 字 × 256 行）；重置第一帧不做（`l2_wait`）；DMA 忙时不做。处理器只负责编程（约 150 周期）。 | |
| `dma_wait` | `restart`、`init_video` | 等 DMA 空闲（DMACTRL 第 7 位）。 | |
| `init_tables` | `start` | 与 Next 的相同（`ov_exp2/4`、`edge_lo/hi`、`edge2_*`、`dh_init`）。 | 一次 |
| `init_video` | `start` | 河流的模式（VPAGE 32，VCONFIG $81，PALSEL 0）；图块地图（第 7 页：第 0 层的第 0–23 行为图块 1 黑色，184 行为图块 3（灰色上的一条黑线），185–223 行为图块 2 灰色，224–239 行黑色，河流的行无图块）及其图块的点（第 8 页）；T1YOFFS 6，T1XOFFS 为面板的；用 DMA 清除精灵的 128K；TSCONFIG $E0（打开图块层 0 和 1 以及精灵）；永久打开 FM 窗口，CRAM 和 SFILE 清零；`bank_init`；坦克的颜色；HSINT，只开帧中断（INTMASK 1）。 | 一次 |
| `screen_black` | `start` 的第一步 | TSCONFIG 0，BORDER 0，经 FM 窗口把 CRAM 和 SFILE 的全部 1K 清零：无论 Wild Commander 留下什么模式都变黑（它在第 5 页的 ZX 屏幕正是启动缓冲区所在之处）。 | 一次 |
| `tv_setup` | `restart` | 只有 PAL：`init_line_tables`，RANDOM 的 PAL 列，`rnd_tables`。 | |
| `test_ghost` | 测试构建 | tscheck 的 TSGHOST，与 Next 上一样。 | |


## render.asm：一行写入图像

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `render_line` | `line_done` | 先 `line_bank`。把该行的色钟 20–179 写进图像的第 HL 行（0–511）：第 `VID_PAGE` + 行 / 64 页换入窗口 1，该行在 $4000 + (行 & 63) × 256。按该行的数字（`span_top` 处的 `eg_*`、`bg_*`，即 `draw_line` 写下的，复制到 `rl_n`）：整行先填河岸的值（其颜色的那一项；闪烁的行填边缘的），然后在上面填水的间隙，两者都用 DMA 的填充（DMACTRL $04，源为 `rl_word`，按字：每边多出的一个字节会被边缘盖住）；然后由 CPU 画边缘（每个水间隙两侧各 4 点）以及小岛的内部。装饰是精灵。如果 DMA 忙（重置时的清除、SFILE），先等待。最后换回 WORK_PAGE。 | 1 600 / 3 800 |
| `line_bank` | `render_line` | C++ 移植的 `lineBankColour`，只在可能改变时才计算：过了桥的路（`road_row` $7F）什么都不做；过路后的第一行（`road_row` $7E）取一次新的绿色（`bank_colour`）；在路的行上取 $B4E5 处表中的颜色；路之前（`road_row` 为负）取 `bank_colour`。颜色与上一行（`rl_colour`）不同时：它的项（1 或 9–15，按它在 `bank_cols` 中的位置）放进两个半字节写入 `rl_sub`。放置桥时（`place_object`）或恢复桥时（`restore_checkpoint`：$4A + 高度 − $5E）`road_row` 设为 $FF，并在 `scroll_objects` 中每行前进一行，直到桥的高度。 | 50 / 90 |
| `bank_init` | `init_video` | 河岸的颜色，每种一次：$D2、$D6，然后 20 行路的颜色（`bank_cols`、`bank_n`，最多 8 种）；它们在第 0 组中的 CRAM 项：1，然后 9–15（`cram_set`）。 | 一次 |

## sprites.asm：河流的精灵

TS-Conf 的精灵不能缩放，所以每个图像都保存 16、32 和 64 点宽三种（一个 Atari 像素是 2 点；player 在 ×1、×2、×4 尺寸下是 8 个像素）。一个物体是一个最多 24 行的精灵（Next 每个槽位两个）。调色板：物体 14 和 15（`OBJ_PAL_A`、`OBJ_PAL_B`，各行颜色在位置 1–15），炮弹和导弹 8，坦克 9，飞机和子弹 10，装饰 13（`DECO_PAL`：1 黑色，2 边缘，3 水）。SFILE 的各项（每项 6 字节：Y 及 YS 和 ACT，X 及 XS 和翻转位，图块和调色板）总是相同的，在 `spr_list` 中：装饰（`spr_deco`，每个两项，`DECO_MAX` 6），按槽位的物体（`spr_obj`，由 `ds_obj` 写），飞机、它的子弹、坦克、直升机的导弹和炮弹（`spr_pl`），一个结束项，然后是面板的指针和标志（`spr_s1`）；隐藏的项 ACT 关闭。`apply` 把它们全部复制过去。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | `deco_frame`；关掉 player 的各项，然后飞机、它的子弹、坦克、直升机的导弹、炮弹（`drawRiver` 绘制它们的顺序），经 `pl_pattern` + `pl_sprite`。重置期间什么都不做：各项保持原样。 | 900 / 1 000 |
| `obj_off` | `display`（在其开头） | 关掉物体各项的 ACT（`ds_obj` 打开画出的那些）。 | 400 / 400 |
| `deco_add` | `dl_deco`（装饰的第一行） | 接下来的两项（6 个都占满时是最旧的那个的）成为新装饰的：它的图像按宽度取自 `deco_pic`（64 点，然后是剩下的；没有第二部分时第二项关闭），X 来自它的字节，Y 是它最上一行在该行之上的位置，减去上一帧显示的滚动。 | ~20 |
| `deco_frame` | `build_sprites` | 每个装饰的 Y 按河流自上一帧以来移动的行数前移（`deco_scroll`，9 位：在河流上方时它们在图块层 0 之下），两项都改；最旧的一个完全到河流下方时（Y 从 184 起）去掉。 | 600 / 800 |
| `deco_clear` | `restart`、重置结束时 | 没有装饰（随图像一起消失）。 | |
| `pl_pattern`、`pl_sprite` | `build_sprites` | 从表中取本帧图像（$FF：没有）；一个 16 点宽的精灵，在第 D 行（在河流下方则没有），位置 E，调色板 C。 | 每个精灵约 100 |
| `cram_set` | 启动、`init_video` | CRAM 项 A × 16 + B = Atari 颜色 E（`palette_lo`）。 | |

## sprite_pics.asm（INIT_PAGE，启动时）：精灵图像

经窗口 1 写入 512×512 点的图像内存（SGPAGE，每点 4 位，一行 256 字节）；图像的 tile 为 8×8，编号为
(行 / 8) × 64 + x / 8。

| 例程 | 调用 | 做什么、怎么做 |
|---|---|---|
| `gfx_alloc` | `pic_set`、`pl_pics`、`panel_pics`、`deco_pics` | 为一个 BC 点宽、A 行（8 的倍数）的图像找位置：沿着各行，放得下就放，然后是下面的行（`gfx_cx`、`gfx_cy`、`gfx_rh`）。 |
| `gfx_tile` | | 一个点所在的 tile 号。 |
| `gfx_row` | | 图像的第 C 行：字节 D 的各点（第 7 位在前）以颜色 E 写成三种宽度（每位 2、4、8 点），或只写第一种（B 1）。 |
| `obj_pics` | `start` | 与 Next 的 `obj_pics` 相同：类型 7–15 可能有的种类（自身的、`ROM_NEXT_KIND` 中低于 $0C 的、爆炸的），每种也有镜像，高度 + 1 行，与 DLI 绘制它们的方式一致；每个图像以三种宽度各做一次；一个点的值是其行颜色在调色板 14 或 15 中的位置（新颜色时建立：`cram_set`）；为 `ds_obj` 准备 `obj_pic`（按种类 + 16 镜像和类型：图像，第 7 位为调色板）。 |
| `obj_lookup` | `obj_pics` | 按最上一行的形状字节（$B900 + E）和颜色字节（$B700 + D）找已经做好的图像：先 `obj_head`（按形状字节），然后在 `obj_e` 中沿它的链。 |
| `pic_set` | `obj_pics` | 图像 `op_p` 的三个 tile（在 gfx_x、+ 16、+ 48）及其 YS。 |
| `pl_pics` | `start` | 飞机的 10 帧、坦克的 8 帧、炮弹的 7 帧（来自 ROM 中它们的指针表，与 `prepare` 复制的一样）、子弹和直升机的导弹：16 点宽，颜色 1；每个地址一个图像，空帧为 $FF。 |
| `panel_pics` | `start` | 指针（导弹 1：2 个色钟，10 行）和标志：player 3 在 64 点处（数据 $FC），player 2（数据 $FF）每行向左偏一个色钟（7 行，占 32 点）。 |
| `deco_pics` | `start` | 装饰的图像，每种绘制的宽度（3、4、5、6、8、10 字节）各做一次：它们的行来自 ROM 的位图，每个图像最多 64 点（10 字节：64 + 16）；河岸的点为空（下面是河岸的颜色），背景的为 1（黑色），边缘的为 2，水的为 3（`DECO_PAL`）；`deco_pic` 按宽度。 |

## panel_ts.asm：面板和滚动字幕

字符是图块层 1：每个 8×8 字符是两个图块（一个 Atari 像素是 2 点），启动时画一次；游戏只写地图，就像 Atari 的字符模式：字符的代码，其颜色位（7–6）是图块的调色板（CRAM 第 4–7 组：面板的 PF0–PF3，滚动字幕在第 4 组）。它的 Y 从不改变（T1YOFFS 6）：面板的第二、三行在图块的网格上，第一行（在其图块中低 4 点）和滚动字幕（低 1 点）的图块画得同样低，各占地图两行。它的 X 从帧顶起是面板的（8），从滚动字幕那一行起是字幕的（EV_T1X）。下面是图块层 0：第 185–223 行是灰色，其他行是黑色，它也在那里遮住河流的精灵（S0）；指针和标志是在它上面的精灵（S1）。滚动字幕是地图 512 点上 32 个字符的环。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `panel_init` | `start` | Atari 的两套字符放进它的 RAM 中游戏构建它们的位置（A0FB–A143：滚动字幕的在 $0600，面板的在 $0800）；颜色（CRAM：字符的第 4–7 组、指针的、来自 $B48D 的标志各行、图块的黑和灰）；字符的图块（`pt_set`：面板的在网格上和低 4 点的，滚动字幕的低 1 点）；全部标记为在第一帧写入。 | 一次 |
| `panel_frame` | `apply` | 滚动字幕的 X（`pf_gx` = 16 TEXT_LO + 38 − 2 FINE_SCROLL，9 位），供中断的 EV_T1X 使用；指针（missile 1，在 燃料 / 8 + $5C）和标志的两个精灵写入 `spr_s1`（`.spr`）。 | 1 600 / 1 600 |
| `pf_colours` | `panel_frame` | 这一帧面板的颜色（`panel_colours`，src/panel_colours.asm）：CRAM 组 4-6 的颜色 1：PF0 $1E、PF1 $8E（玩家的颜色闪烁时为面板的灰色 $06）、PF2 $1E（被标记的玩家 2 为 $8E）。 | |
| `pal_switch` | `main_frame`（C、V：`pal_toggle`） | pal_switch.asm，在工作页字体之前的空位里：通过 DMA（RAM 到 RAM，一次 256 个字）把调色板 `pal_sel` 从 `pal_tables`（启动页）放进 `palette_lo`，然后是启动时由它设置的 CRAM 项（`.list`：面板、坦克的；标志的各行、按 `op_bankc` 的物体、按 `bank_cols` 的河岸）。 | 一次 |
| `panel_draw` | `apply` 之后 | 写进地图（第 7 页在窗口 1）：`panel_put` 列出的字符（`pf_dirty`，复制后全部 60 个），经 `panel_frame.char`（每个字符两项，第一行是两行项）；滚动字幕：TEXT_LO 前进一格时，写它往后第 24 个字符；跳变时写全部 25 个（`panel_frame.text`：字符 t 在环的第 t mod 32 列）。 | 200 / 200 |
| `pt_set` | `panel_init` | 128 个图块（一套的 64 个字符，每个分左右两半）从某个图块行起写进图块页，字形的行移动 C（0–7 之外为空），置位的点为颜色 B。 | 一次 |

## sound.asm、sound_gs.asm、gs_load.asm 和 src/tsconf/gs/：General Sound 上的声音

Next 的 `pokey_frame`（其采样、脉冲、17 位计数器）运行在卡自己的 12 MHz Z80 上；主处理器每帧发送一次
POKEY 寄存器。纯音由 AY 播放（`sound_ay.asm`），有卡没卡都一样。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | 原版的驱动（与 Next 上一样）。 | 840 / 1 000 |
| `snd_frame` | `main_frame`，在 `apply` 和 `panel_draw` 之后 | `ay_frame`（AY 的纯音；有卡时采样由卡自己生成）；用 Covox 时（`cv_on`）`cvx_frame`。 | |
| `snd_out` | `apply` | 有声卡时 `gs_send`；否则什么也不做。 | |
| `ay_frame` | `snd_frame`、`cvx_frame` | `src/ay_tones.asm`（[../CODE.zh.md](../CODE.zh.md)）：POKEY 的通道 1 是第二个芯片的 A，2 是它的 B，3 是第一个的 B，4 是它的 C；立即输出（`ay_done`：`ay_out`）。 | 600 / 800 |
| `ay_out` | `ay_frame` | `sound_ay.asm`：从 `ay_regs` 写四个通道用到的 14 个寄存器：第二个芯片的 0–3、7–9，第一个的 2–5、7、9、10（最后选中第一个）。 | 1 300 / 1 300 |
| `gs_send` | `snd_out` | 向端口 $BB 发命令 `GS_FRAME`（$A5），然后向 $B3 发 AUDF1–4 和 AUDC1–4，每个都在卡读走前一个之后（`gs_wait_c`：$BB 第 0 位清零；`gs_wait_d`：第 7 位）。超时（约 0.2 秒）：放弃该卡（`gs_on` 0），此后没有声音。大部分时间是在等卡。 | 2 400 / 2 400 |
| `gs_load` | `start`（INIT_PAGE） | 命令 $F0（固件状态）：无应答则没有卡；`GS_READY`（$5A）表示程序在上次运行时已加载，直接继续使用。否则通过固件：#12 第 2 页到 $8000，#18 地址，#19/#1B 程序字节（`gs_prog`：用 incbin 引入 `build/gs_pokey.bin`），#13 跳到 `GS_ORG`（$8400），然后等待 `GS_READY`（程序先生成它的表）。`gs_on` = 1。 | 一次 |

声卡的程序，`src/tsconf/gs/gs_pokey.asm`（单独构建为 `build/gs_pokey.bin`；它的 POKEY 部分是 `src/pokey_ring.asm`，用 Covox 时主 CPU 也运行它）：

| 例程 | 做什么、怎么做 |
|---|---|
| `gs_start` | IM 2（所有向量指向 `INT_AT` $4141，处理程序复制到那里），变量清零，$6000–$63FF 每个字节等于其自身的值（读 $6000 + 256 (n − 1) + v 会把 v 锁存到 DAC n），四个音量都设为 63；`poly_make`，`tables_make`，环形缓冲静音，输出 `GS_READY`。 |
| `main` | 等待命令：$F4（`GS_RESET`）DI、IM 1、JP 0（回到固件）；$F0（`GS_STATE`）回应 `GS_READY`；其他命令则读入 8 个数据字节到 `pokey_audf`/`pokey_audc`，然后 `pokey_frame`。 |
| `gs_int` | 卡的中断，每秒 37 500 次：一个 DDA（`DDA_STEP` 108/256）每秒 15 820 次从环中取一个采样，锁存到全部四个 DAC（从 $6000、$6100、$6200、$6300 + 电平处 `ld a,(hl)`）：1 和 2 在左，3 和 4 在右，每边是它的两个之和。与 Covox 的 `line_int` 一样：DDA 的小数（`.f`）和环中的位置（`.p`，`SND_RP` = `gs_int.p` + 1）是它的 LD 的操作数，只用 AF 和 HL；每 256 个采样一次（`.page`）换到环的下一页并计租期（最后的寄存器之后 `LEASE_PAGES` 页，然后关掉它的 `jr`：静音）。 |
| `poly_make` | 由递推 q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) 及其初值生成 POKEY 17 位计数器的位，放在 $C000–$FFFF（16K）；Next 也这样生成（`poly_make`）。 |
| `tables_make` | `snd_tables`、`snd_mod15/31`、`g4_tab`（与 Next 的 `sound_init7` 一样）。 |
| `pokey_frame`、`snd_fill`、`snd_sum` | Next 的那些，去掉 AY 和 zxnDMA，每级音量为 4 而不是 8（最多 60 × 4 = 240：按 8 算时爆炸相遇会让四个声道超过 255 而回绕，发出嘶嘶声），每边两个 DAC 使响度相同；纯音总是跳过（由 ZX 的 AY 播放）。另外：采样领先 INT 的位置（`SND_RP`）到 `SND_LEAD`（640，2 帧），最多 `SND_CAP`。有 `SND_SKIP`（Covox：480）时，想要更多采样的帧（迟到的帧）只做 `SND_FRAME`（320）个，前面填最后的电平；有 `SND_DMA`（Covox）时由包含它的文件的 `snd_dma_fill` 填充（`fill_ring`），不等它完成：这期间运行 `SND_WHILE`（AY 的纯音），然后 `dma_wait`；每帧采样数为偶数；在卡上两者都是 0。 |
| `src/sound_pulses.asm`、`src/sound_handlers.asm` | Next 的，通过 `pokey_ring.asm`：17 位计数器的指针在这里于 $C0 回绕（它的 16K 在 $C000，`GSBUILD`），没有 `mul`。 |

它的内存：$4000 向量，$4141 处理程序，从 $4200 起变量，$4300 `snd_tables`，$4400/$4500
`snd_mod15/31`，`g4_tab` 结束于 $4800，栈在 $6000 以下；第 2 页在 $8000：环形缓冲 $8000–$83FF，程序从
$8400 起；$C000 是 17 位计数器的位。

## sound_covox.asm：没有声卡时 Covox 上的声音

启动时找不到声卡时，由主 CPU 来做 General Sound 的工作：每帧一次 `pokey_frame`（`src/pokey_ring.asm`）写入环，由行 INT 播放。

| 例程 | 调用者 | 做什么、怎么做 |
|---|---|---|
| `covox_init` | `start`，`gs_load` 没有找到声卡时 | 第 4 页映射到 $0000：`poly_make`（17 位计数器的 16K），`tables_make`（`snd_tables`、`snd_mod15/31`、`g4_tab` 在第 5 页）；环（$F800–$FBFF）和通道静音；`snd_w` 和中断的位置放到环的开头；`cv_on` 为 1。 |
| `div_make` | `covox_init` | `pk_channel` 的商 D / P，覆盖所有被除数 0–1919（最多 4 × `SND_SKIP` 个采样，减去第一个脉冲的时钟 0–255）和所有周期 6–255（AUDF 5–254）：第 48 + P / 8 页（`DIV_PAGE`）经窗口 1，$4000 + (P & 7) × $800 + D 为商的低字节（第 8 位：D 的高字节不小于 P，读取时算出）。关中断后用 PUSH 自上而下写入：每个商的 P 个字节一段，每次 PUSH 写两个（14 MHz 下约 0.34 秒）。 | |
| `line_int` | 行 INT（向量 $FD），每一行 | 环中的采样送到端口 $FB（`ld a,(nn)`：它的操作数是 `SND_RP`）；DDA（`DDA_STEP`，256 次中 253 次）用它的进位推进位置（`adc a,0`，不跳转）：操作数的低字节，高字节每 256 次一次，用 `and $FB` 在 1K 的环中回绕。约 145 个时钟，每帧 320 次。 |
| `cvx_frame` | `snd_frame`（`cv_on` 时） | 在 3.5 MHz 下（`cpu_spd` 为 0）调用 `ay_frame35`，第一次时关掉行中断（INTMASK 1，`cv_live` 为 0）；从那里回来时先调用 `ay_leave35`、`cvx_start`。否则第 4 页映射到 $0000，`pokey_frame`（从 `snd_w` 起的采样，领先 INT 到 `SND_LEAD`（640）；跳过纯音），再换回 Atari 的页。 |
| `ay_frame35`、`ay_leave35` | `cvx_frame` | 3.5 MHz 下 Pentagon 的声音在第一个 AY 上（模块 `pn` 中的 `src/ay_one.asm`、`src/sound_ay_noise.asm`：[../CODE.zh.md](../CODE.zh.md)）：进入时 `ay_off`，噪声周期 31，`pn.ay_resend`；然后 `pn.ay_frame`。离开时 `ay_off`。 |
| `cvx_start` | `restart`、`cvx_frame` | 紧接一次帧中断之后：环、`snd_w`、`SND_RP` 和 DDA 从头开始，`cv_live` 为 1，INTMASK 3（加上行中断）：无论启动用了多久，采样与帧的相对位置都一样。 | |
| `snd_dma_fill` | `pokey_frame`（它的 `fill_ring`，`SND_DMA`） | 用 DMA 的填充（模式 $04，它的字 `cv_word`）把 A 写入环中从 HL（偶数）起的 DE 个字节：一次突发，跨过环尾时两次（最多 256 个字：`SND_SKIP` 让一帧不超过它）；之前等待 DMA，之后不等：`pokey_frame` 在这期间计算 AY 的纯音（`SND_WHILE`），然后再等。每帧的那一段清零：每帧比 `snd_fill` 的循环（每字节约 49）少约 17 000 个时钟。 |

`restart` 设置 INTMASK 1（帧 INT）；`cv_on` 时在下一次帧 INT 之后（`wait_frame`）调用 `cvx_start`；向量表在 $FD 处始终放着 `line_int`。`read_input` 的 CAPS + 3 在用 Covox 时也轮流切换 14、7、3.5 MHz：在 3.5 下单是行中断就会占一帧的约 60%，所以那时 `cvx_frame` 把它关掉，改为把全部声音放到第一个 AY 上。内存：第 4 页是 17 位计数器（只在 `pokey_frame` 期间映射到 $0000），第 5 页是表（`g4_tab` 结束于 $6200，`snd_tables`、`snd_mod15/31` 在 `rnd_tab` 之后），第 6 页是 $F800 处的环，栈在它上面（至少 400 字节，用 assert 检查）。由 `make check` 中没有声卡的那次运行（`TSGS=0`）核对。

## load_rom.asm（INIT_PAGE，SPG 构建）：从 SD 卡读取卡带

Wild Commander 启动 .spg 时既不提供目录也不提供 DOS，所以程序自己通过 Z-controller 读卡（端口 $77 第 1 位
是其 /CS，端口 $57 双向各一个字节）。扇区缓冲是 SPANS（启动后空闲）。

| 例程 | 做什么、怎么做 |
|---|---|
| `load_rom` | `sd_init`，MBR 的第一个分区（没有分区表时就是卡本身：`lr_bpb`），FAT 卷的参数，从根目录 `lr_search`；把文件的各簇读到 $A000（8192 字节）。找不到时 `lr_fail`：`lr_msg`（在第 5 页的 ZX 屏幕上用 Atari 的字体和颜色显示一条消息）直到按键，然后再次 `load_rom`。 |
| `sd_init`、`sd_cmd`、`sd_read` | SPI 模式（CMD0、CMD8、CMD55 + ACMD41、CMD58：SDHC 用块地址，否则 CMD16 512 并用字节地址，`lr_hc`），读一个 512 字节扇区。 |
| `lr_bpb` | 引导扇区：FAT16 或 FAT32，每簇扇区数，FAT、根目录和数据区的地址。 |
| `lr_search`、`lr_get`、`lr_advance`、`lr_rewind` | 依次读取目录项（FAT16 的固定根目录或一条簇链）；先文件后目录，深度优先，最多 8 层（`lr_save`/`lr_restore` 保存路径）。 |
| `lr_lfn`、`lr_name`、`lr_upper` | 由 LFN 项（每项 13 个字符）拼出长文件名，与 RIVER_RAID.ROM 做不区分大小写的比较；否则用短文件名 RIVER_~1.ROM。 |
| `lr_next`、`lr_clus_lba` | 从 FAT 取簇链的下一簇（16 或 32 位）；一个簇的第一个扇区。 |

## 包含文件和工具

- `palette_ts.inc`：Atari 颜色 → CRAM 字（每分量 5 位，电平 0–24），C++ 移植版的 PAL 颜色（`make palette`：`tools/mkpalette_ts`）。
- `src/vars.inc`、`src/font.inc`、`src/random.inc`：共用。
- `src/poly.inc`：POKEY 的 4 位和 5 位序列（`src/next/tools/mkpoly`）。
- `src/tsconf/tools/mkspg.py`：由两个块生成 SPG 1.0 文件：第 3 页（`spg_page3.bin`，INIT_PAGE 的代码）和第 4 页（`spg_page4.bin`，去掉末尾的零：`unpack.asm` 以及由 `lz_pack.lua`（与 Next 的相同）打包的第 5、2、6 页的 $7C00–$FFFF）；头部把第 4 页映射到 $C000 并从那里的 `unpack` 开始，它把第 4 页也映射到 $0000，解包到窗口 1–3，然后跳到 `start`。
- `src/tsconf/tools/tscheck.cpp`：Xpeccy+ 的 TSConf 核心（及其 General Sound）与 C++ 移植版并行运行，逐帧比较。`TSGS=0`：没有声卡，Covox 的采样取自主内存中的环。

## 修改代码前要知道的事

- **共用代码**：对游戏的改动（逻辑、生成器、显示、碰撞）先进入 C++ 移植，再进入 `src/`，两个移植都要核对；只有 TS-Conf 需要的放在那里的 `ifndef NEXTBUILD` 下，或放进 `src/tsconf/`。对 TS-Conf 显示方式的改动留在这里。
- **窗口 1** 平时是 WORK_PAGE，只有 `render_line`、`panel_draw` 或启动代码会在其中映射别的页；它们都会换回 WORK_PAGE（缓冲区在那里）。
- **$E000 处的 FM 窗口**一直打开：写 $E000–$E3FF 会写到 CRAM 和 SFILE（同时也写到下面的 RAM，`apply` 就是这样读回它们的）；绝不要在那里放别的东西。
- **中断的列表**只有一个（`ev_panel`）：`apply` 把滚动字幕的 X 写进去，并在 DI 下设置它；其中断随后在显示的帧中到来。
- **在行尾才生效的寄存器**（GYOFFS、T1XOFFS）：在前一行的中断里设置；中断在 HSINT 208（右边框）到来，所以在 3.5–14 MHz 下都有时间。
- **DMA** 由画面的清除（`clear_layer2_page`）、SFILE 的复制（`sfile_put`，DMA 忙时由 CPU 做）和新行的填充（`render_line`，会等待它）共用。
- **校验**：`make check`（3 000 帧；`FRAMES=`），以及带 bot、`-stress`、TSBRIDGE、TSSPEED=1（7 MHz）或 0（3.5：`cpu_spd` 也设好）、TSGS=neo 或 0 的运行，见 [README.zh.md](README.zh.md)。每次修改后都逐帧比较：状态、逐行河岸颜色、General Sound 的寄存器以及机器每帧的图像（逐像素）。
- **测量**：`TSHISTALL=文件`（整次运行中每条指令的时间，包括启动、中断和等待），然后 `python3 src/next/tools/prof.py build/test.sym 文件 60`；工作的平均值和最大值在 tscheck 的最后几行。`TSMSHOT=k` 从第 k 帧起写出机器的每一帧（32 帧：迟到帧的第二帧也写）；`TSBORDER=1` 打开 T；`TSSHOT=k` 加 `TSFULL=1` 写出第 k.. 帧并带边框（运行的最后一幅图边框上只有一种颜色：它停在 `apply_done`）。`TSTIME=N` 打印第 N−2..N+2 帧的工作。`TSVOL=1`：每帧 POKEY 音量之和以及卡的最高电平（必须保持在 255 以内）。`TSHISTMIN=n` 配合 `TSHISTALL`：只算工作达到 n 节拍或更多的帧（重的帧；打印其数量）。`TSHISTN=文件`（配合 `TSHISTALL`）：每条指令执行了多少次。`TSPAGES=1`：每帧对 PAGE0–3 的写入及其来源。`TSTRACE=n`：第 n − 1 和 n 帧里每条指令的时钟和 PC，以及这期间 DMA 的传输（`D 开始 时长 ctrl src dst len num`）、帧的边界（`E`），写到 `TSTRACEOUT`（默认 /tmp/tstrace.txt）：一帧的时间线，DMA 与 CPU 并排。
