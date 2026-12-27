# 共有コードのアセンブリソース、ファイルごとの解説

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | 日本語

コードを読みたい、あるいは速くしたい Z80 プログラマ向け：各移植が `src/` で共有するコード（ゲームロジック、川の生成器、オブジェクトの配置と衝突、パネルの文字、サウンドドライバと POKEY のサンプル）。ファイルごとに：中身、各ルーチンの仕事、誰がいつ呼ぶか、どう動くか、コスト（Next のクロック、A / B は [next/CODE.ja.md](next/CODE.ja.md) と同じ）。機種ごとの違いは `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD` の下；各機種独自のファイルは [next/CODE.ja.md](next/CODE.ja.md)、[tsconf/CODE.ja.md](tsconf/CODE.ja.md) と [pentagon/CODE.ja.md](pentagon/CODE.ja.md)。設計の理由は [next/NOTES.ja.md](next/NOTES.ja.md) と [HANDOFF.ja.md](HANDOFF.ja.md)；平易な説明は [docs/HOW_IT_WORKS.ja.md](docs/HOW_IT_WORKS.ja.md)。

## 1 フレームの中の順序

1 フレームの中で何がどの順に計算されるか。この部分はすべての移植で同じ（各移植の river_raid.asm の `main_frame`；リセットには専用の短い経路があり、そちらで説明）：

1. 画像のためのスナップショット、`read_input`、`prepare`（画面下の戦車と砲弾、残機、橋、得点）。
2. `display`：`dh_lists`、`obj_off`、`dh_sprites`（`dh_pf`：飛行機、弾、ミサイル、戦車と岸；`dh_pair`：スプライトどうし）。それから物体のスロットごとに：`ds_obj`（そのスプライト、各移植のもの）、`ds_edge_test`（岸への接触、向きを変えるため）、`dh_obj`（弾、砲弾、飛行機の命中）。Pentagon の画像のないフレームは `collide` を実行：同じことを `obj_off` と `ds_obj` なしで。
3. `build_sprites`：飛行機、弾、ミサイル、岸の飾り。
4. `main_loop`：`random_read`、`drive_tank`、`move_objects`（2 の接触フラグで移動・アニメ・方向転換）、次に `fly_plane`（2 の衝突で `crash` か `explode`、`steer`、`change_speed`、発射）または爆発と新しい残機。続いて `main_loop_end`：`move_missile`、`move_shell`、`scroll_river`。川の新しい行ごとに `push_line`：`next_line`（`count_lines`、`change_island`、`move_bank`、`start_decoration`、`place_object` 付きの `draw_line`、`scroll_objects`）、そして `render_line` がその行を画像に描く。
5. `vbi`：`sound_driver`（次のフレームの POKEY レジスタ）、`bank_colour`、`scroller_step`、`random_step`、フレームカウンタ。
6. `wait_frame`、次に移植ごとの部分（下記）、そして 1 へ戻る。

2 の衝突はすでに表示された画像で計算され、4 が同じフレームでそれを読む。Atari でも同じだった：ハードウェアがフレームを描きながら衝突を捉え、ゲームは後でそれを読んだ。

移植ごとの部分：

- **Next**（[next/CODE.ja.md](next/CODE.ja.md) の「1 フレーム」）：`wait_frame` がビームの行をポーリング（NTSC 208、PAL 220）；`apply` がすべてを一度に有効にする（Layer 2 のスクロールと色、スプライトの属性、パネルのタイル、Copper のリスト）；`pokey_frame` がフレームのサンプルを DAC のリングへ、トーンを AY へ。
- **TS-Conf**（[tsconf/CODE.ja.md](tsconf/CODE.ja.md) の「1 フレーム」）：`wait_frame` が HALT でパネル下のフレーム INT を待つ；次に `apply`、`panel_draw`、`snd_frame`。General Sound では `apply` がカードにレジスタを送り、`snd_frame` は AY のトーンだけを出す。Covox ではサンプルを `snd_frame` 自身が作り、ライン INT が 1 フレームに約 320 回それを出す。
- **Pentagon**（[pentagon/CODE.ja.md](pentagon/CODE.ja.md) の「サイクル」）：2 フレームごとに 1 画像、2 フレームに収まらないあいだは 3 フレームごと（`gf_extra`、`gf_mode`）。`main_frame` は HALT し、前のフレームを終え（`gf_c`：`vbi`、パネル、AY の音）、次を始め（`gf_a`：`read_input`、`prepare`；`collide`、表示のゲーム部分だけ）、割り込みオフでビームを追って前の画像を描き（`pic_draw`）、そのフレームの残りと次のフレーム全体（`gf_b`、`gf_c`；`gf_a`、スプライト項目つきの `display`、`gf_b`）。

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
| `read_input` | `main_frame`（テストビルドでは呼ばない） | キーボード（Q A O P、Space/M、Enter、G、H、CAPS + 1/2；Next と TS-Conf では C、V でパレット：`pal_toggle`）、Kempston 1 と 2、Mega Drive パッドを Atari のスティック、トリガー、コンソールのバイトへ。T（押したとき）は `tm_show` を切り替え、オフでフォールバック色は黒。TS-Conf と Pentagon では：CAPS + 1/2 なし、Kempston 1 個を両プレイヤーで共用、Mega Drive パッドなし。CAPS + 3 は CPU の速度を順に：Next は 28、14、7、3.5 MHz（`cpu_down`）、TS-Conf は 14、7、3.5（`cpu_spd`）。Pentagon の C：カラーか白黒（`colour_on`）。 | — |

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


## display_simple.asm：置かれた物体とその衝突

C++ 移植の `collide`（その唯一の表示、`main` ブランチ）と同じ：DLI なし。各物体はそのスロットの y に立ち、川で切り取られ、衝突は単純な幾何です。残すもの：各物体の 2 つのスプライトをそのスロットの場所に（`ds_obj`）、HIT の衝突結果、スロットの縁のフラグ。

`display`（自身約 4 500 / 8 700）、2 回アセンブルする 1 つのループ（`DS_LOOP`）：`display` と Pentagon の `collide`（画像のないフレーム：同じループからスプライトの呼び出し `obj_off` と `ds_obj` を除いたもの；C++ 移植では `collide`、その物体のラインは後で `drawRiver` が描く）：

1. `dh_lists`（ほかのスプライトの記述子）、`dh_sprites`（HIT = $FF、次にほかのスプライトと岸、および互いの判定）。
2. `.slot`、FIRST_SLOT からのスロットごと：IY をスロットの種類へ（ページ 5：型、X、サイズは IY + 11、+ 22、+ 33、その場で読みコピーしない；その下位バイトがスロット番号、`SLOT_KIND` はページの先頭）、Y、フラグ、種類を保持（C、D、E；`ds_flags`）；開始 = max(y, $5D)；最初の行 = y + height[型] − 開始（≥ $80：上に出た、次へ）；X = 開始 + 3（255 を超えたら終わり）；行数 = min(row + 1, 256 − X)；`ds_rowp` は最初の行のバイト；`ds_obj`（そのスプライト）。形の最初の行はその場で計算（`ds_rowp`；色の行は不要：スプライトの画像が色を持つ）。ROM のテーブル（高さ、形）は 8 ビットの加算で読む（`ROM_SHAPES` はページの先頭）。空のスロット（種類 0 と 1：ROM の空の形）はまるごと飛ばす：スプライトもチェックもなし。スロット番号のコピーは持たない：`ds_obj` と `ds_edge_test` は IYL を読む。
3. 種類 8–$0D について縁（P3PF）を判定（IY + 0：ヘリ、気球、船はそこで向きを変える）：`ds_edge_test`、次に スロットのフラグ（ビット 0）。 `move_objects` がこのフレームで読むところだけ（物体の 1 フレームおき：(slot ^ FRAME_COUNT ^ SLOT_PARITY) のビット 0 が 0；起きているか、起こされうる 16 フレームごと）、そして物体が川の終わりで切れている間は毎フレーム（`ds_cut`：最後に描かれたもの；その後は最後に描かれたフレームが残したビットが読まれる）；それ以外ではビットはそのまま（C++ 移植版と同じ）。このテストのフレームによる部分（FRAME_COUNT ^ SLOT_PARITY、FRAME_COUNT の下位 4 ビット）は呼び出しごとに 1 回計算し、コードに書き込む（`.parity`、`.woken`）。
4. 弾、砲弾（橋を除く）、飛行機に対して：`dh_obj`；接触はスロットを記録（HIT_BULLET_OBJECT、HIT_SHELL_OBJECT、HIT_PLANE_OBJECT）、なので画面で一番下のものが残る。最後のラインが 3 つすべての最初のラインより上にある物体（呼び出しごとに `dh_sprites` の後で 1 回計算し、コードに書き込む、`.lmin`）はどれとも出会わない：チェックは一切なし。 爆発（種類 2〜6、`dh_obj` の前ごとに種類を見る）はテストしない：ゲームはどれにも反応せず、オリジナルでは敵の上の爆発が飛行機をその敵の中を通り抜けさせていた（C++ 移植版と同じ）。
5. `.end`：`test_ghost`（テストビルド）。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`、種類 8–$0D の物体ごと | 行の範囲（最初の点から最後の点まで）がその川のラインで縁に触れれば A = $02（C++ 版の `rowTouches`）。物体は川と一緒に動くので、そのラインは変わらない：スロットごとの `es_tab`（8 バイト、`scroll_objects` がスロットと一緒に動かし、`place_object` と再スタートで空にする）が、最後のラインの記録、そのライン上の隙間 1 の最も狭い水（最大の始まり、最小の終わり）、矩形がその中にないときだけ探す隙間 2 のそれ、それぞれにその中にあるライン数（加えるのは上から入ってくる新しいものだけ）、そして幅（`place_object` がサイズから設定）を保持。矩形（X から X + 幅；クロック 255 を超えればなし）がどちらかの中：どのラインにも縁はない、即座に。そうでなければ行ごとにラインの水の隙間と比較（`eg_*`、ラインの索引は 1 ずつ進む）；1 つの中なら次の行；2 つ目の隙間の中の行の後は、続く行がまずそれを試す（`.row2`）。そうでなければ行の最初と最後の点（行のバイト：`ds_rowp` から過ぎた行を引く）（`edge_lo`/`edge_hi` をサイズで拡大し X を足す）をラインの数値と比較（`ln_edge`）、点ごとではない。 川の終わりで切れているとき（その最初のラインが項目の最初、行数はそれ以下）は項目をそのまま使う：そのラインは項目のラインの中にあり、最も狭い水はそれより広くない（隙間 2 の項目はすべてのラインを持つときだけ、でなければ見えるラインから作り直す）。 | 2 000 / 6 300 |

## display_hits.asm：幾何としての衝突

衝突レジスタもその読み出しもありません。スプライトの行のどこかで重なれば衝突です。他の 5 つのスプライトは
`dh_desc` の 9 バイトの記述子で表します（変わらない部分は起動時に `dh_template` から一度コピー、`dh_init`。残りは `dh_lists` が毎フレーム埋める）：行のベース（下位、上位）、行の終わり（最後の行の次の行。255 を超えたら 255）、x、サイズ、スプライト番号、最初の行、行数、クロック幅（`DH_SIZE` = 9、`DH_SHELL`、`DH_TANK`、`DH_PLANE`、`DH_MISSILE`、`DH_BULLET`）。L 行目の行はベース + L のバイトです：そのフレーム
の形は ROM から直接（ベース = アドレス − 最初の行、`dh_shape`、`dh_base`）。ミサイルと弾の行は はじめからその点です（`dh_mrow` $C0、`dh_brow` $80：1 バイトを共有するミサイルを分けていた Atari のプレイヤー・ミサイルメモリのマスクは不要）。なので行にマスクをかけることも回すこともない。リセット後（`pm_empty`、次の `prepare` まで）は行なし。空のフレーム（$B900 の ROM の空の形：デモの飛行機、戦車なし）は行を持たず（`dh_shape`）何にも触れない：`dh_pf` と `dh_pair` はすぐ戻る。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `dh_lists` | `display` の最初 | 記述子の行数、位置、ベース。そのあと各々の終わり（フィールド 2）。 | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF（ワード単位）、次に以下の場合 HIT 0：戦車が縁に触れる（P1PF；岸の道路上の戦車だけ、`TANK_FIRES` のビット 7：橋の上の戦車はこれを読まない）、飛行機が岸に（P2PF）、ミサイルと弾が岸か縁に（M0PF、M2PF）：`dh_pf`；飛行機と砲弾（P2PL ビット 0）、ミサイルと飛行機（M0PL）：`dh_pair`。 | |
| `tk_edge` | `dh_sprites` | 戦車の縁への接触を止まっている間保持：その X で（`tk_result`：種類ごとに触れる最初の行 + 1、なしは $FE）、川の同じライン上（川と一緒に動く）、同じ画像。川の終わりで切れている（上の行が見え、残りはどのラインにもない：そこでは触れない）ときはその行が見えれば触れる；始まりで切れているときは保持しない。それ以外は `dh_pf`（触れる行はその B' から）。 | |
| `dh_pf` | `dh_sprites`、`tk_edge` | Next ではページ 12（`dh_pf.asm`）。空のスプライト（行なし）：何もしない。A：1 戦車（縁：岸の隙間の上で、水の中ではない）、2 飛行機（岸：岸の隙間の中ではない）、3 ミサイルか弾（どちらか：水の中ではない；B はその点のテーブル）。ミサイルと弾の行はすべて同じ：その行の点を矩形として各ラインの水と比較（`DH_GAP1`）、それが答え。飛行機と戦車：まず矩形をスプライトの全ラインの隙間と一度に比較（戦車の岸の隙間は川と一緒に動く間保持、`tk_cache`；戦車はたいてい岸の上なので岸を先に）、すべてで中なら何もしない；そうでなければ外れたラインからラインごとに、それぞれ専用の短いループで（`.lp`、`.lt`：行は HL'、B'、ラインの記録は B、X は C）：行の最初の点と最後の点の次（`edge_lo`、`edge_hi`、X を足して 8 ビット、プレイフィールドで切らない）をラインの隙間と比較；C++ 版の `rowTouches`。最初の接触で NZ。 | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ：2 つのスプライトの行が出会う：矩形で `hit_setup`（IX：任意のサイズ、ミサイルはダブル；IY：シングル）、次に両方があるラインでそのビットを `hit_test` へ：IX と IY が両方の行を指す（IX、IY は壊れる）。 | |
| `dh_bits`、`dh_end` | `dh_obj`、`dh_lists` | A 行目でのスプライト IX のビット：行のバイト、すでに上位にある（Z：なし）。最後の行の次の行（`dh_lists` がフレームに一度フィールド 2 に入れる）。 | 70 / 60 |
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
| `panel_colours`（`panel_colours.asm`） | 各移植版のパネルのコード | このフレームのパネルの色（DLI B67F-B6AA）：E はプレイヤーの色（0 は PF0；1 は PF1、ゲームで飛行機を 1 機失ったあとのプレイヤー 2：そのとき PF2 は $8E）、D は消える色（飛行機が待っている間か川が埋まり直す間、デモモードでなく、$18 のビット 5-4 が 0 のフレームでは E；それ以外は $FF）。 |
| `print_bcd` | `show_score`、`show_other_score`、`show_high_score`、`show_bridges`、ゲームオーバー | HL の B バイトの BCD を DE に数字として、'0' = C、先頭のゼロは空白。デモモードでは何もしない。場所ごと（得点、ハイスコアまたは相手の得点、橋の数、相手の橋の数）に数字のベースと表示したバイトを保持し（`pb_cache`）、同じならすぐ戻る。 |
| `show_lives` | `prepare` など | 残機の記号。数が前回表示と同じなら何もしない（`sl_last`）。 |
| `pb_forget` | `start_attract` | 前回表示した数を忘れる（全部表示し直す）。 |

重なる場所は他の場所の記録を無効にします：相手の残機と橋の数、残機の場所に出るゲームオーバーの文字。

## sound.asm：サウンドドライバと POKEY のサンプル

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8：元のドライバ。チャンネル 1 は発進のビープ、イベント音、燃料低下のビープかエンジン。2 は爆発かミサイル。3 は発射か 1UP。4 は戦車の砲弾。POKEY の AUDF/AUDC（`pokey_audf`、`pokey_audc`）を書く。 | 770 / 930 |
| `sound_init` | `restart` | DAC をオン（NR $08）、リングとチャンネルを無音に、`sound_init7`（ページ 7：AY、POKEY の表、DMA をプログラム）、その後ページ 12 を戻してから、フレームのライン（`wait_frame`）で DMA を有効に（$87）：起動の長さにかかわらずサンプルとフレームの位置関係は同じ。 | |
| `pokey_frame` | `main_frame`、`apply` の直後 | 今表示しているフレームのサンプル（TS-Conf と同じ）。3.5 MHz（`cpu_down` 3）ではなし：`pn_frame`、すべての音を最初の AY で（`ay_one.asm`；リングは一度無音に、入るときと出るときに AY を無音に：`pn_leave`）。そうでなければ `ay_frame`（純音を AY へ、すぐ出力；4 つともそこなら：リングを一度無音にして `snd_idle`、終わり）、次にいくつ作るか：DMA がどこか（アドレスを読み戻す）、`SND_LEAD`（640、2 フレーム）先まで、最大 `SND_CAP`（700）；DMA に追い越されていたら、その位置から。次に：`snd_fill`（その区間を 0 に）、AY にないチャンネルごと：音量 × フレームのゲイン（`snd_gain_set`：8、音量の合計が 31 を超えると 7–4、`mul d,e`）を一定レベルとして（音量のみ、または AUDF ≤ 4：半分）、または `pk_channel`（その反転を + と − としてリングへ）、次に `snd_sum`（累積和がレベルになる）。その間ページ 14–15 を $0000 に（17 ビットカウンタ）。 | 1 400 / 1 500 |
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
| `ay_frame`（マクロ `AY_FRAME KEEP`） | `pokey_frame`（Next）、`snd_frame`（TS-Conf）、`gf_c`（Pentagon） | 各移植版がチャンネルの場所を決めた後に作る（KEEP 1：チップ 1 個、POKEY の 2 と 4 を 1 つの AY チャンネルに、2 が優先）。ミキサー $3F（`AY_X1`–`AY_X4` をそれぞれ一度）、次に純音を鳴らす POKEY のチャンネルごと（AUDC のビット 7-4 が 1010 か 1110）、展開して（`ay_c1`–`ay_c4`、マクロ `AY_CH`）：表から AY チャンネルの周期、`ay_vol` で音量、ミキサーのトーンビット、`ay_mask` のそのビット（DAC かカードはそれを除く）；そうでなければ音量 0。次に `ay_done`：移植版の `ay_out`、4 チャンネルが使うレジスタだけ（Next は 15、TS-Conf は 14、AY 1 個なら 10）。 | 600 / 600 |
| `ay_off` | サウンドオフ、起動時 | すべてのチップ（$FF から `AY_LAST` まで）を無音に：ミキサー $3F、音量 0。 | |
| `ay_vol` | `ay_frame` | POKEY の線形の音量を AY の最も近い音量へ（Next の YM 表；ゲームでふつうの 8 から最大）。 | |

各移植版は POKEY の各チャンネルがどの AY チャンネルか、そのレジスタが `ay_regs` のどこにあるかを示します（`AY_Pn`、`AY_Vn`、`AY_Xn`、`AY_Bn`）：`src/next/sound_ay_run.asm`、`src/tsconf/sound_ay.asm`、AY 1 個なら `src/ay_one.asm`。

## ay_one.asm、sound_ay_noise.asm：すべての音を AY 1 個で

Pentagon の音、そしてサンプルを作る時間がない 3.5 MHz の TS-Conf（Covox 使用時）と Next の音（そこでは
モジュール `pn` に入り、移植版自身の AY コードの隣；その最初のチップを使う）。

| ルーチン | 呼び出し | 何をどうするか |
|---|---|---|
| `ay_frame` | 上と同じ | `AY_FRAME 1`：POKEY 1 を A、3 を C、2 と 4 を B（2 が優先）；次に `ay_noise`。 |
| `ay_noise` | `ay_done` | POKEY のノイズ（AUDC のビット 7-4 が 1000：その 17 ビットカウンタ）を AY のノイズ（周期 31）として 16 × (AUDF + 1) の低い音に通し、両方をミキサーでオン（音が高い間だけノイズ）：1 のものを A（エンジン、墜落）、2 のものを B（爆発）、そうでなければ 2 の 4 ビットカウンタ（0100：ミサイル）を 27 × (AUDF + 1) の音にノイズを加えて、そうでなければ 2 がそこで音でないとき 4 のもの（砲弾の破裂）。次に `ay_out`。 |
| `ay_out` | `ay_noise` | 使う 10 個のレジスタ、それぞれチップ上と違うときだけ（`ay_shown`）。 |
| `ay_resend` | 起動、3.5 MHz に入るとき | 何も表示していないとみなす：すべてのレジスタを出力。 |

## 移植版が共有するマシン側のコード

各移植版がそれぞれ書いていたが中身は同じだった部分は、いまは 1 つのファイルにあります。各移植版はそれを空きのあるページに include します（共通コードはどのページに置いてもかまいません）。移植版ごとに違う部分は、`ifdef` ではなく同じ名前のルーチン（フック）で与えます：

| ファイル | 移植版 | 内容 |
|---|---|---|
| `vars_shared.asm` | すべて | 共通コードの変数を 1 ブロックで（Pentagon では Atari の RAM の 4 ページ目、$6400：ゲームは触らず、そこではバンクを切り替えない） |
| `macros.inc`、`tables.inc` | すべて | 小さな繰り返しをマクロに：`TM_COLOUR`、`RL_N`（ラインの 8 つの数）、`RND_START`、`RESTART_CLEAR`、`L2_WAIT`、`SHOW_FRAME`、`PF_DIRTY`、`TEXT_X0`、`PN_ENTER`、`AY_FIRST`、`BULLET_DE`、サンプル生成の部品 `SND_AHEAD`、`SND_N`、`SND_SUM`、`SND_W_NEXT`、`SND_CHANNELS`（Next のレベルは `NEXTBUILD` で）；ページごとにまとめた表（`OV_TABLES`、`EG_TABLES`、`BG_TABLES`、`EDGE_TABLES`、`SND_TABLES`）、どれも移植版が空きのある場所に置く |
| `checks.asm` | すべて | チェックが設定して読むもの（`rnd_init` … `test_ghost`） |
| `lz_unpack.asm` | すべて | `lz_stream`：`lz_pack.lua` のストリームを HL から DE へ、BC まで |
| `lr_msg.asm` | すべて | カートリッジがないときのメッセージ（`lr_lines`；各移植版の `lr_msg` が自分の画面を準備してそこへ落ちる） |
| `dh_tables.asm` | すべて | 衝突の表（`ov_exp2`、`ov_exp4`、`edge_lo`/`edge_hi`、`edge2_*`） |
| `game_frame.asm` | Next、TS-Conf | ゲームフレーム（Pentagon の `gf_a`、`gf_b`、`gf_c` はその部品） |
| `pics.asm`、`vars_pics.asm` | Next、TS-Conf | ROM の形からオブジェクトとプレイヤーの絵を作る（`obj_pics`、`op_index`、`pl_frames`、`obj_lookup`、`op_row`、`dp_widths`；移植版から `op_start`、`op_draw`、`op_pal`、`pl_write`、`dp_one`） |
| `pl_sprites.asm` | Next、TS-Conf | `drawRiver` の順に並べたプレイヤーのスプライト（`pl_sprites`、`pl_pattern`；移植版から `pl_sprite`） |
| `line_bank.asm` | Next、TS-Conf | ラインごとの岸の色（`line_bank`、`bank_init`；移植版から `bank_new`、`bank_done`） |
| `char_sets.asm`、`ds_obj.inc` | Next、TS-Conf | 起動時の文字セットのコピー；`ds_obj` のラインと絵（`DS_LINE`、`DS_PIC`） |
| `pokey_make.asm`、`snd_sum.asm`、`pokey_ch.inc` | Next、TS-Conf、General Sound のプログラム | POKEY のカウンタと表（`poly_make`、`tables_make`、`snd_tables_init`）、レベルの和、チャンネルのフィールド（`CH_*`） |

表を動かす前に、それがどう読まれるかを確認してください：そのページしか取らないコードがあり（`cr_body` の `ld h,high cr_masks / ld l,d` はページ先頭から始まることを要求）、2 つの表が並んでいることを当てにするコードもあります（Next の `sound_init` は `pokey_audf`、`pokey_audc`、`snd_ch` をまとめてクリア）；どちらもいまは assert で確認しています。

## インクルードファイル

- `vars.inc`：ゲーム変数の Atari の RAM アドレス（元の名前）。
- `palette.inc`：Atari のパレットを Next の色にしたもの（`src/next/tools/mkpalette` が作る）。
- `random.inc`：RANDOM の歩みの列（`src/next/tools/mkrandom`）。
- `font.inc`：システムフォント（`src/next/tools/mkfont`、AltirraOS のもの、注記付き）。
- `poly.inc`：POKEY の 4、5 ビット系列（`src/next/tools/mkpoly`）。17 ビットのものはプログラムが起動時に作る（`poly_make`）。

## コードを変える前に知っておくこと

- **自己書き換えコード**はホットループでよく使います：即値とジャンプ先を埋め込む（`ds_edge_test` の `.ex1/.ex2`、`dh_pf` の `.q/.bx0/.bx1/.tb3`、`snd_sum` の `.jp`、各 `pk_*` の `.pf/.pq`）。変種はバイト単位で確認すること（残っていた `add a,a` 1 つで音が倍になったことがある）。
- **展開されたコードへの入口**：`snd_sum` は余りのために `rept` ブロックの途中へジャンプします。
- **テーブルはページ境界に揃えて**あり、`ld h,high table / ld l,index` で引けます：`edge_lo/edge_hi`、`edge2_lo/edge2_hi`、`obj_head`、`ov_exp2`/`ov_exp4`、`eg_*`、`bg_*`、パレット。
- **検証**：変更のたびに `nxcheck` が毎フレーム C++ 版と、状態、Layer 2 の川の各行とその行の岸、行ごとの岸の色、Copper のリストとメモリ、そして毎フレームの画像全体を比べます。全部で 2 コア約 25 分（HANDOFF.ja.md、*方法*）。アセンブルに失敗すると古いページが残るので、まずビルドの出力を見てください。
- **書き直し**は、毎フレーム新旧のやり方を並べて動かし違いを数えるテストビルドで確かめるのが速いです（衝突の行、配置、カーソルでそうした）。その後で古いほうを消します。
