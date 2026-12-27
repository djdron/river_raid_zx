# ZX Spectrum Next 版のアセンブリソース、ファイルごとの解説

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | 日本語

Z80 プログラマ向け：ZX Spectrum Next 独自のコード、`src/next/`（メモリ、フレーム、起動、Layer 2、スプライトと Copper、パネルの準備、AY と DAC、カートリッジの読み込み）と、全体について Next で測った数値。両移植が共有するコードは [../CODE.ja.md](../CODE.ja.md)、TS-Conf 独自のものは [../tsconf/CODE.ja.md](../tsconf/CODE.ja.md)。このコードが使う Next 独自のハードウェア：Z80N 命令（`nextreg`、`mul`）、8K スロット、列ごとに格納される Layer 2、Copper、tilemap、拡大できるスプライト、zxnDMA と DAC、3 つの AY、50 Hz と 60 Hz。

## 数値

時間は Next のコアの 28 MHz でのクロック数で、1 フレームあたりの平均です。nxcheck のヒストグラムから（`NXHISTALL=ファイル`、次に `python3 src/next/tools/prof.py build/test.sym ファイル 60`、それをフレーム数で割る）、照合用ビルドで測りました（ゲームのコード：どちらにも画面メモリはありません）。2 つの実行：

- **A**：PAL、ボット 1、開始から 3 000 フレーム（いつもの序盤）：1 フレーム平均約 65 100、最大約 159 200。
- **B**：橋 80 からの `-stress`、PAL、6 000 フレーム（`NXBRIDGE=80 NXGHOST=1 NXGAME=1`：全スロット使用、全速、常に射撃）：平均約 97 200、最大約 158 800（NTSC 約 93 900 / 約 157 000。14 MHz の PAL で約 283 500 中 約 79 800 / 約 141 500、NTSC で約 240 000 中 約 77 100 / 約 139 900、遅れなし）。

1 フレームは PAL で約 567 000 クロック、NTSC で約 481 000（14 MHz ではその半分）。フレームの処理は `apply` の始め（`wait_frame` の後）から `frame_done` まで：待ち以外のすべて。そのうち `apply`（とその中の `panel_frame`）は約 13 900（`NXHISTAPPLY`）、半分はスプライトのリスト（315 バイト）；下のヒストグラムはその後から数えます。ルーチンの時間は自分の命令だけで、呼ぶルーチンはそれぞれの名前で数えます。

部分ごと（A / B）：

| 部分 | A | B |
|---|---|---|
| 表示：物体の配置と衝突（`display_simple`、`display_objs`、`display_hits`） | 16 000 | 32 000 |
| 音（`pokey_frame`、`snd_*`、`pk_*`、`ay_*`、`sound_driver`） | 21 000 | 31 500 |
| 川の新しい行（`river_gen`、`render_line`、`rl_row`） | 7 700 | 17 700 |
| スプライトと Copper のリスト（`build_sprites`、`deco_frame`、`pl_*`、`build_copper`） | 2 900 | 3 300 |
| ゲームロジックとその他（`prepare`、`main_loop`、`move_objects`、`random_step`、パネルの表示…） | 10 200 | 10 700 |

最も重いルーチン（A / B）：

| ルーチン | A | B | ファイル |
|---|---|---|---|
| `pk_noise` | 3 900 | 10 800 | sound_pulses |
| `rl_row` | 4 800 | 10 600 | render |
| `display`（自身のコード） | 4 200 | 8 100 | display_simple |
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
| `pk_g4` | 0 | 1 200 （ミサイルが鳴るフレームでは約 11 000） | sound_pulses |
| `render_line`（自身のコード） | 700 | 1 600 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 600 | ay_tones |
| `deco_frame` | 400 | 400 | sprites |

B で最も重いフレーム（約 165 000、表示と物体の最近の変更より前）：音 約 43 000（DAC のノイズとミサイル：`pk_noise` 約 10 600、`pk_g4` 約 11 400）、川の新しいライン 約 35 000（`rl_cols` 約 25 600）、配置と縁の判定（`display`、`ds_obj`、`ds_edge_test`）約 36 000、衝突（`dh_pf`、`dh_pair`、`dh_bits`、`dh_obj`）約 14 000。これは `rl_cols` が行全体を岸の色で塗り、その上に水を塗っていた頃のこと。今は行を 1 回で書き（`rl_row`）、B で平均約 10 600（以前は約 28 000）。

（`prof.py` はアドレスの下で最も近いグローバルラベルをルーチン名にするので、コード直前のデータラベルがその時間を
取ってしまうことがあります。ページ 12 の $6000-$7FFF のシンボルは、同じアドレスにあるページ 7 の `panel_init`
のもので、起動時に一度だけ動きます。）

## コード実行中のメモリ

8K スロット（$0000、$2000、… $E000）とその中のページ：

| スロット | アドレス | 通常 | 切り替える者 |
|---|---|---|---|
| 0–1 | $0000–$3FFF | 30–31：元のアドレスに置いた Atari の RAM | `pokey_frame`：サンプル生成中は 14–15、POKEY の 17 ビットカウンタ（`poly_make`） |
| 2 | $4000–$5FFF | 不定：固定ページなし | `render_line`：18–27（Layer 2、32 列ごとに 1 ページ）；`panel_frame`：11（tilemap のマップ）；`panel_init`：10、11。`pokey_frame` とその呼び出し先：13（`SOUND_PAGE`、音のコード。`ay_quiet` のため `sound_init` も） |
| 3 | $6000–$7FFF | 12：バッファ（`sprite_list`：`spr_deco`、`spr_obj`、`spr_pl`。`copper_list`、`ov_exp2`/`ov_exp4`（バイトのドットを広げたもの、`dh_obj`）、縁の隙間 `eg_*`（`ds_edge_test`）、$7C00 の DAC のリング）。$7A00 に `dh_pf`（`P12_CODE`、起動時にページ 7 からコピー：ページ 6 に空きがない） | 起動時のみ：7（`panel_init`、`sound_init7`、`load_rom`）。**音が鳴っている間は決して**：DMA がこのスロットを通してリングを読む |
| 4 | $8000–$9FFF | 4：コード | — |
| 5 | $A000–$BFFF | 5：River_Raid.rom から読んだカートリッジ | — |
| 6 | $C000–$DFFF | 6：コード；$DE00–$DFFF 行のクロックごとのスロット（`rl_slo`、render.asm） | — |
| 7 | $E000–$FFFF | 1：変数、テーブル（岸の隙間 `bg_*` を含む）、スタック（$0000 から下へ、$FF00 の上まで） | — |

ページ 4 は約 $9A2C（$A000 まで）、ページ 6 は約 $DAF4（$DE00 まで）、ページ 7 は約 $6DF5 で終わります（ビルドが表示します）：DLI の時刻表、画面メモリ、スプライトのキャッシュがなくなって空きができました。以前はページ間でコードを動かして空きを作りました（`display_objs.asm` はページ 4 のパレットの境界合わせの前の隙間にあり、いまはその末尾）。

割り込みは常にオフです（起動時に `di`）：フレームはラスタ行のポーリングで刻み（`wait_frame`）、音は DMA、パネルの色と行は Copper が扱います。

## 1 フレーム

`main_frame`（river_raid.asm）、毎フレーム：

1. このフレームの画面に映るもの（`scroll`、岸の縁と水の色、プレイヤー）を記録、`read_input`、CAPS + 1（もう一方の方式で `restart`）。
2. 通常：`prepare` → `display` → `build_sprites` → `main_loop` → `vbi`。リセット中（`busy`、元のゲームがメモリを消すフレーム：NTSC 13、PAL 8）：`display` → `build_sprites` → `clear_layer2_page` →（最後のフレームで `finish_reset`）→ `vbi`。
3. `wait_frame`：現在のビデオ行（NR $1E/$1F）を `wait_line`（NTSC 208、PAL 220）になるまでポーリング。スクロールテキストの下で、画面上は何も変わらない場所です。
4. `apply`：作ったものをまとめて有効にする（Layer 2 のスクロールと色、スプライト属性、パネルのタイル、Copper リスト）。
5. `pokey_frame`（ページ 13 を $4000 に）、`apply` の直後（TS-Conf と同じ）：いま表示しているフレームのサンプルを DAC のリングへ、その音を AY へ（3.5 MHz では代わりにすべての音を最初の AY へ）。

T をオン（`tm_show`）にすると、各部分はまずボーダーの色を設定します（`TM_COLOUR`：T がオンのときだけ `tm_colour` を呼ぶ。オフならパートごとに約 30 クロック）：オレンジ `apply`、灰 `prepare`（リセット中は `clear_layer2_page` も）、赤 `display`、黄 `build_sprites`、青 `main_loop`、マゼンタ `push_line`（川の新しい 1 行、`main_loop` の中）、白 `vbi`、シアン `pokey_frame`、黒が残り時間。`push_line` はマゼンタにしてから青に戻します。

順序が大事です。`display` は前のフレームの `main_loop` が残した状態を使い（Atari の DLI が前フレームの状態を映すのと
同じ）、`build_sprites` は `display` が残したものを使います。

---

## river_raid.asm：フレーム、起動、メモリ

メインファイル：メモリ配置、`include`、ページごとのアセンブル（`mmu`/`org`）、ページ 1 の変数とページ 12 の
バッファ、テストビルド用のフック。

| ルーチン | 呼び出し | 何をどうする |
|---|---|---|
| `start` | ロード時 | `load_rom`（テストビルドでは無し）、R から RANDOM の種、28 MHz、ページのマップ、`init_tables`、`init_video`、`panel_init`（ページ 7 をマップ）、そして `restart`。 |
| `restart` | `start`；CAPS + 1 | `tv_pal` の方式でマシンを「電源オン」：`tv_setup`、Layer 2 のクリア（10 ページ一度に）、`sound_init`、`start_attract`、そのまま `main_frame` へ。 |
| `main_frame` | 毎フレーム | *1 フレーム* を参照。自身約 340 サイクル。 |
| `wait_frame` | `main_frame` | NR $1F を `wait_line` と比べながらビジーウェイト。時間は待ちであって仕事ではない。 |
| `unpack` | NEX ローダー（バンク 9 を $C000 に） | 最初に：ページ 4–7、12–13 を $0000–$BFFF に置き、`packed` からそこへ展開（フラグのビットは B、長さはイライアスのガンマ符号、オフセットは 1 か 2 バイト、$C000 まで）、その間は割り込み禁止。ローダーのマップに戻す（ROM、バンク 5、ページ 4、5）。`entry` へ。その後 `start` がページ 0 と 1 を $C000 に置く。約 322 000 命令。`nxcheck -nex` がコア上で走らせてページを照合する。 |
| `init_tables` | `start` | 一度だけ：衝突の記述子（`dh_init`）、広げたバイト（`ov_exp2`、`ov_exp4`）、何も表示しないスプライトのリスト（`obj_off`、`deco_clear`、プレイヤーは隠す）、空の Copper のリスト。 |
| `tv_setup` | `restart` | 方式ごとの設定：NR $05 50/60 Hz、`wait_line`、ランダムの写像、Copper のパネル部分（`copper_panel_ntsc`/`_pal` をコピーし灰色 `COPPER_GREY` を埋め込む）、tilemap の最初の Y スクロール、クリップ窓（Layer 2 はパネル最後の灰色の行まで、スプライト、tilemap）。 |
| `init_video` | `start` | 黒いボーダー、ULA なし、グローバル透明色 $E3、Layer 2 320×256×8 をバンク 9 に、レイヤー順（tilemap がスプライトの上、スプライトが Layer 2 の上）、パレット：Layer 2 の 4 エントリ、スプライトの 128–255 = Atari の色、NR $15 でスプライトのクリップをボーダー上モードに。 |
| `test_ghost` | テストビルド、`test_ghost_on` のとき `display` の後 | nxcheck の NXGHOST：飛行機の衝突と燃料を設定して墜落しないようにする。 |

ほかに：`palette`（Atari の色 → Next の色、
256 バイト）と `random_columns`、`TEST` 変数（`start_bridges_hi`、`snd_passed`、`test_ghost_on`）。

## render.asm：Layer 2 への 1 行

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `render_line` | `line_done` | まず `line_bank`。行のカラークロック 20–179（`WINDOW_FIRST`）を、その数から Layer 2 の行 A に 1 回で描く（`rl_row`）：各区間が始まるクロックのスロットを、その色の `ld a,r` にする（B は岸の色：そのエントリ `rl_sub`、点滅する行つまり `bg_s2` = 224 では縁の色；C は縁、2；D は水、3；E は最初の隙間の後の岸、小さな島では縁の色）、アドレスはクロックごとに `rl_slo` から（行の前ならその始め、後ならその終わり）；描いた後スロットは nop に戻す（アドレスはスタックに）。区間：最初の水の隙間の 4 クロック手前まで岸、縁 4 クロック、水、縁 4 クロック；2 つ目の隙間があればもう一度、その間が島；行の終わりまで岸。装飾はスプライト（sprites.asm）。ページ 6。 | 700 / 1 600 |
| `rl_row` | `render_line` | 行全体を色 A で：Layer 2 の 8K ページごとに（`nextreg $52`、`ld h,$40`）16 クロック、それぞれスロット（`nop` か `ld a,r`）と下へ 2 列（`ld (hl),a`、`inc h` を 2 回：Layer 2 は列ごとに格納、バイト x·256 + y）。1 クロック 26 プロセッサークロック。 | 4 800 / 10 600 |
| `line_bank` | `render_line` | TS-Conf と同じ（tsconf/CODE.ja.md）：C++ 移植の `lineBankColour`。変わりうるとき、つまり橋のところでだけ計算します（`road_row`、`place_object`、`restore_checkpoint`、`scroll_objects` が管理）。新しい色は `rl_sub`、そのエントリ：1、次に 4–10。bank_colours.asm（ページ 6）。 | 50（橋を過ぎると 30） |
| `bank_init` | `start`（ページ 7、`panel_init` の後） | 岸の色、それぞれ一度：$D2、$D6、道路の 20 行の色（`bank_cols`、`bank_n`、最大 8）、Layer 2 のエントリ 1、次に 4–10（`bank_set`）。 | 一度 |
| `bank_set` | `bank_init`、`apply` | Layer 2 の岸の番号：その色（E = 1）か黒（E = 0、色がオフ：`show_bank` が変わったとき `apply` から、`ap_bank_on`）。 | |

## display_objs.asm

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ds_obj` | `display`、行のある物体ごと | 物体の 2 つのスプライトを、そのスロットの場所（`spr_obj` + 10 × スロット）に丸ごと書く：画像は `obj_pic` から（種類・タイプ・ミラーで：ページ + ミラー、種類 × 16 + タイプ。ない：`ob_miss`、テストビルド、描かない）、X = 2·(x − 52) とバンクと X のビット 8、スケール（2 倍か 4 倍の幅）、最初の行から最初の 16 行、タイプが 16 行より高ければ次の 16 行（パターン + 1）、そうでなければ隠す（バイト 3 = $40）。最初の行が川より下のスプライトは隠す。最初の行が 28 行目かそれより上（川の上端より上）の物体は k = start − y 行だけ上に動かすので、スプライトはその形全体になり、スプライトのクリップウィンドウが切ります。ページ 4 の末尾。 | 3 200 / 7 300 |

## sprites.asm：スプライト、Copper、`apply`、パネル

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | リセット中はしない（スプライトは前のフレームのまま）。`deco_frame`。プレイヤーを隠し、それから飛行機、その弾、戦車、ヘリコプターのミサイル、砲弾（`drawRiver` が描く順、最後が上）：それぞれ起動時に作ったそのフレームのパターン（`pl_plane`、`pl_tank`、`pl_shell`、`pl_bullet`、`pl_missile`）を、その位置で自分のエントリ（`spr_pl` + 5 k）に、`pl_sprite`。`build_copper`。 | 900 / 1 000 |
| `pl_sprite` | `build_sprites` | パターン A（$FF：なし）を行 D（川より下はなし）、位置 E、パレットオフセット C で：HL に 5 バイトの属性（X = 2·(x − 52)、9 ビット。Y。オフセット。パターン。4 ビット、パターンの半分）。 | スプライトあたり約 100 |
| `obj_off` | `display`（その始め）、`init_tables` | 物体のスプライトを 1 つも表示しない（2 × 11 のそれぞれのバイト 3 = $40。描くものは `ds_obj` が置く）。 | 900 / 900 |
| `deco_add` | `dl_deco`（装飾の最初の行） | 次の装飾の 6 つのスプライトを順番に（`deco_next`、`DECO_MAX` = 6）：Layer 2 でのその最上行（scroll + RIVER_TOP − 行数、`deco_row`）、アンカー（X = 8 × そのバイト − 40、9 ビット。パレットバンク `DECO_BANK` 7。最初のパターン。合成スプライトのアンカー、2 倍幅）と、それに相対の 5 つ（右へ 32 ドット、下へ 16 行：X、Y のオフセット。パターンは幅ごとに `deco_pic` から、なければ隠す）。それから Y のために `deco_frame`。HL と BC は保つ。 | |
| `deco_frame` | `build_sprites`、`deco_add` | 表示中の装飾ごとに（`DECO_Y`、展開）：アンカーの Y = その最上行 − `show_scroll`。川の終わりを過ぎたら（Y ≥ 200）アンカーを隠す（6 つとも消える）。川より下の 2 行目は隠す（スプライトの行は、スプライトのクリップウィンドウがパネルのものになる `OBJ_LAST` を越えない）。 | 400 / 400 |
| `deco_clear` | `init_tables`、`finish_reset` | 装飾なし：36 のスプライトをすべて隠し、`deco_next` を 0 に。 | |
| `build_copper` | `build_sprites` | 方式が変わったとき（`cp_built` が 0、`tv_setup`）か色がオフ／オンになったとき（`colour_bank` が 0 かどうか、`cp_bank_on` と比べて）だけ：パネルの灰色の後に戻す岸の番号（`CP_RESTORE`：その色、色がオフの間は黒）、次に `copper_start` とパネルの部分（`copper_panel`）をリストへ、最後の WAIT。`cp_full` = 1。bank_colours.asm。 | 100 / 100 |
| `apply` | `wait_frame` の後 | Layer 2 のスクロール（NR $17）、スプライト 0 からのスプライトのリスト全体（ポート $57：315 バイト、OTIR 2 回）、装飾の縁と水の色（スプライトパレットのバンク 7：川の行を隠している間は黒）、砲弾・戦車・飛行機の色（スプライトパレット）、Layer 2 の色 0、2、3、そのクリップウィンドウ（リセット後に Layer 2 を消している間、2 フレーム目から：パネルの行だけ、`l2_hidden`。`l2_clip_y2` は `tv_setup` からのウィンドウの最後の行）、`panel_frame`、Copper：止めて、`cp_full` ならリスト全体を送り、そうでなければスクロールする文字列の X スクロールのバイトだけ、再開（モード %11）。長く操作がないと画面を消す（IDLE_TIME）。上の数には入らない。 | — |
| `panel_frame` | `apply` | パネル：`panel_put` が列挙した位置だけ（`pf_dirty`、`start_attract` のコピーと `tv_setup` の後は全部）、それぞれ `.cells`（左半分のセル。行の最初の文字は右半分だけ）から、タイル 2·コード + 半分の 2 セルと、パレットオフセットとしての色ビット。スクロールテキスト（半分 h は 8h − X0、X0 = 16·TEXT_LO + 38 − 2·FINE_SCROLL）：マップ 26 行目のリング（半分 h は h mod 40 列目。前フレームから新しい半分だけを書く `.ring_write`、ジャンプ後は 40 全部）、X スクロール X0 mod 320（9 ビット：`CP_XSCROLL_HI_BACK`、`CP_XSCROLL_BACK`）。tilemap のクリップ窓を右で S = X0 & 7 点短く（一周する列）。スプライト 70（パターン 20、パレットオフセット 6）を X 320 − S に半分 h0 + 40 で（変わったとき 64 バイトを書く：`.spr_pattern`）。針とロゴのスプライト。 | スクロールテキスト約 1 700、パネル約 200、針とロゴ約 1 400 |
| `pf_colours` | `panel_frame` | このフレームのパネルの PF0-PF2（`panel_colours`、src/panel_colours.asm）：PF0 $1E、PF1 $8E（点滅中はプレイヤーの色をパネルの灰色 $06）、PF2 $1E（印のついたプレイヤー 2 は $8E）、tilemap のパレットへ（オフセット 0-2、ピクセル 1）；そのあと Layer 2 のパレットを選び直す。 | |
| `pal_switch` | `main_frame`（C、V：`pal_toggle`） | パレット `pal_sel`（ビット 0 は NTSC の色、ビット 1 は atari800 のモデル）を `pal_tables`（その間ページ 16 を $4000 に）から `palette` へ；そのあとスプライトの 128-255、物体のバンク（`op_bankn`、`op_bankc`）、パネルのスプライト、タイルの PF3 とスクロール行、Copper の灰色（`cp_built` を 0）、`bank_set`。bank_colours.asm にある。 | 1 回 |

データ：`copper_start`（Layer 2 のパレットのインデックス 1、NR $4A があった所（T の色）は NOP、タイルマップの Y と X スクロール 0：その行は画面の行で、パネル外の行には何もない）、`copper_panel_ntsc`/`_pal`（7 ページの copper_panels.asm：`tv_setup` がスロット 2 を通して一方を `copper_panel` にコピー。同じ配置なのでオフセットはどちらにも使える：200 行目：パネルの最初の行のタイルマップ Y スクロール（`CP_PANEL_Y`、`tv_setup` が書き込む）、Layer 2 の色 0–10 を黒（`CP_COLOURS`：岸の番号も。パネルの下の行には古い川のラインが見えるため）、スプライトのウィンドウを 215 行目から下へ（`OBJ_LAST` + 1、どの物体の行よりも下。針とロゴはもっと下）；201：灰色（`COPPER_GREY`、`tv_setup` が書き込む）；パネルの行ごとのタイルマップ Y スクロール；230 行目（PAL では 240）：色 0–10 を戻す（`CP_RESTORE`：岸は `build_copper`、縁と水は `apply`、`CP_EDGE_BACK`）；スクロール文字の Y と X スクロール（`CP_XSCROLL_HI_BACK`、`CP_XSCROLL_BACK`）；`wait_line` で：スプライトのウィンドウを再び川のものに）。リスト全体を送らないとき、`apply` は縁から X スクロールまでのバイトを送る（`.cp_send`）。

## sound_ay.asm（ページ 7）、sound_ay_run.asm（ページ 13）：AY での純音

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound をオン、AY はモノラル、`ay_tables`（PAL 用と NTSC 用、ページ 13 に）、`ay_quiet`。 | |
| `sound_init7` | `sound_init` | `ay_init`、ページ 1 の POKEY テーブル、`snd_mod15/31`、DMA の設定（有効化はしない）。 | |
| `poly_make` | `start` | POKEY の 17 ビットカウンタのティックごとのビットをページ 14–15 へ（16K、$0000 に置く）：漸化式 q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) で、前の 3 バイトから 8 ビットずつ、初期値 $CF、$37、$33（TS-Conf の General Sound と同じ）。.nex には入れない。 | |
| `ay_frame` | `pokey_frame` | `src/ay_tones.asm`（[../CODE.ja.md](../CODE.ja.md)）：POKEY のチャンネル 1 は 2 番目の AY の A、2 は 3 番目の A、3 は 1 番目の B、4 は 1 番目の C；`ay_mask` で `pokey_frame` にそれらを飛ばさせる；すぐ出力（`ay_done`：`ay_out`）。 | 600 / 600 |
| `ay_out` | `ay_frame` | 4 チャンネルが使う 15 個のレジスターを `ay_regs` から：1 番目の AY の 2–5、7、9、10、2 番目と 3 番目の 0、1、7、8（最後に 1 番目を選択）。 | 1 200 / 1 200 |
| `ay_quiet` | `pokey_frame`（サウンドオフ）、`ay_init` | `ay_regs` をゼロに、ミキサー $3F、`ay_off`（3 つのチップをすべて無音に）。 | |
| `pn_frame`、`pn_leave` | 3.5 MHz の `pokey_frame`（`cpu_down` 3） | すべての音を最初の AY で、サンプルなし：モジュール `pn` の `src/ay_one.asm` と `src/sound_ay_noise.asm`（ページ 13；[../CODE.ja.md](../CODE.ja.md)）；入るときはリングを無音、`ay_off`、ノイズの周期 31、`pn.ay_resend`；出るとき（`pn_leave`）は `ay_off`。 | |

`sound_ay_run.asm` がページ 7 ではなく 13（$4000）にあるのは、`pokey_frame` がページ 7 をリングの上にマップしないためです
（NOTES のクリック音を参照）。

## panel_init.asm（ページ 7、起動時）

| ルーチン | 呼び出し | 何をどうする |
|---|---|---|
| `panel_init` | `start`（ページ 7 を $6000 に） | ゲームが Atari の文字セットを作る場所にそれを作る（`font.inc` のシステムフォント、カートリッジの記号）。各文字を 2 タイルとして（タイル 0–127 はパネル用、128–255 はスクロールテキスト用）ページ 10–11 へ。tilemap のパレットとレジスタ（NR $6B/$6C/$6E/$6F、クリップ）、針とロゴのスプライトのパターン、`edge_lo`/`edge_hi`（各バイトで最初と最後に点いている点、縁の判定用）；`edge2_lo`/`edge2_hi`：同じものを倍にしたもの（サイズ 1 のスプライトの点、`dh_pf` 用）。 |
| `pl_pics` | `panel_init`、`obj_pics` の前（ページ 7） | 飛行機の 10 フレーム（14 行）、戦車の 8 フレーム（11 行）、砲弾の 7 フレーム（16 行）を ROM のポインタテーブルから、`prepare` が player-missile メモリへコピーする通りに：それぞれ 4 ビットのパターン（1 点：値 1 のピクセル 2 つ）、同じアドレスのフレームは共有、完全に空のものはなし（$FF）。弾（1 点の 8 行）とヘリのミサイル（4 点の 1 行）。パターンは 0 から（全部で 20）。 |
| `obj_pics` | `panel_init`（ページ 7） | 物体の画像：タイプ 7–15 について、とりうる種類（自分のもの、`ROM_NEXT_KIND` の $0C 未満のもの、2 と 3 からの爆発）、それぞれミラーも、height + 1 行。58 枚を 24 からの 4 ビットパターンとして（16 行ごとに 1 パターン）、ドットの値はその行の色のパレットバンク 14（タイプ 12、15）または 15（ほか）での位置。`obj_lookup`（`obj_head`/`obj_e`）で各画像を一度だけ持つ。`obj_pic`（2 ページ：そのまま、ミラー。種類 × 16 + タイプ）はビット 7 にバンクを持つパターンで、`ds_obj` 用。 |
| `deco_pics` | `panel_init`、`obj_pics` の後 | 幅ごと（3、4、5、6、8、10 バイト）の装飾の画像：そのビットマップを最大 3 × 2 のスプライトに（横 16 ドット = 4 バイト、2 倍幅。縦 16 行）、ビットマップの最初の行が最も下。ドットの値：岸は透明（0）、黒 1、縁 2、水 3（パレットバンク 7。1 の黒はここで、2 と 3 は `apply` が設定）。物体のパターンの後の 18 パターン、`deco_pic`（6 × 幅 + 3 × 行 + 列、$FF はなし）。 |

## load_rom.asm（ページ 7）

| ルーチン | 呼び出し | 何をどうする |
|---|---|---|
| `load_rom` | `start`（テストビルドでは無し） | esxDOS でプログラムのフォルダにある River_Raid.rom を開き（F_OPEN、F_READ、F_CLOSE。長い名前が見えない環境では短い名前で）、その 8192 バイトを $A000（ページ 5）へ読む。なければ `lr_msg`（ULA 画面の中央に Atari のフォントと色でメッセージ）をキーが押されるまで表示し、もう一度。NextZXOS ではまずカードをマウントし直す（M_P3DOS 経由の IDE_MOUNT、REMOUNT と同じ：前にカードから読んだものは持たない）、そしてプログラムのドライブとフォルダーに戻る（M_GETSETDRV、F_GETCWD、F_CHDIR）。実機の Next でのみ確認済み。 |

## コードを変える前に知っておくこと

- **スロット 2** は作業用の窓です：ページが必要なルーチンは自分でマップし、元に戻しません。次の利用者が自分のページをマップします。**スロット 3** は音が鳴っている間ページ 12 のままでなければなりません。
- **計測**：`NXHISTALL=ファイル`（全フレーム）または `NXHIST=ファイル`（1 フレーム）と `src/next/tools/prof.py`。`NXSLOW=T` は T サイクルを超えるフレームを列挙。`NXHISTAPPLY=ファイル` は `apply`（`wait_frame` の終わりから）について同じことをし、平均と最大を表示。`src/next/tools/prof_local.py build/test.sym ファイル フレーム数 [ルーチン…]` はローカルラベル（`ds_edge_test.row`、`panel_frame.mod` など）ごとにも時間を分けます。最も重いフレーム：`-stress` と `NXBRIDGE=80 NXGHOST=1 NXGAME=1`。
- **apply**（1 フレーム約 13 900、上の表には入らない）：スプライトのリスト約 6 600（315 バイト：毎フレーム 63 個すべて）、スクロールする文字列約 1 700、針とロゴ約 1 400、パネル約 200（変わったところだけ）、Copper のリスト約 1 400。
