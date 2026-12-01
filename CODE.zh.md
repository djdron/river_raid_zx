# ZX Spectrum Next 移植版的汇编源码，逐个文件说明

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | 中文 | [日本語](CODE.ja.md)

写给想读懂这份代码或让它更快的 Z80 程序员。每个文件：里面有什么，每个例程做什么、由谁在何时调用、
怎样工作、花多少时间。为什么这样做见 [next/NOTES.zh.md](next/NOTES.zh.md) 和 [HANDOFF.zh.md](HANDOFF.zh.md)；
用浅白的话讲的总体图景见 [docs/HOW_IT_WORKS.zh.md](docs/HOW_IT_WORKS.zh.md)。

这里是 Next 的代码：它自己的文件在 `src/next/` 中，两个移植共用的代码在 `src/`中。TS-Conf 移植（[tsconf/CODE.zh.md](tsconf/CODE.zh.md)）也使用共用部分：`play.asm`, `game.asm`, `river_gen.asm`, `spans.asm`, `display*.asm`, `dh_pf.asm`, `panel.asm`, `sound.asm`, `sound_pulses.asm`, `sound_handlers.asm` 在这里为两者一并描述（不同之处放在 `ifdef NEXTBUILD` / `TSBUILD` 下，列在那边）；这里其余的部分——画面、精灵、Copper、面板、DAC 上的声音、启动——是 Next 独有的。两台机器的差异表在 tsconf/CODE.zh.md 的开头。本代码用到的 Next 专有硬件：Z80N 指令(`nextreg`, `mul`)、8K 槽、按列存放的 Layer 2、Copper、tilemap、可缩放的精灵、zxnDMA 和 DAC、三个 AY、50 和 60 Hz。

## 数字

时间是 Next 核心在 28 MHz 下每帧的时钟数，取平均，来自 nxcheck 的直方图（`NXHISTALL=文件`，然后 `python3 src/next/tools/prof.py build/test.sym 文件 60`，再除以帧数），在校验用的构建上测得（游戏的代码：两者都没有屏幕内存）。两次运行：

- **A**：PAL，机器人 1，从开始起 3 000 帧（通常的前期游戏）：平均每帧约 69 900，最多约 144 400；
- **B**：从第 80 座桥开始的 `-stress`，PAL，6 000 帧（`NXBRIDGE=80 NXGHOST=1 NXGAME=1`：所有槽位占满、全速、一直开火）：平均约 122 700，最多约 161 900（NTSC 约 118 900 / 约 153 700；14 MHz 下 PAL 约 100 700 / 约 134 300（共约 283 500），NTSC 约 97 600 / 约 129 300（共约 240 000），开头有两帧迟到）。

一帧在 PAL 下约 567 000 个时钟，NTSC 下约 481 000（14 MHz 下减半）。`apply`（以及其中的 `panel_frame`）在被测量的工作之后（滚动字幕下方）运行，不在这些数字中：每帧约 13 900（`NXHISTAPPLY`），其中一半是精灵列表（315 字节）。一个例程的时间只算它自己的指令：它调用的例程记在各自名下。

按部分（A / B）：

| 部分 | A | B |
|---|---|---|
| 显示：物体的放置和碰撞（`display_simple`、`display_objs`、`display_hits`） | 16 900 | 34 700 |
| 声音（`pokey_frame`、`snd_*`、`pk_*`、`ay_*`、`sound_driver`） | 25 500 | 37 900 |
| 新的河流行（`river_gen`、`render_line`、`rl_cols`、`rl_next`） | 15 300 | 35 300 |
| 精灵和 Copper 的列表（`build_sprites`、`deco_frame`、`pl_*`、`build_copper`） | 2 900 | 3 300 |
| 游戏逻辑和其余（`prepare`、`main_loop`、`move_objects`、`random_step`、面板的打印……） | 11 000 | 12 300 |

最耗时的例程（A / B）：

| 例程 | A | B | 文件 |
|---|---|---|---|
| `rl_cols` | 11 300 | 26 000 | render |
| `pk_noise` | 4 600 | 13 000 | sound_pulses |
| `display`（自身代码） | 4 800 | 9 400 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_edge_test` | 2 400 | 7 800 | display_simple |
| `ds_obj` | 3 400 | 7 700 | display_objs |
| `dh_pf` | 2 300 | 5 000 | dh_pf |
| `move_objects` | 2 000 | 3 900 | game |
| `ay_out` | 3 400 | 3 400 | sound_ay_run |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `ay_frame` | 2 200 | 2 800 | sound_ay_run |
| `rl_next` | 1 000 | 2 300 | spans |
| `scroll_objects` | 600 | 1 400 | river_gen |
| `pk_g4` | 0 | 1 400 （导弹发声的帧中约 9 000） | sound_pulses |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `render_line`（自身代码） | 500 | 1 100 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `deco_frame` | 400 | 400 | sprites |

B 中最重的一帧（约 161 900）：声音约 49 000（DAC 上的噪声和导弹：`pk_noise` 约 13 800，`pk_g4` 约 8 100），河流的新行约 35 000（`rl_cols` 约 25 600），放置和边缘检测（`display`、`ds_obj`、`ds_edge_test`）约 36 000，碰撞（`dh_pf`、`dh_pair`、`dh_bits`、`dh_obj`）约 16 000。`rl_cols` 是最贵的例程：它先用河岸的颜色填满整行，再在上面画水。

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
| 6 | $C000–$DFFF | 6：代码 | — |
| 7 | $E000–$FFFF | 1：变量、表（其中有岸边缝隙 `bg_*`）、栈（从 $0000 向下，直到 $FF00 之上） | — |

第 4 页结束于约 $9B79（共到 $A000），第 6 页约 $D4C0（共到 $E000），第 7 页约 $6DDC（构建时会打印）：DLI 的时间表、屏幕内存和精灵的缓存都去掉后腾出了空间。在页之间移动代码是以前找空间的办法（`display_objs.asm` 曾放在第 4 页调色板对齐前的空隙里，现在在它的末尾）。

中断一直关着（启动时 `di`）：帧靠轮询光栅行来定节奏（`wait_frame`），声音靠 DMA，面板的颜色和行靠 Copper。

## 一帧

`main_frame`（river_raid.asm），每帧：

1. 记下本帧画面要显示的内容（`scroll`、河岸边缘和水的颜色、当前玩家），`read_input`，CAPS + 1（切换到另一种制式时 `restart`）。
2. 平时：`prepare` → `display` → `build_sprites` → `main_loop` → `vbi`。重置期间（`busy`，原版清内存的那些帧：NTSC 13 帧，PAL 8 帧）：`display` → `build_sprites` → `clear_layer2_page` →（最后一帧 `finish_reset`）→ `vbi`。
3. `pokey_frame`：本帧的采样写入 DAC 环形缓冲，以及 AY 的音调。
4. `wait_frame`：轮询当前视频行（NR $1E/$1F）直到 `wait_line`（NTSC 208，PAL 220），在滚动字幕下方，那里屏幕上不会有变化。
5. `apply`：构建好的所有东西一起生效（Layer 2 的滚动和颜色、精灵属性、面板的 tile、Copper 列表）。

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

## play.asm：主循环（A197–A6EA）

原版在主循环中运行的游戏逻辑，与 C++ 移植版一致。状态保存在原版内存的地址上。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `main_loop` | `main_frame`（重置期间不调用） | A197–A6EA：读取 RANDOM（`random_read`），飞机（`fly_plane`）或爆炸/复活（`respawn_or_game_over`），`drive_tank`，`move_objects`，然后 `main_loop_end`。开始重置时提前返回。 | 620 / 620 |
| `main_loop_end` | `main_loop`、`finish_reset` | A5B7–A6EA：导弹和坦克炮弹（`move_missile`、`move_shell`），`scroll_river`，START/SELECT。 | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD：每帧两次把速度加到一个小数上；每次进位就是一次 `push_line`（河流的一行新行：昂贵的部分，见 river_gen）。 | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4：燃油、转向（`steer`）、速度（`change_speed`）、射击、子弹（`move_bullet`），碰撞结果：`explode`（击中或撞上的物体：得分），`crash`。 | 290 / 480 |
| `steer`、`change_speed` | `fly_plane` | 飞机的 X，带亚像素的小数部分；速度 $40–$FE。 | |
| `explode` | `fly_plane` | A4E0–A589：槽位变成爆炸，得分（BCD），桥的奖励。 | |
| `crash` | `fly_plane`、`explode` | sub $B1C0：飞机坠毁，伴随事件音效；`section_checkpoint`。 | |
| `move_bullet` | `fly_plane`、`crash` | BULLET_Y = A（原版还会把子弹画进导弹 2 的行；`dh_lists` 从 BULLET_Y 取得这些行）。 | |
| `new_game`、`reset` | START、游戏结束、新的一条命 | sub $B0F1：河流和物体重置（`restore_checkpoint`），没有行的数字（`spans_clear`），`busy` = 13 或 8 帧。 | |
| `clear_layer2_page` | `busy` 期间的 `main_frame`、`restart` | 每帧清 Layer 2 的 10 页中的两页（`l2_clear` 计数）；重置的第一帧不清（`l2_wait`：它的画面仍在显示），同时 `apply` 隐藏河流的行（`l2_hidden`）。A 中平均每帧约 1 100，但在它运行的那几帧里一页就是 8 KB 的写入。 | 1 100 / 570 |
| `finish_reset`、`finish_respawn`、`respawn_or_game_over` | | 重置之后：装饰随画面一起消失（`deco_clear`），河流从检查点继续，下一个玩家或游戏结束。 | |
| `swap_players`、`update_high_score`、`set_up_game`、`select_game` | | 双人、带校验字节的最高分、游戏编号。 | |
| `show_lives`、`show_score`、`show_bridges`…… | 循环、VBI | 面板字符写入 Atari 内存（$1000）。 | 620 / 720 |
| `print_bcd` | 各 `show_*` | B086：BCD 字节显示为数字，前导零留空。 | 1 200 / 1 400 |
| `read_input` | `main_frame`（测试构建中没有） | 键盘（Q A O P、空格/M、回车、G、H、CAPS + 1/2）、Kempston 1 和 2 以及 Mega Drive 手柄，写入 Atari 的摇杆、扳机和控制台字节。T（按下时）切换 `tm_show`，关闭时：备用色为黑色。 | — |

## game.asm：每帧的游戏部分和 VBI

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `random_read` | `main_loop`（A205） | POKEY 的 RANDOM：读取时刻的 17 位计数器。校验会统计这些读取。 | |
| `random_step` | `vbi` | 计数器前进一帧：一个固定的线性映射（`random.inc` 中的 17 列，NTSC 或 PAL），每次 4 位：对 0–15 位的 4 个半字节，各从 `rnd_tab`（第 1 页，256 字节对齐：64 k + 4 v）取一个 3 字节项异或进去，若第 16 位为 1 再异或其列（`rnd_col16`）。原先逐位计算，约 2 300。 | 560 / 560 |
| `rnd_tables` | `tv_setup` 末尾 | 根据制式的列（`rnd_cols`）生成 `rnd_tab` 和 `rnd_col16`：每项是其值对应各列的异或。 | |
| `bank_colour` | `vbi`、`start_attract` | sub $AFD0：河岸的色调（顶部有桥进入时会变）。 | 200 / 200 |
| `start_attract` | `restart` | 演示模式在其第一行时的状态（游戏 1，无飞机）。 | |
| `push_line` | `scroll_river`、`start_attract` | 新的河流行：`next_line`（river_gen）写出这一行的数字（`draw_line`），然后在 `line_done` 中滚动前进一行，`render_line` 把它画进 Layer 2。 | |
| `prepare` | `main_frame` | AE99–AF38，帧开始时：坦克和炮弹离开屏幕底部，炮弹的颜色，面板上的命数、桥数和分数。原版还把形状放进 player-missile 内存；这里精灵和碰撞直接从 ROM 取。 | 约 2 000（带副本 3 000） |
| `drive_tank` | `main_loop` | A21B：路上的坦克前进，在河边开火。 | |
| `move_objects` | `main_loop` | A26C–A2ED：槽位中的物体动画和移动（船和直升机碰到河岸会掉头：槽位的河岸标志来自 display）。 | 2 000 / 3 700 |
| `move_missile`、`move_shell` | `main_loop_end` | 直升机的导弹，坦克的炮弹。 | |
| `vbi` | `main_frame` | B2A5–B43E：`sound_driver`，帧计数器，下一帧的颜色（`bank_colour`），`scroller_step`，`random_step`。PAL 下游戏结束时会看到 sub $B21A 之前的一些值（`vbi_before`）。 | 420 / 430 |
| `scroller_step` | `vbi`、`start_attract` | B44B：演示模式下滚动字幕每帧移动一个色钟，游戏中静止。 | |

## river_gen.asm：河流生成器（A711–AE93）

一次一行河流，就像原版生成的那样：24 位 LFSR，段和块，河岸和岛的宽度，装饰（房子、山），道路和桥，每 16 行放置的物体。它的输出是这一行的数字（spans.asm：它的水和河岸的空隙），以及装饰开始时它的精灵（`deco_add`）；不往任何行缓冲区里画东西。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `next_line` | `push_line` | 一行：`count_lines`、`move_bank`、`change_island`、`scroll_objects`、`place_object`，然后 `draw_line`。 | 210 / 290 |
| `count_lines` | `next_line` | A711：数行；在块和段的开始处准备接下来的内容（`choose_section_width`、`start_decoration`、检查点）。 | 160 / 210 |
| `move_bank`（+ `bank_hit_setup`、`bank_hits_left/right`） | `next_line` | A826：本行河岸的位置，不能撞上仍在进入的物体。 | 350 / 570 |
| `change_island`、`choose_section_width` | | 岛向目标宽度变化。 | |
| `draw_line` | `next_line` | AA8C–AB75，与 C++ 移植的 `drawLine` 相同：不写字节，只算各部分的位置。x 是生成器的位置（BANK，没有岛时 + ISLAND_WIDTH；WATER_WIDTH；岛的开始 x + WW / 2，结束 x + 2·IW 带进位，然后右岸 x + WW / 2）；每条岸的边缘从 x + 28（左岸：河岸结束，然后从 x + 32 起是水）或 x + 32（右岸：水结束，然后从 x + 36 起是河岸）起 4 个时钟，时钟 = 32 + 像素；写入 `span_top` − 1 处这一行的数字：水的空隙（`eg_*`）和河岸的空隙（`bg_*`）。窄于 6 的岛算作水；窄于 8 的岛只有一个河岸空隙（`bg_s2` 为右岸开始，`bg_e3` = $FF）；闪烁的行没有河岸（`bg_e1` = 32，`bg_s2` = 224）。河岸或宽岛上装饰的一行：`dl_deco`（左岸和岛从 DECO_OFFSET 开始，右岸从 49 − 偏移 − 宽度开始）。 | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A：装饰的下一行（它位图的地址前移）；它的第一行（`deco_new`，由 `start_decoration` 设置）放上它的精灵（`deco_add`，在字节 D）。 | |
| `scroll_objects` | `next_line` | AB76：所有东西下移一行；最低的槽位离开屏幕时，槽位整体移动。 | 560 / 820 |
| `place_object`、`choose_enemy`、`position_object`、`place_tank` | `next_line` | 每 16 行在下一个空槽位放一个新物体；块开始时可能在路上放一辆坦克。 | |
| `step_lfsr` | 多处 | sub $B183：24 位 LFSR。 | 140 / 200 |
| `section_checkpoint`、`restore_checkpoint`、`start_game` | | 复活点；新游戏从第 1 座桥开始（测试构建中为 `start_bridges_hi`）。 | |

生成器的开销按每一新行计算：速度每帧两次加到一个小数上，每次进位就是一行，所以每帧 0–2 行，飞机飞得
越快行越多。

## render.asm：一行写入 Layer 2

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `render_line` | `line_done` | 先 `line_bank`。把这一行的颜色时钟 20–179（`WINDOW_FIRST`）按它的数字画进 Layer 2 的第 A 行：整行涂河岸颜色（它的条目 `rl_sub`；闪烁的行，即 `bg_s2` = 224，用边缘的颜色），上面是水的空隙（`.gap`，颜色 3），边缘（`.edges`：每个空隙两边各 4 个时钟，颜色 2），小岛的内部（一个河岸空隙：颜色 2）。每一处都用 `rl_cols`（在第 L 行从时钟 B 到时钟 C 涂颜色 A）。装饰是精灵（sprites.asm）。在第 6 页。 | 500 / 1 100 |
| `rl_cols` | `render_line` | 在第 L 行的时钟 B 到 C − 1 上涂颜色 A：每个时钟 2 列，沿列往下写（Layer 2 按列存储，字节 x·256 + y，每个 8K 页 32 列；`inc h` 是下一列），一页一页地映射到槽 2（`rl_next`）。 | 11 300 / 26 000 |
| `line_bank` | `render_line` | 与 TS-Conf 的相同（tsconf/CODE.zh.md）：C++ 移植的 `lineBankColour`，只在它可能改变时、即在桥附近才计算（`road_row`，由 `place_object`、`restore_checkpoint` 和 `scroll_objects` 维护）；新的颜色设置 `rl_sub`，它的条目：1，然后 4–10。在 bank_colours.asm（第 6 页）。 | 50（过了桥：30） |
| `bank_init` | `start`（第 7 页，在 `panel_init` 之后） | 河岸的颜色，每种一次：$D2、$D6、道路 20 行的颜色（`bank_cols`、`bank_n`，最多 8 种），Layer 2 的条目 1，然后 4–10（`bank_set`）。 | 一次 |
| `bank_set` | `bank_init`、`apply` | Layer 2 的河岸各项：它们的颜色（E = 1）或黑色（E = 0，颜色关闭：`show_bank` 改变时由 `apply` 调用，`ap_bank_on`）。 | |

## spans.asm：每行河流用于与 playfield 碰撞的数字

每个河流行是 256 个元素的环中按它的索引存放的几个数字（从上数第 k 个河流行在 `span_top` + k）：它的水的空隙 `eg_e1`–`eg_s2` 和 `eg_e3`–`eg_s4`（第 12 页；第二个用于有岛时，否则为 $FF $FF：空的空隙，缺少的第二个河岸空隙也是如此），以及它的河岸的空隙 `bg_e1`–`bg_s2`、`bg_e3`–`bg_s4`（第 1 页：在绿色的条带之间；闪烁的行，其河岸是边缘的颜色，没有这些空隙）。时钟 32–224。`draw_line` 直接从生成器写出它们（见上）；碰撞读取它们，`render_line` 按它们画这一行。边缘在水外的河岸空隙中，河岸在河岸空隙之外。空隙中的矩形碰不到这一行上的任何东西。

| 例程 | 调用者 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`、`new_game` | 每一行上都什么也没有：每种的第一个空隙就是整行（一次一页；这时第二个永远不会被看）。 | |
| `rl_next` | `rl_cols` | 把 Layer 2 的下一页映射到槽 2（放在这里：第 4 页已满）。 | 1 000 / 2 300 |


## display_simple.asm：物体的摆放及其碰撞

与 C++ 移植的 `displayGeometry`（它唯一的显示方式，在 `oop` 分支上）相同：没有 DLI。每个物体位于它槽位的 y 上，按河流裁剪，它的碰撞是简单的几何。它留下的：每个物体在它槽位位置的两个精灵（`ds_obj`），HIT 中的碰撞结果，以及槽位的边缘标志。

`display`（自身约 4 800 / 9 400）：

1. `dh_lists`（其他精灵的描述符），`dh_sprites`（HIT = $FF，然后其他精灵与河岸及彼此之间的检测）。
2. `.slot`，从 FIRST_SLOT 起的每个槽位：IY 指向槽位的外观类型（第 5 页：类型、X、尺寸分别在 IY + 11、+ 22、+ 33，就地读取，不复制），保存 Y 和标志（C、D；`ds_flags`）；起点 = max(y, $5D)；第一行 = y + height[type] − 起点（≥ $80：已从顶部消失，下一个）；X = 起点 + 3（超过 255：结束）；行数 = min(行 + 1, 256 − X)；`ds_rowp` 为第一行的字节；`ds_obj`（它的精灵）。形状和颜色的首行就地计算（DE、BC 传给 `ds_obj`）。ROM 的表（高度、形状、颜色）用 8 位加法读取（`ROM_SHAPES` 和 `ROM_COLOURS` 从页首开始）。空槽位（类型 0 和 1：ROM 的空形状）整个跳过：没有精灵，也不做检测。
3. 对类型 8–$0D 检测边缘（P3PF）（IY + 0：直升机、气球、船会在那里掉头）：`ds_edge_test`，然后 槽位的标志（位 0）。
4. 与子弹、坦克炮弹（桥除外）和飞机检测：`dh_obj`；碰到时记录槽位（HIT_BULLET_OBJECT、HIT_SHELL_OBJECT、HIT_PLANE_OBJECT），因此保留的是沿屏幕向下的最后一个。
5. `.end`：`test_ghost`（测试构建）。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`，对类型 8–$0D 的每个物体 | 若某一行的跨度（从第一个点到最后一个点）碰到所在河流行的岸边，A = $02（C++ 移植的 `rowTouches`）。物体的矩形框（X 到 X + 8、16 或 32 个色钟；超过色钟 255 则没有）逐行与该行的水域空隙（`eg_*`，行的索引每次加一）比较；落在空隙内就看下一行。否则用该行的第一个和最后一个点（`edge_lo`/`edge_hi` 按尺寸放大，加上 X）与该行的数字比较（`ln_edge`），不逐点比较。 | 2 400 / 7 800 |

## display_objs.asm

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `ds_obj` | `display`，每个有行的物体 | 物体的两个精灵，整个写在它槽位的位置（`spr_obj` + 10 × 槽位）：它的画面来自 `obj_pic`（按种类、类型和镜像：页 + 镜像，种类 × 16 + 类型；没有：`ob_miss`，测试构建，不画），X = 2·(x − 52) 加上组和 X 的第 8 位，缩放（双倍或四倍宽度），从它的第一行起的前 16 行，类型高于 16 行时再有下 16 行（图案 + 1），否则隐藏（第 3 字节 = $40）；第一行在河流以下的精灵隐藏。第一行在第 28 行或以上（河流顶部以上）的物体上移 k = start − y 行，所以它的精灵是它的整个形状，由精灵的裁剪窗口来裁。在第 4 页末尾。 | 3 400 / 7 700 |

## display_hits.asm：把碰撞当作几何

没有碰撞寄存器，也不读取它们：只要在精灵的行上任何位置发生碰撞就算数。另外五个精灵由 `dh_desc` 中
10 字节的描述符描述（不变的部分在开始时从 `dh_template` 复制一次，`dh_init`；其余由 `dh_lists` 每帧填写）：行的基址（低）、掩码（已经转到点的位置上）、行的结束（最后一行之后的那一行；超过 255 为 255）、x、尺寸、精灵号、
第一行、行数、色钟宽度、基址（高）（`DH_SIZE` = 10；`DH_SHELL`、`DH_TANK`、`DH_PLANE`、`DH_MISSILE`、
`DH_BULLET`）。第 L 行上的一行就是基址 + L 处的字节：本帧形状直接来自 ROM（基址 = 其地址 − 第一行，
`dh_shape`、`dh_base`）；导弹和子弹的行是 `dh_ones`（全为 1），套上各自的掩码，掩码在模板里就已转到点的位置上（$03 转 6 位：$C0；子弹的第 5 位转 2 位：$80），所以不必转动任何一行。重置
之后（`pm_empty`，直到下一次 `prepare`）没有行。空帧（$B900 处 ROM 的空形状：演示中的飞机、没有坦克时）没有行（`dh_shape`），什么也碰不到：`dh_pf` 和 `dh_pair` 立即返回。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `dh_lists` | `display` 开头 | 各描述符的行数、位置和基址；然后各自的结束（字段 2）。 | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF，然后在以下情况置 HIT 0：坦克碰到边缘（P1PF），飞机碰到河岸（P2PF），导弹和子弹碰到河岸或边缘（M0PF、M2PF）：`dh_pf`；飞机与坦克炮弹（P2PL 第 0 位）、导弹与飞机（M0PL）：`dh_pair`。 | |
| `dh_pf` | `dh_sprites` | 在第 12 页（`dh_pf.asm`，与 TS-Conf 的相同）。空精灵（没有行）：什么也没有。先一次性用矩形框与精灵所有行的空隙比较（`DH_GAP`；A：位 0 用水的 `eg_*`，位 1 用河岸的 `bg_*`）：每一行都在空隙内，则什么也没有；否则逐行：掩码下该行的字节（没有：下一行），从现成的表里取它第一个点的色钟和最后一个点之后的色钟（B：`edge_lo`，导弹的加倍点用 `edge2_lo`；加上 X，8 位，不按 playfield 裁剪），送入 DE 指向的检测：`.tedge`（坦克：不在水内且在河岸的空隙上）、`.tbank`（飞机：不在河岸的空隙内）、`.tunder`（导弹、子弹：不在水内）；即 C++ 移植的 `rowTouches`。第一次接触时返回 NZ。 | 2 300 / 5 000 |
| `dh_pair` | `dh_sprites` | NZ：两个精灵的行相遇：先用 `hit_setup` 比较两者的矩形框（IX：任意尺寸，导弹是双倍；IY：单倍），然后在两者共有的每一行把它们的位（`dh_bits`）交给 `hit_test`。 | |
| `dh_bits`、`dh_end` | `dh_pf`、`dh_pair`、`dh_obj` | 精灵 IX 在第 A 行上的位：掩码下该行的字节，已在高位（Z：没有）；其最后一行之后的那一行（由 `dh_lists` 每帧一次写入字段 2）。 | 400 / 500 |
| `dh_obj` | `display`，对每个物体（子弹、炮弹、飞机） | NZ：精灵 IX 碰到当前物体的行（`ds_rowp`，从 X = `ds_counter` 的那一行起，共 `ds_rows` 行，位于槽位的 X 和尺寸处：IY + 22、+ 33）。先看两者共有的行（`ds_l1`、`ds_l2` 来自 `display`，以及精灵的结束行：大多数物体与它没有共同的行），再用 `hit_setup` 比较物体的矩形框（8、16 或 32 个色钟）和精灵的；每一行把物体该行的字节（为零：下一行）和精灵的位交给 `hit_test`。 | 300 / 800 |
| `hit_setup` | `dh_obj`、`dh_pair` | Z：两个矩形框（A 从 B 起、宽 C、尺寸 A；B 从 D 起、宽 E）不相遇；否则为它们设好 `hit_test`：B 的字节右移 D = (B 的 X − A 的 X) & 7（页 `HT_LO` + D 和 `HT_HI` + D；D = 0 时为 `HT_IDENT`、`HT_ZERO`），A 的第 K 和 K + 1 个字节（K = 该差值 >> 3：字节本身、`ov_exp2` 或 `ov_exp4` 的页，超出则为 `HT_ZERO`）。不按 playfield 裁剪：精灵不会离开它（幽灵模式的飞机被限制在色钟 33–215）。 | 100 / 300 |
| `hit_test` | `dh_obj`、`dh_pair` | NZ：A 的字节 L 与 B 的字节 C 相遇：四次查表和 AND，不做任何计算（约 100 个周期）。 | |
| `hit_init` | `tv_setup` | 表放在没有别的用途的 Atari 内存里：$0A00 为全零，$1800 为字节本身，右移 D 的结果在 $1100 + D × 256，它留给下一个字节的部分在 $1800 + D × 256（D 为 1–7）；`start_attract` 不清除它们。 | 一次 |

## display.asm

`RIVER_FIRST` 和 `display_simple.asm`。旧的 DLI 周期模型（C++ 移植的 Beam）已删除：检查的参照是 C++ 移植。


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

数据：`copper_start`（Layer 2 调色板索引 1，原 NR $4A 处（T 的颜色）为 NOP，tilemap 的 Y 和 X 卷动为 0：它的行就是屏幕的行，面板之外的行里什么都没有），`copper_panel_ntsc`/`_pal`（在第 7 页的 copper_panels.asm：`tv_setup` 经槽 2 把其中一个复制到 `copper_panel`；布局相同，所以偏移对两者都适用：第 200 行：面板第一行的 tilemap Y 卷动（`CP_PANEL_Y`，由 `tv_setup` 填入），Layer 2 的颜色 0–10 设为黑（`CP_COLOURS`：河岸各项也要，因为面板下面的行显示旧的河流行），精灵窗口从第 215 行往下（`OBJ_LAST` + 1，在所有物体的行之下；指针和标志更低）；201：灰色（`COPPER_GREY`，由 `tv_setup` 填入）；面板每行的 tilemap Y 卷动；第 230 行（PAL 为 240）：恢复颜色 0–10（`CP_RESTORE`：河岸的由 `build_copper` 写，边缘和水的由 `apply` 写，`CP_EDGE_BACK`）；滚动字幕的 Y 和 X 卷动（`CP_XSCROLL_HI_BACK`、`CP_XSCROLL_BACK`）；在 `wait_line`：精灵窗口恢复为河流的）。列表不整个发送时，`apply` 发送从边缘到 X 卷动的字节（`.cp_send`）。

## panel.asm（第 6 页）：面板字符

| 例程 | 调用 | 做什么、怎么做 |
|---|---|---|
| `panel_put`、`panel_put_de` | 写面板的地方 | 在 HL（DE）处向面板写一个字符：已经是它就什么也不做；否则写入并把位置记到 `pf_dirty`（60 个或更多：全部）。 |
| `print_bcd` | `show_score`、`show_other_score`、`show_high_score`、`show_bridges`、游戏结束 | HL 处的 B 个 BCD 字节作为数字写到 DE，'0' = C，前导零留空；演示模式下不做。对每个位置（分数、最高分或另一位玩家的分数、桥数、另一位玩家的桥数）保存数字基址和已打印的字节（`pb_cache`），相同时立即返回。 |
| `show_lives` | `prepare` 等 | 生命符号；数量与上次打印的相同时不做（`sl_last`）。 |
| `pb_forget` | `start_attract` | 忘掉上次打印的数字（全部重印）。 |

重叠的位置会让其他位置的记录失效：另一位玩家的生命和桥数，游戏结束文字占据生命的位置。

## sound.asm：声音驱动和 POKEY 采样

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8：原版的驱动：通道 1 起飞提示音、事件音效、低燃油提示音或引擎；2 爆炸或导弹；3 射击或奖命；4 坦克炮弹。写 POKEY 的 AUDF/AUDC（`pokey_audf`、`pokey_audc`）。 | 770 / 930 |
| `sound_init` | `restart` | 打开 DAC（NR $08），环形缓冲和通道静音，`sound_init7`（第 7 页：AY、POKEY 表、编程 DMA），然后在第 12 页换回后启用 DMA（$87）。 | |
| `pokey_frame` | `main_frame` | `ay_frame`（纯音交给 AY；四个都在那里时：环形缓冲静音一次，`snd_idle`，结束），然后决定多少采样：`wait_line` 前剩余的行（NR $1E/$1F），DMA 当前位置（重读其地址），领先最多 `SND_LEAD`（760），至少 `SND_MIN_LEAD`（200），最多 `SND_CAP`（700）。然后：`snd_fill`（把这一段清为 0），每个不在 AY 上的通道：音量 × 本帧增益（`snd_gain_set`：8，音量和超过 31 时为 7–4，`mul d,e`）作为恒定电平（仅音量，或 AUDF ≤ 4：一半）或 `pk_channel`（其翻转作为 + 和 − 写入环形缓冲），然后 `snd_sum`（累加和得到电平）。期间第 14–15 页映射在 $0000（17 位计数器）。 | 2 400 / 2 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`：每级音量 8，或当 DAC 上各通道音量和超过 31 时取能让电平保持在 255 以内的最大值（到 36 为 7，到 42 为 6，到 51 为 5，否则为 4）。 | 约 150 |
| `snd_fill` | `pokey_frame` | 把 DE 个值为 A 的字节从 HL 写入环形缓冲（回绕时分两段），每段用 PUSH 从末尾向下写（保存 SP）。 | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | 对 DE 个采样求累加和：`add a,(hl) / ld (hl),a / inc l`，展开 8 次，余数从合适位置进入（自修改的 `jp`），在环形缓冲中逐页进行。约 270 个采样约 8 400 周期：每个采样约 31。 | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | 噪声音高用的 RANDOM（不是 `random_read`，那个会被校验统计）。 | |

环形缓冲：$7C00 处 1024 字节（第 12 页），1K 对齐，由 zxnDMA 以突发模式、预分频 55（15 909 Hz）送到
端口 $DF，结束时重启。电平 0–240。

## sound_pulses.asm、sound_handlers.asm：一个通道的翻转

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`，AUDF ≥ 5 的每个通道 | 准备：音量的部分值（4 份中的 × 0–3，用于在一个采样内部的翻转），4 位和 5 位计数器的周期步进（`snd_mod15/31`），周期换算为采样数和周期 × 64 并填入循环；第一个脉冲（`CH_D`、`CH_F`）；K = 本帧的脉冲数（12 位除法，展开：tick 数小于 4 × SND_CAP < 4096）；然后进入对应类型的循环。 | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | 音调：每个脉冲输出翻转一次。 | |
| `pk_noise` | `pk_channel` | 噪声：每个脉冲取 17 位计数器的下一位（位连续存放，映射在 $0000）；其翻转发生在采样开始处（+ 或 − 音量，不跨两个采样拆分）。 | 4 600 / 12 900 |
| `pk_g4` | `pk_channel` | 由 5 位计数器门控的 4 位计数器（AUDC 010：直升机的导弹）：两个计数器合为一个数 m（`g4_crt`：m = b + 31 ((e − b) mod 15)），脉冲 m + s，对每个 m 查 `g4_tab`（$FF 不通过，否则为该位）；最后从 m 还原两个计数器。翻转在采样开始处。 | 0 / 1 400 |
| `pk_other` + `pk_handlers`（`adv31`、`adv15`） | `pk_channel` | 其他类型通过处理器完成。 | |
| `pk_on`、`pk_off`、`pk_part*` | 各循环 | 音调或其余类型在脉冲处的翻转：本采样得到变化量减去翻转前的部分，下一个采样得到那一部分（避免整采样带来的嗡声；噪声和导弹则在采样开始处翻转）。 | |
| `pk_done` | 各循环 | 本帧剩余 tick 存入 `CH_D`、`CH_F`，保存输出状态。 | |

## sound_ay.asm（第 7 页）、sound_ay_run.asm（第 13 页）：AY 上的纯音

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | 打开 TurboSound，第一片 AY 单声道，只用音调，静音。 | |
| `sound_init7` | `sound_init` | `ay_init`，第 1 页的 POKEY 表，`snd_mod15/31`，编程 DMA（不启用）。 | |
| `poly_make` | `start` | POKEY 的 17 位计数器在各个 tick 上的位写入第 14–15 页（16K，映射在 $0000）：按递推 q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17)，每次由前 3 个字节得出 8 位，初值 $CF、$37、$33（与 TS-Conf 的 General Sound 相同）；不存放在 .nex 中。 | |
| `ay_frame` | `pokey_frame` | 对每个发纯音的 POKEY 通道（AUDC 101x 或 111x，不是仅音量，音量 ≠ 0）：分配其专属的 AY 通道（`ay_slot`：1 第二片 AY 的 A，2 第三片的 A，3 第一片的 B，4 第一片的 C），周期 N = (AUDF + 1) × 3.454（PAL）/ 3.422（NTSC）用 `mul d,e` 计算，音量经 `ay_vol`，混音器的音调位；`ay_mask` 告诉 `pokey_frame` 跳过它们。本帧寄存器写入 `ay_q`（3 帧 × 33：三片芯片的 0–10，经 `ay_qi` 轮换），输出的是 2 帧之前的那组。 | 2 200 / 2 800 |
| `ay_out` | `ay_frame`、`ay_init`、`ay_quiet` | 从 HL 写三片 AY 的寄存器 0–10（最后选中第一片，B = $FF）。 | 3 400 / 3 400 |
| `ay_quiet` | `pokey_frame`（声音关闭）、`ay_init` | 全部静音（音量 0，混音器 $3F）。 | |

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

## 包含文件

- `vars.inc`：游戏变量的 Atari 内存地址（原版的名字）。
- `palette.inc`：Atari 调色板对应的 Next 颜色（由 `tools/mkpalette` 生成）。
- `random.inc`：RANDOM 步进的各列（`tools/mkrandom`）。
- `font.inc`：系统字体（`tools/mkfont`，来自 AltirraOS，附其说明）。
- `poly.inc`：POKEY 的 4 和 5 位序列（`tools/mkpoly`）；17 位的由程序在启动时生成（`poly_make`）。

## 修改代码前要知道的事

- **自修改代码**在热循环中很常见：填入的立即数和跳转目标（`ds_edge_test` 的 `.bx1/.be1/.bx2/.be2/.ex1/.ex2/.s1/.s2`；`dh_pf` 的 `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test`；`snd_sum` 的 `.jp`；各 `pk_*` 的 `.pf/.pq`）。任何变体都要逐字节核对（曾经有一个遗留的 `add a,a` 让声音翻了倍）。
- **展开代码的入口点**：`snd_sum` 为处理余数会跳进 `rept` 块的中间。
- **槽 2** 是工作窗口：需要在那里放某页的例程自己映射，用完不恢复；下一个使用者映射自己的页。**槽 3** 在发声期间必须保持第 12 页。
- **表按页对齐**，这样查表就是 `ld h,high table / ld l,index`：`edge_lo/edge_hi`、`edge2_lo/edge2_hi`、`obj_head`、`ov_exp2`/`ov_exp4`、`eg_*`、`bg_*`、调色板。
- **校验**：每次修改后，`nxcheck` 每帧都与 C++ 移植比较状态、Layer 2 中每个河流行与移植中该行的河岸、逐行的河岸颜色、Copper 的列表和内存，以及每一帧的完整画面。完整一套在 2 个核心上约 25 分钟（HANDOFF.zh.md，*方法*）。汇编失败会留下旧的页：先看构建的输出。
- **测量**：`NXHISTALL=文件`（所有帧）或 `NXHIST=文件`（一帧）加 `src/next/tools/prof.py`；`NXSLOW=T` 列出超过 T 周期的帧。`NXHISTAPPLY=文件` 对 `apply`（从 `wait_frame` 结束起）做同样的事并打印其平均和最大值；`src/next/tools/prof_local.py build/test.sym 文件 帧数 [例程…]` 还按局部标号细分时间（`ds_edge_test.row`、`panel_frame.mod`……）。最重的帧：`-stress` 加 `NXBRIDGE=80 NXGHOST=1 NXGAME=1`。
- **apply**（每帧约 13 900，不在上面的表中）：精灵列表约 6 600（315 字节：每帧全部 63 个精灵），滚动字幕约 1 700，指针和标志约 1 400，面板约 200（只写变化的），Copper 的列表约 1 400。
- **重写**时，较快的验证方法是做一个测试构建，每帧让新做法和旧做法并行运行并统计差异（碰撞的行、摆放、游标都这样做过），之后再删掉旧做法。
