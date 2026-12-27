# ZX Spectrum Next 移植版的汇编源码，逐个文件说明

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | 中文 | [日本語](CODE.ja.md)

写给 Z80 程序员：ZX Spectrum Next 自己的代码，在 `src/next/` 中（内存、帧、启动、Layer 2、精灵和 Copper、面板的准备、AY 和 DAC、读取卡带），以及在 Next 上为全部代码测得的数字。两个移植共用的代码见 [../CODE.zh.md](../CODE.zh.md)，TS-Conf 自己的见 [../tsconf/CODE.zh.md](../tsconf/CODE.zh.md)。本代码用到的 Next 专有硬件：Z80N 指令（`nextreg`、`mul`）、8K 槽、按列存放的 Layer 2、Copper、tilemap、可缩放的精灵、zxnDMA 和 DAC、三个 AY、50 和 60 Hz。

## 数字

时间是 Next 核心在 28 MHz 下每帧的时钟数，取平均，来自 nxcheck 的直方图（`NXHISTALL=文件`，然后 `python3 src/next/tools/prof.py build/test.sym 文件 60`，再除以帧数），在校验用的构建上测得（游戏的代码：两者都没有屏幕内存）。两次运行：

- **A**：PAL，机器人 1，从开始起 3 000 帧（通常的前期游戏）：平均每帧约 65 100，最多约 159 200；
- **B**：从第 80 座桥开始的 `-stress`，PAL，6 000 帧（`NXBRIDGE=80 NXGHOST=1 NXGAME=1`：所有槽位占满、全速、一直开火）：平均约 97 200，最多约 158 800（NTSC 约 93 900 / 约 157 000；14 MHz 下 PAL 约 79 800 / 约 141 500（共约 283 500），NTSC 约 77 100 / 约 139 900（共约 240 000），没有迟到）。

一帧在 PAL 下约 567 000 个时钟，NTSC 下约 481 000（14 MHz 下减半）。一帧的工作从 `apply` 开始（`wait_frame` 之后）到 `frame_done`：除了等待都算。其中 `apply`（以及其中的 `panel_frame`）约 13 900（`NXHISTAPPLY`），一半是精灵列表（315 字节）；下面的直方图从它之后开始。一个例程的时间只算它自己的指令：它调用的例程记在各自名下。

按部分（A / B）：

| 部分 | A | B |
|---|---|---|
| 显示：物体的放置和碰撞（`display_simple`、`display_objs`、`display_hits`） | 16 000 | 32 000 |
| 声音（`pokey_frame`、`snd_*`、`pk_*`、`ay_*`、`sound_driver`） | 21 000 | 31 500 |
| 新的河流行（`river_gen`、`render_line`、`rl_row`） | 7 700 | 17 700 |
| 精灵和 Copper 的列表（`build_sprites`、`deco_frame`、`pl_*`、`build_copper`） | 2 900 | 3 300 |
| 游戏逻辑和其余（`prepare`、`main_loop`、`move_objects`、`random_step`、面板的打印……） | 10 200 | 10 700 |

最耗时的例程（A / B）：

| 例程 | A | B | 文件 |
|---|---|---|---|
| `pk_noise` | 3 900 | 10 800 | sound_pulses |
| `rl_row` | 4 800 | 10 600 | render |
| `display`（自身代码） | 4 200 | 8 100 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_obj` | 3 200 | 7 200 | display_objs |
| `ds_edge_test` | 2 000 | 6 300 | display_simple |
| `dh_pf` | 2 300 | 4 900 | dh_pf |
| `move_objects` | 1 200 | 2 300 | game |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `scroll_objects` | 400 | 1 000 | river_gen |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `ay_out` | 1 200 | 1 200 | sound_ay_run |
| `pk_g4` | 0 | 1 200 （导弹发声的帧中约 11 000） | sound_pulses |
| `render_line`（自身代码） | 700 | 1 600 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 600 | ay_tones |
| `deco_frame` | 400 | 400 | sprites |

B 中最重的一帧（约 165 000，在最近对显示和物体的修改之前）：声音约 43 000（DAC 上的噪声和导弹：`pk_noise` 约 10 600，`pk_g4` 约 11 400），河流的新行约 35 000（`rl_cols` 约 25 600），放置和边缘检测（`display`、`ds_obj`、`ds_edge_test`）约 36 000，碰撞（`dh_pf`、`dh_pair`、`dh_bits`、`dh_obj`）约 14 000。那是 `rl_cols` 先用河岸的颜色填满整行、再在上面画水的时候；现在一行一遍写完（`rl_row`），B 中平均约 10 600（原为约 28 000）。

（`prof.py` 用地址下方最近的全局标号作为例程名，所以紧挨在代码前的数据标号可能会把时间算到自己头上；
第 12 页 $6000-$7FFF 的符号对应的是第 7 页同地址的 `panel_init`，它只在启动时运行一次。）

## 代码运行时的内存

8K 槽（$0000、$2000、…… $E000）以及其中的页：

| 槽 | 地址 | 平时 | 被谁换页 |
|---|---|---|---|
| 0–1 | $0000–$3FFF | 30–31：位于原版地址的 Atari 内存 | `pokey_frame`：生成采样时换成 14–15，即 POKEY 的 17 位计数器（`poly_make`） |
| 2 | $4000–$5FFF | 不固定：没有固定的页 | `render_line`：18–27（Layer 2，每 32 列一页）；`panel_frame`：11（tilemap 的映射）；`panel_init`：10、11；`pokey_frame` 及其调用的代码：13（`SOUND_PAGE`，声音的代码；`sound_init` 也用，为了 `ay_quiet`） |
| 3 | $6000–$7FFF | 12：缓冲区（`sprite_list`：`spr_deco`、`spr_obj`、`spr_pl`；`copper_list`、`ov_exp2`/`ov_exp4`（一个字节的点加宽，`dh_obj`）、边缘的空隙 `eg_*`（`ds_edge_test`）、$7C00 处 DAC 的环）；$7A00 处的 `dh_pf`（`P12_CODE`，启动时从第 7 页复制：第 6 页没有空间） | 只在启动时：7（`panel_init`、`sound_init7`、`load_rom`）。**声音播放时绝不**：DMA 通过这个槽读取环 |
| 4 | $8000–$9FFF | 4：代码 | — |
| 5 | $A000–$BFFF | 5：卡带，从 River_Raid.rom 读入 | — |
| 6 | $C000–$DFFF | 6：代码；$DE00–$DFFF 行按时钟的槽（`rl_slo`，render.asm） | — |
| 7 | $E000–$FFFF | 1：变量、表（其中有岸边缝隙 `bg_*`）、栈（从 $0000 向下，直到 $FF00 之上） | — |

第 4 页结束于约 $9A2C（共到 $A000），第 6 页约 $DAF4（共到 $DE00），第 7 页约 $6DF5（构建时会打印）：DLI 的时间表、屏幕内存和精灵的缓存都去掉后腾出了空间。在页之间移动代码是以前找空间的办法（`display_objs.asm` 曾放在第 4 页调色板对齐前的空隙里，现在在它的末尾）。

中断一直关着（启动时 `di`）：帧靠轮询光栅行来定节奏（`wait_frame`），声音靠 DMA，面板的颜色和行靠 Copper。

## 一帧

`main_frame`（river_raid.asm），每帧：

1. 记下本帧画面要显示的内容（`scroll`、河岸边缘和水的颜色、当前玩家），`read_input`，CAPS + 1（切换到另一种制式时 `restart`）。
2. 平时：`prepare` → `display` → `build_sprites` → `main_loop` → `vbi`。重置期间（`busy`，原版清内存的那些帧：NTSC 13 帧，PAL 8 帧）：`display` → `build_sprites` → `clear_layer2_page` →（最后一帧 `finish_reset`）→ `vbi`。
3. `wait_frame`：轮询当前视频行（NR $1E/$1F）直到 `wait_line`（NTSC 208，PAL 220），在滚动字幕下方，那里屏幕上不会有变化。
4. `apply`：构建好的所有东西一起生效（Layer 2 的滚动和颜色、精灵属性、面板的 tile、Copper 列表）。
5. `pokey_frame`（第 13 页在 $4000），紧接 `apply` 之后（与 TS-Conf 相同）：现在显示的这一帧的采样写入 DAC 的环，它的音调交给 AY（3.5 MHz 下改为全部声音在第一个 AY 上）。

打开 T（`tm_show`）时，每一部分会先设置边框颜色（`TM_COLOUR`：只有 T 打开时才调用 `tm_colour`；关闭时每部分约 30 个周期）：橙色 `apply`，灰色 `prepare`（重置期间还有 `clear_layer2_page`），红色 `display`，黄色 `build_sprites`，蓝色 `main_loop`，品红 `push_line`（河流的一行新行，在 `main_loop` 之内），白色 `vbi`，青色 `pokey_frame`，黑色为剩余时间。`push_line` 先设品红，再改回蓝色。

顺序很重要：`display` 使用上一帧 `main_loop` 留下的状态（正如 Atari 的 DLI 显示的是上一帧的状态），
`build_sprites` 使用 `display` 留下的结果。

---

## river_raid.asm：帧、启动、内存

主文件：内存布局、`include`、各页的汇编（`mmu`/`org`）、第 1 页的变量和第 12 页的缓冲、测试构建的钩子。

| 例程 | 调用 | 做什么、怎么做 |
|---|---|---|
| `start` | 加载时 | `load_rom`（测试构建中没有），用 R 播种 RANDOM，28 MHz，映射各页，`init_tables`，`init_video`，`panel_init`（映射第 7 页），然后 `restart`。 |
| `restart` | `start`；CAPS + 1 | 以 `tv_pal` 的制式“开机”：`tv_setup`，清空 Layer 2（10 页一次清完），`sound_init`，`start_attract`，落入 `main_frame`。 |
| `main_frame` | 每帧 | 见 *一帧*。自身约 340 周期。 |
| `wait_frame` | `main_frame` | 忙等 NR $1F 与 `wait_line` 比较。它的时间是空闲，不是工作。 |
| `unpack` | NEX 加载器（bank 9 在 $C000） | 最先运行：把页 4–7、12–13 映射到 $0000–$BFFF，从 `packed` 解包到那里（B 中的标志位，长度用 Elias gamma 码，偏移一或两个字节，直到 $C000），其间关中断；恢复加载器的映射（ROM、bank 5、页 4、5）；跳到 `entry`。之后 `start` 把页 0 和 1 映射到 $C000。约 322 000 条指令；`nxcheck -nex` 在核心上运行它并比对这些页。 |
| `init_tables` | `start` | 一次：碰撞的描述符（`dh_init`），加宽的字节（`ov_exp2`、`ov_exp4`），什么都不显示的精灵列表（`obj_off`、`deco_clear`，玩家隐藏），空的 Copper 列表。 |
| `tv_setup` | `restart` | 制式相关设置：NR $05 50/60 Hz，`wait_line`，随机映射，Copper 的面板部分（复制 `copper_panel_ntsc`/`_pal`，填入灰色 `COPPER_GREY`），tilemap 的第一个 Y 滚动，裁剪窗口（Layer 2 到面板最后一条灰线、精灵、tilemap）。 |
| `init_video` | `start` | 黑色边框，不用 ULA，全局透明色 $E3，Layer 2 320×256×8 在 bank 9，层顺序（tilemap 在精灵之上、精灵在 Layer 2 之上），调色板：Layer 2 的 4 项，精灵的 128–255 = Atari 颜色，NR $15 开启精灵覆盖边框的裁剪模式。 |
| `test_ghost` | 测试构建，`test_ghost_on` 时在 `display` 之后 | nxcheck 的 NXGHOST：设置飞机的碰撞和燃油，使它不会坠毁。 |

此外：`palette`（Atari 颜色 → Next 颜色，
256 字节）和 `random_columns`，`TEST` 变量（`start_bridges_hi`、`snd_passed`、`test_ghost_on`）。

## render.asm：一行写入 Layer 2

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `render_line` | `line_done` | 先 `line_bank`。把这一行的颜色时钟 20–179（`WINDOW_FIRST`）按它的数字一遍画进 Layer 2 的第 A 行（`rl_row`）：每一段开始的地方，把它那个时钟的槽改成该段颜色的 `ld a,r`（B 是河岸的颜色：它的条目 `rl_sub`，闪烁的行即 `bg_s2` = 224 用边缘的颜色；C 是边缘，2；D 是水，3；E 是第一个空隙之后的河岸，小岛则是边缘的颜色），地址按时钟从 `rl_slo` 取（在行之前：行的开头；在行之后：行的末尾）；画完后这些槽恢复为 nop（地址在栈上）。各段：河岸到第一个水空隙前 4 个时钟，边缘 4 个时钟，水，边缘 4 个时钟；有第二个空隙时再来一遍，中间是岛；河岸到行尾。装饰是精灵（sprites.asm）。在第 6 页。 | 700 / 1 600 |
| `rl_row` | `render_line` | 整行，颜色 A：Layer 2 每个 8K 页（`nextreg $52`、`ld h,$40`）16 个时钟，每个时钟一个槽（`nop` 或 `ld a,r`）和往下写的 2 列（`ld (hl),a`、`inc h` 两次：Layer 2 按列存储，字节 x·256 + y）。每个时钟 26 个处理器周期。 | 4 800 / 10 600 |
| `line_bank` | `render_line` | 与 TS-Conf 的相同（tsconf/CODE.zh.md）：C++ 移植的 `lineBankColour`，只在它可能改变时、即在桥附近才计算（`road_row`，由 `place_object`、`restore_checkpoint` 和 `scroll_objects` 维护）；新的颜色设置 `rl_sub`，它的条目：1，然后 4–10。在 bank_colours.asm（第 6 页）。 | 50（过了桥：30） |
| `bank_init` | `start`（第 7 页，在 `panel_init` 之后） | 河岸的颜色，每种一次：$D2、$D6、道路 20 行的颜色（`bank_cols`、`bank_n`，最多 8 种），Layer 2 的条目 1，然后 4–10（`bank_set`）。 | 一次 |
| `bank_set` | `bank_init`、`apply` | Layer 2 的河岸各项：它们的颜色（E = 1）或黑色（E = 0，颜色关闭：`show_bank` 改变时由 `apply` 调用，`ap_bank_on`）。 | |

## display_objs.asm

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `ds_obj` | `display`，每个有行的物体 | 物体的两个精灵，整个写在它槽位的位置（`spr_obj` + 10 × 槽位）：它的画面来自 `obj_pic`（按种类、类型和镜像：页 + 镜像，种类 × 16 + 类型；没有：`ob_miss`，测试构建，不画），X = 2·(x − 52) 加上组和 X 的第 8 位，缩放（双倍或四倍宽度），从它的第一行起的前 16 行，类型高于 16 行时再有下 16 行（图案 + 1），否则隐藏（第 3 字节 = $40）；第一行在河流以下的精灵隐藏。第一行在第 28 行或以上（河流顶部以上）的物体上移 k = start − y 行，所以它的精灵是它的整个形状，由精灵的裁剪窗口来裁。在第 4 页末尾。 | 3 200 / 7 300 |

## sprites.asm：精灵、Copper、`apply`、面板

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | 重置期间不做（精灵保持上一帧留下的样子）。`deco_frame`；先隐藏玩家，然后是飞机、它的子弹、坦克、直升机的导弹、炮弹（按 `drawRiver` 画它们的顺序，最后一个在最上面）：每个都是启动时做好的它那一帧的图案（`pl_plane`、`pl_tank`、`pl_shell`、`pl_bullet`、`pl_missile`），放在它的位置、写进它自己的条目（`spr_pl` + 5 k），`pl_sprite`；`build_copper`。 | 900 / 1 000 |
| `pl_sprite` | `build_sprites` | 图案 A（$FF：没有）在第 D 行（河流以下没有），位置 E，调色板偏移 C：HL 处的 5 个属性字节（X = 2·(x − 52)，9 位；Y；偏移；图案；4 位，半个图案）。 | 每个精灵约 100 |
| `obj_off` | `display`（开始时）、`init_tables` | 物体的精灵都不显示（2 × 11 个中每个的第 3 字节 = $40；`ds_obj` 再放上画出的）。 | 900 / 900 |
| `deco_add` | `dl_deco`（装饰的第一行） | 下一个装饰的 6 个精灵，轮流使用（`deco_next`，`DECO_MAX` = 6）：它在 Layer 2 中的顶行（scroll + RIVER_TOP − 行数，`deco_row`），锚点（X = 8 × 它的字节 − 40，9 位；调色板组 `DECO_BANK` 7；它的第一个图案；组合的锚点，双倍宽度）和 5 个相对于它的（向右 32 点，向下 16 行：X、Y 偏移；它们的图案按宽度取自 `deco_pic`，没有就隐藏）；然后 `deco_frame` 求它的 Y。保留 HL 和 BC。 | |
| `deco_frame` | `build_sprites`、`deco_add` | 对每个显示中的装饰（`DECO_Y`，展开）：锚点的 Y = 它的顶行 − `show_scroll`；超过河流末端（Y ≥ 200）时隐藏锚点（六个一起消失）；它在河流以下的第二行隐藏（精灵的行不会超过 `OBJ_LAST`，那里精灵的裁剪窗口变成面板的）。 | 400 / 400 |
| `deco_clear` | `init_tables`、`finish_reset` | 没有装饰：36 个精灵全部隐藏，`deco_next` 为 0。 | |
| `build_copper` | `build_sprites` | 只在制式改变（`cp_built` 为 0，`tv_setup`）或颜色关闭/打开（`colour_bank` 是否为 0，对比 `cp_bank_on`）时：面板灰色之后恢复的河岸各项（`CP_RESTORE`：它们的颜色，颜色关闭时为黑），然后把 `copper_start` 和面板部分（`copper_panel`）放进列表，加结尾的 WAIT。`cp_full` = 1。在 bank_colours.asm。 | 100 / 100 |
| `apply` | `wait_frame` 之后 | Layer 2 的滚动（NR $17），从精灵 0 开始整个精灵列表（端口 $57：315 字节，两个 OTIR），装饰的边缘和水的颜色（精灵调色板第 7 组：河流的行隐藏时为黑色），炮弹、坦克和飞机的颜色（精灵调色板），Layer 2 的颜色 0、2、3，它的裁剪窗口（重置后清除 Layer 2 期间，从第二帧起：只有面板的行，`l2_hidden`；`l2_clip_y2` 是来自 `tv_setup` 的窗口最后一行），`panel_frame`，Copper：停止，如果 `cp_full` 就发送整个列表，否则只发送滚动字幕的 X 滚动字节，重新启动（模式 %11）。长时间无操作后关闭屏幕（IDLE_TIME）。不在上面的数字中。 | — |
| `panel_frame` | `apply` | 面板：只处理 `panel_put` 列出的位置（`pf_dirty`；在 `start_attract` 的复制和 `tv_setup` 之后为全部），每个位置从 `.cells`（其左半的格子；行首字符只有右半）起，写 2 个格子：tile 2·代码 + 半，颜色位作为调色板偏移。滚动字幕（半字 h 在 8h − X0，X0 = 16·TEXT_LO + 38 − 2·FINE_SCROLL）：映射第 26 行上的环（半字 h 在第 h mod 40 列；只写自上一帧以来新出现的半字，`.ring_write`；跳变后写全部 40 个），X 滚动 X0 mod 320（9 位：`CP_XSCROLL_HI_BACK`、`CP_XSCROLL_BACK`）；tilemap 的裁剪窗口右侧缩短 S = X0 & 7 个点（回绕的那一列）；精灵 70（图案 20，调色板偏移 6）在 X 320 − S 处显示半字 h0 + 40（变化时写入其 64 字节：`.spr_pattern`）。指针和标志的精灵。 | 滚动字幕约 1 700，面板约 200，指针和标志约 1 400 |
| `pf_colours` | `panel_frame` | 这一帧面板的 PF0-PF2（`panel_colours`，src/panel_colours.asm）：PF0 $1E、PF1 $8E（玩家的颜色闪烁时为面板的灰色 $06）、PF2 $1E（被标记的玩家 2 为 $8E），写进 tilemap 的调色板（偏移 0-2，像素 1）；之后重新选择 Layer 2 的调色板。 | |
| `pal_switch` | `main_frame`（C、V：`pal_toggle`） | 把调色板 `pal_sel`（位 0 为 NTSC 的颜色，位 1 为 atari800 的模型）从 `pal_tables`（这时第 16 页在 $4000）放进 `palette`；然后是精灵的 128-255、物体的库（`op_bankn`、`op_bankc`）、面板的精灵、图块的 PF3 和滚动行、Copper 的灰色（`cp_built` 为 0）和 `bank_set`。在 bank_colours.asm 中。 | 一次 |

数据：`copper_start`（Layer 2 调色板索引 1，原 NR $4A 处（T 的颜色）为 NOP，tilemap 的 Y 和 X 卷动为 0：它的行就是屏幕的行，面板之外的行里什么都没有），`copper_panel_ntsc`/`_pal`（在第 7 页的 copper_panels.asm：`tv_setup` 经槽 2 把其中一个复制到 `copper_panel`；布局相同，所以偏移对两者都适用：第 200 行：面板第一行的 tilemap Y 卷动（`CP_PANEL_Y`，由 `tv_setup` 填入），Layer 2 的颜色 0–10 设为黑（`CP_COLOURS`：河岸各项也要，因为面板下面的行显示旧的河流行），精灵窗口从第 215 行往下（`OBJ_LAST` + 1，在所有物体的行之下；指针和标志更低）；201：灰色（`COPPER_GREY`，由 `tv_setup` 填入）；面板每行的 tilemap Y 卷动；第 230 行（PAL 为 240）：恢复颜色 0–10（`CP_RESTORE`：河岸的由 `build_copper` 写，边缘和水的由 `apply` 写，`CP_EDGE_BACK`）；滚动字幕的 Y 和 X 卷动（`CP_XSCROLL_HI_BACK`、`CP_XSCROLL_BACK`）；在 `wait_line`：精灵窗口恢复为河流的）。列表不整个发送时，`apply` 发送从边缘到 X 卷动的字节（`.cp_send`）。

## sound_ay.asm（第 7 页）、sound_ay_run.asm（第 13 页）：AY 上的纯音

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | 打开 TurboSound，AY 单声道，`ay_tables`（PAL 和 NTSC 的，在第 13 页），`ay_quiet`。 | |
| `sound_init7` | `sound_init` | `ay_init`，第 1 页的 POKEY 表，`snd_mod15/31`，编程 DMA（不启用）。 | |
| `poly_make` | `start` | POKEY 的 17 位计数器在各个 tick 上的位写入第 14–15 页（16K，映射在 $0000）：按递推 q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17)，每次由前 3 个字节得出 8 位，初值 $CF、$37、$33（与 TS-Conf 的 General Sound 相同）；不存放在 .nex 中。 | |
| `ay_frame` | `pokey_frame` | `src/ay_tones.asm`（[../CODE.zh.md](../CODE.zh.md)）：POKEY 的通道 1 是第二片 AY 的 A，2 是第三片的 A，3 是第一片的 B，4 是第一片的 C；`ay_mask` 告诉 `pokey_frame` 跳过它们；立即输出（`ay_done`：`ay_out`）。 | 600 / 600 |
| `ay_out` | `ay_frame` | 从 `ay_regs` 写四个通道用到的 15 个寄存器：第一片 AY 的 2–5、7、9、10，第二片和第三片的 0、1、7、8（最后选中第一片）。 | 1 200 / 1 200 |
| `ay_quiet` | `pokey_frame`（声音关闭）、`ay_init` | `ay_regs` 清零，混音器 $3F，`ay_off`（三片芯片全部静音）。 | |
| `pn_frame`、`pn_leave` | 3.5 MHz 下的 `pokey_frame`（`cpu_down` 3） | 全部声音在第一个 AY 上，没有采样：模块 `pn` 中的 `src/ay_one.asm` 和 `src/sound_ay_noise.asm`（第 13 页；[../CODE.zh.md](../CODE.zh.md)）；进入时环静音，`ay_off`，噪声周期 31，`pn.ay_resend`；离开时（`pn_leave`）`ay_off`。 | |

`sound_ay_run.asm` 在第 13 页（$4000）而不是第 7 页，这样 `pokey_frame` 就永远不会把第 7 页映射到环形缓冲上（见
NOTES：咔嗒声）。

## panel_init.asm（第 7 页，启动时）

| 例程 | 调用 | 做什么、怎么做 |
|---|---|---|
| `panel_init` | `start`（第 7 页在 $6000） | 在游戏构建 Atari 字符集的位置构建它们（来自 `font.inc` 的系统字体，卡带的符号），每个字符作为两个 tile（tile 0–127 为面板的，128–255 为滚动字幕的）放入第 10–11 页，tilemap 的调色板和寄存器（NR $6B/$6C/$6E/$6F，裁剪），指针和标志精灵的图案，`edge_lo`/`edge_hi`（每个字节第一个和最后一个亮点，用于边缘检测）；`edge2_lo`/`edge2_hi`：同上，加倍（尺寸 1 精灵的点，供 `dh_pf` 用）。 |
| `pl_pics` | `panel_init`，在 `obj_pics` 之前（第 7 页） | 飞机的 10 帧（14 行）、坦克的 8 帧（11 行）、炮弹的 7 帧（16 行），从 ROM 中它们的指针表取得，与 `prepare` 复制到 player-missile 内存的一样：每个是一个 4 位图案（一个点：2 个值为 1 的像素），地址相同的帧共享，完全空白的帧没有图案（$FF）；子弹（8 行单点）和直升机的导弹（一行 4 点）。图案从 0 开始（共 20 个）。 |
| `obj_pics` | `panel_init`（第 7 页） | 物体的画面：对类型 7–15，它们可能有的种类（自己的、`ROM_NEXT_KIND` 中低于 $0C 的、从 2 和 3 开始的爆炸），每个也有镜像，height + 1 行；58 幅画面作为从 24 开始的 4 位图案（每 16 行一个图案），点的值是它那一行颜色在调色板第 14 组（类型 12、15）或第 15 组（其他）中的位置；`obj_lookup`（`obj_head`/`obj_e`）让每幅画面只保存一次；`obj_pic`（2 页：正向、镜像；种类 × 16 + 类型）是带有组号（第 7 位）的图案，供 `ds_obj` 使用。 |
| `deco_pics` | `panel_init`，在 `obj_pics` 之后 | 每种宽度（3、4、5、6、8、10 字节）装饰的画面：它的位图最多分成 3 × 2 个精灵（横向 16 点 = 4 字节，双倍宽度；纵向 16 行），位图的第一行在最下面；点的值：河岸透明（0），黑色 1，边缘 2，水 3（调色板第 7 组；1 的黑色在这里设置，2 和 3 由 `apply` 设置）；18 个图案，接在物体的图案之后，`deco_pic`（6 × 宽度 + 3 × 行 + 列，$FF 表示没有）。 |

## load_rom.asm（第 7 页）

| 例程 | 调用 | 做什么、怎么做 |
|---|---|---|
| `load_rom` | `start`（测试构建中没有） | 通过 esxDOS 打开程序目录中的 River_Raid.rom（F_OPEN、F_READ、F_CLOSE；在看不到长文件名的地方用短文件名），把它的 8192 字节读到 $A000（第 5 页）。没有该文件：`lr_msg`（在 ULA 屏幕中央用 Atari 的字体和颜色显示一条消息）直到按键，然后再试一次。在 NextZXOS 下先重新挂载卡（通过 M_P3DOS 调用 IDE_MOUNT，相当于 REMOUNT：之前从卡上读到的内容不再保留），并回到程序所在的驱动器和文件夹（M_GETSETDRV、F_GETCWD、F_CHDIR）。只在真实 Next 上验证过。 |

## 修改代码前要知道的事

- **槽 2** 是工作窗口：需要在那里放某页的例程自己映射，用完不恢复；下一个使用者映射自己的页。**槽 3** 在发声期间必须保持第 12 页。
- **测量**：`NXHISTALL=文件`（所有帧）或 `NXHIST=文件`（一帧）加 `src/next/tools/prof.py`；`NXSLOW=T` 列出超过 T 周期的帧。`NXHISTAPPLY=文件` 对 `apply`（从 `wait_frame` 结束起）做同样的事并打印其平均和最大值；`src/next/tools/prof_local.py build/test.sym 文件 帧数 [例程…]` 还按局部标号细分时间（`ds_edge_test.row`、`panel_frame.mod`……）。最重的帧：`-stress` 加 `NXBRIDGE=80 NXGHOST=1 NXGAME=1`。
- **apply**（每帧约 13 900，不在上面的表中）：精灵列表约 6 600（315 字节：每帧全部 63 个精灵），滚动字幕约 1 700，指针和标志约 1 400，面板约 200（只写变化的），Copper 的列表约 1 400。
