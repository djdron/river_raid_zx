# Pentagon 移植版的汇编源代码，逐个文件

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | 中文 | [日本語](CODE.ja.md)

写给想阅读 Pentagon 移植版代码或让它更快的 Z80 程序员。游戏本身（逻辑、河流生成器、物体放置和
碰撞、声音驱动）是所有移植版在 `src/` 中共用的代码；[../CODE.zh.md](../CODE.zh.md) 描述了这些
例程，本文只说明这里改变了什么。Pentagon 特有的部分在 `src/pentagon/`（光束之后的画面、河流行的
代码、精灵、面板、AY 音调、从 TR-DOS 磁盘启动），这里逐个例程描述，并给出开销。概要见
[README.zh.md](README.zh.md)，原因见 [NOTES.zh.md](NOTES.zh.md)。

## Pentagon 与 Next 和 TS-Conf 对比

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | 3.5 MHz Z80，每帧 71 680 周期，无争用 |
| 帧 | 每帧一个游戏帧，活动画面一次完成（`apply`） | 每张画面 2 个游戏帧：HALT、工作、中断关闭时在光束之后绘制画面（`main_frame`） |
| 内存 | 任意位置的 8K 或 16K 窗口 | $4000 bank 5 和 $8000 bank 2 固定；只有 $C000 切换（`BANK n`：当场写出 $7FFD 的值） |
| 河流 | 硬件滚动的彩色层，新行写入其行 | Spectrum 屏幕，黑白：每行一次转换为推入其 30 字节的代码（bank 3）；一张画面执行 160 段 |
| 每行的河岸颜色 | 每种颜色一个调色板条目 | 无：黑色，隔点的边缘，白色的水 |
| 精灵 | 硬件精灵 | 以 OR / XOR 叠加到河流上，图像在启动时放宽并位移（bank 7、6） |
| 面板 | tilemap / tile 层 1、滚动文字、标志 | 屏幕第 160-191 行的 3 行字符，变化时写入；无滚动文字和标志 |
| 声音 | 模拟 POKEY（DAC、General Sound、Covox），AY 上的音调 | 只有 AY 上的纯音 |
| 卡带 | esxDOS / SD 卡 | TR-DOS：A 或 B 驱动器上的 RIVERRAI.D |
| 工具 | `nxcheck`、`tscheck` | `pncheck`（Xpeccy+ 的 Pentagon 核心）、`tools/over.py`、`tools/slow.py`、`tools/beam.py` |

## 数据

3.5 MHz 下的周期；一张画面 2 帧，143 360 周期。`pncheck` 的 `the work` 是每帧不含 HALT 的周期：
attract 模式约 56 900，虚拟玩家从第 80 座桥约 58 600，`-stress` 从第 80 座桥约 59 400。虚拟玩家
从第 5 座桥开始、不会坠毁时的慢画面（占 3 帧）（`PNOVER=文件`，然后
`tools/over.py 文件 build/test.sym`）：每张画面约 151 700 周期。

| 例程 | 周期 | 文件 |
|---|---|---|
| 行代码（河流行） | 38 100 | （bank 3） |
| `spr_draw` | 18 000 | render_init |
| `dh_pf` | 9 500 | dh_pf（共用） |
| `display` | 9 900 | display_simple（共用） |
| `cl_line` | 6 900 | render |
| `rl_run` | 6 800 | render |
| `ds_edge_test` | 5 800 | display_simple（共用） |
| 行间小块（`pp_rows`） | 4 500 | （bank 5） |
| `sp_set` | 4 300 | sprites |
| `move_objects` | 3 000 | game（共用） |
| `pic_sort` | 2 700 | render |
| `rl_make` | 2 400 | render |
| `dh_lists` | 2 200 | display_hits（共用） |
| 画面前的等待（`main_frame`） | 2 200 | river_raid |
| `ds_obj` | 1 800 | sprites |
| `rl_draw` | 1 600 | render |
| `sound_driver` | 1 500 | sound（共用） |
| `ay_out` | 1 200 | sound_ay |

（`over.py` 用地址下方最近的全局标签命名例程；bank 3 中的代码记为 "the lines' code"，小块的代码
记为 "(pic_draw blocks)"。启动工作算在第一张画面里：把它排除。）

## 代码运行时的内存

| 地址 | bank | 内容 |
|---|---|---|
| $4000-$5AFF | 5 | 屏幕 A |
| $5B00-$5C00 | 5 | IM 2 表（257 个字节 $5C），INT 的 JP 在 $5C5C |
| $5C01-$5EEF | 5 | `rl_mask2`、`rl_mask`（与 `rl_buf` 同页）、`rl_buf`、变量、`ay_fpal`、`pl_trim`、`spr_tab`（在 $5E00）、`bl_tab`、`sd_order`、`sd_rows` |
| $5F00-$5FFF | 5 | 栈 |
| $6000-$7FFF | 5 | Atari 的 RAM（其 $0000-$1FFF）；空隙中有 `ln_lo`、`ln_hi`（$0100、$0200）、`rl_dots`（$0300）、`ov_exp4`（$0600）、碰撞表（HT，$0A00，$1000-$1FFF）、`pp_rows`（$0B00-$0FFF） |
| $8000-$8A2B | 2 | 程序：帧、画面、变量；`ov_exp2` 在 $8800 |
| $8A2C-$9DFF | 2 | 启动代码和表（`S1_ODD`、`D3`、`S1_EVEN`）：执行后空闲 |
| $9E00-$9FF1 | 2 | `spr_draw`，启动时复制到这里 |
| $A000-$BFFF | 2 | 卡带；从 $B48D 起使用其数据 |
| $C000-$FFFF | 0 | 游戏（到 $ECF6）、行的表（`eg_*`、`bg_*`、`edge_*`……）、变量、`pn_font`（仅启动用） |
| $C000-$FEFF | 3 | 河流行的代码（环形缓冲区） |
| $C000-$F8FF | 7 | `sm_map1/2/4`，物体图像 `o1`、`o2`、`o4` |
| $C000-$EAEF | 6 | `pn_wfont`（放宽的面板字符），玩家图像 `pl`、`pl_missile` |

bank 1 和 4 空闲，bank 7 的 $F900-$FFFF 和 bank 6 的 $EAF0-$FFFF 也空闲。

## 循环

`main_frame`（river_raid.asm）：

1. `EI`、`HALT`：循环从 INT 开始；INT 只结束 HALT（`irq`：`RET`，中断保持关闭）。
2. 上一张画面所在帧的 `gf_c`（第一轮之后，`gf_due`）：`vbi`、`pn_frame`、`ay_frame`、
   `step_done`（检查在这里比较游戏）。
3. 下一帧的 `gf_a`（`spr_on` 0）：`read_input`、`prepare`、`display`、`display_done`。
4. 画面就绪（`pic_phase`）：`pic_sort`、等待、`pic_draw`。等待：（24 000 − 9 500 − 1 750 × 精灵
   数）周期，全黑画面加 2 500，不少于 0；每步 26 周期。重开的帧（`gf_busy`）中不计精灵。
5. `gf_b`（`main_loop`，重开期间为 `clear_layer2_page` 和 `finish_reset`）和 `gf_c`。
6. 下一张画面所在的帧（`spr_on` 1）：`gf_a`（其 `display` 设置精灵条目，`display_done` 设置顶行
   `rd_top` 和玩家条目）、`gf_b`；`pic_start`。

## 共用文件（`src/`）

除 `PNBUILD` 标明之处外，所有机器相同：

- `river_gen.asm`：`dl_deco` 调用 `pn_deco`（把装饰的行放进行图像）。
- `spans.asm`：`spans_clear` 调用 `img_clear`（每行的代码设为黑色）。
- `play.asm`：`read_input` 与 TS-Conf 相同（没有 CAPS + 1、CAPS + 2、第二个 Kempston、Mega
  Drive 手柄）；其 CAPS + 3 在这里不起作用。
- `game.asm`：`tm_colour` 写边框（端口 $FE）。
- `vars.inc`：Atari 的 RAM 在 $6000（`ATARI_BASE`），`TEXT_LO` 在其中上移。

## river_raid.asm：启动、循环、INT

| 例程 | 调用者 | 内容与做法 |
|---|---|---|
| `start` | RIVERRAI.C，`unpack` 之后 | `load_rom`（磁盘构建）、DI、屏幕 A 属性设黑、在一个 INT 时边框设黑、栈、IM 2；`init_tables`、`screens_init`、`shapes_make`、`spr_install`、`pp_make`、`rl_masks`、`pn_init`、`pn_widen`、`pd_init`、`ay_tables`、`ay_off`、RANDOM 种子，然后 `restart`。 |
| `restart` | `start`、重开 | `tv_setup`、`img_clear`、变量、`start_attract`；落入 `main_frame`。 |
| `main_frame` | — | 上面的循环。 |
| `gf_a`、`gf_b`、`gf_c` | `main_frame` | 一个游戏帧分三部分（Next 和 TS-Conf 的 `main_frame` 去掉画面部分）：开始到 display、主循环、其余。`gf_busy`：该帧的重开路径，在 `gf_a` 中选定并保存给 `gf_b`。 |
| `irq` | INT | `RET`（`irq_copy` 相同：供检查用）。 |
| `clear_layer2_page` | `busy` 期间的 `gf_b` | TS-Conf 黑色画面的两帧，倒计时（`l2_clear`、`l2_wait`）：`pic_start` 把它们画成黑色。 |
| `BANK n`、`BANK_BC n`（宏） | 各处 | 把 bank n 放到 $C000：`LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A`（BANK_BC 保留 BC）。 |

## render.asm：河流行、画面、面板

| 例程 | 调用者 | 内容与做法 | 周期 |
|---|---|---|---|
| `display_done` | `gf_a` | 在画面所在帧：`rd_top` = `span_top`，`spr_players`。 | |
| `img_clear` | `spans_clear` | 每行的代码设为 `black_code`，环形缓冲区从头开始。 | |
| `render_line` | `push_line` | `rl_make`（切到 bank 0：该行的数字），然后切到 bank 3 执行 `cl_line`，再切回 bank 0。 | |
| `rl_make` | `render_line` | 该行的 8 个数字（水和河岸的间隙：`span_top` 处的 `eg_*`、`bg_*`）到 `rl_n`；按位置最低 2 位决定的图案（`drot`：河岸、边缘、水）；`rl_draw` 画进 `rl_buf`；装饰的行（`pd_on`：由 `pn_deco` 设置）通过 `rd_c0`-`rd_c3` 覆盖在上面（为该行设置的常量：河岸、边缘和黑色在水的图案中改变的部分）。 | 每行 1 200 |
| `rl_draw` | `rl_make` | 一次从左到右画出该行的 30 字节：河岸、每个水间隙两侧各 4 个边缘色钟、水，每段画到其末尾（`rl_run`）。 | |
| `rl_run` | `rl_draw` | 一个图案从上一段末尾画到色钟 A（`rl_dots`：其点）：第一个字节带掩码（`rl_mask`、`rl_mask2`），中间的整字节跳入展开的填充（`.fill`，每字节 2 字节代码），最后一个字节的点保存给下一段。 | |
| `cl_line` | `render_line` | 该行的代码放到环形缓冲区的下一个位置（放不下最长的一行时从头开始），按行号把位置记到 `ln_lo` / `ln_hi`。从右往左：与 DE 相同的字：`PUSH DE`；$FFFF：`PUSH BC`；否则 `LD DE,nn` / `PUSH DE`；然后 `LD HL` 为上一行的代码，`JP (IY)`。 | 每行 3 500 |
| `row_addr` | 面板、`pp_make` | 第 B 行河流的第一个字节在屏幕 A 中的地址。 | |
| `pic_start` | `main_frame` | 全黑（`pc_black`：重开的两帧、颜色关闭）与否；`pc_code` 为第二行的行代码（`rd_top + 1` 处的 `ln_lo`，或 `black_code`）；`PIC_READY`。 | |
| `pic_sort` | `main_frame`，等待之前 | 开启的精灵条目按首行（插入排序，稳定）放进 `sd_order`，然后 $FF；其行在 `sd_rows`（往后 32），数量在 `sd_order + 31`（供等待用）。 | 2 700 |
| `pic_draw` | `main_frame` | bank 3；顶行黑色；BC 为 $FFFF；保存栈；`JP pp_rows`（第 1 行的小块）；在 `pp_end` 恢复栈，`spr_draw`，bank 0。第一张画面设置屏幕 A 的属性（`screen_attrs`）。全黑画面上不画精灵；之后一个循环使它超过一帧（`PIC_BLACK_PAD`），这样它也越过下一个 INT。 | 43 000 |
| `black_code` | `pic_draw` | 15 个 `PUSH BC`，`JP (IY)`：一条黑色行。 | |
| `char_put` | `pn_char` | 面板位置 A 的字符，字形 L：其各行的 12 点（`pn_wfont`，切到 bank 6）写到屏幕 A 中其字节（奇数位置从字节中间开始），8 行。 | |
| `needle_put` | `pn_frame` | 燃料指针（3 点，10 行）以 OR 画在色钟 A。 | |
| `screen_attrs` | `pic_draw` | 属性：河流和面板的列为白纸黑墨，其余黑色。 | |

这里也定义了精灵图像的位置（`SHAPES_FROM`、`O1_N`、`O2_N`、`O4_N`、`PL_N`、`SPR_BANK`、
`PL_BANK`、`sm_map*`、`o1`、`o2`、`o4`、`pn_wfont`、`pl`、`pl_missile`）和 `sd_list` 的位置。

## render_init.asm：启动工作和 spr_draw

| 例程 | 调用者 | 内容与做法 |
|---|---|---|
| `screens_init` | `start` | 清除屏幕 A 的位图（属性在第一张画面前保持黑色）。 |
| `shapes_make` | `start` | 切到 bank 7。表：`S1_EVEN`、`S1_ODD`（一个字节的 8 点变为 12 点，按首个色钟的奇偶）、`D3`（每点 3 倍）。按类型在 `sm_map1/2/4` 中标记物体的行（其类别、两个方向，以及爆炸的）；`.map` 给每个标记的行分配 j 并生成它：`.s1`（`.single`：两种奇偶、8 种位移：`o1 + 3 j`，在 `O1_N` × 3 的 16 块中）、`.s2`（`o2 + 4 j`）、`.s4`（`o4 + 7 j`：`ov_exp2` 的两个字节，各自 D3），每个都通过 `.moved`（字节，然后 7 次各右移一点）。切到 bank 6：`pl_make`、导弹（`pl_missile`，8 × 4 字节）、子弹的行（`bl_tab`、`.bl8`）。 |
| `stretch` | `shapes_make` | 一个字节的 8 点，每点按列表给定的宽度，放进 24 位。 |
| `pl_make` | `shapes_make` | 飞机的 10 帧、坦克的 8 帧、炮弹的 7 帧（卡带的形状指针）：每帧从第一个非空行到最后一个非空行，位移后放进 `pl`（一个接一个，k 从 0 开始，`.single`）；`pl_trim` 中记录第一个的 k、上方空行数、行数。 |
| `pp_make` | `start` | `pp_rows`：第 1-159 行，每行 8 字节：`LD SP` 为该行在屏幕 A 中的末尾，`LD IY` 为下一块（最后一块为 `pp_end`），`JP (HL)`。 |
| `rl_masks` | `start` | `rl_dots`（一个色钟的点）、`rl_mask`、`rl_mask2`。 |
| `pn_widen` | `start` | 面板的 64 个字符（`pn_font`）放宽到 12 点，放进 `pn_wfont`（bank 6）。 |
| `spr_install` | `start` | 把 `spr_draw` 放到 $9E00（启动表之后）。 |
| `spr_draw` | `pic_draw` | 对 `sd_order` 中每个条目：当场计算其行在屏幕 A 中的地址；其字段（`spr_tab`，一页）；物体的图像：bank 7，`.place`（其映射表的 j，然后按奇偶和位移得到 `o1 + 3 j`，按位移得到 `o2 + 4 j`、`o4 + 7 j`：表 `.t1`、`.t2`、`.t4`）；玩家的：bank 6，其条目中的图像。然后按宽度：`.w3`（以 OR 写 3 字节）、`.x3`（以 XOR 写 3 字节）、`.w4`、`.w7`、`.b1`（子弹：条目中的 3 字节，每行都写）；下移一行（`SD_ROW`）。 |

## sprites.asm：精灵条目

一个条目（8 字节，`SE_*`）：其在河流上的首行（$FF：关闭）、行数、字节、位移（0-7）、子弹的位移、
宽度（3、4、7；1：单倍 XOR；2：子弹）、图像（物体：其行和尺寸；玩家：bank 6 中的地址）。`SPR_N`
= 16：11 个槽，5 个玩家。

| 例程 | 调用者 | 内容与做法 |
|---|---|---|
| `obj_off` | `display` | 在画面所在帧：关闭各槽的条目。 |
| `ds_obj` | `display`，每个物体 | 其条目：行（`ds_rowp`）、其尺寸的映射表（0、1、2）、宽度（3、4、7）、`sp_set`；喷气机的条目用 XOR（`sp_xor`）。 |
| `spr_players` | `display_done` | 玩家条目：飞机（按 `pl_trim` 取其帧）、子弹（8 行；其 `bl_tab` 行放入条目）、坦克（XOR）、直升机导弹、坦克炮弹。 |
| `sp_set` | `ds_obj`、`spr_players` | 屏幕上的点（河流的：8 + k + (k + 1) / 2，k = X − 48）、其字节和位移；单倍的奇偶（+4）；河流上方的行去掉，超出下方的不画；玩家的图像：`pl + (8 p + s) PL_N 3 + 3 k`；导弹为 `pl_missile + 4 s`。 |

## panel_pn.asm：面板、装饰

| 例程 | 调用者 | 内容与做法 |
|---|---|---|
| `pn_init` | `start` | 面板字符集，按游戏在 $0800 构建的方式（OS 字体和卡带的符号）放进 `pn_font`；整个面板待绘制。 |
| `pn_frame` | `gf_c` | 改变的位置（`pf_dirty`），或每帧 10 个地画全部（`pn_rest`）；指针画在当前燃料处。 |
| `pn_char` | `pn_frame` | 某位置的字符码转为其字形，`char_put`。 |
| `pn_deco` | `dl_deco` | 装饰在当前生成行中的行（其字节、宽度、位图），供 `rl_make` 使用。 |
| `pd_init` | `start` | 对装饰 4 个色钟的每个字节：其 6 点的黑色、河岸和边缘掩码（`pd_black`、`pd_bank`、`pd_edge`）。 |

## sound_ay.asm、load_rom.asm、unpack.asm

- `sound_ay.asm`：供 `ay_tones.asm` 使用的 AY 寄存器（一个芯片：POKEY 1 在 A，3 在 C，2 和 4 在
  B，2 优先于 4）；`ay_out`（用到的 10 个寄存器）、`ay_off`；`ay_fpal`，音调表。
- `load_rom.asm`：通过 TR-DOS（#3D13）读取卡带：A 驱动器，然后 B；目录读到 Atari RAM 处，找到
  RIVERRAI.D（大小写均可）并读到 $A000；磁盘错误经 `lr_derr` 返回（拦截了 TR-DOS 回 BASIC 的
  路径：`lr_hook`）；没有它时显示 `lr_msg` 并等待按键。
- `unpack.asm`：RIVERRAI.C 的解包器（复制到 $6000）以及汇编时由 `lz_pack.lua` 打包的数据流：先
  bank 0，再程序。

## 工具（`src/pentagon/tools/`）

- `pncheck.cpp`：在 Xpeccy+ 的 Pentagon 核心上运行测试构建（`-DTEST`），与 C++ 移植版并行：每帧
  之后比较游戏状态、河流生成器和面板；把每个河流行的代码解码并与生成它的行比较，把每张画面的
  行与其行比较；环形缓冲区从不占用画面仍需要的行。选项在文件头部。
- `mktrd.py`：磁盘（TRD 或 SCL），含 RIVERRAI.B、RIVERRAI.C，以及给定 ROM 时的 RIVERRAI.D。
- `over.py`、`slow.py`、`symmap.py`：按例程统计 `PNOVER` / `PNSLOW`（`symmap.py`：地址和 $C000
  处的 bank 转为例程名）。
- `beam.py`：`PNBEAM` 中的画面与光束对照：每张画面的窗口和其实际开始时刻。
