# ZX Spectrum Next 版のアセンブリソース、ファイルごとの解説

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | 日本語

コードを読みたい、あるいは速くしたい Z80 プログラマ向けです。各ファイルについて、何が入っているか、各ルーチンが
何をし、誰がいつ呼び、どう動き、どれだけかかるかを書きます。なぜそうしたかは [next/NOTES.ja.md](next/NOTES.ja.md) と
[HANDOFF.ja.md](HANDOFF.ja.md) に、平易な言葉での全体像は [docs/HOW_IT_WORKS.ja.md](docs/HOW_IT_WORKS.ja.md) にあります。

これは Next のコード：独自のファイルは `src/next/`、両移植が共有するコードは `src/`にある。TS-Conf 移植（[tsconf/CODE.ja.md](tsconf/CODE.ja.md)）も共有部分を使う：`play.asm`, `game.asm`, `river_gen.asm`, `spans.asm`, `display*.asm`, `dh_pf.asm`, `panel.asm`, `sound.asm`, `sound_pulses.asm`, `sound_handlers.asm` は両方のためにここで説明する（違いは `ifdef NEXTBUILD` / `TSBUILD` の下にあり、あちらに列挙）；ここで扱う残り、画面、スプライト、Copper、パネル、DAC のサウンド、起動は Next 独自のもの。2 機種の違いの表は tsconf/CODE.ja.md の冒頭にある。このコードが使う Next 独自のハードウェア：Z80N 命令(`nextreg`, `mul`)、8K スロット、列ごとに格納される Layer 2、Copper、tilemap、拡大できるスプライト、zxnDMA と DAC、3 つの AY、50 Hz と 60 Hz。

## 数値

時間は Next のコアの 28 MHz でのクロック数で、1 フレームあたりの平均です。nxcheck のヒストグラムから（`NXHISTALL=ファイル`、次に `python3 src/next/tools/prof.py build/test.sym ファイル 60`、それをフレーム数で割る）、照合用ビルドで測りました（ゲームのコード：どちらにも画面メモリはありません）。2 つの実行：

- **A**：PAL、ボット 1、開始から 3 000 フレーム（いつもの序盤）：1 フレーム平均約 69 900、最大約 144 400。
- **B**：橋 80 からの `-stress`、PAL、6 000 フレーム（`NXBRIDGE=80 NXGHOST=1 NXGAME=1`：全スロット使用、全速、常に射撃）：平均約 122 700、最大約 161 900（NTSC 約 118 900 / 約 153 700。14 MHz の PAL で約 283 500 中 約 100 700 / 約 134 300、NTSC で約 240 000 中 約 97 600 / 約 129 300、開始直後に 2 フレーム遅れ）。

1 フレームは PAL で約 567 000 クロック、NTSC で約 481 000（14 MHz ではその半分）。`apply`（とその中の `panel_frame`）は測った処理の後（スクロールする文字列の下）で動くので、この数には入っていません：1 フレーム約 13 900（`NXHISTAPPLY`）で、半分はスプライトのリスト（315 バイト）です。ルーチンの時間は自分の命令だけで、呼ぶルーチンはそれぞれの名前で数えます。

部分ごと（A / B）：

| 部分 | A | B |
|---|---|---|
| 表示：物体の配置と衝突（`display_simple`、`display_objs`、`display_hits`） | 16 900 | 34 700 |
| 音（`pokey_frame`、`snd_*`、`pk_*`、`ay_*`、`sound_driver`） | 25 500 | 37 900 |
| 川の新しい行（`river_gen`、`render_line`、`rl_cols`、`rl_next`） | 15 300 | 35 300 |
| スプライトと Copper のリスト（`build_sprites`、`deco_frame`、`pl_*`、`build_copper`） | 2 900 | 3 300 |
| ゲームロジックとその他（`prepare`、`main_loop`、`move_objects`、`random_step`、パネルの表示…） | 11 000 | 12 300 |

最も重いルーチン（A / B）：

| ルーチン | A | B | ファイル |
|---|---|---|---|
| `rl_cols` | 11 300 | 26 000 | render |
| `pk_noise` | 4 600 | 13 000 | sound_pulses |
| `display`（自身のコード） | 4 800 | 9 400 | display_simple |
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
| `pk_g4` | 0 | 1 400 （ミサイルが鳴るフレームでは約 9 000） | sound_pulses |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `render_line`（自身のコード） | 500 | 1 100 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `deco_frame` | 400 | 400 | sprites |

B で最も重いフレーム（約 161 900）：音 約 49 000（DAC のノイズとミサイル：`pk_noise` 約 13 800、`pk_g4` 約 8 100）、川の新しいライン 約 35 000（`rl_cols` 約 25 600）、配置と縁の判定（`display`、`ds_obj`、`ds_edge_test`）約 36 000、衝突（`dh_pf`、`dh_pair`、`dh_bits`、`dh_obj`）約 16 000。`rl_cols` が最も高いルーチン：行全体を岸の色で塗り、その上に水を塗る。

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
| 6 | $C000–$DFFF | 6：コード | — |
| 7 | $E000–$FFFF | 1：変数、テーブル（岸の隙間 `bg_*` を含む）、スタック（$0000 から下へ、$FF00 の上まで） | — |

ページ 4 は約 $9B79（$A000 まで）、ページ 6 は約 $D4C0（$E000 まで）、ページ 7 は約 $6DDC で終わります（ビルドが表示します）：DLI の時刻表、画面メモリ、スプライトのキャッシュがなくなって空きができました。以前はページ間でコードを動かして空きを作りました（`display_objs.asm` はページ 4 のパレットの境界合わせの前の隙間にあり、いまはその末尾）。

割り込みは常にオフです（起動時に `di`）：フレームはラスタ行のポーリングで刻み（`wait_frame`）、音は DMA、パネルの色と行は Copper が扱います。

## 1 フレーム

`main_frame`（river_raid.asm）、毎フレーム：

1. このフレームの画面に映るもの（`scroll`、岸の縁と水の色、プレイヤー）を記録、`read_input`、CAPS + 1（もう一方の方式で `restart`）。
2. 通常：`prepare` → `display` → `build_sprites` → `main_loop` → `vbi`。リセット中（`busy`、元のゲームがメモリを消すフレーム：NTSC 13、PAL 8）：`display` → `build_sprites` → `clear_layer2_page` →（最後のフレームで `finish_reset`）→ `vbi`。
3. `pokey_frame`：フレーム分のサンプルを DAC リングへ、AY の音程も。
4. `wait_frame`：現在のビデオ行（NR $1E/$1F）を `wait_line`（NTSC 208、PAL 220）になるまでポーリング。スクロールテキストの下で、画面上は何も変わらない場所です。
5. `apply`：作ったものをまとめて有効にする（Layer 2 のスクロールと色、スプライト属性、パネルのタイル、Copper リスト）。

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

## play.asm：メインループ（A197–A6EA）

元のゲームがメインループで実行するゲームロジック。C++ 版と同じです。状態は元の RAM のアドレスに置きます。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `main_loop` | `main_frame`（リセット中は呼ばない） | A197–A6EA：RANDOM を読む（`random_read`）、飛行機（`fly_plane`）または爆発/復帰（`respawn_or_game_over`）、`drive_tank`、`move_objects`、そして `main_loop_end`。リセットが始まると早めに戻る。 | 620 / 620 |
| `main_loop_end` | `main_loop`、`finish_reset` | A5B7–A6EA：ミサイルと戦車の砲弾（`move_missile`、`move_shell`）、`scroll_river`、START/SELECT。 | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD：速度を 1 フレームに 2 回、小数部に足す。繰り上がりごとに `push_line`（川の新しい 1 行：重い部分、river_gen を参照）。 | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4：燃料、操縦（`steer`）、速度（`change_speed`）、発射、弾（`move_bullet`）、衝突の結果：`explode`（撃った、または体当たりした物体：得点）、`crash`。 | 290 / 480 |
| `steer`、`change_speed` | `fly_plane` | ピクセル未満の小数を持つ飛行機の X、速度 $40–$FE。 | |
| `explode` | `fly_plane` | A4E0–A589：スロットが爆発に変わる、得点（BCD）、橋のボーナス。 | |
| `crash` | `fly_plane`、`explode` | sub $B1C0：飛行機が墜落、イベント音付き；`section_checkpoint`。 | |
| `move_bullet` | `fly_plane`、`crash` | BULLET_Y = A（オリジナルは弾をミサイル 2 の行にも描く。`dh_lists` は BULLET_Y からそれを得る）。 | |
| `new_game`、`reset` | START、ゲームオーバー、次の機 | sub $B0F1：川と物体をリセット（`restore_checkpoint`）、行の数はなし（`spans_clear`）、`busy` = 13 または 8 フレーム。 | |
| `clear_layer2_page` | `busy` 中の `main_frame`、`restart` | 1 フレームに Layer 2 の 10 ページのうち 2 ページを消す（`l2_clear` で数える）。リセットの最初のフレームは消さない（`l2_wait`：その画面がまだ表示中）。その間 `apply` が川の行を隠す（`l2_hidden`）。A で平均 1 フレーム約 1 100 だが、動くフレームでは 1 ページ 8 KB の書き込み。 | 1 100 / 570 |
| `finish_reset`、`finish_respawn`、`respawn_or_game_over` | | リセットの後：装飾は画像とともに消え（`deco_clear`）、川はチェックポイントから続き、次のプレイヤーかゲームオーバー。 | |
| `swap_players`、`update_high_score`、`set_up_game`、`select_game` | | 2 人プレイ、チェックバイト付きのハイスコア、ゲーム番号。 | |
| `show_lives`、`show_score`、`show_bridges` など | ループ、VBI | パネルの文字を Atari の RAM（$1000）へ。 | 620 / 720 |
| `print_bcd` | 各 `show_*` | B086：BCD バイトを数字に、先頭のゼロは空白。 | 1 200 / 1 400 |
| `read_input` | `main_frame`（テストビルドでは無し） | キーボード（Q A O P、スペース/M、Enter、G、H、CAPS + 1/2）、Kempston 1 と 2、Mega Drive パッドを Atari のジョイスティック、トリガ、コンソールのバイトへ。T（押した時）で `tm_show` を切り替え、オフ時の代替色は黒。 | — |

## game.asm：フレームごとのゲーム部分と VBI

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `random_read` | `main_loop`（A205） | POKEY の RANDOM：読み出し時点の 17 ビットカウンタ。検証はこの読み出しを数える。 | |
| `random_step` | `vbi` | カウンタを 1 フレーム進める：固定の線形写像（`random.inc` の 17 列、NTSC か PAL）を 4 ビットずつ。ビット 0–15 の 4 つのニブルそれぞれについて `rnd_tab`（ページ 1、256 バイト境界：64 k + 4 v）の 3 バイトエントリを XOR、ビット 16 が立っていればその列（`rnd_col16`）も。以前は 1 ビットずつで約 2 300。 | 560 / 560 |
| `rnd_tables` | `tv_setup` の最後 | 方式の列（`rnd_cols`）から `rnd_tab` と `rnd_col16` を作る：各エントリはその値に対応する列の XOR。 | |
| `bank_colour` | `vbi`、`start_attract` | sub $AFD0：岸の色合い（上から橋が入ってくる間に変わる）。 | 200 / 200 |
| `start_attract` | `restart` | デモモードの最初の行での状態（ゲーム 1、飛行機なし）。 | |
| `push_line` | `scroll_river`、`start_attract` | 川の新しい行：`next_line`（river_gen）が行の数を書き（`draw_line`）、`line_done` でスクロールが 1 行進み、`render_line` がそれを Layer 2 に描きます。 | |
| `prepare` | `main_frame` | AE99–AF38、フレームの最初：画面の下に消えた戦車と砲弾、砲弾の色、パネルの残機・橋・得点。オリジナルは形状を player-missile メモリーにも置く。ここではスプライトも衝突も ROM から取る。 | ~2 000（コピーありで 3 000） |
| `drive_tank` | `main_loop` | A21B：道路上の戦車が進み、川の縁で撃つ。 | |
| `move_objects` | `main_loop` | A26C–A2ED：スロットの物体がアニメーションし移動する（船とヘリは岸で向きを変える：スロットの岸フラグは display から）。 | 2 000 / 3 700 |
| `move_missile`、`move_shell` | `main_loop_end` | ヘリのミサイル、戦車の砲弾。 | |
| `vbi` | `main_frame` | B2A5–B43E：`sound_driver`、フレームカウンタ、次フレームの色（`bank_colour`）、`scroller_step`、`random_step`。PAL ではゲーム終了時に sub $B21A 以前の値をいくつか見る（`vbi_before`）。 | 420 / 430 |
| `scroller_step` | `vbi`、`start_attract` | B44B：デモモードではスクロールテキストが 1 フレーム 1 カラークロック動き、ゲーム中は止まる。 | |

## river_gen.asm：川の生成器（A711–AE93）

オリジナルが生成するとおりに、川を 1 行ずつ：24 ビットの LFSR、セクションとブロック、岸と島の幅、装飾（家、山）、道路と橋、16 行ごとに置く物体。出力は行の数（spans.asm：水の隙間と岸の隙間）と、装飾が始まるときのそのスプライト（`deco_add`）で、行バッファには何も描きません。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `next_line` | `push_line` | 1 行：`count_lines`、`move_bank`、`change_island`、`scroll_objects`、`place_object`、そして `draw_line`。 | 210 / 290 |
| `count_lines` | `next_line` | A711：行を数える。ブロックとセクションの始まりで次に来るものを準備（`choose_section_width`、`start_decoration`、チェックポイント）。 | 160 / 210 |
| `move_bank`（+ `bank_hit_setup`、`bank_hits_left/right`） | `next_line` | A826：この行の岸の位置。まだ入ってくる途中の物体にぶつからないように。 | 350 / 570 |
| `change_island`、`choose_section_width` | | 島を目標の幅へ。 | |
| `draw_line` | `next_line` | AA8C–AB75、C++ 移植の `drawLine` と同じ：バイトは書かず、各部分がどこに来るかだけ。x は生成器の位置（BANK、島がなければ + ISLAND_WIDTH。WATER_WIDTH。島の始まりは x + WW / 2、終わりは x + 2·IW をキャリー付きで、それから右岸は x + WW / 2）。各岸の縁は x + 28（左岸：岸の終わり、次に x + 32 から水）または x + 32（右岸：水の終わり、次に x + 36 から岸）から 4 クロック、クロック = 32 + ピクセル。`span_top` − 1 の行の数に：水の隙間（`eg_*`）と岸の隙間（`bg_*`）。幅 6 未満の島は水、8 未満の島は岸の隙間が 1 つ（`bg_s2` は右岸の始まり、`bg_e3` = $FF）、点滅する行は岸なし（`bg_e1` = 32、`bg_s2` = 224）。岸か広い島の上の装飾の行：`dl_deco`（左岸と島は DECO_OFFSET から、右岸は 49 − オフセット − 幅から）。 | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A：装飾の次の行（ビットマップのアドレスを進める）。最初の行（`start_decoration` が立てる `deco_new`）でそのスプライトを置く（`deco_add`、バイト D に）。 | |
| `scroll_objects` | `next_line` | AB76：すべてを 1 行下へ。最下段のスロットが画面から出るとスロットがずれる。 | 560 / 820 |
| `place_object`、`choose_enemy`、`position_object`、`place_tank` | `next_line` | 16 行ごとに次の空きスロットへ新しい物体。ブロックの始まりでは道路に戦車を置くことも。 | |
| `step_lfsr` | 多数 | sub $B183：24 ビット LFSR。 | 140 / 200 |
| `section_checkpoint`、`restore_checkpoint`、`start_game` | | 再開地点。新しいゲームは橋 1 から（テストビルドでは `start_bridges_hi`）。 | |

生成器のコストは新しい行ごとです。速度は 1 フレームに 2 回小数部に足され、繰り上がるたびに 1 行なので、1 フレーム
0–2 行、飛行機が速いほど多くなります。

## render.asm：Layer 2 への 1 行

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `render_line` | `line_done` | まず `line_bank`。行のカラークロック 20–179（`WINDOW_FIRST`）を、その数から Layer 2 の行 A に描く：行全体を岸の色で（そのエントリ、`rl_sub`。点滅する行、つまり `bg_s2` = 224 では縁の色で）、その上に水の隙間（`.gap`、色 3）、縁（`.edges`：各隙間の両側に 4 クロックずつ、色 2）、小さな島の内側（岸の隙間 1 つ：色 2）。どれも `rl_cols`（行 L のクロック B から C まで色 A）で。装飾はスプライト（sprites.asm）。ページ 6。 | 500 / 1 100 |
| `rl_cols` | `render_line` | 行 L のクロック B から C − 1 に色 A：1 クロック 2 列、列を下へ書く（Layer 2 は列ごとに格納、バイト x·256 + y、8K ページに 32 列。`inc h` で次の列）、ページごとにスロット 2 へマップ（`rl_next`）。 | 11 300 / 26 000 |
| `line_bank` | `render_line` | TS-Conf と同じ（tsconf/CODE.ja.md）：C++ 移植の `lineBankColour`。変わりうるとき、つまり橋のところでだけ計算します（`road_row`、`place_object`、`restore_checkpoint`、`scroll_objects` が管理）。新しい色は `rl_sub`、そのエントリ：1、次に 4–10。bank_colours.asm（ページ 6）。 | 50（橋を過ぎると 30） |
| `bank_init` | `start`（ページ 7、`panel_init` の後） | 岸の色、それぞれ一度：$D2、$D6、道路の 20 行の色（`bank_cols`、`bank_n`、最大 8）、Layer 2 のエントリ 1、次に 4–10（`bank_set`）。 | 一度 |
| `bank_set` | `bank_init`、`apply` | Layer 2 の岸の番号：その色（E = 1）か黒（E = 0、色がオフ：`show_bank` が変わったとき `apply` から、`ap_bank_on`）。 | |

## spans.asm：playfield との衝突のための川の各ラインの数

川の各行は、256 のリングの中のその番号にあるいくつかの数です（上から k 番目の川の行は `span_top` + k）：水の隙間 `eg_e1`–`eg_s2` と `eg_e3`–`eg_s4`（ページ 12。2 つ目は島があるとき。なければ $FF $FF：空の隙間。岸の 2 つ目の隙間がないときも同じ）と、岸の隙間 `bg_e1`–`bg_s2`、`bg_e3`–`bg_s4`（ページ 1：緑の帯の間。岸が縁の色になる点滅する行にはない）。クロック 32–224。`draw_line` が生成器から直接書き（上記）、衝突がそれを読み、`render_line` がそれで行を描きます。縁は水の外の岸の隙間にあり、岸は岸の隙間の外にあります。隙間の中の矩形はその行の何にも触れません。

| ルーチン | 呼び出し元 | 内容と方法 | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`、`new_game` | どの行にも何もない：各種類の最初の隙間を行全体に（1 ページずつ。このとき 2 つ目は見ない）。 | |
| `rl_next` | `rl_cols` | Layer 2 の次のページをスロット 2 へ（ここにあるのはページ 4 が満杯だから）。 | 1 000 / 2 300 |


## display_simple.asm：置かれた物体とその衝突

C++ 移植の `displayGeometry`（その唯一の表示、`oop` ブランチ）と同じ：DLI なし。各物体はそのスロットの y に立ち、川で切り取られ、衝突は単純な幾何です。残すもの：各物体の 2 つのスプライトをそのスロットの場所に（`ds_obj`）、HIT の衝突結果、スロットの縁のフラグ。

`display`（自身約 4 800 / 9 400）：

1. `dh_lists`（ほかのスプライトの記述子）、`dh_sprites`（HIT = $FF、次にほかのスプライトと岸、および互いの判定）。
2. `.slot`、FIRST_SLOT からの各スロット：IY をスロットの見た目の種類へ（ページ 5：種類、X、サイズは IY + 11、+ 22、+ 33 にあり、その場で読みコピーしない）、Y とフラグを保持（C、D；`ds_flags`）。開始 = max(y, $5D)、最初の行 = y + height[type] − 開始（≥ $80：上に消えた、次へ）、X = 開始 + 3（255 を超えたら終わり）、行数 = min(行 + 1, 256 − X)、`ds_rowp` は最初の行のバイト、`ds_obj`（そのスプライト）。形と色の最初の行はその場で計算する（DE、BC を `ds_obj` へ）。ROM のテーブル（高さ、形、色）は 8 ビットの加算で読む（`ROM_SHAPES` と `ROM_COLOURS` はページの先頭から始まる）。空のスロット（種類 0 と 1：ROM の空の形）は丸ごと飛ばす：スプライトも判定もなし。
3. 種類 8–$0D について縁（P3PF）を判定（IY + 0：ヘリ、気球、船はそこで向きを変える）：`ds_edge_test`、次に スロットのフラグ（ビット 0）。
4. 弾、戦車の砲弾（橋は除く）、飛行機との判定：`dh_obj`。当たるとスロットを記録（HIT_BULLET_OBJECT、HIT_SHELL_OBJECT、HIT_PLANE_OBJECT）するので、画面を下へ見て最後のものが残る。
5. `.end`：`test_ghost`（テストビルド）。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`、種類 8–$0D の物体ごと | 行の範囲（最初の点から最後の点まで）がその川のラインの縁にかかれば A = $02（C++ 移植の `rowTouches`）。物体の矩形（X から X + 8、16、32 クロック。クロック 255 を超えたら無し）を行ごとにそのラインの水の隙間（`eg_*`、ラインの索引は 1 ずつ進む）と比べ、隙間の中なら次の行。そうでなければ行の最初と最後の点（`edge_lo`/`edge_hi` をサイズで拡大し、X を足す）をそのラインの数と比べる（`ln_edge`）。ドット単位ではしない。 | 2 400 / 7 800 |

## display_objs.asm

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ds_obj` | `display`、行のある物体ごと | 物体の 2 つのスプライトを、そのスロットの場所（`spr_obj` + 10 × スロット）に丸ごと書く：画像は `obj_pic` から（種類・タイプ・ミラーで：ページ + ミラー、種類 × 16 + タイプ。ない：`ob_miss`、テストビルド、描かない）、X = 2·(x − 52) とバンクと X のビット 8、スケール（2 倍か 4 倍の幅）、最初の行から最初の 16 行、タイプが 16 行より高ければ次の 16 行（パターン + 1）、そうでなければ隠す（バイト 3 = $40）。最初の行が川より下のスプライトは隠す。最初の行が 28 行目かそれより上（川の上端より上）の物体は k = start − y 行だけ上に動かすので、スプライトはその形全体になり、スプライトのクリップウィンドウが切ります。ページ 4 の末尾。 | 3 400 / 7 700 |

## display_hits.asm：幾何としての衝突

衝突レジスタもその読み出しもありません。スプライトの行のどこかで重なれば衝突です。他の 5 つのスプライトは
`dh_desc` の 10 バイトの記述子で表します（変わらない部分は起動時に `dh_template` から一度コピー、`dh_init`。残りは `dh_lists` が毎フレーム埋める）：行のベース（下位）、マスク（すでに点の位置へ回してある）、行の終わり（最後の行の次の行。255 を超えたら 255）、x、サイズ、スプライト番号、最初の行、行数、クロック幅、ベース（上位）（`DH_SIZE` = 10、
`DH_SHELL`、`DH_TANK`、`DH_PLANE`、`DH_MISSILE`、`DH_BULLET`）。L 行目の行はベース + L のバイトです：そのフレーム
の形は ROM から直接（ベース = アドレス − 最初の行、`dh_shape`、`dh_base`）。ミサイルと弾の行は `dh_ones`（すべて
1）にそれぞれのマスクをかけたもの。マスクはテンプレートの時点で点の位置へ回してある（$03 を 6 回して $C0、弾のビット 5 を 2 回して $80）ので、行を回すことはない。リセット後（`pm_empty`、次の `prepare` まで）は行なし。空のフレーム（$B900 の ROM の空の形：デモの飛行機、戦車なし）は行を持たず（`dh_shape`）何にも触れない：`dh_pf` と `dh_pair` はすぐ戻る。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `dh_lists` | `display` の最初 | 記述子の行数、位置、ベース。そのあと各々の終わり（フィールド 2）。 | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF、次に以下で HIT 0：戦車が縁に（P1PF）、飛行機が岸に（P2PF）、ミサイルと弾が岸か縁に（M0PF、M2PF）：`dh_pf`。飛行機と戦車の砲弾（P2PL ビット 0）、ミサイルと飛行機（M0PL）：`dh_pair`。 | |
| `dh_pf` | `dh_sprites` | ページ 12（`dh_pf.asm`、TS-Conf と同じ）。空のスプライト（行なし）：何もなし。まず矩形をスプライトの全ラインの隙間と一度に比べる（`DH_GAP`。A：ビット 0 は水の `eg_*`、ビット 1 は岸の `bg_*`）：どのラインでも中なら何もなし。そうでなければラインごとに：マスク下の行のバイト（無ければ次のライン）、用意済みの表から最初の点のクロックと最後の点の次（B：`edge_lo`、ミサイルの倍にした点は `edge2_lo`。X を足し、8 ビット、playfield で切らない）を DE が指す判定へ：`.tedge`（戦車：水の中でなく岸の隙間の上）、`.tbank`（飛行機：岸の隙間の中でない）、`.tunder`（ミサイル、弾：水の中でない）。C++ 移植の `rowTouches`。最初の接触で NZ。 | 2 300 / 5 000 |
| `dh_pair` | `dh_sprites` | NZ：2 つのスプライトの行が出会う：矩形を `hit_setup` で（IX：任意のサイズ、ミサイルは 2 倍。IY：1 倍）、次に共通のラインごとにそのビット（`dh_bits`）を `hit_test` へ。 | |
| `dh_bits`、`dh_end` | `dh_pf`、`dh_pair`、`dh_obj` | A 行目でのスプライト IX のビット：マスクをかけた行のバイト、すでに上位にある（Z：なし）。最後の行の次の行（`dh_lists` がフレームに一度フィールド 2 に入れる）。 | 400 / 500 |
| `dh_obj` | `display`、物体ごと（弾、砲弾、飛行機） | NZ：スプライト IX が現在の物体の行に触れる（`ds_rowp`、X = `ds_counter` のラインから `ds_rows` 行、スロットの X とサイズ：IY + 22、+ 33）。まず共通のライン（`display` からの `ds_l1`、`ds_l2`、スプライトの終わり：ほとんどの物体は共通のラインがない）、次に物体の矩形（8、16、32 クロック）とスプライトの矩形で `hit_setup`。ラインごとに物体の行のバイト（ゼロなら次）とスプライトのビットを `hit_test` へ。 | 300 / 800 |
| `hit_setup` | `dh_obj`、`dh_pair` | Z：矩形（A は B から幅 C、サイズ A。B は D から幅 E）が出会わない。そうでなければ `hit_test` を準備：B のバイトを D = (B の X − A の X) & 7 だけ右にシフト（ページ `HT_LO` + D と `HT_HI` + D。D = 0 なら `HT_IDENT`、`HT_ZERO`）、A のバイト K と K + 1（K = その差 >> 3：バイトそのもの、`ov_exp2` か `ov_exp4` のページ、その先は `HT_ZERO`）。playfield で切らない：スプライトはそこから出ない（ゴーストの飛行機はクロック 33–215 に留める）。 | 100 / 300 |
| `hit_test` | `dh_obj`、`dh_pair` | NZ：A のバイト L と B のバイト C が出会う：表引き 4 回と AND、計算はしない（約 100 サイクル）。 | |
| `hit_init` | `tv_setup` | ほかに誰も使わない Atari の RAM に置く表：$0A00 はゼロ、$1800 はバイトそのもの、D だけ右にシフトしたものは $1100 + D × 256、次のバイトに残る分は $1800 + D × 256（D は 1–7）。`start_attract` はそれを残す。 | 1 回 |

## display.asm

`RIVER_FIRST` と `display_simple.asm`。DLI の古いクロックモデル（C++ 移植の Beam）はもうない：チェックの基準は C++ 移植。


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

データ：`copper_start`（Layer 2 のパレットのインデックス 1、NR $4A があった所（T の色）は NOP、タイルマップの Y と X スクロール 0：その行は画面の行で、パネル外の行には何もない）、`copper_panel_ntsc`/`_pal`（7 ページの copper_panels.asm：`tv_setup` がスロット 2 を通して一方を `copper_panel` にコピー。同じ配置なのでオフセットはどちらにも使える：200 行目：パネルの最初の行のタイルマップ Y スクロール（`CP_PANEL_Y`、`tv_setup` が書き込む）、Layer 2 の色 0–10 を黒（`CP_COLOURS`：岸の番号も。パネルの下の行には古い川のラインが見えるため）、スプライトのウィンドウを 215 行目から下へ（`OBJ_LAST` + 1、どの物体の行よりも下。針とロゴはもっと下）；201：灰色（`COPPER_GREY`、`tv_setup` が書き込む）；パネルの行ごとのタイルマップ Y スクロール；230 行目（PAL では 240）：色 0–10 を戻す（`CP_RESTORE`：岸は `build_copper`、縁と水は `apply`、`CP_EDGE_BACK`）；スクロール文字の Y と X スクロール（`CP_XSCROLL_HI_BACK`、`CP_XSCROLL_BACK`）；`wait_line` で：スプライトのウィンドウを再び川のものに）。リスト全体を送らないとき、`apply` は縁から X スクロールまでのバイトを送る（`.cp_send`）。

## panel.asm（ページ 6）：パネルの文字

| ルーチン | 呼び出し | 何をどうする |
|---|---|---|
| `panel_put`、`panel_put_de` | パネルに書く者 | HL（DE）のパネルに 1 文字：既にそれなら何もしない。そうでなければ書いて位置を `pf_dirty` に記録（60 以上なら全部）。 |
| `print_bcd` | `show_score`、`show_other_score`、`show_high_score`、`show_bridges`、ゲームオーバー | HL の B バイトの BCD を DE に数字として、'0' = C、先頭のゼロは空白。デモモードでは何もしない。場所ごと（得点、ハイスコアまたは相手の得点、橋の数、相手の橋の数）に数字のベースと表示したバイトを保持し（`pb_cache`）、同じならすぐ戻る。 |
| `show_lives` | `prepare` など | 残機の記号。数が前回表示と同じなら何もしない（`sl_last`）。 |
| `pb_forget` | `start_attract` | 前回表示した数を忘れる（全部表示し直す）。 |

重なる場所は他の場所の記録を無効にします：相手の残機と橋の数、残機の場所に出るゲームオーバーの文字。

## sound.asm：サウンドドライバと POKEY のサンプル

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8：元のドライバ。チャンネル 1 は発進のビープ、イベント音、燃料低下のビープかエンジン。2 は爆発かミサイル。3 は発射か 1UP。4 は戦車の砲弾。POKEY の AUDF/AUDC（`pokey_audf`、`pokey_audc`）を書く。 | 770 / 930 |
| `sound_init` | `restart` | DAC をオン（NR $08）、リングとチャンネルを無音に、`sound_init7`（ページ 7：AY、POKEY のテーブル、DMA の設定）、ページ 12 を戻してから DMA を有効に（$87）。 | |
| `pokey_frame` | `main_frame` | `ay_frame`（純音を AY へ。4 つともそちらなら：リングを一度無音にして `snd_idle`、終わり）、次にサンプル数：`wait_line` までの残り行（NR $1E/$1F）、DMA の位置（アドレスを読み直す）、先行は最大 `SND_LEAD`（760）、最小 `SND_MIN_LEAD`（200）、最大 `SND_CAP`（700）。次に：`snd_fill`（区間を 0 に）、AY に乗らない各チャンネル：音量 × フレームのゲイン（`snd_gain_set`：8、音量の合計が 31 を超えると 7–4、`mul d,e`）を一定レベル（音量のみ、または AUDF ≤ 4：半分）として、または `pk_channel`（反転を + と − としてリングへ）。次に `snd_sum`（累積和がレベルになる）。その間ページ 14–15 を $0000 に（17 ビットカウンタ）。 | 2 400 / 2 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`：音量 1 段あたり 8、または DAC 上のチャンネルの音量合計が 31 を超えるときはレベルを 255 以下に保つ最大値（36 まで 7、42 まで 6、51 まで 5、それ以上 4）。 | 約 150 |
| `snd_fill` | `pokey_frame` | HL からリングへ値 A のバイトを DE 個（一周するときは 2 区間）、それぞれ末尾から PUSH で下向きに（SP を保存）。 | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | DE 個のサンプルの累積和：`add a,(hl) / ld (hl),a / inc l` を 8 回展開し、余りの分は適切な位置から入る（自己書き換えの `jp`）、リング内をページごとに。約 270 サンプルで約 8 400 サイクル：1 サンプル約 31。 | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | ノイズの音程用の RANDOM（検証が数える `random_read` ではない）。 | |

リング：$7C00 の 1024 バイト（ページ 12）、1K 境界、zxnDMA がバーストモード・プリスケーラ 55（15 909 Hz）で
ポート $DF へ送り、終わると再開。レベル 0–240。

## sound_pulses.asm、sound_handlers.asm：1 チャンネルの反転

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`、AUDF ≥ 5 のチャンネルごと | 準備：音量の部分値（4 分の 0–3、サンプル内での反転用）、4 ビットと 5 ビットのカウンタの周期の歩み（`snd_mod15/31`）、周期をサンプル数とサイクル × 64 にしてループへ埋め込む。最初のパルス（`CH_D`、`CH_F`）。K = このフレームのパルス数（12 ビットの割り算、展開済み：tick は 4 × SND_CAP < 4096 未満）。次に種類ごとのループ。 | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | 音程：パルスごとに出力が反転。 | |
| `pk_noise` | `pk_channel` | ノイズ：パルスごとに 17 ビットカウンタの次のビット（ビットは並べて $0000 にマップ）。反転はサンプルの始まりで（+ か − の音量、2 サンプルに分けない）。 | 4 600 / 12 900 |
| `pk_g4` | `pk_channel` | 5 ビットカウンタで通過させる 4 ビットカウンタ（AUDC 010：ヘリのミサイル）：両カウンタを 1 つの数 m に（`g4_crt`：m = b + 31 ((e − b) mod 15)）、パルス m + s、各 m について `g4_tab`（$FF は通さない、それ以外はそのビット）。最後に m から両カウンタを戻す。反転はサンプルの始まりで。 | 0 / 1 400 |
| `pk_other` + `pk_handlers`（`adv31`、`adv15`） | `pk_channel` | その他の種類はハンドラで。 | |
| `pk_on`、`pk_off`、`pk_part*` | 各ループ | 音程やその他のパルスでの反転：そのサンプルには反転前の部分を引いた変化量、次のサンプルにはその部分（サンプル単位の反転によるうなりを避ける。ノイズとミサイルはサンプルの始まりで反転）。 | |
| `pk_done` | 各ループ | フレームの残り tick を `CH_D`、`CH_F` へ、出力を保存。 | |

## sound_ay.asm（ページ 7）、sound_ay_run.asm（ページ 13）：AY での純音

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound をオン、1 つ目の AY をモノラル、音程のみ、無音。 | |
| `sound_init7` | `sound_init` | `ay_init`、ページ 1 の POKEY テーブル、`snd_mod15/31`、DMA の設定（有効化はしない）。 | |
| `poly_make` | `start` | POKEY の 17 ビットカウンタのティックごとのビットをページ 14–15 へ（16K、$0000 に置く）：漸化式 q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) で、前の 3 バイトから 8 ビットずつ、初期値 $CF、$37、$33（TS-Conf の General Sound と同じ）。.nex には入れない。 | |
| `ay_frame` | `pokey_frame` | 純音を鳴らす POKEY の各チャンネル（AUDC 101x か 111x、音量のみではない、音量 ≠ 0）について：専用の AY チャンネル（`ay_slot`：1 は 2 つ目の AY の A、2 は 3 つ目の A、3 は 1 つ目の B、4 は 1 つ目の C）、周期 N = (AUDF + 1) × 3.454（PAL）/ 3.422（NTSC）を `mul d,e` で、音量は `ay_vol` で、ミキサーの音程ビット。`ay_mask` で `pokey_frame` にそれらを飛ばさせる。このフレームのレジスタを `ay_q`（3 フレーム × 33：3 チップの 0–10、`ay_qi` で順番に）へ入れ、出力するのは 2 フレーム前のもの。 | 2 200 / 2 800 |
| `ay_out` | `ay_frame`、`ay_init`、`ay_quiet` | HL から 3 つの AY のレジスタ 0–10（最後に 1 つ目を選択、B = $FF）。 | 3 400 / 3 400 |
| `ay_quiet` | `pokey_frame`（音オフ）、`ay_init` | すべて無音（音量 0、ミキサー $3F）。 | |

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

## インクルードファイル

- `vars.inc`：ゲーム変数の Atari の RAM アドレス（元の名前）。
- `palette.inc`：Atari のパレットを Next の色にしたもの（`tools/mkpalette` が作る）。
- `random.inc`：RANDOM の歩みの列（`tools/mkrandom`）。
- `font.inc`：システムフォント（`tools/mkfont`、AltirraOS のもの、注記付き）。
- `poly.inc`：POKEY の 4、5 ビット系列（`tools/mkpoly`）。17 ビットのものはプログラムが起動時に作る（`poly_make`）。

## コードを変える前に知っておくこと

- **自己書き換えコード**はホットループでよく使います：即値とジャンプ先を埋め込む（`ds_edge_test` の `.bx1/.be1/.bx2/.be2/.ex1/.ex2/.s1/.s2`、`dh_pf` の `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test`、`snd_sum` の `.jp`、各 `pk_*` の `.pf/.pq`）。変種はバイト単位で確認すること（残っていた `add a,a` 1 つで音が倍になったことがある）。
- **展開されたコードへの入口**：`snd_sum` は余りのために `rept` ブロックの途中へジャンプします。
- **スロット 2** は作業用の窓です：ページが必要なルーチンは自分でマップし、元に戻しません。次の利用者が自分のページをマップします。**スロット 3** は音が鳴っている間ページ 12 のままでなければなりません。
- **テーブルはページ境界に揃えて**あり、`ld h,high table / ld l,index` で引けます：`edge_lo/edge_hi`、`edge2_lo/edge2_hi`、`obj_head`、`ov_exp2`/`ov_exp4`、`eg_*`、`bg_*`、パレット。
- **検証**：変更のたびに `nxcheck` が毎フレーム C++ 版と、状態、Layer 2 の川の各行とその行の岸、行ごとの岸の色、Copper のリストとメモリ、そして毎フレームの画像全体を比べます。全部で 2 コア約 25 分（HANDOFF.ja.md、*方法*）。アセンブルに失敗すると古いページが残るので、まずビルドの出力を見てください。
- **計測**：`NXHISTALL=ファイル`（全フレーム）または `NXHIST=ファイル`（1 フレーム）と `src/next/tools/prof.py`。`NXSLOW=T` は T サイクルを超えるフレームを列挙。`NXHISTAPPLY=ファイル` は `apply`（`wait_frame` の終わりから）について同じことをし、平均と最大を表示。`src/next/tools/prof_local.py build/test.sym ファイル フレーム数 [ルーチン…]` はローカルラベル（`ds_edge_test.row`、`panel_frame.mod` など）ごとにも時間を分けます。最も重いフレーム：`-stress` と `NXBRIDGE=80 NXGHOST=1 NXGAME=1`。
- **apply**（1 フレーム約 13 900、上の表には入らない）：スプライトのリスト約 6 600（315 バイト：毎フレーム 63 個すべて）、スクロールする文字列約 1 700、針とロゴ約 1 400、パネル約 200（変わったところだけ）、Copper のリスト約 1 400。
- **書き直し**は、毎フレーム新旧のやり方を並べて動かし違いを数えるテストビルドで確かめるのが速いです（衝突の行、配置、カーソルでそうした）。その後で古いほうを消します。
