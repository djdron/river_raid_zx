# 共用代码的汇编源码，逐个文件说明

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | 中文 | [日本語](CODE.ja.md)

写给想阅读代码或让它更快的 Z80 程序员：各移植在 `src/` 中共用的代码（游戏逻辑、河流生成器、物体的摆放和碰撞、面板的字符、声音驱动和 POKEY 的采样）。每个文件：里面有什么、每个例程的工作、谁在何时调用它、它怎样工作、开销多少（Next 的时钟，A / B 与 [next/CODE.zh.md](next/CODE.zh.md) 中相同）。机器之间的差别放在 `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD` 下；各台机器自己的文件见 [next/CODE.zh.md](next/CODE.zh.md)、[tsconf/CODE.zh.md](tsconf/CODE.zh.md) 和 [pentagon/CODE.zh.md](pentagon/CODE.zh.md)。设计背后的原因见 [next/NOTES.zh.md](next/NOTES.zh.md) 和 [HANDOFF.zh.md](HANDOFF.zh.md)；通俗的介绍见 [docs/HOW_IT_WORKS.zh.md](docs/HOW_IT_WORKS.zh.md)。

## 一帧中的顺序

一帧里各部分按什么顺序计算。这部分所有移植都一样（各移植 river_raid.asm 中的 `main_frame`；重置有自己的短路径，见那里）：

1. 为画面拍快照，`read_input`，`prepare`（屏幕下方的坦克和炮弹、生命、桥、分数）。
2. `display`：`dh_lists`、`obj_off`、`dh_sprites`（`dh_pf`：飞机、子弹、导弹和坦克对河岸；`dh_pair`：精灵之间）。然后对每个物体槽：`ds_obj`（它的精灵，每个移植各自的）、`ds_edge_test`（碰到河岸，用于转向）、`dh_obj`（子弹、炮弹和飞机的命中）。Pentagon 没有画面的那一帧执行 `collide`：同样的工作，但没有 `obj_off` 和 `ds_obj`。
3. `build_sprites`：飞机、子弹、导弹、河岸装饰。
4. `main_loop`：`random_read`、`drive_tank`、`move_objects`（按第 2 步的碰岸标志移动、动画和掉头），然后 `fly_plane`（按第 2 步的碰撞 `crash` 或 `explode`，`steer`、`change_speed`、射击），或爆炸和新的一条命。接着 `main_loop_end`：`move_missile`、`move_shell`、`scroll_river`。每出现一行新的河流就 `push_line`：`next_line`（`count_lines`、`change_island`、`move_bank`、`start_decoration`、带 `place_object` 的 `draw_line`、`scroll_objects`），然后 `render_line` 把这一行画进画面。
5. `vbi`：`sound_driver`（下一帧的 POKEY 寄存器）、`bank_colour`、`scroller_step`、`random_step`、帧计数。
6. `wait_frame`，然后是各移植自己的部分（见下），回到第 1 步。

第 2 步的碰撞是按已经显示的画面算的，第 4 步在同一帧里读取它们。Atari 上也是这样：硬件在画帧时捕捉碰撞，游戏之后再读。

各移植自己的部分：

- **Next**（[next/CODE.zh.md](next/CODE.zh.md) 的“一帧”）：`wait_frame` 轮询电子束所在行（NTSC 208，PAL 220）；`apply` 一次性生效（Layer 2 的滚动和颜色、精灵属性、面板图块、Copper 列表）；`pokey_frame` 把本帧采样放进 DAC 的环形缓冲区，音调送到 AY。
- **TS-Conf**（[tsconf/CODE.zh.md](tsconf/CODE.zh.md) 的“一帧”）：`wait_frame` 用 HALT 等待面板下方的帧 INT；然后 `apply`、`panel_draw`、`snd_frame`。使用 General Sound 时 `apply` 把寄存器发给声卡，`snd_frame` 只输出 AY 音调。使用 Covox 时采样由 `snd_frame` 自己生成，行 INT 每帧约 320 次输出它们。
- **Pentagon**（[pentagon/CODE.zh.md](pentagon/CODE.zh.md) 中的「循环」）：每 2 帧一幅画面，2 帧放不下时每 3 帧一幅（`gf_extra`、`gf_mode`）。`main_frame` 执行 HALT，结束上一帧（`gf_c`：`vbi`、面板、AY 的声音），开始下一帧（`gf_a`：`read_input`、`prepare`；`collide`，只有显示的游戏部分），在关闭中断的情况下紧跟光束画出前一幅画面（`pic_draw`），然后是这一帧的其余部分和整个下一帧（`gf_b`、`gf_c`；`gf_a`、带精灵条目的 `display`、`gf_b`）。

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
| `read_input` | `main_frame`（测试构建中不调用） | 键盘（Q A O P、Space/M、Enter、G、H、CAPS + 1/2；在 Next 和 TS-Conf 上 C、V 切换调色板：`pal_toggle`）、Kempston 1 和 2 以及 Mega Drive 手柄，转成 Atari 的摇杆、扳机和控制台字节。T（按下时）切换 `tm_show`，关闭时后备颜色为黑。在 TS-Conf 和 Pentagon 上：没有 CAPS + 1/2，两个玩家共用一个 Kempston，没有 Mega Drive 手柄。CAPS + 3 轮流切换 CPU 速度：Next 为 28、14、7、3.5 MHz（`cpu_down`），TS-Conf 为 14、7、3.5（`cpu_spd`）。Pentagon 上的 C：彩色或黑白（`colour_on`）。 | — |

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
| `move_objects` | `main_loop` | A26C–A2ED：槽位中的物体动画和移动（船和直升机碰到河岸会掉头：槽位的河岸标志来自 display）。 | 1 200 / 2 300 |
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

## spans.asm：每行河流用于与 playfield 碰撞的数字

每个河流行是 256 个元素的环中按它的索引存放的几个数字（从上数第 k 个河流行在 `span_top` + k）：它的水的空隙 `eg_e1`–`eg_s2` 和 `eg_e3`–`eg_s4`（第 12 页；第二个用于有岛时，否则为 $FF $FF：空的空隙，缺少的第二个河岸空隙也是如此），以及它的河岸的空隙 `bg_e1`–`bg_s2`、`bg_e3`–`bg_s4`（第 1 页：在绿色的条带之间；闪烁的行，其河岸是边缘的颜色，没有这些空隙）。时钟 32–224。`draw_line` 直接从生成器写出它们（见上）；碰撞读取它们，`render_line` 按它们画这一行。边缘在水外的河岸空隙中，河岸在河岸空隙之外。空隙中的矩形碰不到这一行上的任何东西。

| 例程 | 调用者 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`、`new_game` | 每一行上都什么也没有：每种的第一个空隙就是整行（一次一页；这时第二个永远不会被看）。 | |


## display_simple.asm：物体的摆放及其碰撞

与 C++ 移植的 `collide`（它唯一的显示方式，在 `main` 分支上）相同：没有 DLI。每个物体位于它槽位的 y 上，按河流裁剪，它的碰撞是简单的几何。它留下的：每个物体在它槽位位置的两个精灵（`ds_obj`），HIT 中的碰撞结果，以及槽位的边缘标志。

`display`（自身约 4 500 / 8 700），一个汇编两次的循环（`DS_LOOP`）：`display` 和 Pentagon 的 `collide`（它没有画面的那一帧：同一个循环，不调用精灵部分 `obj_off` 和 `ds_obj`；在 C++ 移植中就是 `collide`，它的物体的行之后由 `drawRiver` 绘制）：

1. `dh_lists`（其他精灵的描述符），`dh_sprites`（HIT = $FF，然后其他精灵与河岸及彼此之间的检测）。
2. `.slot`，从 FIRST_SLOT 起的每个槽位：IY 指向槽位的种类（第 5 页：类型、X、尺寸在 IY + 11、+ 22、+ 33，就地读取，不复制；它的低字节就是槽位号，`SLOT_KIND` 位于页首），Y、标志和种类保存下来（C、D、E；`ds_flags`）；起点 = max(y, $5D)；第一行 = y + height[类型] − 起点（≥ $80：已移出上方，下一个）；X = 起点 + 3（超过 255：结束）；行数 = min(row + 1, 256 − X)；`ds_rowp` 为第一行的字节；`ds_obj`（它的精灵）。形状的第一行就地计算（`ds_rowp`；不需要颜色行：精灵的图像自带颜色）。ROM 的表（高度、形状）用 8 位加法读取（`ROM_SHAPES` 位于页首）。空槽位（种类 0 和 1：ROM 的空形状）整个跳过：没有精灵，没有检测。不保留槽号的副本：`ds_obj` 和 `ds_edge_test` 读 IYL。
3. 对类型 8–$0D 检测边缘（P3PF）（IY + 0：直升机、气球、船会在那里掉头）：`ds_edge_test`，然后 槽位的标志（位 0）。 只在 `move_objects` 本帧会读它的地方（物体隔帧一次：(slot ^ FRAME_COUNT ^ SLOT_PARITY) 的第 0 位为 0；已醒来，或每 16 帧一次可能被唤醒时），以及物体被河流末端截断期间的每一帧（`ds_cut`：最后画的那个；之后读到的是它最后一次被画时留下的位）；否则该位保持不变（与 C++ 移植版相同）。这个测试中与帧有关的部分（FRAME_COUNT ^ SLOT_PARITY、FRAME_COUNT 的低 4 位）每次调用计算一次并写进代码（`.parity`、`.woken`）。
4. 与子弹、坦克炮弹（桥除外）和飞机检测：`dh_obj`；接触会记录槽位（HIT_BULLET_OBJECT、HIT_SHELL_OBJECT、HIT_PLANE_OBJECT），所以保留屏幕上最下面的那个。最后一行在三者第一行之上的物体（每次调用在 `dh_sprites` 之后计算一次并写进代码，`.lmin`）不会碰到它们中的任何一个：完全不检测。 爆炸（种类 2–6，每次 `dh_obj` 之前看种类）不做测试：游戏对任何爆炸都不反应，而在原版中敌人上方的爆炸会让飞机穿过那个敌人（与 C++ 移植版相同）。
5. `.end`：`test_ghost`（测试构建）。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`，种类 8–$0D 的每个物体 | 若一行的跨度（从第一个点到最后一个点）碰到它所在河流行上的边缘，则 A = $02（C++ 移植版的 `rowTouches`）。物体随河流移动，所以它的行不变：每个槽位的 `es_tab`（8 字节，由 `scroll_objects` 随槽位移动，由 `place_object` 和重新开始时清空）保存它最后一行的记录、它各行上间隔 1 最窄的水面（最大的起点、最小的终点），以及仅当矩形不在其中时才查找的间隔 2 的水面，各附带它有几行在其中（只加入从上方进入的新行），还有它的宽度（由 `place_object` 按尺寸设置）。矩形（X 到 X + 宽度；超过时钟 255 则没有）在其中任一个内：所有行都没有边缘，立即返回。否则逐行与该行的水间隔比较（`eg_*`，行索引每次加一）；在某个间隔内则下一行；某行在第二个间隔内之后，后续行先试它（`.row2`）。否则用行的第一个点和最后一个点（行的字节：`ds_rowp` 减去已过去的行）（`edge_lo`/`edge_hi` 按尺寸缩放，加上 X）与该行的数字比较（`ln_edge`），不逐点比较。 被河流末端截断时（它的第一行是记录的第一行，行数不多于记录）直接用记录：它的行都在记录的行里，最窄的水面不会更宽（间隔 2 的记录只有包含全部行时才用，否则按可见的行重做）。 | 2 000 / 6 300 |

## display_hits.asm：把碰撞当作几何

没有碰撞寄存器，也不读取它们：只要在精灵的行上任何位置发生碰撞就算数。另外五个精灵由 `dh_desc` 中 9 字节的描述符描述（不变的部分在开始时从 `dh_template` 复制一次，`dh_init`；其余由 `dh_lists` 每帧填写）：行的基址（低、高字节）、行的结束（最后一行之后的那一行；超过 255 为 255）、x、尺寸、精灵号、第一行、行数、色钟宽度（`DH_SIZE` = 9；`DH_SHELL`、`DH_TANK`、`DH_PLANE`、`DH_MISSILE`、
`DH_BULLET`）。第 L 行上的一行就是基址 + L 处的字节：本帧形状直接来自 ROM（基址 = 其地址 − 第一行，
`dh_shape`、`dh_base`）；导弹和子弹的行是 直接就是它们的点（`dh_mrow` $C0、`dh_brow` $80：Atari 玩家-导弹内存中用来分隔同一字节里各导弹的掩码不需要），所以不必对任何一行加掩码或转动。重置
之后（`pm_empty`，直到下一次 `prepare`）没有行。空帧（$B900 处 ROM 的空形状：演示中的飞机、没有坦克时）没有行（`dh_shape`），什么也碰不到：`dh_pf` 和 `dh_pair` 立即返回。

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `dh_lists` | `display` 开头 | 各描述符的行数、位置和基址；然后各自的结束（字段 2）。 | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF（按字），然后在以下情况 HIT 为 0：坦克碰到边缘（P1PF；只有岸边道路上的坦克，`TANK_FIRES` 第 7 位：桥上的坦克从不读它），飞机碰到河岸（P2PF），导弹和子弹碰到河岸或边缘（M0PF、M2PF）：`dh_pf`；飞机和炮弹（P2PL 第 0 位）、导弹和飞机（M0PL）：`dh_pair`。 | |
| `tk_edge` | `dh_sprites` | 坦克静止时保存它对边缘的接触：按它的 X（`tk_result`：每种外形第一条接触的行 + 1，没有则 $FE），在河流的同样各行上（它随河流移动），同一幅画面。被河流末端截断时（看得到它上面的行，其余不在任何行上：那里不接触），若那一行可见则接触；被开端截断时不保存。否则 `dh_pf`（接触的行由它的 B' 得出）。 | |
| `dh_pf` | `dh_sprites`、`tk_edge` | 在 Next 上位于第 12 页（`dh_pf.asm`）。空精灵（没有行）：什么也不做。A：1 坦克（边缘：在河岸间隔上且不在水中），2 飞机（河岸：不在河岸间隔内），3 导弹或子弹（两者之一：不在水中；B 为它们的点的表）。导弹和子弹的各行都相同：把它们行的点作为矩形，在每一行上与水比较（`DH_GAP1`），这就是答案。飞机和坦克的：先把矩形一次性与精灵所有行上的间隔比较（坦克随河流移动时保存它的河岸间隔，`tk_cache`；先比较河岸，因为坦克大多在岸上），在每一行都在内：什么也不做；否则从离开间隔的那一行起逐行，用各自的短循环（`.lp`、`.lt`：行在 HL'、B'，该行的记录在 B，X 在 C）：行的第一个点和最后一个点之后（`edge_lo`、`edge_hi`，加上 X，8 位，不裁切到游戏区）与该行的间隔比较；C++ 移植版的 `rowTouches`。第一次接触时 NZ。 | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ：两个精灵的行相遇：用它们的矩形做 `hit_setup`（IX：任意尺寸，导弹为双倍；IY：单倍），然后在两者都有的行上把它们的位交给 `hit_test`：IX 和 IY 指向两者的行（IX、IY 被用掉）。 | |
| `dh_bits`、`dh_end` | `dh_obj`、`dh_lists` | 精灵 IX 在第 A 行上的位：该行的字节，已经在最高位（Z：没有）；它最后一行之后的那一行（`dh_lists` 每帧把它放进字段 2 一次）。 | 70 / 60 |
| `dh_obj` | `display`，对每个物体（子弹、炮弹、飞机） | NZ：精灵 IX 碰到当前物体的行（`ds_rowp`，从 X = `ds_counter` 的那一行起，共 `ds_rows` 行，位于槽位的 X 和尺寸处：IY + 22、+ 33）。先看两者共有的行（`ds_l1`、`ds_l2` 来自 `display`，以及精灵的结束行：大多数物体与它没有共同的行），再用 `hit_setup` 比较物体的矩形框（8、16 或 32 个色钟）和精灵的；每一行把物体该行的字节（为零：下一行）和精灵的位交给 `hit_test`。 | 300 / 800 |
| `hit_setup` | `dh_obj`、`dh_pair` | Z：两个矩形框（A 从 B 起、宽 C、尺寸 A；B 从 D 起、宽 E）不相遇；否则为它们设好 `hit_test`：B 的字节右移 D = (B 的 X − A 的 X) & 7（页 `HT_LO` + D 和 `HT_HI` + D；D = 0 时为 `HT_IDENT`、`HT_ZERO`），A 的第 K 和 K + 1 个字节（K = 该差值 >> 3：字节本身、`ov_exp2` 或 `ov_exp4` 的页，超出则为 `HT_ZERO`）。不按 playfield 裁剪：精灵不会离开它（幽灵模式的飞机被限制在色钟 33–215）。 | 100 / 300 |
| `hit_test` | `dh_obj`、`dh_pair` | NZ：A 的字节 L 与 B 的字节 C 相遇：四次查表和 AND，不做任何计算（约 100 个周期）。 | |
| `hit_init` | `tv_setup` | 表放在没有别的用途的 Atari 内存里：$0A00 为全零，$1800 为字节本身，右移 D 的结果在 $1100 + D × 256，它留给下一个字节的部分在 $1800 + D × 256（D 为 1–7）；`start_attract` 不清除它们。 | 一次 |

## display.asm

`RIVER_FIRST` 和 `display_simple.asm`。旧的 DLI 周期模型（C++ 移植的 Beam）已删除：检查的参照是 C++ 移植。


## panel.asm（第 6 页）：面板字符

| 例程 | 调用 | 做什么、怎么做 |
|---|---|---|
| `panel_put`、`panel_put_de` | 写面板的地方 | 在 HL（DE）处向面板写一个字符：已经是它就什么也不做；否则写入并把位置记到 `pf_dirty`（60 个或更多：全部）。 |
| `panel_colours`（`panel_colours.asm`） | 各移植版的面板代码 | 这一帧面板的颜色（DLI B67F-B6AA）：E 是玩家的颜色（0 为 PF0；1 为 PF1，即游戏中丢过一架飞机后的玩家 2：此时 PF2 为 $8E），D 是熄灭的颜色（飞机等待或河流重新铺满时、不在演示模式中、$18 的第 5-4 位为 0 的帧里为 E；否则为 $FF）。 |
| `print_bcd` | `show_score`、`show_other_score`、`show_high_score`、`show_bridges`、游戏结束 | HL 处的 B 个 BCD 字节作为数字写到 DE，'0' = C，前导零留空；演示模式下不做。对每个位置（分数、最高分或另一位玩家的分数、桥数、另一位玩家的桥数）保存数字基址和已打印的字节（`pb_cache`），相同时立即返回。 |
| `show_lives` | `prepare` 等 | 生命符号；数量与上次打印的相同时不做（`sl_last`）。 |
| `pb_forget` | `start_attract` | 忘掉上次打印的数字（全部重印）。 |

重叠的位置会让其他位置的记录失效：另一位玩家的生命和桥数，游戏结束文字占据生命的位置。

## sound.asm：声音驱动和 POKEY 采样

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8：原版的驱动：通道 1 起飞提示音、事件音效、低燃油提示音或引擎；2 爆炸或导弹；3 射击或奖命；4 坦克炮弹。写 POKEY 的 AUDF/AUDC（`pokey_audf`、`pokey_audc`）。 | 770 / 930 |
| `sound_init` | `restart` | 打开 DAC（NR $08），环和各声道静音，`sound_init7`（第 7 页：AY、POKEY 的表、编好 DMA 的程序），然后在第 12 页映射回来后，于帧的那一行（`wait_frame`）启用 DMA（$87）：无论启动用了多久，它的采样与帧的相对位置都一样。 | |
| `pokey_frame` | `main_frame`，紧接 `apply` 之后 | 当前显示的那一帧的采样（与 TS-Conf 的相同）。在 3.5 MHz（`cpu_down` 3）下不做采样：`pn_frame`，全部声音在第一个 AY 上（`ay_one.asm`；环形缓冲静音一次，进入和离开时 AY 静音：`pn_leave`）。否则 `ay_frame`（纯音送到 AY，立即输出；若四个都在那里：环形缓冲静音一次，`snd_idle`，结束），然后决定多少个：DMA 在哪里（读回它的地址），领先到 `SND_LEAD`（640，2 帧），最多 `SND_CAP`（700）；若 DMA 已超过它们，则从它所在处开始。然后：`snd_fill`（这一段清零），每个不在 AY 上的通道：音量 × 本帧增益（`snd_gain_set`：8，音量总和超过 31 时为 7–4，`mul d,e`）作为恒定电平（仅音量，或 AUDF ≤ 4：一半），或 `pk_channel`（它的翻转作为 + 和 − 写进环形缓冲），然后 `snd_sum`（累加和得到电平）。其间第 14–15 页映射在 $0000（17 位计数器）。 | 1 400 / 1 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`：每级音量 8，或当 DAC 上各通道音量和超过 31 时取能让电平保持在 255 以内的最大值（到 36 为 7，到 42 为 6，到 51 为 5，否则为 4）。 | 约 150 |
| `snd_fill` | `pokey_frame` | 把 DE 个值为 A 的字节从 HL 写入环形缓冲（回绕时分两段），每段用 PUSH 从末尾向下写（保存 SP）。 | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | 对 DE 个采样求累加和：`add a,(hl) / ld (hl),a / inc l`，展开 8 次，余数从合适位置进入（自修改的 `jp`），在环形缓冲中逐页进行。约 270 个采样约 8 400 周期：每个采样约 31。 | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | 噪声音高用的 RANDOM（不是 `random_read`，那个会被校验统计）。 | |

环形缓冲：$7C00 处 1024 字节（第 12 页），1K 对齐，由 zxnDMA 以突发模式、预分频 55（15 909 Hz）送到
端口 $DF，结束时重启。电平 0–240。

## sound_pulses.asm、sound_handlers.asm：一个通道的翻转

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`，AUDF ≥ 5 的每个通道 | 准备：音量的部分值（4 份中的 × 0–3，用于在一个采样内部的翻转），4 位和 5 位计数器的周期步进（`snd_mod15/31`），周期换算为采样数和周期 × 64 并填入循环；第一个脉冲（`CH_D`、`CH_F`）；K = 本帧的脉冲数（12 位除法，展开：tick 数小于 4 × SND_CAP < 4096；在 TS-Conf 的 Covox 上改为查表，`DIV_TABLE`）；然后进入对应类型的循环。 | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | 音调：每个脉冲输出翻转一次。 | |
| `pk_noise` | `pk_channel` | 噪声：17 位计数器的位依次取（映射在 $0000），一次求一个字节的翻转：它的各位 xor 前一位（第一位对照输出），每个脉冲从 C（只在取下一个字节时用备用寄存器） 移出一位，上方的置位位取下一个字节；D 是下一次翻转加的值（关时 C，开时 −C）。翻转在采样开始处（没有跨两个采样的部分）。 | 3 900 / 10 800 |
| `pk_g4` | `pk_channel` | 由 5 位计数器放行的 4 位计数器（AUDC 010：直升机的导弹）：两个计数器合成一个数 m（`g4_crt`：m = b + 31 ((e − b) mod 15)），一个脉冲 m + s，按 m 查 `g4_tab`（$FF 不放行，否则是那一位）；输出关一个循环（1 使它翻转）、输出开一个循环（0），翻转时转到另一个；结束时由 m 还原两个计数器。翻转在采样开始处。 | 0 / 1 200 |
| `pk_other` + `pk_handlers`（`adv31`、`adv15`） | `pk_channel` | 其他类型通过处理器完成。 | |
| `pk_on`、`pk_off`、`pk_part*` | 各循环 | 音调或其余类型在脉冲处的翻转：本采样得到变化量减去翻转前的部分，下一个采样得到那一部分（避免整采样带来的嗡声；噪声和导弹则在采样开始处翻转）。 | |
| `pk_done` | 各循环 | 本帧剩余 tick 存入 `CH_D`、`CH_F`，保存输出状态。 | |

## ay_tones.asm：AY 上的纯音（所有移植）

| 例程 | 调用 | 做什么、怎么做 | A / B |
|---|---|---|---|
| `ay_tables` | 启动时 | 按 AUDF 把 N 的小数部分写入移植的 `ay_fpal`、`ay_fntsc`（各 256 字节）：round((AUDF + 1) × f / 256)，PAL 的 f 为 116，NTSC 为 108；N = 3 (AUDF + 1) + 它（= (AUDF + 1) × 3.454 / 3.422）。 | 一次 |
| `ay_frame`（宏 `AY_FRAME KEEP`） | `pokey_frame`（Next）、`snd_frame`（TS-Conf）、`gf_c`（Pentagon） | 每个移植版在定义好自己通道的位置之后生成它（KEEP 1：一个芯片，POKEY 的 2 和 4 在同一个 AY 通道上，2 优先）。混音器 $3F（`AY_X1`–`AY_X4` 每个一次），然后每个播放纯音的 POKEY 通道（AUDC 第 7-4 位为 1010 或 1110），展开的代码（`ay_c1`–`ay_c4`，宏 `AY_CH`）：从表中取它的 AY 通道的周期，通过 `ay_vol` 取音量，混音器的音调位，它在 `ay_mask` 中的位（DAC 或声卡跳过它）；否则音量为 0。然后 `ay_done`：移植版的 `ay_out`，只输出四个通道用到的寄存器（Next 15 个，TS-Conf 14 个，一个 AY 10 个）。 | 600 / 600 |
| `ay_off` | 关闭声音、启动时 | 所有芯片（从 $FF 往下到 `AY_LAST`）静音：混音器 $3F，音量 0。 | |
| `ay_vol` | `ay_frame` | 把 POKEY 的线性音量换成 AY 最接近的音量（Next 的 YM 表；从游戏常用的 8 起就是最大）。 | |

每个移植版说明每个 POKEY 通道对应哪个 AY 声道，以及它的寄存器在 `ay_regs` 中的位置（`AY_Pn`、`AY_Vn`、`AY_Xn`、`AY_Bn`）：`src/next/sound_ay_run.asm`、`src/tsconf/sound_ay.asm`，一个 AY 的则是 `src/ay_one.asm`。

## ay_one.asm、sound_ay_noise.asm：全部声音在一个 AY 上

Pentagon 的声音，以及 TS-Conf（使用 Covox 时）和 Next 在 3.5 MHz 下没有时间做采样时的声音（那里位于
模块 `pn` 中，在移植版自己的 AY 代码旁边；用它的第一个芯片）。

| 例程 | 调用 | 做什么、怎么做 |
|---|---|---|
| `ay_frame` | 同上 | `AY_FRAME 1`：POKEY 1 在 A，3 在 C，2 和 4 在 B（2 优先）；然后 `ay_noise`。 |
| `ay_noise` | `ay_done` | POKEY 的噪声（AUDC 第 7-4 位为 1000：它的 17 位计数器）作为 AY 的噪声（周期 31），经过 16 × (AUDF + 1) 的低音，两者都在混音器中打开（只在音为高电平时有噪声）：1 的在 A（引擎、坠毁），2 的在 B（爆炸），否则 2 的 4 位计数器（0100：导弹）作为 27 × (AUDF + 1) 的音加噪声，否则当 2 在那里不是音时用 4 的（炮弹爆裂）。然后 `ay_out`。 |
| `ay_out` | `ay_noise` | 用到的 10 个寄存器，每个只在与芯片上不同时输出（`ay_shown`）。 |
| `ay_resend` | 启动、进入 3.5 MHz 时 | 视为什么都没显示：输出每个寄存器。 |

## 各移植版共用的机器端代码

各移植版各自写、但写法相同的部分，现在放在一个文件里；每个移植版把它包含在有空间的那一页（共用代码可以放在任何页）；移植版自己的做法，用同名的过程（钩子）提供，而不是用 `ifdef`：

| 文件 | 移植版 | 内容 |
|---|---|---|
| `vars_shared.asm` | 全部 | 共用代码的变量，一个块（Pentagon 上在 Atari RAM 的第 4 页，$6400：游戏不碰它，那里也不切换 bank） |
| `macros.inc`、`tables.inc` | 全部 | 小的重复写成宏：`TM_COLOUR`、`RL_N`（一行的 8 个数）、`RND_START`、`RESTART_CLEAR`、`L2_WAIT`、`SHOW_FRAME`、`PF_DIRTY`、`TEXT_X0`、`PN_ENTER`、`AY_FIRST`、`BULLET_DE`，生成采样的各部分 `SND_AHEAD`、`SND_N`、`SND_SUM`、`SND_W_NEXT`、`SND_CHANNELS`（Next 的电平按 `NEXTBUILD`）；按页分组的表（`OV_TABLES`、`EG_TABLES`、`BG_TABLES`、`EDGE_TABLES`、`SND_TABLES`），每组由移植版放到有空间的地方 |
| `checks.asm` | 全部 | 检查设置和读取的内容（`rnd_init` … `test_ghost`） |
| `lz_unpack.asm` | 全部 | `lz_stream`：`lz_pack.lua` 的流，从 HL 到 DE，直到 BC |
| `lr_msg.asm` | 全部 | 没有卡带时的提示（`lr_lines`；每个移植版的 `lr_msg` 准备自己的屏幕后落入其中） |
| `dh_tables.asm` | 全部 | 碰撞表（`ov_exp2`、`ov_exp4`、`edge_lo`/`edge_hi`、`edge2_*`） |
| `game_frame.asm` | Next、TS-Conf | 游戏帧（Pentagon 上的 `gf_a`、`gf_b`、`gf_c` 是它的各部分） |
| `pics.asm`、`vars_pics.asm` | Next、TS-Conf | 由 ROM 的形状生成物体和玩家的图像（`obj_pics`、`op_index`、`pl_frames`、`obj_lookup`、`op_row`、`dp_widths`；由移植版提供 `op_start`、`op_draw`、`op_pal`、`pl_write`、`dp_one`） |
| `pl_sprites.asm` | Next、TS-Conf | 按 `drawRiver` 的顺序排列玩家的精灵（`pl_sprites`、`pl_pattern`；由移植版提供 `pl_sprite`） |
| `line_bank.asm` | Next、TS-Conf | 按行的河岸颜色（`line_bank`、`bank_init`；由移植版提供 `bank_new`、`bank_done`） |
| `char_sets.asm`、`ds_obj.inc` | Next、TS-Conf | 启动时复制字符集；`ds_obj` 的行和图像（`DS_LINE`、`DS_PIC`） |
| `pokey_make.asm`、`snd_sum.asm`、`pokey_ch.inc` | Next、TS-Conf、General Sound 程序 | POKEY 的计数器和表（`poly_make`、`tables_make`、`snd_tables_init`），电平之和，一个声道的字段（`CH_*`） |

移动一张表之前，先看它是怎么读的：有些代码只取它的页（`cr_body` 中的 `ld h,high cr_masks / ld l,d` 要求它从页首开始），或依赖两张表紧挨着（Next 上的 `sound_init` 一起清零 `pokey_audf`、`pokey_audc` 和 `snd_ch`）；这两种情况现在都由 assert 检查。

## 包含文件

- `vars.inc`：游戏变量的 Atari 内存地址（原版的名字）。
- `palette.inc`：Atari 调色板对应的 Next 颜色（由 `src/next/tools/mkpalette` 生成）。
- `random.inc`：RANDOM 步进的各列（`src/next/tools/mkrandom`）。
- `font.inc`：系统字体（`src/next/tools/mkfont`，来自 AltirraOS，附其说明）。
- `poly.inc`：POKEY 的 4 和 5 位序列（`src/next/tools/mkpoly`）；17 位的由程序在启动时生成（`poly_make`）。

## 修改代码前要知道的事

- **自修改代码**在热循环中很常见：填入的立即数和跳转目标（`ds_edge_test` 的 `.ex1/.ex2`；`dh_pf` 的 `.q/.bx0/.bx1/.tb3`；`snd_sum` 的 `.jp`；各 `pk_*` 的 `.pf/.pq`）。任何变体都要逐字节核对（曾经有一个遗留的 `add a,a` 让声音翻了倍）。
- **展开代码的入口点**：`snd_sum` 为处理余数会跳进 `rept` 块的中间。
- **表按页对齐**，这样查表就是 `ld h,high table / ld l,index`：`edge_lo/edge_hi`、`edge2_lo/edge2_hi`、`obj_head`、`ov_exp2`/`ov_exp4`、`eg_*`、`bg_*`、调色板。
- **校验**：每次修改后，`nxcheck` 每帧都与 C++ 移植比较状态、Layer 2 中每个河流行与移植中该行的河岸、逐行的河岸颜色、Copper 的列表和内存，以及每一帧的完整画面。完整一套在 2 个核心上约 25 分钟（HANDOFF.zh.md，*方法*）。汇编失败会留下旧的页：先看构建的输出。
- **重写**时，较快的验证方法是做一个测试构建，每帧让新做法和旧做法并行运行并统计差异（碰撞的行、摆放、游标都这样做过），之后再删掉旧做法。
