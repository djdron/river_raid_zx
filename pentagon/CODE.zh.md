# Pentagon 移植版的汇编源代码，逐个文件

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | 中文 | [日本語](CODE.ja.md)

写给想阅读 Pentagon 移植版代码或让它更快的 Z80 程序员。游戏本身（逻辑、河流生成器、物体放置和
碰撞、声音驱动、AY 上的声音）是所有移植版在 `src/` 中共用的代码；[../CODE.zh.md](../CODE.zh.md)
描述了这些例程，本文只说明这里改变了什么。Pentagon 特有的部分在 `src/pentagon/`（光束之后的画面、
河流行的代码、颜色、精灵、面板、从 TR-DOS 磁盘启动），这里逐个例程描述，并给出开销。概要见
[README.zh.md](README.zh.md)，原因见 [NOTES.zh.md](NOTES.zh.md)。

这些文件由两个构建共用（`cfg.inc` 选择模块）：128K 构建（一个屏幕，跟在光束之后）和加速构建（`BUILD_TURBO`：两个屏幕，7/14 MHz；见下文 *加速构建自己的文件*）。

## Pentagon 与 Next 和 TS-Conf 对比

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | 3.5 MHz 的 Z80，每帧 71 680 个周期，没有减速；ZX Spectrum 128K：70 908，有减速（contention） |
| 帧 | 每帧一个游戏帧，画面立即生效（`apply`） | 每幅画面 2 个游戏帧（放不下时 3 个）：HALT、工作、关中断后在光束之后画画面（`main_frame`） |
| 内存 | 任意位置的 8K 或 16K 窗口 | $4000 bank 5 和 $8000 bank 2 固定；只有 $C000 切换（`BANK n`：就地输出 $7FFD 值） |
| 河流 | 硬件卷动的颜色层，新行写入它自己的行 | Spectrum 屏幕：每行一次性变成写出它 30 字节的代码（bank 6）；一幅画面执行 160 段 |
| 河岸按行变色 | 每种颜色一个调色板项 | 属性，每 8 行一行，像行一样变成代码（彩色；C：黑白） |
| 精灵 | 硬件精灵 | 用 OR / XOR / 掩码叠加在河流上，图像在启动时拉宽并移位（bank 7、3、4） |
| 面板 | tilemap / tile 层 1、滚动文字、标志 | 屏幕第 160-191 行的 3 行字符，变化时写入；没有滚动文字和标志 |
| 声音 | 模拟 POKEY（DAC、General Sound、Covox），音调在 AY 上 | 全部在一个 AY 上：音调，噪声通过低音（`src/ay_one.asm`、`src/sound_ay_noise.asm`） |
| 卡带 | esxDOS / SD 卡 | TR-DOS：A 或 B 驱动器上的 RIVERRAI.D；磁带：下一个块（`load_tap.asm`） |
| 工具 | `nxcheck`、`tscheck` | `pncheck`（Xpeccy+ 的 Pentagon 核心）、`tools/over.py`、`tools/slow.py`、`tools/cycles.py`、`tools/beam.py`；`PNMACHINE=ZX128`、`-tap`：在 Xpeccy+ 的 128K 上；`P1024`、`SCORPTP`、`ATMTP`：加速机器 |

## 数据

3.5 MHz 下的周期；一幅画面 2 帧，143 360 个周期。`pncheck` 的 `the work` 是一帧中不在 HALT 的周期，彩色：演示模式约 51 000，虚拟玩家从第 1 座桥、不会坠毁约 56 100，从第 80 座桥和从第 80 座桥 `-stress` 约 61 000。虚拟玩家从第 1 座桥到约第 20 座、不会坠毁的 24 条路线的慢画面（3 帧）（`PNOVER=file`，然后 `tools/over.py file build/test.sym`）：每幅约 145 600 个周期；旁边是平均画面。

| 过程 | 慢 | 平均 | 文件 |
|---|---|---|---|
| 行代码（河流的行） | 38 700 | 37 000 | （bank 6） |
| `spr_draw` | 17 500 | 13 400 | spr_draw |
| `display` | 11 300 | 7 900 | display_simple（共用） |
| `dh_pf` | 5 200 | 4 400 | dh_pf（共用） |
| 行之间的块（`pp_rows`） | 4 000 | 4 000 | （bank 5） |
| `cq_body` | 3 500 | 500 | render_late |
| `sp_set` | 3 400 | 2 400 | sprites |
| `move_objects` | 3 400 | 2 800 | game（共用） |
| `cq_bank` | 3 100 | 700 | render_late |
| `dh_obj` | 2 400 | 700 | display_hits（共用） |
| `ds_obj` | 2 200 | 1 500 | sprites |
| `dh_lists` | 2 100 | 2 100 | display_hits（共用） |
| `draw_line` | 2 100 | 1 100 | river_gen（共用） |
| `rl_make` | 1 900 | 900 | render |
| `at_build` | 1 700 | 600 | colour_a |
| `cq_make` | 1 700 | 800 | render_late |
| `ds_edge_test` | 1 700 | 500 | display_simple（共用） |
| `sound_driver` | 1 500 | 1 500 | sound（共用） |
| `scroll_objects` | 1 500 | 900 | game（共用） |
| `dk_find` | 1 200 | 200 | render |
| `cl_line` | 1 200 | 700 | render |
| `dk_putb` | 1 000 | 100 | render |

（`over.py` 用地址下方最近的全局标号命名例程；bank 6 中的代码记为“the lines' code”，块中的记为
“(pic_draw blocks)”。后期代码位于启动代码原来的位置：`symmap.py` 在那里不用启动代码的标号（render_late.asm
的除外），并把映像的范围记为数据。启动的工作计入第一幅画面：去掉它。）`PNCYC=file` 写出每个周期的帧数、
工作和等待，`tools/cycles.py old new` 在同一局游戏上逐周期比较两个构建：慢周期、它们的工作、每项改动
省下多少。

`PNOVLO`/`PNOVHI` 把更多画面计入 PNOVER，`PNPHASE=1` 把它的周期按循环的各部分拆开（每帧的 display、逻辑和其余，画面）；`tools/routes.sh` 统计虚拟玩家种子 1-27 的慢画面：一条路线只显示它自己的。

## 代码运行时的内存（128K 构建）

| 地址 | bank | 内容 |
|---|---|---|
| $4000-$5AFF | 5 | 屏幕 A |
| $5B00-$5C5B | 5 | 空闲（IM 2 表在 $9C00）；INT 的 JP 在 $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`、`rl_mask`（在 `rl_buf` 的页上）、`rl_buf`、变量、`ay_regs`、`ay_fpal`、`pl_trim`、`spr_tab`（在 $5E00）、`bl_tab` |
| $5F00-$5FFF | 5 | 栈 |
| $6000-$7FFF | 5 | Atari 的 RAM（它的 $0000-$1FFF）；在它的空隙里有 `ln_lo`、`ln_hi`（$0100、$0200），`rl_dots`（$0300），共用代码的变量（`vars_shared.asm`，$0400-$04BF），`ov_exp4`（$0600），碰撞表（HT，$0A00，$1000-$1FFF），`PP_BUILD`（$0B00-$0FFF） |
| $8000-$92F7 | 2 | 程序：帧、画面、行、变量；`ov_exp2`（$8C00），`cq_pieces`（$8F00） |
| $92F8-$9ADA | 2 | 后期代码（`render_late.asm`，启动结束时从 bank 4 复制过来） |
| $92F8-$9CE1 | 2 | 启动的代码和表（直到后期代码覆盖上去） |
| $9C00-$9D00 | 2 | IM 2 表（257 个 $5C 字节），启动后放入（`int_init`） |
| $9E00-$9FFF | 2 | `sd_rlo`、`sd_rhi`：每个屏幕行的第一个字节 |
| $A000-$A333 | 2 | `spr_draw`，然后是颜色代码（`colour_a.asm`）和 `at_rows`（$A45E），到 $A4FF |
| $A500-$A7FF | 2 | `sx_dot`（时钟对应的点）、`ay_noise`（$A600）、`dk_tab`（$A700） |
| $A800-$B3FF | 2 | `cq_road`：按河岸色调的岸线块（之前是启动的表） |
| $B400-$B48C | 2 | 颜色的变量和它们的栈、`ay_shown` |
| $B48D-$BFFF | 2 | 卡带的数据 |
| $C000-$FFCA | 0 | 先放行表，bank 里没有空间浪费在对齐上（`eg_*`，启动时其下是 OS 字体；`bg_*`；`edge_*`，其下是 `load_rom`；`rnd_tab`；`pd_*`，启动时其下是 `pn_font`），从 $D000 起是游戏，然后是变量、`int_init`（$FBDF）、`collide`（$FDAC）、`ds_obj`（$FF18） |
| $C000-$FEFF | 6 | 河流行的代码（环形缓冲，到 $EFFF）、`pp_rows`（$F000）、颜色行的代码（`AT_SLOTS`，$F500） |
| $C000-$FBFF | 7 | `sm_map1/2/4`、物体图像 `o1`、`o2`、`o4` |
| $C000-$EEEF | 3 | `pn_wfont`（面板的拉宽字符），玩家图像 `pl`、`pl_missile`，`pn_wofont`（移位 4 个点的字符） |
| $C000-$E6FF、$F000-$FF41 | 4 | 带掩码的坦克帧；启动时分发的代码（`colour.asm` 以及 `spr_draw`、颜色代码、`ay_noise`、后期代码的映像） |
| $C000-$F91B | 1 | 移位好的装饰，叠加在 5 种河岸图案上（`dk_gen`） |

## 代码运行时的内存（加速构建）

| 地址 | bank | 内容 |
|---|---|---|
| $4000-$5AFF | 5 | 屏幕 A |
| $5B00-$5C00 | 5 | IM 2 表（加速机器没有雪花）；INT 的 JP 在 $5C5C |
| $5C01-$5FFF | 5 | 变量和栈，与 128K 构建相同 |
| $6000-$7FFF | 5 | Atari 的 RAM，空洞与 128K 构建相同；`pp_rows` 在 $6B00 生成并运行（它的 $0B00-$0FFF） |
| $8000-$89CD | 2 | 程序：`char_put`（$83C3）、`pic_flip`（$835A）、`pd_rows`（$8444）、`pd_end`；`ov_exp2`（$8500）；`pn_bits`、`sd_sp` 和 `spr_draw7` 的表（$87C4）；`sx_dot`（$8800）、`ay_noise`（$8900） |
| $89CE-$8A76 | 2 | 后期代码 |
| $8A77-$B3FF | 2 | 河流行的代码（环，`ln_ring`，10 633 字节）；之前这里是启动的代码和表（$89CE-$9344） |
| $B400-$B48C | 2 | 颜色的变量（`AT_V`） |
| $B48D-$BFFF | 2 | 卡带的数据 |
| $C000-$FFC0 | 0 | 游戏，与 128K 构建相同：`gf_mid`（$FAFD）、`int_init`（$FBA3）、`collide`（$FD71）、`ds_obj`（$FEDD）、`sp_tank`（$FF90） |
| $C000-$DAFF | 7 | 屏幕 B |
| $DB00-$EB17 | 7 | `sm_map1/2/4`（每行的 v），未移位的图像：`u1`（$DE00）、`u2`、`u4`、`ppl`、`pmis`，坦克的帧（`TK_AT`，$E638：每行 6 字节，两种奇偶） |
| $EB18-$FF79 | 7 | `spr_draw7`（`spr_plain.asm`）、颜色的代码（`AT_CODE` $F3A9、`at_rows`、`at_rows_b`）、`pic_draw7`（$F60C，`pp_end`）、`pn_copy`（$F6AF）、`AT_SLOTS`（$F75A，32 × 65） |
| $C000-$DDFF, $F000- | 4 | 行构造器（`lm_*.asm`、`late_*.asm`：`cl_line` $C61A、`cq_pieces` $CE00、`cq_road` $D100、`dk_tab` $DD00）；颜色和启动的代码（`at_make` $F000） |
| $C000- | 3 | `pn_wfont`、`pn_wofont`、面板的代码（`panel_put.asm`：`pc_char` $C800） |
| $C000-$F91B | 1 | 装饰，与 128K 构建相同 |

在加速构建（两个屏幕）中，循环从画面开始：INT 时（`main_frame`：`EI`、`HALT`、`pic_flip`）把上一个循环的画面画进未显示的屏幕（`pic_draw7`，bank 7，中断关闭），除非上一幅还在等待显示（`pic_show`：迟到循环的画面）；然后 `EI`（从这里起数 INT）、`gf_c`、帧的工作（`gf_pre`）、`gf_mid`：已经到来的 INT 使循环迟到（不等待：下一个循环立即开始，没有它的画面，迟到的画面在它的 INT 时显示）；否则 `DI`、检查 INT、`EI`、`HALT`、`pic_flip`（先把面板中改变的字符复制到 B：`pn_copy`）。迟到的 1 帧循环不再带来 2 帧循环：连续 `GF_LATE`（3）次就重新测速（`gf_speed`）。在第一个 INT 前结束的 2 帧循环会等待它。数到 INT 以及它的速度检查只属于单屏构建。

## 循环

`main_frame`（river_raid.asm）：

1. `EI`、`HALT`：循环从一个 INT 开始（`irq` 在 `ints` 中计数，中断保持关闭）；`ints` 清零。
2. 上一幅画面那一帧的 `gf_c`（第一个循环之后，`gf_due`）：`vbi`、`pn_frame`、`ay_frame`、
   `step_done`（检查在那里比较游戏）。
3. 下一帧的 `gf_a`（`read_input`、`prepare`），然后 `collide`：只有显示的游戏部分，这一帧没有画面。
4. 画面就绪（`pic_phase`）：数出开着的精灵，等待，`pic_draw`。等待：
   （24 000 − 8 440 − 1 100 × 精灵数）个周期，全黑画面多 2 500，0 及以下则不等；每步 26 个周期。
   复位的那一帧（`gf_busy`）不数精灵。
5. `gf_b`（`main_loop`，复位期间则是 `clear_layer2_page` 和 `finish_reset`）和 `gf_c`。
6. 在 3 帧的循环中（`gf_three`），`gf_extra`：一帧没有画面（`gf_a`、`collide`、打开中断、
   `gf_b`、`gf_c`；`gf_fit` 为到它结束时数到的 INT）。
7. 下一幅画面的那一帧：`gf_a`、`display`（游戏部分和精灵条目在同一个循环里）、`display_done`
   （顶行 `rd_top`、玩家条目），打开中断，`gf_b`；`pic_start`；`gf_mode`（中断关闭）决定下一个
   循环的帧数。

`gf_mode`：如果数到的 INT 表明 2 帧的循环越过了它的第二个 INT，则接下来 `GF_THREE`（16）个
循环为 3 帧；只要 3 帧循环的中间一帧在第二个 INT 之后才结束（`gf_fit`），计数就重新开始；
在第二个 INT 之前完成的 3 帧循环会等它（`EI`、`HALT`）：游戏绝不会比 Atari 快。INT 只从第二帧
的逻辑开始计数：画面可能在第一个 INT 之前结束，而那个 INT 不能算。

比 3.5 MHz 快时（`gf_fast`：`int_init` 从一个 INT 到下一个的计数为 5 900 或更多是 1：7 MHz，Pentagon 为 7 964，128K 为 7 878；13 900 或更多是 2：14 MHz，15 928 和 15 756）用 1 帧的循环（`gf_one`）：`gf_pre` 在开中断的情况下算完整帧（`gf_a`、`display`、`display_done`、`gf_b`、`pic_start`），然后等待（`PIC1_AT` 或 `PIC4_AT`，每个精灵减 `PIC1_SPRITE` 或 `PIC4_SPRITE`：帧的工作随精灵增加）并画这一帧的画面；`gf_mid` 数到下一个 INT（每次计数 35 个周期）：画面之前有 INT，或 7 MHz 下计数达到 2 200、14 MHz 下达到 4 400 以上（那个 INT 是第二个），循环就算迟到。7 MHz 下接着是 `GF_TWO` 个 2 帧的循环（画面在第一帧之后，`PIC2_AT`；除画面外都开中断；画面前有 INT 或画面后有两个则算迟到），计数达到 4 400 以上（比它的帧还长）表示加速调高了；14 MHz 下只用 1 帧的循环。连续 `GF_LATE` 个循环迟到时（2 帧的，14 MHz 下 1 帧的），以及每次重置时一次（`gf_calq`：其第 3 到第 1 帧），`gf_speed` 重新测速：从一个 INT 到下一个（3.5 MHz 约 2 000，7 MHz 约 4 000，14 MHz 约 8 000；界限 3 000 和 7 000），然后循环从那个 INT 开始。比 3.5 MHz 快时，开始计数时第一个 INT 仍然保持（它的脉冲比处理程序长）：不到 256 次计数时不把它当作下一个。`pn_waits` 按机器、速度和循环设置等待（`pic_at`、`pic_atb`、`pic_spr`）和黑画面的填充（`pd_pad`：快时没有）。7 MHz 下，帧里每有一行新的河流，等待还要再少 `PIC1_LINE`（`gf_pre`：帧前和帧后 `scroll` 的低字节）；7 MHz 下与 128K 类似的帧，即 Scorpion ZS 256 Turbo+ 的帧，有它自己的（`PIC1_128`、`PIC1_128_SPRITE`、`PIC1_128_LINE`）。迟到的 1 帧和 2 帧循环以及测速次数一直在计数（`gf_n1`、`gf_n2`、`gf_ns`，循环计数），可用调试器读取（bank 0，`$3ACB`–`$3ACD`）；`pncheck` 会打印它们。

在 1 帧的循环反复迟到的地方（用户的 Scorpion ZS 256 Turbo+ 在 7 MHz 下：约一屏半内 41 次），画面交替每帧一幅和隔帧一幅，比 3.5 MHz 抖得更厉害。因此迟到后的 2 帧循环每次加倍（最多 `GF_BACK`，64），只要自上一段以来按时的 1 帧循环少于 `GF_OK`（32）个；之后又回到 `GF_TWO`。7 MHz 的 Pentagon 1024，虚拟玩家从第 50 座桥起：以前 97 次迟到、196 次循环切换、每秒 48.4 幅；现在 30、88、45.3。工作加重 6 000 个周期的 Scorpion，从第 50 座桥起的 `-stress`：以前 248、498、45.8；现在 38、133、34.5。

## 共用文件（`src/`）

所有机器相同，只有 `PNBUILD` 下的地方不同：

- `river_gen.asm`：`dl_deco` 调用 `pn_deco`（把装饰行放进行的图像）。
- `spans.asm`：`spans_clear` 调用 `img_clear`（所有行的代码变黑）。
- `play.asm`：`read_input` 与 TS-Conf 相同（没有 CAPS + 1、CAPS + 2、第二个 Kempston、Mega Drive
  手柄），以及 C：彩色或黑白（`colour_on`）；它的 CAPS + 3 在这里不起作用。
- `game.asm`：`tm_colour` 写边框（端口 $FE）。
- `vars.inc`：Atari 的 RAM 在 $6000（`ATARI_BASE`），`TEXT_LO` 移到其中，`SLOT_Y` 和 `SLOT_FLAGS`
  按 `SLOT_KIND`（`display` 中的 IY + d）。
- `ay_one.asm`、`sound_ay_noise.asm`：Pentagon 的声音，与 TS-Conf 和 Next 在 3.5 MHz 下的声音共用。
- `vars_shared.asm`：共用代码的变量，这里在 Atari RAM 的第 4 页（$6400-$64BF：游戏不碰它），启动时清零；那里不切换 bank，所以 `render_line` 在任何 bank 下都能读 `span_top` 和 `road_row`。`pokey_audf`、`pokey_audc` 在旁边（Next 和 TS-Conf 上它们必须在 `snd_ch` 之前）。
- `macros.inc`、`tables.inc`、`checks.asm`、`lz_unpack.asm`（在 `unpack.asm` 中）、`lr_msg.asm`（在 `load_rom.asm` 中）、`dh_tables.asm`：和其他机器上一样（[../CODE.zh.md](../CODE.zh.md)）。

## river_raid.asm：启动、循环、INT

| 例程 | 来自 | 做什么、怎么做 |
|---|---|---|
| `start` | RIVERRAI.C，`unpack` 之后 | `load_rom`（磁盘构建）、DI、屏幕 A 属性变黑、在 INT 时边框变黑、栈、IM 2；`init_tables`、`screens_init`、`shapes_make`、`bd_make`、`pp_make`、`rl_masks`、`pn_init`、`pn_widen`、`pd_init`、`dk_gen`、`cq_roads`、`tk_make`、`zz_make`、`rl_cache`、`ay_tables`、`ay_off`、`at_install`、`ay_resend`、`at_init_slots`、`at_make_rows`、`at_clear`、RANDOM 种子，然后 `lt_install`。 |
| `lt_install` | `start` 末尾 | 把后期代码（`render_late.asm`，保存在 bank 4）复制到启动自身的代码之上，然后 `restart`。`int_init`（bank 0）：IM 2 表、I；按帧长认出机器（`PIC_AT_128`；速度：`pn_speed`）。 |
| `restart` | `lt_install`、重置 | `tv_setup`、`img_clear`、变量、`start_attract`；落入 `main_frame`。 |
| `main_frame` | — | 上面的循环。 |
| `gf_a`、`gf_b`、`gf_c` | `main_frame` | 分成三部分的游戏帧（Next 和 TS-Conf 的 `main_frame`，去掉它们的画面）：开始（`read_input`、`prepare`；之后的显示由 `main_frame` 调用：`collide` 或 `display`）、主循环、其余。`gf_busy`：这一帧的复位路径，在 `gf_a` 中选定并保留给 `gf_b`。 |
| `gf_extra` | `main_frame` | 3 帧循环的中间一帧，没有画面：`gf_a`、`collide`、`EI`、`gf_b`、`gf_c`；`gf_fit` = `ints`。 |
| `gf_mode` | `main_frame` | 循环结束时，中断关闭：下一个循环的帧数（`gf_three`；快时 `gf_one`、`gf_two`），见上。 |
| `gf_pre`、`gf_mid` | `main_frame` | 画面之前、之后：见上（2 或 3 帧的循环：`gf_a`、`collide`；`gf_b`、`gf_c`、`gf_extra`）。 |
| `pn_speed`、`pn_waits` | `int_init`、`gf_speed`；`gf_mid`、`gf_mode` | 速度，快时 1 或 2 帧的循环；按它们设置等待（`pn_tab`）。 |
| `gf_speed`、`gf_calq` | `gf_mid`、`gf_mode` | 重新测速；是否该测（重置中）。 |
| `irq` | INT | `ints` + 1，保留 AF，`RET`（`irq_copy` 相同：用于检查）；中断保持关闭。 |
| `clear_layer2_page` | `busy` 期间的 `gf_b` | TS-Conf 的两帧黑画面，计数（`l2_clear`、`l2_wait`）：`pic_start` 把它们画成黑色。 |
| `BANK n`、`BANK_BC n`、`B4_CALL l`（宏） | 各处 | 把 bank n 放到 $C000：`LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A`（BANK_BC 保留 BC）；B4_CALL：bank 4、调用、回到 bank 0。 |

## render.asm：河流行、画面、面板

| 例程 | 来自 | 做什么、怎么做 | 周期 |
|---|---|---|---|
| `display_done` | `main_frame` | 在画面那一帧：`rd_top` = `span_top`，`spr_players`。 | |
| `img_clear` | `spans_clear` | 每行的代码为 `black_code`，环形缓冲从头开始。 | |
| `render_line` | `push_line` | `rl_make`（bank 0：行的数字、怎么生成它）；在块的中间行 `at_make`（bank 4）；bank 6：`cl_line`，块的颜色有变化时再 `at_build`；回到 bank 0。 | |
| `rl_make` | `render_line` | 行的 8 个数（水和河岸的间隙：按 `span_top` 取 `eg_*`、`bg_*`）放入 `rl_n`；它的图案（`rl_banks`：河岸按色调和位置，边缘按位置的第 0 位；水为空）。河上没有装饰：`rl_lines`。否则（`dk_find`）是装饰落在河岸上的简单行（`cq_make`、`cq_deco`；字由 `dk_putb` 生成，叠在河岸碎片字上的由 `dk_putbx`），或 `rl_draw` 写入 `rl_buf`，再在上面叠加它的行（`dk_put`）。 | 1 900 |
| `rl_lines` | `rl_make` | 没有装饰的行：`cq_make`（简单），否则 `rr_make`（它的段）。 | |
| `rr_make`、`rr_add` | `rl_lines` | 行的段（河岸、边缘、水）按顺序：每段的图案（`rr_pat`）和它结束的点（`rr_end`）。 | |
| `cr_body`、`cw_emit` | `cl_line` | 按段生成行的代码，从右开始：整字用一个 `LD DE,nn`（若 DE 中不是同一个值）和各一个 `PUSH DE`（`PUSH BC` $FFFF）；含段结尾的字：按 `cr_masks` 插入图案。 | |
| `rl_banks`、`rl_cache` | `rl_make` | 按行颜色亮度选河岸图案（和 Atari 一样：绿色，桥的路：`rd_pats`，越暗点越多），它的 `PUSH`（`PUSH BC` $FFFF；水是 `PUSH AF`，0）和它的河岸碎片（`cq_pieces`，4 组 `cq_road`）；只在颜色改变时重算。 | |
| `rl_draw` | `rl_make` | 从左一次画出行的 30 个字节：河岸、每个水间隔两侧各 4 个时钟的边缘、水，每段画到它的结尾（`rl_run`）。 | |
| `rl_run` | `rl_draw` | 一种图案的一段，从上一段结尾到时钟 A（`rl_dots`：它的点）：第一个字节用掩码（`rl_mask`、`rl_mask2`），中间的整字节跳进展开的填充，最后一个字节的点留给下一段。 | |
| `dk_find`、`dk_put` | `rl_make` | 行上装饰的那一行：它在 bank 1 中的块（`dk_tab`：按宽度和第一个点的位置，奇数移位按下一个偶数，向左 2 个点）；上一个会被记住（`dkc_*`）：如果位置是预期的，下一行的装饰行就是下一个块（`dkc_next`；字节和宽度用一次 16 位比较），否则按（它的字节位置 − 第一个的位置）/ W 求它的行；它在河上的字（`cq_w0`、`cq_w1`、`dk_n`）和进入 LDI 的跳转（`dk_jp`）。然后（`dk_put`）作用于 `rl_buf` 的字：每个 OR 它的图像，AND 它的 $FF 行（掩码 OR 图像）。 | 1 200 |
| `dk_putb` | `rl_make` | 简单行上装饰的字（`cq_w0` 到 `cq_w1`）写入 `rl_buf`：它叠加在河岸图案上的行（`rl_bank`：$FF、$DD、$77、$AA）用 LDI 复制（`dk_jp`，每组 10 个；bank 1 保持，bank 6 由 `render_line` 设置）；其他图案（闪烁行的 $55）：它 OR 图像，AND $FF 行。 | 1 000 |
| `dk_putbx` | `rl_make` | `dk_putb`，然后同样把它下面岸边片段的字（`cq_ovw`）写入 `cq_ovm`，并把这个字从河岸段中去掉（移动 `cq_w0` 或 `cq_w1`）。 | |
| `cl_line` | `render_line` | 行代码放在环的下一个位置（最长的放不下就从头开始），它的位置按编号存入 `ln_lo` / `ln_hi`。由 `cq_body`（简单行）、`cr_body`（按段）或按 `rl_buf` 的字（上面有装饰）生成：从右到左，字在 DE 中：`PUSH DE`；$FFFF：`PUSH BC`；0（水）：`PUSH AF`；否则 `LD DE,nn` / `PUSH DE`；然后 `LD HL` 为上一行的代码，`JP (IY)`。 | 1 200 |
| `sp_tank`、`sp_tk` | `spr_players`、`sp_set` | 坦克的条目：它带掩码的帧（bank 4），通过掩码绘制（SE_W 5）。 | |
| `row_addr` | `pp_make` | 第 B 行在屏幕 A 中河流的第一个字节。 | |
| `pic_start` | `main_frame` | 是否全黑（`pc_black`：重置的两帧），是否彩色（`pc_colour`）；`pc_code` 为顶行的代码（`rd_top` 处的 `ln_lo` 或 `black_code`）；`PIC_READY`。 | |
| `pic_draw` | `main_frame` | bank 6；`at_pic`；它的第一个跳转（`pd_go`，由 `at_kind` 设置）：彩色时 `at_go`（颜色行，然后 `pd_rows`），否则 `pd_rows`：HL 为顶行的代码，BC $FFFF，AF 0（`pd_af` 经 POP），`JP pp_rows`；到 `pp_end` 时恢复栈，`spr_draw`（全黑画面上不画），bank 0。第一幅画面设置屏幕 A 的属性（`screen_attrs`）。全黑画面之后循环到帧结束（`PIC_BLACK_PAD`），让它也越过下一个 INT。 | 43 000 |
| `black_code` | `pic_draw` | 15 个 `PUSH BC`、`JP (IY)`：黑行。 | |
| `char_put` | `pn_char` | 面板位置 A 的字符，字形 L（`panel_put.asm`，其代码包含在这里；加速构建的在 bank 3，`pc_char`，这里是它的入口）：它每行 12 个点写在屏幕 A 中它的字节处，8 行不用循环，每行用 `INC D` 到下一行，字符行的结尾在已知位置（`PN_CROSS`；各行的位置是常量 `PN_AT0`-`PN_AT2`、`PN_ATN`）（`CP_EVEN`：从 `pn_wfont` 取一个字节和下一个的左半；`CP_ODD`：从 `pn_wofont` 取一个字节的右半和下一个，字形在启动时移了 4 个点；切入 bank 3）。加速构建在 `pn_bits` 中标记该位置（`PN_MARK`）。 | ~820 |
| `needle_put` | `pn_frame` | 燃料指针（3 点，10 行）在时钟 A 处用 OR 画，并保存其下的 20 字节（`pn_under`，从 `pn_uaddr` 起）。 | |
| `needle_off` | `pn_frame` | 取下指针：把它下面的字节放回。 | |
| `screen_attrs` | `pic_draw` | 从 HL 起 B 行的属性：河流和面板的列白纸黑墨，其余黑色（第一幅画面：面板各行；河流各行由 `at_kind` 设置）。 | |

精灵图像的位置（`SHAPES_FROM`、`O1_N`、`O2_N`、`O4_N`、`PL_N`、`SPR_BANK`、`PL_BANK`、`TK_BANK`、
`sm_map*`、`o1`、`o2`、`o4`、`pn_wfont`、`pn_wofont`、`pl`、`pl_missile`）也在这里。

## render_late.asm：启动不需要的代码

按 $93F8 汇编（在固定代码之后），保存在 bank 4 的映像中，由 `lt_install` 复制到启动代码之上。

| 例程 | 来自 | 做什么、怎么做 |
|---|---|---|
| `cq_make` | `rl_lines`、`rl_make` | 简单行（与原版的行一样，$AA8C：整字节的段，边缘块按它在字节中的位置查表）：它岸线的第一个点（`cq_x`），2 或 4 条（`cq_k`），图案的块（`cq_hi4`）；不是简单行时 `cq_on` 为 0（闪烁的行、小岛、河流末端的边缘、两条岸线在一个字中）。 `cq_on`：0 不简单（一个字里有两条边，窄岛除外），1 简单，2 装饰在岸边片段的字上（`cq_deco`），3 窄岛（它的两条岸在一个字里）。 |
| `cq_body` | `cl_line` | 从右生成简单行的代码：每条岸线的整字段（`CQ_RUN`：`LD DE,nn` 和各一个 `PUSH DE`）、它的块（`cq_pieces` 的 1 或 2 个字）、直到行首的河岸（`cq_bank`）。 |
| `cq_bank` | `cq_body` | 由整字组成的一段河岸，其中装饰的字取自 `rl_buf`（`cq_w0` 到 `cq_w1`，每个 `LD DE,nn` / `PUSH DE`），两侧这段河岸的字就地生成（`CQ_RUN`，不调用）。 |
| `cq_bodyx`、`cq_fix` | `cl_line`（`cq_on` 2） | 在 `cq_pieces` 中替换装饰下岸边片段的字后的 `cq_body`（`cq_ovp`、`cq_ovm`），之后放回（`cq_fix`，通过打过补丁的 `cq_body` 结尾）；岛的成对河岸用 `cq_bankb`。 |
| `cq_bankb` | `cq_body` 的中间段（`cq_ova`） | 对岛的一对河岸替换片段，对另一对放回，然后 `cq_bank`。 |
| `cq_bodyj`、`cq_join` | `cl_line`（`cq_on` 3） | 窄岛：岸 3，由 `cq_join` 合成的岸 2 和岸 1 的字（`cr_masks`：它们之间的水点），若有则岸 1 的左字，岸 0，到行首的河岸。 |
| `pn_deco` | `dl_deco` | 正在生成的行上的装饰行（它的字节、宽度、位图），供 `rl_make` 使用（寄存器通过 EXX）。 |
| `cq_deco` | `rl_make` | 装饰的字是否位于简单行的岸上（若是，由 `cq_bank` 嵌入）。 它的最后一个或第一个字是岸边片段的字时（`.ovr`、`.ovl`：`cq_on` 2，片段的字在 `cq_ovw`，位置在 `cq_ovp`），否则不简单。 |
| `sd_base` | `spr_draw` | 按大小、奇偶和移位得到物体图像的块（64 个字，在一页内）。 |
| `pl_base` | `sp_set` | 按奇偶和移位得到玩家帧的块（16 个字）。 |

## colour.asm（bank 4）、colour_a.asm（在 $A334）：颜色

| 例程 | 来自 | 做什么、怎么做 |
|---|---|---|
| `at_make` | `render_line`（块的中间行） | 块的属性行（`at_buf`）：河岸格子 `AT_LAND`（绿），有水 `AT_MIXED`，全是水 `AT_WATER`（青），路 `AT_ROAD`（白）；展开的代码。 |
| `at_build` | `render_line` | 把块 k 的行像河流行那样变成代码（`AT_SLOTS + 80 k`，bank 6）：`PUSH BC` 绿，`PUSH AF` 青，`LD DE,nn` / `PUSH DE`，然后带下一块的 `LD HL`、`JP (IY)`。 |
| `at_pic` | `pic_draw` | 画面类型（黑、黑白、彩色：`at_state`）变了：`at_kind`；彩色时第一块的代码（`at_first`，按 `rd_top`）。 |
| `at_kind` | `at_pic` | 一次性设置河流的属性（0 或白纸）以及 `pic_draw` 的第一个跳转（`pd_go`：彩色时 `at_go`，否则 `pd_rows`）。 |
| `at_go` | `pic_draw` | BC 绿，AF 青，`JP at_rows`：18 个块（`LD SP`、`LD IY`、`JP (HL)`，由 `at_make_rows` 生成），最后一个跳到 `pd_rows`。 |
| `at_install` | `start` | 颜色代码放到 `AT_CODE`，`spr_draw` 放到 $A000，`ay_noise` 放到 $A600；噪声周期 31；`sd_rlo`、`sd_rhi`。 |
| `pp_make` | `start` | `pp_rows`：第 0-159 行，每行 8 字节：带该行在屏幕 A 中末尾的 `LD SP`，带下一块的 `LD IY`（最后一块为 `pp_end`），`JP (HL)`。 |
| `cq_roads` | `start` | `cq_road`：用 4 种较浅的河岸色调生成的 `cq_pieces`。 |
| `at_init_slots`、`at_make_rows`、`at_clear` | `start` | 块的代码为黑，`at_rows`，尚未生成任何内容。 |

## render_init.asm：启动的工作

| 例程 | 来自 | 做什么、怎么做 |
|---|---|---|
| `screens_init` | `start` | 清除屏幕 A 的位图（属性在第一幅画面之前为黑）。 |
| `shapes_make` | `start` | bank 7。表：`S1_EVEN`、`S1_ODD`（字节的 8 个点变成 12 个，按第一个时钟的奇偶）、`D3`（每个点三倍）。物体的行按类型在 `sm_map1/2/4` 中标记（它们的种类、两个方向，以及爆炸）；`.map` 给每个标记的行分配 j 并生成它：`.s1`（两种奇偶、8 种移位：`o1 + 3 j`，在 16 个 `O1_N` × 3 的块中；热气球用混合的，`.mix`）、`.s2`（`o2 + 4 j`）、`.s4`（`o4 + 7 j`），每个都通过 `.moved`（字节，然后 7 次右移一点）；`.words` 为映射表的偏移（3 j、4 j、7 j）。bank 3：`pl_make`、导弹（`pl_missile`，8 × 4 字节）、子弹的行（`bl_tab`，`.bl8`；奇数时钟时为它的点和下一个点）。 |
| `stretch` | `shapes_make` | 字节的 8 个点，每个按列表给定的宽度，变成 24 位。 |
| `pl_make` | `shapes_make` | 飞机的 10 帧、坦克的 8 帧和炮弹的 7 帧（卡带形状的指针）：每帧从第一个非空行到最后一行，移位后放进 `pl`（`.single`）；`pl_trim` 中为第一行的 k、上方的空行数、行数。 |
| `bd_make` | `start` | 桥的各行（第 14 类，`o4`，每种移位）轮流与 $77 和 $DD 做 AND，图案随画面移位（移位 s：旋转 s 个点），与 48K 和涡轮构建的 `u4`（绘制时移位）相同：三个构建一样。 |
| `rl_masks` | `start` | `rl_dots`（时钟对应的点）、`rl_mask`、`rl_mask2`。 |
| `pn_widen` | `start` | 面板的 64 个字符（`pn_font`）拉宽为 12 点，放进 `pn_wfont`（bank 3）。 |
| `dk_gen` | `start` | bank 1 中移位好的装饰行（`dk_tab`：按宽度和第一个点的位置）：对每种宽度和 4 种移位（第一个点在字中的 0、4、8、12）计算每行的掩码和图像，然后存成 5 行字，每行对应一种图案（`dg_pats`：$FF、0、河岸图案 $DD、$77、$AA；图案 AND 掩码，OR 图像）：14 620 字节。 |
| `tk_make` | `start` | 坦克的各帧，来自 `pl` 的行并带掩码（它的点和旁边的点，上下各多一行），已移位，在第 4 库：每行 4 个字节（`TK_ROW` 8，`TK_N` 77 行），第一个是它左边的字节（只有掩码：第 7 位上的点左边的那个点，与 48K 和涡轮构建相同）。 |
| `zz_make` | `start`，在 `tk_make` 之后 | 图像的奇数行反向存放（`o1`、`o2`、`pl`、`pl_missile`：按行地址），让 `spr_draw` 交替方向画行。 |

## spr_draw.asm：画面上的精灵

`spr_draw`（映像在 bank 4，由 `at_install` 放到 $A000）按 `spr_tab` 的顺序遍历开启的条目：通过
`sd_rlo` / `sd_rhi` 得到它的行的第一个字节；物体的图像（bank 7：按映射表的偏移 + 按大小、奇偶和移位的
`sd_base`）；玩家的图像（bank 3，坦克为 4）。然后按宽度（IYH 中的 `SE_W`）：`.w3`（每行 3 字节用
`POP`，OR）、`.w4`（4 字节用 `POP`）、`.x3`（3 字节用 XOR：喷气机）、`.m3`（坦克：用 `POP DE` 取掩码和
图像，AND，然后 OR）、`.w7`（7 字节，OR）、`.b1`（子弹：它的 3 字节来自条目，每行）。`.x3`、`.w3`、
`.w4` 交替从左到右和从右到左画行（`.a3f`、`.b3r`、`.a3r`、`.b3f`；`.a4f`、`.a4r`：第一行的方向由图像
地址的第 0 位决定，4 字节时为第 2 位）；`SD_CNT` 为到字符格结尾的行数，`SD_NX` 为下一个字符格（像从
行的第一个字节算起：`SD_ROW`、`SD_NX` 的 K），`SD_ROW` 为下一行。中断关闭：`POP` 读取图像（`sd_sp`
为栈）。

## sprites.asm：精灵条目

一个条目（8 字节，`SE_*`）：它在河流上的第一行（$FF：关闭）、行数、字节、移位（0-7，子弹为它自己的）、
宽度（3、4、7；1：单倍用 XOR；2：子弹；5：用掩码）、图像（物体为它的行和大小；玩家为地址）。
`SPR_N` = 16，按绘制顺序：子弹、导弹、炮弹、11 个槽、坦克、飞机。

| 例程 | 来自 | 做什么、怎么做 |
|---|---|---|
| `obj_off` | `display` | 关闭各槽的条目（展开的代码）。 |
| `ds_obj` | `display`，每个物体（`render_late.asm`） | 一遍写出它的条目，值都在寄存器里：河上的行（`ds_rowp` 的低字节：它图像的行）、按大小的映射（0、1、2；+ 4 为奇数时钟的图像：单倍的按 X 的奇偶，油库从不，气球总是）、宽度（3、4、7；喷气机为 1，用 XOR）、X 的点（`sx_dot`）。 |
| `spr_players` | `display_done` | 玩家的条目：飞机（按 `pl_trim` 的帧，`sp_seta`）、子弹（8 行；它的行来自 `bl_tab`）、坦克（`sp_tank`）、直升机导弹、炮弹。 |
| `sp_set` | `ds_obj`、`spr_players` | 屏幕上的点（`sx_dot` 通过 DE：它的字节和移位），单倍的奇偶（+4）；河流上方的行丢弃，下方不会有行；玩家的图像为 `pl_base` + 3 k；导弹为 `pl_missile + 4 s`；坦克为 `sp_tk`。 |
| `sp_seta` | `spr_players` | `sp_set`，总是用偶数时钟的图像（较粗的那个）。 |

## panel_pn.asm：面板、装饰

| 例程 | 来自 | 做什么、怎么做 |
|---|---|---|
| `pn_init` | `start` | 面板的字符集，与游戏在 $0800 处构建的一样（系统字体和卡带的字符），放进 `pn_font`；全部画出。 |
| `pn_frame` | `gf_c` | `panel_colours`（src/panel_colours.asm）、`pn_reblink`；变化的位置（`pf_dirty`），或每帧 10 个画全部（`pn_rest`；先移走指针）；指针在燃料现在的位置（移动了：`needle_off`、`needle_put`）。 |
| `pn_char` | `pn_frame` | 把一个位置的字符代码交给 `char_put`（128K 的，`PN_GLYPH_BANK0`：字形在这里定，熄灭的颜色为 0；其他构建在 `char_put` 中）。 |
| `pn_reblink` | `pn_frame` | `panel_reblink.asm`（128K 的在晚期代码中，涡轮构建的经 `panel_put.asm` 在第 3 库，48K 的也在那里）：熄灭的颜色变了（`pn_blink`）：移走指针，重画这种颜色的字符（熄灭时看不见）。 |
| `pd_init` | `start` | 装饰中每个 4 时钟的字节：它 6 个点的掩码，黑、河岸和边缘（`pd_black`、`pd_bank`、`pd_edge`）。 |

## sound_ay.asm、load_rom.asm、unpack.asm

- `sound_ay.asm`：`src/ay_tones.asm` 和 `src/ay_one.asm`（一个 AY：POKEY 1 在 A，3 在 C，2 和 4 在 B，
  2 优先于 4；`ay_out` 只输出改变的寄存器，`ay_shown`；`ay_resend` 输出全部）；`ay_noise`
  （`src/sound_ay_noise.asm`）在 bank 4 的映像中，放到 $A600。
- `load_rom.asm`：通过 TR-DOS（#3D13）读卡带：A 驱动器，然后 B；目录读到 Atari RAM 的位置，找到
  RIVERRAI.D（大小写均可）并读到 $A000；磁盘错误通过 `lr_derr` 返回（TR-DOS 返回 BASIC 的出口被截获：
  `lr_hook`）；没有文件时 `lr_msg` 并等待按键。
- `load_tap.asm`（`-DTAPE`，磁带的构建）：用 ROM 的 LD-BYTES 从磁带读卡带：下一个 8192 字节的块
  （其前面的文件头跳过）。等待时蓝底显示提示（`lr_msg`，不等按键：`LR_NO_KEYS`），条纹之间边框为蓝色；读完立即变黑。
- `unpack.asm`：RIVERRAI.C 的解压器（复制到 $6000），以及构建时由 `lz_pack.lua` 压缩的数据流：bank 0、
  程序、bank 4 的代码。

## 加速构建自己的文件

| 文件 | 内容 |
|---|---|
| `cfg.inc` | 构建的模块：`PN_ONE_SCREEN` / `PN_TWO_SCREENS`、`PN_RING_C000` / `PN_RING_8000`、`PN_SPR_MOVED` / `PN_SPR_PLAIN`、`PN_DECO_MOVED`、`PN_COLOUR`；`BUILD_TURBO` 选择加速构建的那些。 |
| `pic_two.asm`（bank 7） | `pic_draw7`：把画面画进未显示的屏幕（显示 A 时为 B，否则为 A）：按屏幕设定 `pt_hi` 和 `spr_draw7.scr`，`at_go` 跳到 `at_rows` 或 `at_rows_b`（颜色行的 18 个块，每个屏幕一份），`at_pic`，各行（`pd_rows`），中断始终关闭；在 `pp_end` `spr_draw7`，`pic_show`。`pic_flip`（在 INT 时：`pn_copy`，用 `pn_7ffd` 切换显示的屏幕）。`pn_copy`、`pn_char2`、`pn_cp2`：指针在 B 中当时（`pn_bwas`）和现在的位置，被标记的位置，每个用围绕字符行结尾的两个简单循环从 A 复制到 B。 |
| `render.asm`（`PN_RING_8000`） | `pd_rows`（$8000 页）：屏幕 A 的行把 bank 5 放到 $C000，B 的行保留 bank 7；`pd_end`（最后一块的：它的栈是守卫 `pd_af`，bank 7，`pp_end`）。 |
| `spr_plain.asm`（bank 7，`SPR_DRAW_AT`） | `spr_draw7`：`spr_tab` 的条目，图像未移位，中断关闭（`.ei`：恢复原状），SP 保存在 `sd_sp`。`.scr`：所画屏幕中该行的第一个字节；`.fits`：按宽度和移位选代码，B 和 C 是到字符结尾及之后的行数，SP 指向图像。单个和喷气机 `SP_ROW2`（`POP DE`，在 E、D、A 中移位：n < 5 右移 n，否则左移 8 − n），双倍 `SP_ROW3`（`POP DE`、`DEC SP`、`POP AF`；AF' 存第三个的一部分），四倍 `.w6`（3 次 `POP BC`，每个字节经 `HT` 按 `SP_QB`），行用 `INC H`、`DJNZ`，`.nx`（下一个字符，经 `.nxj` 返回），`.nxe` 恢复栈。坦克 `.tk`：它的行用 `POP` 读（遮罩 m0-m2，图像 p0-p2），向右（`.tkr`）或向左（`.tkl`）经步骤链 `.tsrm`、`.tsrp`、`.tslm`、`.tslp`（每步 7 字节，一页，按低字节进入），它们的结尾（`.tsrmj` …）按它的位置跳到写入（`.tktab`：全在屏幕上；越过左边缘时字节 1-3；越过右边缘时从第 31 列往回 1-3 个字节）；`.tkd` 下一行。`.redge` 越过右边缘的物体，`.rbe` 子弹的。每个画面约 26 300 周期（全速玩家，从第 50 座桥开始）。 |
| `spr_plain_init.asm` | 启动时把图像加宽 1.5 倍，不移位：`shapes_make`、`pl_make`（到 `u1`、`u2`、`u4`、`ppl`、`pmis`）、`tk_make`（每行 6 字节：遮罩和图像，两种奇偶，右移一个点），地图的 v。 |
| `sp_tank.asm`（bank 0） | `sp_tank`：坦克的条目（它的帧在 bank 7）。 |
| `panel_put.asm` | `char_put`（`pc_char`）、`needle_put`（`pc_needle`）、`needle_off`（`pc_noff`）：两个构建都用；加速构建的在 bank 3，带它的字形，位置标记在 `pn_bits`，指针在 `pn_any`。 |
| `lm_rl.asm`、`lm_drot.asm`、`lm_runs.asm`、`lm_draw.asm`、`lm_emit.asm`、`lm_tables.asm`、`late_cq.asm`、`late_deco.asm`、`late_emit.asm` | 按部分拆开的行构造器，每部分包含在它在 128K 构建中原来的位置（该构建逐字节相同）；加速构建把它们汇编到 bank 4 的 $C000（`lm_image`），`render_line` 是它的入口。 |

## 48K 构建自己的文件（`BUILD_48K`，进行中）

| 文件 | 内容 |
|---|---|
| `render48.asm` | 48K 的画面：各行代码的环。`render_line`（`rq_make`：最新一行的颜色和装饰放进 `rq_new`；早 16 行的那一行（`rl_line`）从它的 `rq` 项取出：它的 30 个字节放进 `rl_buf`，经 `pd_put` 加上装饰，然后 `cl_gen`：从右起它的代码，15 个 `PUSH` 和 `JP (IY)`：$0000 用 `PUSH AF`，$FFFF 用 `PUSH BC`，第一个其他的字一次放进 DE 再 `PUSH DE`，其余经 HL，用 `LD HL,nn`，或只变了一个字节时用 `LD H,n` / `LD L,n`；字放在 B、C，DE 和 HL 的字放在它自己的 `CP` 里，加载后改写跳到加载处的 `JR`），`cl_make`（代码放到环的下一个位置，`rv_regs` 的片段以 32 字节为单位，片段不够 `CL_MAX` 时经 `cl_tmp`），`cl_drop`（代码被覆盖的最旧的行：`cl_black`；`CL_AGE` 使它们少于 256），`pic_draw`（黑色，或 `rv_draw`；河流的属性从第 `RV_TOP` 行起），`rv_draw`（按 128K 的顺序把精灵放进 `CO_LST`：`spr_tab` 的顺序，子弹、导弹、炮弹和坦克按它们的键，飞机最后；`co_sort`：按它们第一行所在的行对放进 `co_sq`；然后 main48.asm 的 `co_run`：河流的行从偶数行起每次两行（`rv_rows.two`），再 `co_mrow`：开着的精灵（`co_tab`，按它们的位置，后面是 $FF）各画自己的两行（`co_resume`），在这里开始的（`co_nk`、`co_nkp`）夹在其中（`co_start`，在 `CO_STK` 的空闲栈上）；没有精灵的行一次画完），`rv_rows`（从 `rv_r1` 到 A 的行，它的循环在另一组寄存器里：HL' 屏幕中该行的末端（`rv_ix`），DE' 它在 `ln_lo` 中的行（`rv_ln`），B' 剩下的行数；每行经 `JP (IX)` 执行该行的代码，SP 取自 HL'，经 `JP (IY)` 返回；AF' 存放 $0000），`sx_get`、`river_attrs`、`screen_attrs`。中断（`int48.asm`）只恢复 SP 下面的 2 个屏幕字节；那里还有 `co_yield`、`co_resume`、`co_done`（精灵的 BC、HL、IX、IY 在它的栈上）；`ih_ahead`：m48 在它的 INT 之前执行的帧（那个 INT 不再执行帧）。 |
| `spr_plain.asm`（`PN_48K`） | `spr_one`：画一个表项（SP 保存，`.drawn`）；`.ei` 为 NOP；玩家的画面与物体的映射以 $80 区分（它们在 $8000 页）。 |
| `spr_plain_init.asm`、`sprites.asm`、`ds_obj.asm`（`PN_48K`） | `pl_make`：飞机的偶数行和炮弹的行放进 `ppl`，坦克的行放在屏幕中（`PL_TMP`）给 `tk_make`；`sp_set`、`sp_seta`、`ds_obj` 用 `sx_get`。 |
| `unpack.asm`（`PN_48K`） | 在 $6000：bank 0 的流、`load_rom`、程序的流、`start`。 |

内存（48K 构建）：$4000 屏幕；$5B00 8 个槽（启动时是不使用的 `ay_fntsc`）；$5C00 变量（`ay_fpal` $5C8F），`spr_tab` $5E00，AY 噪声的代码 `ay_noise` $5EC0，$6000 以下 128 字节的栈；$6000 Atari 的 RAM（$60E0 一个槽，`ln_lo`、`ln_hi` $6100，`rl_dots` $6300，`rq` 的变量 $64C8，$64E0 一个槽，$6560 一个，`rq` $6580，面板的字形 `pn_wfont` $6B00，`pn_gmap` $6F00，$6F40 6 个槽，面板字符之后 $7040 5 个，碰撞表 $7100）；$8000 程序（`render_line` $8291，`rv_draw` $87AC，`spr_draw7` $8F70）到 $97B2，2 个槽，`sm_map1` $9800，`INT_TABLE` $9B00，`u1` $9C01，`ppl` $A0F9，`TK_AT` $A273，从 $A620（启动代码运行完之前在那里）到 $B47F 的 115 个槽；$B48D 卡带的数据；$C000 游戏（bank 0：`ay_frame` $F780，`gf_mid` $FA22，`collide` $FCBD），从 $FF00 起 8 个槽。共 147 个槽，需要 146 个。

## 工具（`src/pentagon/tools/`）

- `pncheck.cpp`：在 Xpeccy+ 的 Pentagon 上运行测试构建（`-DTEST`），与 C++ 移植版并行：每帧之后比较
  游戏状态、河流生成器和面板；每条河流行的代码被解码，并与生成它的行比较，每幅画面的行与它的行比较；
  环形缓冲从不占用画面仍需要的行。它的选项在文件开头。
- `mktrd.py`：带 RIVERRAI.B、RIVERRAS（速度测试）、RIVERRAI.C（128K 构建）、RIVERRAT（加速构建）以及（有 ROM 时）RIVERRAI.D 的磁盘（TRD 或 SCL）。
- `mktap.py`：带 BASIC 加载器、"Speed"、128K 构建、加速构建以及（给出 ROM 时）卡带的磁带；`rom2tap.py`、`rom2trd.py`：把你的 ROM 追加到磁带、磁盘。
- `pndetect.py`：速度测试（在 $8000 计数一帧，每计数 35 周期；3 000 及以上：7 MHz 及以上），用于磁盘和磁带。
- `over.py`、`slow.py`、`symmap.py`：按例程统计 `PNOVER` / `PNSLOW`（`symmap.py`：地址和 $C000 处的
  bank 对应到例程名）。
- `cycles.py`：比较两个 `PNCYC` 文件：各循环的帧数和工作量、慢的循环。
- `beam.py`：`PNBEAM` 的画面相对光束的情况：每幅的窗口和它自己的开始时刻。 （从 INT 处理程序算起，比 INT 晚 20-23 个周期；射线的 17 989 是 Xpeccy+ 的 Pentagon 布局）。`PNMACHINE=ZX128`：128K 的 14 365 和每行 228。 `PNTURBO=2`：以处理器周期计，是光束周期的两倍。
- `routes.sh`：虚拟玩家从第 1 座桥起、种子 1-27 的慢画面（FRAMES 个游戏帧：8 600 大约到第 10 座桥，18 500 大约到第 20 座），按种子列出，以及总数、总和和最差的一幅：改动的收益要在全部路线上衡量，而不是一条。
- 加速构建下的 `pncheck`：PNMACHINE=P1024、SCORPTP、ATMTP（PNATMWAIT）；检查精灵的写入是否在其位置，显示 B 时 B 的面板是否等于 A 的；PNFRAMES（PNCOUNT）、PNHEAVY 加 PNFRAMEPROF（PNFRAMEFROM）、PNLONG、PNSHOT/PNSHOTN、PNSHOTHASH（PNHASH31）。
- `pncheck` 的测量选项：PNOVLO/PNOVHI（PNOVER 中更多画面），PNPHASE（它的周期按循环的各部分），PNSPRB、PNSND、PNSKIP（每幅画面一行：跳过某项工作最多能省多少：空字节上的精灵字节，POKEY 不变时的 AY，屏幕上已有的字）。
