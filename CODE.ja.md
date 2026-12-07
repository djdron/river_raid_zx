# 共有コードのアセンブリソース、ファイルごとの解説

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | 日本語

コードを読みたい、あるいは速くしたい Z80 プログラマ向け：各移植が `src/` で共有するコード（ゲームロジック、川の生成器、オブジェクトの配置と衝突、パネルの文字、サウンドドライバと POKEY のサンプル）。ファイルごとに：中身、各ルーチンの仕事、誰がいつ呼ぶか、どう動くか、コスト（Next のクロック、A / B は [next/CODE.ja.md](next/CODE.ja.md) と同じ）。機種ごとの違いは `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD` の下；各機種独自のファイルは [next/CODE.ja.md](next/CODE.ja.md)、[tsconf/CODE.ja.md](tsconf/CODE.ja.md) と [pentagon/CODE.ja.md](pentagon/CODE.ja.md)。設計の理由は [next/NOTES.ja.md](next/NOTES.ja.md) と [HANDOFF.ja.md](HANDOFF.ja.md)；平易な説明は [docs/HOW_IT_WORKS.ja.md](docs/HOW_IT_WORKS.ja.md)。

## 1 フレームの中の順序

1 フレームの中で何がどの順に計算されるか。この部分はすべての移植で同じ（各移植の river_raid.asm の `main_frame`；リセットには専用の短い経路があり、そちらで説明）：

1. 画像のためのスナップショット、`read_input`、`prepare`（画面下の戦車と砲弾、残機、橋、得点）。
2. `display`：`dh_lists`、`obj_off`、`dh_sprites`（`dh_pf`：飛行機・弾・ミサイル・戦車と岸；`dh_pair`：スプライト同士）。次にオブジェクトのスロットごとに：`ds_obj`（そのスプライト、移植ごとに独自）、`ds_edge_test`（岸に触れたか、方向転換用）、`dh_obj`（弾・砲弾・飛行機との衝突）。
3. `build_sprites`：飛行機、弾、ミサイル、岸の飾り。
4. `main_loop`：`random_read`、`drive_tank`、`move_objects`（2 の接触フラグで移動・アニメ・方向転換）、次に `fly_plane`（2 の衝突で `crash` か `explode`、`steer`、`change_speed`、発射）または爆発と新しい残機。続いて `main_loop_end`：`move_missile`、`move_shell`、`scroll_river`。川の新しい行ごとに `push_line`：`next_line`（`count_lines`、`change_island`、`move_bank`、`start_decoration`、`place_object` 付きの `draw_line`、`scroll_objects`）、そして `render_line` がその行を画像に描く。
5. `vbi`：`sound_driver`（次のフレームの POKEY レジスタ）、`bank_colour`、`scroller_step`、`random_step`、フレームカウンタ。
6. `wait_frame`、次に移植ごとの部分（下記）、そして 1 へ戻る。

2 の衝突はすでに表示された画像で計算され、4 が同じフレームでそれを読む。Atari でも同じだった：ハードウェアがフレームを描きながら衝突を捉え、ゲームは後でそれを読んだ。

移植ごとの部分：

- **Next**（[next/CODE.ja.md](next/CODE.ja.md) の「1 フレーム」）：`wait_frame` がビームの行をポーリング（NTSC 208、PAL 220）；`apply` がすべてを一度に有効にする（Layer 2 のスクロールと色、スプライトの属性、パネルのタイル、Copper のリスト）；`pokey_frame` がフレームのサンプルを DAC のリングへ、トーンを AY へ。
- **TS-Conf**（[tsconf/CODE.ja.md](tsconf/CODE.ja.md) の「1 フレーム」）：`wait_frame` が HALT でパネル下のフレーム INT を待つ；次に `apply`、`panel_draw`、`snd_frame`。General Sound では `apply` がカードにレジスタを送り、`snd_frame` は AY のトーンだけを出す。Covox ではサンプルを `snd_frame` 自身が作り、ライン INT が 1 フレームに約 320 回それを出す。
- **Pentagon**（[pentagon/CODE.ja.md](pentagon/CODE.ja.md) の「サイクル」）：2 フレームごとに 1 画像。`main_frame` は HALT し、前のフレームを終え（`gf_c`：`vbi`、パネル、AY の音）、次のフレームを始め（`gf_a`：`read_input`、`prepare`、`display`）、割り込みオフでビームの後ろに前の画像を描き（`pic_draw`）、そのフレームの残りと次のフレーム全体を行います（`gf_b`、`gf_c`、`gf_a`、`gf_b`）。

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
| `read_input` | `main_frame`（テストビルドでは無し） | キーボード（Q A O P、スペース/M、Enter、G、H、CAPS + 1/2）、Kempston 1 と 2、Mega Drive パッドを Atari のジョイスティック、トリガ、コンソールのバイトへ。T（押した時）で `tm_show` を切り替え、オフ時の代替色は黒。TS-Conf と Pentagon では：CAPS + 1/2 なし、Kempston は 1 つを両プレイヤーで、メガドライブパッドなし；CAPS + 3 は TS-Conf の CPU 速度。 | — |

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
| `move_objects` | `main_loop` | A26C–A2ED：スロットの物体がアニメーションし移動する（船とヘリは岸で向きを変える：スロットの岸フラグは display から）。 | 1 200 / 2 300 |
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

## spans.asm：playfield との衝突のための川の各ラインの数

川の各行は、256 のリングの中のその番号にあるいくつかの数です（上から k 番目の川の行は `span_top` + k）：水の隙間 `eg_e1`–`eg_s2` と `eg_e3`–`eg_s4`（ページ 12。2 つ目は島があるとき。なければ $FF $FF：空の隙間。岸の 2 つ目の隙間がないときも同じ）と、岸の隙間 `bg_e1`–`bg_s2`、`bg_e3`–`bg_s4`（ページ 1：緑の帯の間。岸が縁の色になる点滅する行にはない）。クロック 32–224。`draw_line` が生成器から直接書き（上記）、衝突がそれを読み、`render_line` がそれで行を描きます。縁は水の外の岸の隙間にあり、岸は岸の隙間の外にあります。隙間の中の矩形はその行の何にも触れません。

| ルーチン | 呼び出し元 | 内容と方法 | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`、`new_game` | どの行にも何もない：各種類の最初の隙間を行全体に（1 ページずつ。このとき 2 つ目は見ない）。 | |
| `rl_next` | `rl_cols` | Layer 2 の次のページをスロット 2 へ（ここにあるのはページ 4 が満杯だから）。 | 1 000 / 2 300 |


## display_simple.asm：置かれた物体とその衝突

C++ 移植の `displayGeometry`（その唯一の表示、`oop` ブランチ）と同じ：DLI なし。各物体はそのスロットの y に立ち、川で切り取られ、衝突は単純な幾何です。残すもの：各物体の 2 つのスプライトをそのスロットの場所に（`ds_obj`）、HIT の衝突結果、スロットの縁のフラグ。

`display`（自身約 4 500 / 8 700）：

1. `dh_lists`（ほかのスプライトの記述子）、`dh_sprites`（HIT = $FF、次にほかのスプライトと岸、および互いの判定）。
2. `.slot`、FIRST_SLOT からの各スロット：IY をスロットの見た目の種類へ（ページ 5：種類、X、サイズは IY + 11、+ 22、+ 33 にあり、その場で読みコピーしない）、Y、フラグ、見た目の種類を保持（C、D、E；`ds_flags`）。開始 = max(y, $5D)、最初の行 = y + height[type] − 開始（≥ $80：上に消えた、次へ）、X = 開始 + 3（255 を超えたら終わり）、行数 = min(行 + 1, 256 − X)、`ds_rowp` は最初の行のバイト、`ds_obj`（そのスプライト）。形の最初の行はその場で計算する（`ds_rowp`；色の行は要らない：スプライトの絵が色を持っている）。ROM のテーブル（高さ、形）は 8 ビットの加算で読む（`ROM_SHAPES` はページの先頭から始まる）。空のスロット（種類 0 と 1：ROM の空の形）は丸ごと飛ばす：スプライトも判定もなし。
3. 種類 8–$0D について縁（P3PF）を判定（IY + 0：ヘリ、気球、船はそこで向きを変える）：`ds_edge_test`、次に スロットのフラグ（ビット 0）。
4. 弾、戦車の砲弾（橋は除く）、飛行機との判定：`dh_obj`。当たるとスロットを記録（HIT_BULLET_OBJECT、HIT_SHELL_OBJECT、HIT_PLANE_OBJECT）するので、画面を下へ見て最後のものが残る。
5. `.end`：`test_ghost`（テストビルド）。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`、種類 8–$0D の物体ごと | 行の範囲（最初の点から最後の点まで）がその川のラインの縁にかかれば A = $02（C++ 移植の `rowTouches`）。物体の矩形（X から X + 8、16、32 クロック、E と D に置く。クロック 255 を超えたら無し）を行ごとにそのラインの水の隙間（`eg_*`、ラインの索引は 1 ずつ進む）と比べ、隙間の中なら次の行。2 つ目の隙間の中の行の後は、次の行からまずそちらと比べる（ループの 2 つ目のコピー `.row2`：島のそばでは物体は別の水路にいる）。そうでなければ行の最初と最後の点（行のバイトは `ds_rowp` から進んだ行数を引いたもの、ここでだけ計算する；`edge_lo`/`edge_hi` をサイズで拡大し、X を足す）をそのラインの数と比べる（`ln_edge`）。ドット単位ではしない。 | 2 000 / 6 300 |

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
| `dh_pf` | `dh_sprites` | ページ 12（`dh_pf.asm`、TS-Conf と同じ）。空のスプライト（行なし）：何もなし。まず矩形をスプライトの全ラインの隙間と一度に比べる（`DH_GAP`。A：ビット 0 は水の `eg_*`、ビット 1 は岸の `bg_*`）：どのラインでも中なら何もなし。そうでなければ矩形が隙間を出たラインからラインごとに（その前のラインは接触なし）：マスク下の行のバイト（無ければ次のライン）、用意済みの表から最初の点のクロックと最後の点の次（B：`edge_lo`、ミサイルの倍にした点は `edge2_lo`。X を足し、8 ビット、playfield で切らない）を DE が指す判定へ：`.tedge`（戦車：水の中でなく岸の隙間の上）、`.tbank`（飛行機：岸の隙間の中でない）、`.tunder`（ミサイル、弾：水の中でない）。C++ 移植の `rowTouches`。最初の接触で NZ。 | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ：2 つのスプライトの行が出会う：矩形を `hit_setup` で（IX：任意のサイズ、ミサイルは 2 倍。IY：1 倍）、次に共通のラインでそのビットを `hit_test` へ：IX と IY が両方の行を直接指し、マスクはコードに埋め込む（`.m1`、`.m2`。IX、IY は壊れる）。 | |
| `dh_bits`、`dh_end` | `dh_obj`、`dh_lists` | A 行目でのスプライト IX のビット：マスクをかけた行のバイト、すでに上位にある（Z：なし）。最後の行の次の行（`dh_lists` がフレームに一度フィールド 2 に入れる）。 | 70 / 60 |
| `dh_obj` | `display`、物体ごと（弾、砲弾、飛行機） | NZ：スプライト IX が現在の物体の行に触れる（`ds_rowp`、X = `ds_counter` のラインから `ds_rows` 行、スロットの X とサイズ：IY + 22、+ 33）。まず共通のライン（`display` からの `ds_l1`、`ds_l2`、スプライトの終わり：ほとんどの物体は共通のラインがない）、次に物体の矩形（8、16、32 クロック）とスプライトの矩形で `hit_setup`。ラインごとに物体の行のバイト（ゼロなら次）とスプライトのビットを `hit_test` へ。 | 300 / 800 |
| `hit_setup` | `dh_obj`、`dh_pair` | Z：矩形（A は B から幅 C、サイズ A。B は D から幅 E）が出会わない。そうでなければ `hit_test` を準備：B のバイトを D = (B の X − A の X) & 7 だけ右にシフト（ページ `HT_LO` + D と `HT_HI` + D。D = 0 なら `HT_IDENT`、`HT_ZERO`）、A のバイト K と K + 1（K = その差 >> 3：バイトそのもの、`ov_exp2` か `ov_exp4` のページ、その先は `HT_ZERO`）。playfield で切らない：スプライトはそこから出ない（ゴーストの飛行機はクロック 33–215 に留める）。 | 100 / 300 |
| `hit_test` | `dh_obj`、`dh_pair` | NZ：A のバイト L と B のバイト C が出会う：表引き 4 回と AND、計算はしない（約 100 サイクル）。 | |
| `hit_init` | `tv_setup` | ほかに誰も使わない Atari の RAM に置く表：$0A00 はゼロ、$1800 はバイトそのもの、D だけ右にシフトしたものは $1100 + D × 256、次のバイトに残る分は $1800 + D × 256（D は 1–7）。`start_attract` はそれを残す。 | 1 回 |

## display.asm

`RIVER_FIRST` と `display_simple.asm`。DLI の古いクロックモデル（C++ 移植の Beam）はもうない：チェックの基準は C++ 移植。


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
| `sound_init` | `restart` | DAC をオン（NR $08）、リングとチャンネルを無音に、`sound_init7`（ページ 7：AY、POKEY の表、DMA をプログラム）、その後ページ 12 を戻してから、フレームのライン（`wait_frame`）で DMA を有効に（$87）：起動の長さにかかわらずサンプルとフレームの位置関係は同じ。 | |
| `pokey_frame` | `main_frame`、`apply` の直後 | いま表示しているフレームのサンプル（TS-Conf と同じ）。`ay_frame`（純音を AY へ、すぐ出力；4 つとも AY なら：リングを 1 度だけ無音にして `snd_idle`、終わり）、次に個数：DMA の位置（アドレスを読み戻す）から `SND_LEAD`（640、2 フレーム）先まで、最大 `SND_CAP`（700）；DMA が追い越していればその位置から。続いて：`snd_fill`（区間を 0 に）、AY にないチャンネルごとに：音量 × フレームのゲイン（`snd_gain_set`：8、音量の合計が 31 を超えると 7–4、`mul d,e`）を一定レベル（音量のみ、または AUDF ≤ 4：半分）として、または `pk_channel`（反転を + と − としてリングへ）、その後 `snd_sum`（累積和がレベルになる）。その間ページ 14–15 を $0000 に（17 ビットカウンター）。 | 1 400 / 1 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`：音量 1 段あたり 8、または DAC 上のチャンネルの音量合計が 31 を超えるときはレベルを 255 以下に保つ最大値（36 まで 7、42 まで 6、51 まで 5、それ以上 4）。 | 約 150 |
| `snd_fill` | `pokey_frame` | HL からリングへ値 A のバイトを DE 個（一周するときは 2 区間）、それぞれ末尾から PUSH で下向きに（SP を保存）。 | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | DE 個のサンプルの累積和：`add a,(hl) / ld (hl),a / inc l` を 8 回展開し、余りの分は適切な位置から入る（自己書き換えの `jp`）、リング内をページごとに。約 270 サンプルで約 8 400 サイクル：1 サンプル約 31。 | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | ノイズの音程用の RANDOM（検証が数える `random_read` ではない）。 | |

リング：$7C00 の 1024 バイト（ページ 12）、1K 境界、zxnDMA がバーストモード・プリスケーラ 55（15 909 Hz）で
ポート $DF へ送り、終わると再開。レベル 0–240。

## sound_pulses.asm、sound_handlers.asm：1 チャンネルの反転

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`、AUDF ≥ 5 のチャンネルごと | 準備：音量の部分値（4 分の 0–3、サンプル内での反転用）、4 ビットと 5 ビットのカウンタの周期の歩み（`snd_mod15/31`）、周期をサンプル数とサイクル × 64 にしてループへ埋め込む。最初のパルス（`CH_D`、`CH_F`）。K = このフレームのパルス数（12 ビットの割り算、展開済み：tick は 4 × SND_CAP < 4096 未満。TS-Conf の Covox では代わりに表を引く、`DIV_TABLE`）。次に種類ごとのループ。 | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | 音程：パルスごとに出力が反転。 | |
| `pk_noise` | `pk_channel` | ノイズ：17 ビットカウンターのビットを順に（$0000 に置く）、1 バイトぶんの反転を一度に：各ビットと 1 つ前のビットの xor（最初のビットは出力と比べる）、パルスごとに C（裏レジスタは次のバイトのときだけ） から 1 ビット、その上のセットビットで次のバイト；D は次の反転で足す値（オフなら C、オンなら −C）。反転はサンプルの始め（2 サンプルにまたがる部分なし）。 | 3 900 / 10 800 |
| `pk_g4` | `pk_channel` | 5 ビットカウンターが通す 4 ビットカウンター（AUDC 010：ヘリコプターのミサイル）：2 つのカウンターを 1 つの数 m で（`g4_crt`：m = b + 31 ((e − b) mod 15)）、パルスは m + s、m ごとの `g4_tab`（$FF は通さない、それ以外はビット）；出力オフ用のループ（1 で反転）とオン用（0 で反転）、反転したらもう一方で続ける；最後に m からカウンターを戻す。反転はサンプルの始め。 | 0 / 1 200 |
| `pk_other` + `pk_handlers`（`adv31`、`adv15`） | `pk_channel` | その他の種類はハンドラで。 | |
| `pk_on`、`pk_off`、`pk_part*` | 各ループ | 音程やその他のパルスでの反転：そのサンプルには反転前の部分を引いた変化量、次のサンプルにはその部分（サンプル単位の反転によるうなりを避ける。ノイズとミサイルはサンプルの始まりで反転）。 | |
| `pk_done` | 各ループ | フレームの残り tick を `CH_D`、`CH_F` へ、出力を保存。 | |

## ay_tones.asm：AY の純音（全移植）

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ay_tables` | 起動時 | AUDF ごとの N の端数を移植の `ay_fpal`、`ay_fntsc`（各 256 バイト）へ：round((AUDF + 1) × f / 256)、f は PAL 116、NTSC 108；N = 3 (AUDF + 1) + それ（= (AUDF + 1) × 3.454 / 3.422）。 | 1 回 |
| `ay_frame` | `pokey_frame`（Next）、`snd_frame`（TS-Conf）、`gf_c`（Pentagon） | 純音を鳴らす POKEY のチャンネルごと（AUDC のビット 7-4 が 1010 か 1110）、展開して（`ay_c1`–`ay_c4`、マクロ `AY_CH`）：表から AY チャンネルの周期、`ay_vol` で音量、ミキサーのトーンビット、`ay_mask` のビット（DAC やカードはそれを除く）；そうでなければ音量 0。その後 `ay_done`：移植の `ay_out`、4 チャンネルが使うレジスターだけ（Next 15 個、TS-Conf 14 個、Pentagon 10 個）。 | 600 / 600 |
| `ay_off` | サウンドオフ、起動時 | すべてのチップ（$FF から `AY_LAST` まで）を無音に：ミキサー $3F、音量 0。 | |
| `ay_vol` | `ay_frame` | POKEY の線形の音量を AY の最も近い音量へ（Next の YM 表；ゲームでふつうの 8 から最大）。 | |

各移植が、POKEY の各チャンネルがどの AY チャンネルか、そのレジスターが `ay_regs` のどこかを決める（`AY_Pn`、`AY_Vn`、`AY_Xn`、`AY_Bn`、`AY_MIXERS`）：`src/next/sound_ay_run.asm`、`src/tsconf/sound_ay.asm`。Pentagon のものは `src/pentagon/sound_ay.asm`（AY 1 個）。

## インクルードファイル

- `vars.inc`：ゲーム変数の Atari の RAM アドレス（元の名前）。
- `palette.inc`：Atari のパレットを Next の色にしたもの（`src/next/tools/mkpalette` が作る）。
- `random.inc`：RANDOM の歩みの列（`src/next/tools/mkrandom`）。
- `font.inc`：システムフォント（`src/next/tools/mkfont`、AltirraOS のもの、注記付き）。
- `poly.inc`：POKEY の 4、5 ビット系列（`src/next/tools/mkpoly`）。17 ビットのものはプログラムが起動時に作る（`poly_make`）。

## コードを変える前に知っておくこと

- **自己書き換えコード**はホットループでよく使います：即値とジャンプ先を埋め込む（`ds_edge_test` の `.ex1/.ex2/.s1/.s2`、`dh_pair` の `.m1/.m2`、`dh_pf` の `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test`、`snd_sum` の `.jp`、各 `pk_*` の `.pf/.pq`）。変種はバイト単位で確認すること（残っていた `add a,a` 1 つで音が倍になったことがある）。
- **展開されたコードへの入口**：`snd_sum` は余りのために `rept` ブロックの途中へジャンプします。
- **テーブルはページ境界に揃えて**あり、`ld h,high table / ld l,index` で引けます：`edge_lo/edge_hi`、`edge2_lo/edge2_hi`、`obj_head`、`ov_exp2`/`ov_exp4`、`eg_*`、`bg_*`、パレット。
- **検証**：変更のたびに `nxcheck` が毎フレーム C++ 版と、状態、Layer 2 の川の各行とその行の岸、行ごとの岸の色、Copper のリストとメモリ、そして毎フレームの画像全体を比べます。全部で 2 コア約 25 分（HANDOFF.ja.md、*方法*）。アセンブルに失敗すると古いページが残るので、まずビルドの出力を見てください。
- **書き直し**は、毎フレーム新旧のやり方を並べて動かし違いを数えるテストビルドで確かめるのが速いです（衝突の行、配置、カーソルでそうした）。その後で古いほうを消します。
