# Pentagon 移植版のアセンブリソース、ファイルごと

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | 日本語

Pentagon 移植版のコードを読みたい、あるいは速くしたい Z80 プログラマ向け。ゲーム本体（ロジック、
川の生成器、物体の配置と衝突、サウンドドライバ、AY の音）は全移植版が `src/` で共有するコードで、
[../CODE.ja.md](../CODE.ja.md) がそのルーチンを説明しています。この文書はここで変わる点だけを
述べます。Pentagon 固有の部分は `src/pentagon/`（ビームの後ろの画像、川のラインのコード、色、
スプライト、パネル、TR-DOS ディスクからの起動）にあり、ここでルーチンごとにコスト付きで説明します。
概要は [README.ja.md](README.ja.md)、理由は [NOTES.ja.md](NOTES.ja.md) にあります。

これらのファイルは 2 つのビルドで共有します（`cfg.inc` がモジュールを選ぶ）：128K ビルド（画面 1 枚、ビームの後ろ）とターボビルド（`BUILD_TURBO`：画面 2 枚、7/14 MHz；下の *ターボビルド専用のファイル*）。

## Next、TS-Conf と並べた Pentagon

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | 3.5 MHz の Z80、1 フレーム 71 680 クロック、ウェイトなし；ZX Spectrum 128K：70 908、遅くなる（contention） |
| フレーム | 毎フレーム 1 ゲームフレーム、画像はすぐ有効（`apply`） | 1 画像に 2 ゲームフレーム（収まらない間は 3）：HALT、処理、割り込みオフでビームの後ろに画像（`main_frame`） |
| メモリ | どこでも 8K か 16K の窓 | $4000 バンク 5 と $8000 バンク 2 は固定；切り替わるのは $C000 だけ（`BANK n`：$7FFD の値をその場で出力） |
| 川 | ハードウェアでスクロールするカラーレイヤー、新しいラインは自分のラインに書く | Spectrum の画面：各ラインを一度だけ、その 30 バイトを書くコードにする（バンク 6）；画像はそれを 160 個実行 |
| ラインごとの岸の色 | 色ごとにパレット項目 1 つ | アトリビュート、8 ラインに 1 行、ラインと同様にコード化（カラー時；C：白黒） |
| スプライト | ハードウェアスプライト | 川の上に OR / XOR / マスクで重ねる、画像は起動時に広げてずらす（バンク 7、3、4） |
| パネル | タイルマップ / タイルレイヤー 1、スクロール文字、ロゴ | 画面ライン 160-191 に文字 3 行、変化時に書く；スクロール文字とロゴなし |
| 音 | POKEY をエミュレート（DAC、General Sound、Covox）、純音は AY | すべて AY 1 個：純音、ノイズは低い音を通して（`src/ay_one.asm`、`src/sound_ay_noise.asm`） |
| カートリッジ | esxDOS / SD カード | TR-DOS：ドライブ A か B の RIVERRAI.D；テープ：次のブロック（`load_tap.asm`） |
| ツール | `nxcheck`、`tscheck` | `pncheck`（Xpeccy+ の Pentagon コア）、`tools/over.py`、`tools/slow.py`、`tools/cycles.py`、`tools/beam.py`；`PNMACHINE=ZX128`、`-tap`：Xpeccy+ の 128K で；`P1024`、`SCORPTP`、`ATMTP`：ターボ機 |

## 数値

3.5 MHz でのクロック；1 画像に 2 フレーム、143 360 クロック。`pncheck` の `the work` は HALT 以外の 1 フレームのクロック、カラーで：デモモード約 51 000、橋 1 からの墜落しない仮想プレイヤー約 56 100、橋 80 からと橋 80 からの `-stress` で約 61 000。橋 1 から約 20 までの墜落しない仮想プレイヤーのルート 24 本の遅い画像（3 フレーム）（`PNOVER=file`、次に `tools/over.py file build/test.sym`）：画像 1 枚あたり約 145 600 クロック；横は平均の画像。

| ルーチン | 遅い | 平均 | ファイル |
|---|---|---|---|
| ラインのコード（川のライン） | 38 700 | 37 000 | （バンク 6） |
| `spr_draw` | 17 500 | 13 400 | spr_draw |
| `display` | 11 300 | 7 900 | display_simple（共通） |
| `dh_pf` | 5 200 | 4 400 | dh_pf（共通） |
| ライン間のブロック（`pp_rows`） | 4 000 | 4 000 | （バンク 5） |
| `cq_body` | 3 500 | 500 | render_late |
| `sp_set` | 3 400 | 2 400 | sprites |
| `move_objects` | 3 400 | 2 800 | game（共通） |
| `cq_bank` | 3 100 | 700 | render_late |
| `dh_obj` | 2 400 | 700 | display_hits（共通） |
| `ds_obj` | 2 200 | 1 500 | sprites |
| `dh_lists` | 2 100 | 2 100 | display_hits（共通） |
| `draw_line` | 2 100 | 1 100 | river_gen（共通） |
| `rl_make` | 1 900 | 900 | render |
| `at_build` | 1 700 | 600 | colour_a |
| `cq_make` | 1 700 | 800 | render_late |
| `ds_edge_test` | 1 700 | 500 | display_simple（共通） |
| `sound_driver` | 1 500 | 1 500 | sound（共通） |
| `scroll_objects` | 1 500 | 900 | game（共通） |
| `dk_find` | 1 200 | 200 | render |
| `cl_line` | 1 200 | 700 | render |
| `dk_putb` | 1 000 | 100 | render |

（`over.py` はアドレスより下で最も近いグローバルラベルでルーチンを名付けます；バンク 6 のコードは
「the lines' code」、ブロックのコードは「(pic_draw blocks)」。後期コードは起動のコードがあった場所に
あります：`symmap.py` はそこで起動のラベルを除き（render_late.asm のラベルは除かない）、イメージの
範囲をデータと呼びます。起動の処理は最初の画像に入ります：除外してください。）`PNCYC=file` は各
サイクルのフレーム、処理、待ちを書き、`tools/cycles.py old new` は同じゲームで 2 つのビルドを
サイクルごとに比べます：遅いサイクル、その処理、各変更の節約量。

`PNOVLO`/`PNOVHI` は PNOVER に入れる画像を増やし、`PNPHASE=1` はそのクロックをサイクルの部分ごとに分けます（各フレームの display、ロジック、残り、画像）；`tools/routes.sh` は仮想プレイヤーのシード 1-27 で遅い画像を数えます：1 つのルートは自分のものしか見せません。

## 実行中のメモリ（128K ビルド）

| アドレス | バンク | 内容 |
|---|---|---|
| $4000-$5AFF | 5 | 画面 A |
| $5B00-$5C5B | 5 | 空き（IM 2 のテーブルは $9C00）；INT の JP は $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`、`rl_mask`（`rl_buf` のページ上）、`rl_buf`、変数、`ay_regs`、`ay_fpal`、`pl_trim`、`spr_tab`（$5E00）、`bl_tab` |
| $5F00-$5FFF | 5 | スタック |
| $6000-$7FFF | 5 | Atari の RAM（その $0000-$1FFF）；その空きに `ln_lo`、`ln_hi`（$0100、$0200）、`rl_dots`（$0300）、共通コードの変数（`vars_shared.asm`、$0400-$04BF）、`ov_exp4`（$0600）、衝突の表（HT、$0A00、$1000-$1FFF）、`PP_BUILD`（$0B00-$0FFF） |
| $8000-$92F7 | 2 | プログラム：フレーム、画像、ライン、変数；`ov_exp2`（$8C00）、`cq_pieces`（$8F00） |
| $92F8-$9ADA | 2 | 後期コード（`render_late.asm`、起動の終わりにバンク 4 からコピー） |
| $92F8-$9CE1 | 2 | 起動のコードと表（後期コードが上に来るまで） |
| $9C00-$9D00 | 2 | IM 2 のテーブル（$5C が 257 バイト）、起動の後に置く（`int_init`） |
| $9E00-$9FFF | 2 | `sd_rlo`、`sd_rhi`：画面の各ラインの最初のバイト |
| $A000-$A333 | 2 | `spr_draw`、その後に色のコード（`colour_a.asm`）と `at_rows`（$A45E）、$A4FF まで |
| $A500-$A7FF | 2 | `sx_dot`（クロックの点）、`ay_noise`（$A600）、`dk_tab`（$A700） |
| $A800-$B3FF | 2 | `cq_road`：岸の色合いごとの岸の断片（その前は起動のテーブル） |
| $B400-$B48C | 2 | 色の変数とそのスタック、`ay_shown` |
| $B48D-$BFFF | 2 | カートリッジのデータ |
| $C000-$FFCA | 0 | まずラインの表、整列でバンクを無駄にしない（`eg_*`、起動時はその下に OS のフォント；`bg_*`；`edge_*`、その下に `load_rom`；`rnd_tab`；`pd_*`、起動時はその下に `pn_font`）、$D000 からゲーム、変数、`int_init`（$FBDF）、`collide`（$FDAC）、`ds_obj`（$FF18） |
| $C000-$FEFF | 6 | 川のラインのコード（リング、$EFFF まで）、`pp_rows`（$F000）、色のラインのコード（`AT_SLOTS`、$F500） |
| $C000-$FBFF | 7 | `sm_map1/2/4`、物体の画像 `o1`、`o2`、`o4` |
| $C000-$EEEF | 3 | `pn_wfont`（パネルの横長の文字）、プレイヤーの絵 `pl`、`pl_missile`、`pn_wofont`（4 点ずらした文字） |
| $C000-$E6FF、$F000-$FF41 | 4 | マスク付きの戦車のフレーム；起動時に配るコード（`colour.asm` と、`spr_draw`、色のコード、`ay_noise`、後期コードのイメージ） |
| $C000-$F91B | 1 | 岸の 5 つの模様に重ねたずらした装飾（`dk_gen`） |

## 実行中のメモリ（ターボビルド）

| アドレス | バンク | 内容 |
|---|---|---|
| $4000-$5AFF | 5 | 画面 A |
| $5B00-$5C00 | 5 | IM 2 テーブル（ターボ機にスノーはない）；INT の JP は $5C5C |
| $5C01-$5FFF | 5 | 変数とスタック、128K ビルドと同じ |
| $6000-$7FFF | 5 | Atari の RAM、その穴は 128K ビルドと同じ；`pp_rows` は $6B00 で作られ実行される（その $0B00-$0FFF） |
| $8000-$89CD | 2 | プログラム：`char_put`（$83C3）、`pic_flip`（$835A）、`pd_rows`（$8444）、`pd_end`；`ov_exp2`（$8500）；`pn_bits`、`sd_sp` と `spr_draw7` の表（$87C4）；`sx_dot`（$8800）、`ay_noise`（$8900） |
| $89CE-$8A76 | 2 | 後期コード |
| $8A77-$B3FF | 2 | 川のラインのコード（リング、`ln_ring`、10 633 バイト）；その前はここに起動のコードと表（$89CE-$9344） |
| $B400-$B48C | 2 | 色の変数（`AT_V`） |
| $B48D-$BFFF | 2 | カートリッジのデータ |
| $C000-$FFC0 | 0 | ゲーム、128K ビルドと同じ：`gf_mid`（$FAFD）、`int_init`（$FBA3）、`collide`（$FD71）、`ds_obj`（$FEDD）、`sp_tank`（$FF90） |
| $C000-$DAFF | 7 | 画面 B |
| $DB00-$EB17 | 7 | `sm_map1/2/4`（各行の v）、ずらしていない画像：`u1`（$DE00）、`u2`、`u4`、`ppl`、`pmis`、戦車のフレーム（`TK_AT`、$E638：1 行 6 バイト、両方の偶奇） |
| $EB18-$FF79 | 7 | `spr_draw7`（`spr_plain.asm`）、色のコード（`AT_CODE` $F3A9、`at_rows`、`at_rows_b`）、`pic_draw7`（$F60C、`pp_end`）、`pn_copy`（$F6AF）、`AT_SLOTS`（$F75A、32 × 65） |
| $C000-$DDFF, $F000- | 4 | ライン組み立て（`lm_*.asm`、`late_*.asm`：`cl_line` $C61A、`cq_pieces` $CE00、`cq_road` $D100、`dk_tab` $DD00）；色と起動のコード（`at_make` $F000） |
| $C000- | 3 | `pn_wfont`、`pn_wofont`、パネルのコード（`panel_put.asm`：`pc_char` $C800） |
| $C000-$F91B | 1 | 装飾、128K ビルドと同じ |

ターボビルド（画面 2 枚）のサイクルは画像から始まります：INT で（`main_frame`：`EI`、`HALT`、`pic_flip`）前のサイクルの画像を表示していない画面へ（`pic_draw7`、バンク 7、割り込みオフ）、ただし前の画像がまだ表示を待っているとき（`pic_show`：遅れたサイクルのもの）は描かない；次に `EI`（INT はここから数える）、`gf_c`、フレームの仕事（`gf_pre`）、`gf_mid`：すでに来た INT はサイクルを遅れにします（待たない：次のサイクルがすぐ始まり、その画像はなく、遅れた画像はその INT で表示）；そうでなければ `DI`、INT の確認、`EI`、`HALT`、`pic_flip`（先にパネルの変わった文字を B へコピー：`pn_copy`）。遅れた 1 フレームのサイクルは 2 フレームのサイクルを呼びません：`GF_LATE`（3）回続くと速さを測り直します（`gf_speed`）。最初の INT より前に終わった 2 フレームのサイクルはそれを待ちます。INT までのカウントとその速さの確認は画面 1 枚のビルドだけのもの。

## サイクル

`main_frame`（river_raid.asm）：

1. `EI`、`HALT`：サイクルは INT で始まる（`irq` が `ints` に数え、割り込みはオフのまま）；
   `ints` を 0 に戻す。
2. 前の画像のフレームの `gf_c`（最初のサイクルの後、`gf_due`）：`vbi`、`pn_frame`、`ay_frame`、
   `step_done`（チェックはそこでゲームを比べる）。
3. 次のフレームの `gf_a`（`read_input`、`prepare`）、そして `collide`：表示のゲーム部分だけ、
   このフレームの画像はない。
4. 画像の用意ができたら（`pic_phase`）：オンのスプライトを数え、待ち、`pic_draw`。待ち：
   （24 000 − 8 440 − 1 100 × スプライト数）クロック、真っ黒な画像は 2 500 多く、0 以下なら
   待たない；1 ステップ 26 クロック。リセットのフレーム（`gf_busy`）ではスプライトを数えない。
5. `gf_b`（`main_loop`、リセット中は `clear_layer2_page` と `finish_reset`）と `gf_c`。
6. 3 フレームのサイクル（`gf_three`）では `gf_extra`：画像のないフレーム（`gf_a`、`collide`、
   割り込みオン、`gf_b`、`gf_c`；`gf_fit` はその終わりまでに数えた INT）。
7. 次の画像のフレーム：`gf_a`、`display`（ゲーム部分とスプライト項目を 1 つのループで）、
   `display_done`（いちばん上のライン `rd_top`、プレイヤーの項目）、割り込みオン、`gf_b`；
   `pic_start`；`gf_mode`（割り込みオフ）が次のサイクルのフレーム数を決める。

`gf_mode`：数えた INT から 2 フレームのサイクルが 2 つ目の INT を過ぎたと分かれば、次の
`GF_THREE`（16）サイクルは 3 フレーム；3 フレームの真ん中のフレームが 2 つ目の INT の後に終わる
あいだは数え直す（`gf_fit`）；2 つ目の INT より前に終わった 3 フレームのサイクルはそれを待つ
（`EI`、`HALT`）：ゲームが Atari より速くなることはない。INT は 2 フレーム目のロジックからしか
数えない：画像が最初の INT より前に終わることがあり、それを数えてはいけないから。

3.5 MHz より速いとき（`gf_fast`：`int_init` の INT から次の INT までのカウントが 5 900 以上で 1：7 MHz、Pentagon は 7 964、128K は 7 878；13 900 以上で 2：14 MHz、15 928 と 15 756）は 1 フレームのサイクル（`gf_one`）：`gf_pre` が割り込みを許可したままフレーム全体を計算し（`gf_a`、`display`、`display_done`、`gf_b`、`pic_start`）、次に待ち（`PIC1_AT` か `PIC4_AT`、スプライト 1 つにつき `PIC1_SPRITE` か `PIC4_SPRITE` 少なく：フレームの仕事はスプライトとともに増える）とそのフレームの画像；`gf_mid` は次の INT まで数える（1 カウント 35 クロック）：画像の前の INT、または 7 MHz で 2 200、14 MHz で 4 400 カウント以上（その INT は 2 つ目）でサイクルは遅れとなる。7 MHz では `GF_TWO` 個の 2 フレームのサイクルが続き（画像は最初のフレームの後、`PIC2_AT`；画像以外では割り込み許可；画像の前に INT、または後に 2 つで遅れ）、4 400 カウント以上（そのフレームより長い）はターボが上がったしるし；14 MHz では 1 フレームのサイクルだけ。サイクル（2 フレーム、14 MHz では 1 フレーム）が `GF_LATE` 回続けて遅れたとき、そしてリセットごとに 1 度（`gf_calq`：その 3〜1 フレーム目）、`gf_speed` が速さを測り直す：INT から次の INT まで（3.5 MHz で約 2 000、7 で約 4 000、14 で約 8 000；境界 3 000 と 7 000）、そしてサイクルはその INT から始まる。3.5 MHz より速いと、数え始めたときに最初の INT がまだ続いている（パルスがハンドラーより長い）：256 カウント未満ならそれを次の INT とみなさない。`pn_waits` はマシン、速さ、サイクルに応じて待ち（`pic_at`、`pic_atb`、`pic_spr`）と黒画像の詰め物（`pd_pad`：速いときはなし）を設定する。7 MHz では、フレームの新しい川の行 1 本ごとに待ちをさらに `PIC1_LINE` 短くする（`gf_pre`：フレームの前と後の `scroll` の下位バイト）；7 MHz で 128K のようなフレーム、つまり Scorpion ZS 256 Turbo+ のフレームには専用の値がある（`PIC1_128`、`PIC1_128_SPRITE`、`PIC1_128_LINE`）。遅れた 1 フレームと 2 フレームのサイクル、速さの測定はずっと数えている（`gf_n1`、`gf_n2`、`gf_ns`、一周する）、デバッガーで読める（バンク 0、`$3ACB`〜`$3ACD`）；`pncheck` が表示する。

1 フレームのサイクルが何度も遅れる所では（ユーザーの 7 MHz の Scorpion ZS 256 Turbo+：約 1.5 画面で 41 回）、毎フレームと 1 フレームおきが交互になる画像は 3.5 MHz よりひどくがたつく。そこで遅れの後の 2 フレームのサイクルは、前回の連続以来時間どおりの 1 フレームのサイクルが `GF_OK`（32）個未満なら毎回 2 倍にし（`GF_BACK`、64 まで）、その後また `GF_TWO` に戻す。7 MHz の Pentagon 1024、橋 50 からの仮想プレイヤー：以前は遅れ 97、サイクルの切り替え 196、毎秒 48.4 枚；今は 30、88、45.3。仕事を 6 000 クロック重くした Scorpion、橋 50 からの `-stress`：以前は 248、498、45.8；今は 38、133、34.5。

## 共通ファイル（`src/`）

すべてのマシンで同じで、`PNBUILD` の下の箇所だけが違います：

- `river_gen.asm`：`dl_deco` が `pn_deco` を呼ぶ（装飾のラインをラインの画像へ）。
- `spans.asm`：`spans_clear` が `img_clear` を呼ぶ（全ラインのコードを黒に）。
- `play.asm`：`read_input` は TS-Conf と同じ（CAPS + 1、CAPS + 2、2 つ目の Kempston、Mega Drive
  パッドなし）、そして C：カラーか白黒（`colour_on`）；その CAPS + 3 はここでは何もしない。
- `game.asm`：`tm_colour` はボーダーに書く（ポート $FE）。
- `vars.inc`：Atari の RAM は $6000（`ATARI_BASE`）、`TEXT_LO` をその中へ移動、`SLOT_Y` と
  `SLOT_FLAGS` は `SLOT_KIND` 基準（`display` で IY + d）。
- `ay_one.asm`、`sound_ay_noise.asm`：Pentagon の音、TS-Conf と Next の 3.5 MHz の音と共通。
- `vars_shared.asm`：共通コードの変数、ここでは Atari の RAM の 4 ページ目（$6400-$64BF：ゲームは触らない）、起動時にクリア；そこではバンクを切り替えないので、`render_line` はどのバンクでも `span_top` と `road_row` を読めます。`pokey_audf`、`pokey_audc` はその隣（Next と TS-Conf では `snd_ch` の前に置く必要がある）。
- `macros.inc`、`tables.inc`、`checks.asm`、`lz_unpack.asm`（`unpack.asm` 内）、`lr_msg.asm`（`load_rom.asm` 内）、`dh_tables.asm`：ほかのマシンと同じ（[../CODE.ja.md](../CODE.ja.md)）。

## river_raid.asm：起動、サイクル、INT

| ルーチン | 呼び出し元 | 何をどうするか |
|---|---|---|
| `start` | RIVERRAI.C、`unpack` の後 | `load_rom`（ディスク用ビルド）、DI、画面 A のアトリビュートを黒、INT でボーダーを黒、スタック、IM 2；`init_tables`、`screens_init`、`shapes_make`、`bd_make`、`pp_make`、`rl_masks`、`pn_init`、`pn_widen`、`pd_init`、`dk_gen`、`cq_roads`、`tk_make`、`zz_make`、`rl_cache`、`ay_tables`、`ay_off`、`at_install`、`ay_resend`、`at_init_slots`、`at_make_rows`、`at_clear`、RANDOM の種、次に `lt_install`。 |
| `lt_install` | `start` の最後 | 後期コード（`render_late.asm`、バンク 4 に保持）を起動自身のコードの上へ、次に `restart`。`int_init`（バンク 0）：IM 2 のテーブル、I；フレームでマシンを見分ける（`PIC_AT_128`；速さ：`pn_speed`）。 |
| `restart` | `lt_install`、リセット | `tv_setup`、`img_clear`、変数、`start_attract`；`main_frame` へ落ちる。 |
| `main_frame` | — | 上のサイクル。 |
| `gf_a`、`gf_b`、`gf_c` | `main_frame` | 3 つに分けたゲームのフレーム（Next と TS-Conf の `main_frame` から画像を除いたもの）：始め（`read_input`、`prepare`；その後の表示は `main_frame` が呼ぶ：`collide` か `display`）、メインループ、残り。`gf_busy`：そのフレームのリセットの道筋、`gf_a` で選び `gf_b` のために残す。 |
| `gf_extra` | `main_frame` | 3 フレームのサイクルの真ん中のフレーム、画像なし：`gf_a`、`collide`、`EI`、`gf_b`、`gf_c`；`gf_fit` = `ints`。 |
| `gf_mode` | `main_frame` | サイクルの終わり、割り込みオフ：次のサイクルのフレーム数（`gf_three`；速いとき `gf_one`、`gf_two`）、上記。 |
| `gf_pre`、`gf_mid` | `main_frame` | 画像の前、後：上記（2 または 3 フレームのサイクル：`gf_a`、`collide`；`gf_b`、`gf_c`、`gf_extra`）。 |
| `pn_speed`、`pn_waits` | `int_init`、`gf_speed`；`gf_mid`、`gf_mode` | 速さ、速いときの 1 または 2 フレームのサイクル；それに応じた待ち（`pn_tab`）。 |
| `gf_speed`、`gf_calq` | `gf_mid`、`gf_mode` | 速さを測り直す；その時か（リセット中）。 |
| `irq` | INT | `ints` + 1、AF は保つ、`RET`（`irq_copy` も同じ：チェック用）；割り込みはオフのまま。 |
| `clear_layer2_page` | `busy` 中の `gf_b` | TS-Conf の黒画像 2 フレームを数える（`l2_clear`、`l2_wait`）：`pic_start` がそれを黒く描く。 |
| `BANK n`、`BANK_BC n`、`B4_CALL l`（マクロ） | どこでも | $C000 にバンク n：`LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A`（BANK_BC は BC を保存）；B4_CALL：バンク 4、呼び出し、バンク 0 に戻す。 |

## render.asm：川のライン、画像、パネル

| ルーチン | 呼び出し元 | 何をどうするか | クロック |
|---|---|---|---|
| `display_done` | `main_frame` | 画像のフレームで：`rd_top` = `span_top`、`spr_players`。 | |
| `img_clear` | `spans_clear` | 各ラインのコードを `black_code` に、リングは先頭から。 | |
| `render_line` | `push_line` | `rl_make`（バンク 0：ラインの数値、作り方）；ブロックの中央ラインで `at_make`（バンク 4）；バンク 6：`cl_line`、ブロックの色が新しければ `at_build`；再びバンク 0。 | |
| `rl_make` | `render_line` | ラインの 8 つの数（水と岸のすき間：`span_top` による `eg_*`、`bg_*`）を `rl_n` へ；その模様（`rl_banks`：岸は色合いと場所で、縁は場所のビット 0 で；水は空）。川に装飾がない：`rl_lines`。そうでなければ（`dk_find`）装飾が岸の上にある単純なライン（`cq_make`、`cq_deco`；ワードは `dk_putb`、岸のかけらのワードに重なるものは `dk_putbx`）、または `rl_draw` で `rl_buf` へ描いてからその上に装飾の行（`dk_put`）。 | 1 900 |
| `rl_lines` | `rl_make` | 装飾のないライン：`cq_make`（単純）、でなければ `rr_make`（その区間）。 | |
| `rr_make`、`rr_add` | `rl_lines` | ラインの区間（岸、縁、水）を順に：それぞれの模様（`rr_pat`）と終わる点（`rr_end`）。 | |
| `cr_body`、`cw_emit` | `cl_line` | 区間からラインのコードを右から：ワード単位は `LD DE,nn` 1 個（DE がすでに同じでなければ）と `PUSH DE` を 1 個ずつ（`PUSH BC` $FFFF）；区間の終わりを含むワード：`cr_masks` で模様をはめ込む。 | |
| `rl_banks`、`rl_cache` | `rl_make` | ラインの色の明るさによる岸の模様（Atari と同じ：緑、橋の道路：`rd_pats`、暗いほど点が多い）、その `PUSH`（`PUSH BC` $FFFF；水は `PUSH AF`、0）と岸のかけら（`cq_pieces`、`cq_road` 4 組）；色が変わったときだけ計算し直す。 | |
| `rl_draw` | `rl_make` | ラインの 30 バイトを左から 1 回で：岸、各水の隙間の両側に 4 クロックの縁、水、各区間をその終わりまで（`rl_run`）。 | |
| `rl_run` | `rl_draw` | 1 つの模様の区間、前の区間の終わりからクロック A まで（`rl_dots`：その点）：最初のバイトはマスク付き（`rl_mask`、`rl_mask2`）、間のバイトは展開した塗りつぶしへのジャンプで、最後のバイトの点は次の区間のために保持。 | |
| `dk_find`、`dk_put` | `rl_make` | ライン上の装飾の行：バンク 1 にあるそのブロック（`dk_tab`：幅と最初の点の場所で、奇数のずらしは次の偶数として、2 点左）；直前のものを覚えている（`dkc_*`）：場所が予想どおりなら次のラインの行は次のブロック（`dkc_next`；バイトと幅を 16 ビット 1 回の比較で）、そうでなければ（そのバイトの場所 − 最初の場所）/ W で行を求める；川の上のそのワード（`cq_w0`、`cq_w1`、`dk_n`）と LDI への飛び先（`dk_jp`）。そのあと（`dk_put`）`rl_buf` のワードに：それぞれ OR 絵、AND その $FF の行（マスク OR 絵）。 | 1 200 |
| `dk_putb` | `rl_make` | 単純なライン上の装飾のワード（`cq_w0` から `cq_w1`）を `rl_buf` へ：岸の模様に重ねたその行（`rl_bank`：$FF、$DD、$77、$AA）を LDI でコピー（`dk_jp`、10 個ずつ；バンク 1 のまま、バンク 6 は `render_line` が設定）；ほかの模様（点滅するラインの $55）：それ OR 絵、AND $FF の行。 | 1 000 |
| `dk_putbx` | `rl_make` | `dk_putb`、続いてその下の岸のピースのワード（`cq_ovw`）を同様に `cq_ovm` へ、そのワードは岸の区間から外す（`cq_w0` か `cq_w1` を動かす）。 | |
| `cl_line` | `render_line` | リングの次の場所にラインのコード（最長のものが入らなければ先頭から）、その場所を番号で `ln_lo` / `ln_hi` へ。作るのは `cq_body`（単純なライン）、`cr_body`（区間ごと）、または `rl_buf` のワード（装飾が乗っている）：右から左へ、DE のワード：`PUSH DE`；$FFFF：`PUSH BC`；0（水）：`PUSH AF`；それ以外は `LD DE,nn` / `PUSH DE`；そのあと前のラインのコードを `LD HL`、`JP (IY)`。 | 1 200 |
| `sp_tank`、`sp_tk` | `spr_players`、`sp_set` | 戦車の項目：マスク付きのフレーム（バンク 4）、マスクを通して描く（SE_W 5）。 | |
| `row_addr` | `pp_make` | 画面 A でのライン B の川の最初のバイト。 | |
| `pic_start` | `main_frame` | 全部黒か（`pc_black`：リセットの 2 フレーム）、カラーか（`pc_colour`）；`pc_code` は最上ラインのコード（`rd_top` の `ln_lo` または `black_code`）；`PIC_READY`。 | |
| `pic_draw` | `main_frame` | バンク 6；`at_pic`；最初の飛び先（`pd_go`、`at_kind` が設定）：カラーなら `at_go`（色のライン、次に `pd_rows`）、そうでなければ `pd_rows`：HL は一番上のラインのコード、BC $FFFF、AF 0（POP で `pd_af`）、`JP pp_rows`；`pp_end` でスタックを戻し、`spr_draw`（真っ黒な画像の上には描かない）、バンク 0。最初の画像は画面 A の属性を設定（`screen_attrs`）。真っ黒な画像のあとはフレームの終わりまでループ（`PIC_BLACK_PAD`）、それも次の INT を越えるように。 | 43 000 |
| `black_code` | `pic_draw` | `PUSH BC` 15 個、`JP (IY)`：黒いライン。 | |
| `char_put` | `pn_char` | パネル位置 A の文字、グリフ L（`panel_put.asm`、そのコードをここに含む；ターボビルドではバンク 3 の `pc_char`、これはその入口）：12 点の各行を画面 A のその位置のバイトに、ループなしで 8 行、各行は `INC D` で次へ、文字行の終わりは既知の位置（`PN_CROSS`；行の位置は定数 `PN_AT0`-`PN_AT2`、`PN_ATN`）（`CP_EVEN`：`pn_wfont` から 1 バイトと次の左半分；`CP_ODD`：`pn_wofont` から 1 バイトの右半分と次、グリフは起動時に 4 点ずらしたもの；バンク 3 を入れる）。ターボビルドは位置を `pn_bits` に印を付ける（`PN_MARK`）。 | ~820 |
| `needle_put` | `pn_frame` | 燃料の針（3 点、10 ライン）をクロック A に OR で、その下の 20 バイトを保持（`pn_under`、`pn_uaddr` から）。 | |
| `needle_off` | `pn_frame` | 針を外す：その下にあったバイトを戻す。 | |
| `screen_attrs` | `pic_draw` | HL から B ライン分のアトリビュート：川とパネルの列は白い紙に黒いインク、残りは黒（最初の画像：パネルのライン；川のラインは `at_kind`）。 | |

スプライトの画像の場所（`SHAPES_FROM`、`O1_N`、`O2_N`、`O4_N`、`PL_N`、`SPR_BANK`、`PL_BANK`、
`TK_BANK`、`sm_map*`、`o1`、`o2`、`o4`、`pn_wfont`、`pn_wofont`、`pl`、`pl_missile`）もここにあります。

## render_late.asm：起動に不要なコード

$93F8 向けにアセンブル（固定コードの後）、バンク 4 のイメージに保持し、`lt_install` が起動コードの
上へコピーします。

| ルーチン | 呼び出し元 | 何をどうするか |
|---|---|---|
| `cq_make` | `rl_lines`、`rl_make` | 単純なライン（オリジナルのラインと同じ、$AA8C：バイト単位の区間、縁の断片はバイト内の位置でテーブルから）：岸の最初の点（`cq_x`）、2 本か 4 本（`cq_k`）、模様の断片（`cq_hi4`）；単純でなければ `cq_on` は 0（点滅するライン、小さな島、川の端の縁、1 ワードに 2 本の岸）。 `cq_on`：0 単純でない（1 ワードに 2 つの縁、細い島を除く）、1 単純、2 岸のピースのワードの上の装飾（`cq_deco`）、3 細い島（2 つの岸が 1 ワード）。 |
| `cq_body` | `cl_line` | 単純なラインのコードを右から：各岸のワード単位の区間（`CQ_RUN`：`LD DE,nn` と `PUSH DE` を 1 個ずつ）、その断片（`cq_pieces` の 1 か 2 ワード）、ラインの先頭までの岸（`cq_bank`）。 |
| `cq_bank` | `cq_body` | 丸ごとのワードでできた岸の区間、その中の装飾のワードは `rl_buf` から（`cq_w0` から `cq_w1`、それぞれ `LD DE,nn` / `PUSH DE`）、両側の区間のワードはその場で（`CQ_RUN`、呼び出しなし）。 |
| `cq_bodyx`、`cq_fix` | `cl_line`（`cq_on` 2） | 装飾の下の岸のピースのワードを `cq_pieces` で差し替えた `cq_body`（`cq_ovp`、`cq_ovm`）、後で戻す（`cq_fix`、パッチした `cq_body` の終わりから）；島の双子の岸は `cq_bankb`。 |
| `cq_bankb` | `cq_body` の中央の区間（`cq_ova`） | 島の岸の一方の組ではピースを差し替え、もう一方では戻し、続いて `cq_bank`。 |
| `cq_bodyj`、`cq_join` | `cl_line`（`cq_on` 3） | 細い島：岸 3、`cq_join` による岸 2 と 1 のワード（`cr_masks`：その間の水の点）、あれば岸 1 の左のワード、岸 0、ラインの始めまでの岸。 |
| `pn_deco` | `dl_deco` | 作成中のライン上の装飾のライン（バイト、幅、ビットマップ）を `rl_make` 用に（レジスタは EXX 経由）。 |
| `cq_deco` | `rl_make` | 装飾のワードが単純なラインの岸の上にあるか（あれば `cq_bank` がはめ込む）。 最後か最初のワードが岸のピースのワードなら（`.ovr`、`.ovl`：`cq_on` 2、ピースのワードは `cq_ovw`、その場所は `cq_ovp`）、それ以外は単純でない。 |
| `sd_base` | `spr_draw` | サイズ、偶奇、ずれごとの物体の画像のブロック（64 ワード、1 ページ内）。 |
| `pl_base` | `sp_set` | 偶奇とずれごとのプレイヤーのフレームのブロック（16 ワード）。 |

## colour.asm（バンク 4）、colour_a.asm（$A334）：色

| ルーチン | 呼び出し元 | 何をどうするか |
|---|---|---|
| `at_make` | `render_line`（ブロックの中央ライン） | ブロックのアトリビュート行（`at_buf`）：岸のセルは `AT_LAND`（緑）、水があれば `AT_MIXED`、全部水は `AT_WATER`（シアン）、道路は `AT_ROAD`（白）；展開したコード。 |
| `at_build` | `render_line` | ブロック k の行を川のラインと同様にコードへ（`AT_SLOTS + 80 k`、バンク 6）：`PUSH BC` 緑、`PUSH AF` シアン、`LD DE,nn` / `PUSH DE`、続いて次のブロックを入れた `LD HL`、`JP (IY)`。 |
| `at_pic` | `pic_draw` | 画像の種類（黒、白黒、カラー：`at_state`）が変わった：`at_kind`；カラーなら最初のブロックのコード（`at_first`、`rd_top` から）。 |
| `at_kind` | `at_pic` | 川のアトリビュートを一度（0 か白い紙）と `pic_draw` の最初のジャンプ（`pd_go`：カラーなら `at_go`、でなければ `pd_rows`）。 |
| `at_go` | `pic_draw` | BC 緑、AF シアン、`JP at_rows`：18 ブロック（`LD SP`、`LD IY`、`JP (HL)`、`at_make_rows` が作る）、最後は `pd_rows` へジャンプ。 |
| `at_install` | `start` | 色のコードを `AT_CODE` へ、`spr_draw` を $A000 へ、`ay_noise` を $A600 へ；ノイズの周期 31；`sd_rlo`、`sd_rhi`。 |
| `pp_make` | `start` | `pp_rows`：ライン 0-159、各 8 バイト：画面 A のラインの終わりを入れた `LD SP`、次のブロックを入れた `LD IY`（最後は `pp_end`）、`JP (HL)`。 |
| `cq_roads` | `start` | `cq_road`：明るい 4 つの岸の色合いで作った `cq_pieces`。 |
| `at_init_slots`、`at_make_rows`、`at_clear` | `start` | ブロックのコードは黒、`at_rows`、まだ何も作っていない状態。 |

## render_init.asm：起動の処理

| ルーチン | 呼び出し元 | 何をどうするか |
|---|---|---|
| `screens_init` | `start` | 画面 A のビットマップを消去（アトリビュートは最初の画像まで黒）。 |
| `shapes_make` | `start` | バンク 7。テーブル：`S1_EVEN`、`S1_ODD`（バイトの 8 点を 12 点に、最初のクロックの偶奇で）、`D3`（各点を 3 倍）。物体のラインを型ごとに `sm_map1/2/4` に印を付け（その種類、両方向、爆発）；`.map` が印の付いた各ラインに j を割り当てて作る：`.s1`（両方の偶奇、8 つのずれ：`o1 + 3 j`、`O1_N` × 3 のブロック 16 個；気球は混合、`.mix`）、`.s2`（`o2 + 4 j`）、`.s4`（`o4 + 7 j`）、それぞれ `.moved` 経由（バイト、次に 7 回 1 点ずつ右へ）；`.words` はマップのオフセット（3 j、4 j、7 j）。バンク 3：`pl_make`、ミサイル（`pl_missile`、8 × 4 バイト）、弾のライン（`bl_tab`、`.bl8`；奇数クロックではその点と次の点）。 |
| `stretch` | `shapes_make` | バイトの 8 点を、リストで決まる幅でそれぞれ 24 ビットへ。 |
| `pl_make` | `shapes_make` | 飛行機の 10 フレーム、戦車の 8 フレーム、砲弾の 7 フレーム（カートリッジの形へのポインタ）：各フレームの最初の空でないラインから最後まで、ずらして `pl` へ（`.single`）；`pl_trim` に最初のものの k、上の空ライン数、ライン数。 |
| `bd_make` | `start` | 橋のライン（種類 14、`o4`、各シフト）を $77 と $DD で交互に AND し、模様は画像と一緒にシフト（シフト s：s ドット回転）、48K とターボビルドの `u4`（描くときにシフト）と同じ：3 つのビルドで同じ。 |
| `rl_masks` | `start` | `rl_dots`（クロックの点）、`rl_mask`、`rl_mask2`。 |
| `pn_widen` | `start` | パネルの 64 文字（`pn_font`）を幅 12 点にして `pn_wfont`（バンク 3）へ。 |
| `dk_gen` | `start` | バンク 1 のずらした装飾の行（`dk_tab`：幅と最初の点の場所で）：各幅と 4 つのずらし（最初の点がワード内の 0、4、8、12）について各行のマスクと絵を計算し、それをワードの行 5 本として保存、それぞれ自分の模様に重ねる（`dg_pats`：$FF、0、岸の模様 $DD、$77、$AA；模様 AND マスク、OR 絵）：14 620 バイト。 |
| `tk_make` | `start` | 戦車のフレームを `pl` のラインからマスク付きで（そのドットと隣のドット、上下に 1 ライン多く）、シフトして、バンク 4 に：1 ラインに 4 バイト（`TK_ROW` 8、`TK_N` 77 ライン）、最初はその左のバイト（マスクだけ：ビット 7 のドットの左のドット、48K とターボビルドと同じ）。 |
| `zz_make` | `start`、`tk_make` の後 | 画像の奇数ラインを逆向きに（`o1`、`o2`、`pl`、`pl_missile`：ラインのアドレスで）、`spr_draw` がラインを交互に描けるように。 |

## spr_draw.asm：画像の上のスプライト

`spr_draw`（イメージはバンク 4、`at_install` が $A000 に置く）は `spr_tab` をその順に、オンの項目に
ついてたどります：`sd_rlo` / `sd_rhi` でそのラインの最初のバイト；物体の画像（バンク 7：マップによる
オフセット + サイズ、偶奇、ずれによる `sd_base`）；プレイヤーの画像（バンク 3、戦車は 4）。次に幅
（IYH の `SE_W`）に応じて：`.w3`（1 ライン 3 バイトを `POP`、OR）、`.w4`（4 バイトを `POP`）、`.x3`
（3 バイトを XOR：ジェット機）、`.m3`（戦車：`POP DE` でマスクと画像、AND、次に OR）、`.w7`（7 バイト、
OR）、`.b1`（弾：項目の 3 バイト、各ライン）。`.x3`、`.w3`、`.w4` はラインを左から右、右から左と交互に
描きます（`.a3f`、`.b3r`、`.a3r`、`.b3f`；`.a4f`、`.a4r`：最初のラインの向きは画像アドレスのビット 0、
4 バイトではビット 2）；`SD_CNT` は文字セルの終わりまでのライン数、`SD_NX` は次の文字セル（ラインの
最初のバイトからのように：`SD_ROW`、`SD_NX` の K）、`SD_ROW` は 1 ライン下。割り込みはオフ：`POP` が
画像を読みます（`sd_sp` がスタック）。

## sprites.asm：スプライト項目

項目（8 バイト、`SE_*`）：川の上の最初のライン（$FF：オフ）、ライン数、バイト、ずれ（0-7、弾は弾の
もの）、幅（3、4、7；1：XOR のシングル；2：弾；5：マスク）、画像（物体はそのラインとサイズ；プレイヤー
はアドレス）。`SPR_N` = 16、描く順：弾、ミサイル、砲弾、スロット 11 個、戦車、飛行機。

| ルーチン | 呼び出し元 | 何をどうするか |
|---|---|---|
| `obj_off` | `display` | スロットの項目をオフ（展開したコード）。 |
| `ds_obj` | `display`、物体ごと（`render_late.asm`） | その項目を 1 回で、値はレジスターに：川の上のライン（`ds_rowp` の下位バイト：その画像のライン）、サイズによるマップ（0、1、2；+ 4 は奇数クロックの画像：1 倍のものは X の偶奇で、燃料庫は決して、気球は常に）、幅（3、4、7；ジェットは 1、XOR で）、X の点（`sx_dot`）。 |
| `spr_players` | `display_done` | プレイヤーの項目：飛行機（`pl_trim` によるフレーム、`sp_seta`）、弾（8 ライン；そのラインは `bl_tab` から）、戦車（`sp_tank`）、ヘリコプターのミサイル、砲弾。 |
| `sp_set` | `ds_obj`、`spr_players` | 画面上の点（DE 経由の `sx_dot`：そのバイトとずれ）、シングルの偶奇（+4）；川より上のラインは捨て、下にはない；プレイヤーの画像は `pl_base` + 3 k；ミサイルは `pl_missile + 4 s`；戦車は `sp_tk`。 |
| `sp_seta` | `spr_players` | `sp_set`、常に偶数クロックの画像（太いほう）で。 |

## panel_pn.asm：パネル、装飾

| ルーチン | 呼び出し元 | 何をどうするか |
|---|---|---|
| `pn_init` | `start` | パネルの文字セットを、ゲームが $0800 に作るのと同じように（OS のフォントとカートリッジの文字）`pn_font` へ；すべて描く。 |
| `pn_frame` | `gf_c` | `panel_colours`（src/panel_colours.asm）、`pn_reblink`；変わった位置（`pf_dirty`）、またはフレームに 10 個ずつ全部（`pn_rest`；先に針を消す）；針を今の燃料の位置に（動いた：`needle_off`、`needle_put`）。 |
| `pn_char` | `pn_frame` | 位置の文字コードを `char_put` へ（128K のもの、`PN_GLYPH_BANK0`：グリフはここで、消える色は 0；他のビルドは `char_put` で）。 |
| `pn_reblink` | `pn_frame` | `panel_reblink.asm`（128K のものは後期コードに、ターボビルドのものは `panel_put.asm` 経由でバンク 3 に、48K のものもそこに）：消える色が変わった（`pn_blink`）：針を消し、その色の文字を描き直す（消えているときは見えない）。 |
| `pd_init` | `start` | 装飾の 4 クロックの各バイトについて：その 6 点のマスク、黒、岸、縁（`pd_black`、`pd_bank`、`pd_edge`）。 |

## sound_ay.asm、load_rom.asm、unpack.asm

- `sound_ay.asm`：`src/ay_tones.asm` と `src/ay_one.asm`（AY 1 個：POKEY 1 を A、3 を C、2 と 4 を B、
  2 が 4 より優先；`ay_out` は変わったレジスタだけ、`ay_shown`；`ay_resend` はすべて）；`ay_noise`
  （`src/sound_ay_noise.asm`）はバンク 4 のイメージにあり、$A600 へ。
- `load_rom.asm`：TR-DOS（#3D13）経由のカートリッジ：ドライブ A、次に B；カタログを Atari の RAM の
  場所へ読み、RIVERRAI.D（大文字小文字どちらでも）を見つけて $A000 へ読む；ディスクのエラーは
  `lr_derr` 経由で戻る（TR-DOS の BASIC への出口を横取り：`lr_hook`）；ファイルがなければ `lr_msg` と
  キー入力。
- `load_tap.asm`（`-DTAPE`、テープのビルド）：ROM の LD-BYTES でテープからカートリッジ：次の
  8192 バイトのブロック（その前のヘッダーは飛ばす）。待つ間は青地にメッセージ（`lr_msg`、キーは待たない：`LR_NO_KEYS`）、縞の間のボーダーは青；読み込んだらすぐ黒。
- `unpack.asm`：RIVERRAI.C の展開ルーチン（$6000 へコピー）と、ビルド時に `lz_pack.lua` で圧縮した
  ストリーム：バンク 0、プログラム、バンク 4 のコード。

## ターボビルド専用のファイル

| ファイル | 内容 |
|---|---|
| `cfg.inc` | ビルドのモジュール：`PN_ONE_SCREEN` / `PN_TWO_SCREENS`、`PN_RING_C000` / `PN_RING_8000`、`PN_SPR_MOVED` / `PN_SPR_PLAIN`、`PN_DECO_MOVED`、`PN_COLOUR`；`BUILD_TURBO` がターボビルドのものを選ぶ。 |
| `pic_two.asm`（バンク 7） | `pic_draw7`：表示していない画面への画像（A を表示中は B、そうでなければ A）：画面に合わせて `pt_hi` と `spr_draw7.scr`、`at_go` から `at_rows` か `at_rows_b` へ飛ぶ（色の行の 18 ブロック、画面ごとに 1 組）、`at_pic`、行（`pd_rows`）、割り込みはずっとオフ；`pp_end` で `spr_draw7`、`pic_show`。`pic_flip`（INT で：`pn_copy`、表示する画面は `pn_7ffd` で）。`pn_copy`、`pn_char2`、`pn_cp2`：B での針の前の位置（`pn_bwas`）と今の位置、印の付いた位置、それぞれを文字行の終わりをはさむ 2 つの単純なループで A から B へ。 |
| `render.asm`（`PN_RING_8000`） | `pd_rows`（$8000 のページ）：画面 A の行にはバンク 5 を $C000 に、B の行にはバンク 7 のまま；`pd_end`（最後のブロックの：そのスタックは番兵 `pd_af`、バンク 7、`pp_end`）。 |
| `spr_plain.asm`（バンク 7、`SPR_DRAW_AT`） | `spr_draw7`：`spr_tab` の項目、画像はずらしていない、割り込みオフ（`.ei`：元どおりに戻す）、SP は `sd_sp` に保存。`.scr`：描く画面での行の最初のバイト；`.fits`：幅とずらし量でコードを選ぶ、B と C は文字の終わりまでとその後の行数、SP は画像。シングルとジェット機は `SP_ROW2`（`POP DE`、E、D、A の中でずらす：n < 5 なら右へ n、そうでなければ左へ 8 − n）、ダブルは `SP_ROW3`（`POP DE`、`DEC SP`、`POP AF`；AF' に 3 バイト目の一部）、4 倍は `.w6`（3 回の `POP BC`、各バイトは `SP_QB` で `HT` を通す）、行は `INC H`、`DJNZ`、`.nx`（次の文字、`.nxj` から戻る）、`.nxe` がスタックを戻す。戦車 `.tk`：その行を `POP` で（マスク m0-m2、画像 p0-p2）、右へ（`.tkr`）か左へ（`.tkl`）ステップの連鎖 `.tsrm`、`.tsrp`、`.tslm`、`.tslp` で（1 ステップ 7 バイト、1 ページ、下位バイトで入る）、その終わり（`.tsrmj` …）は位置に応じた書き込みへ（`.tktab`：全部画面上；左端の外ならバイト 1-3；右端の外なら列 31 から戻って 1-3 バイト）；`.tkd` は次の行。`.redge` は右端を越える物体、`.rbe` は弾。画像 1 枚約 26 300 クロック（橋 50 から全速のプレイヤー）。 |
| `spr_plain_init.asm` | 起動時に 1.5 倍の幅にした画像、ずらさない：`shapes_make`、`pl_make`（`u1`、`u2`、`u4`、`ppl`、`pmis` へ）、`tk_make`（1 行 6 バイト：マスクと画像、両方の偶奇、1 点右）、マップの v。 |
| `sp_tank.asm`（バンク 0） | `sp_tank`：戦車の項目（そのフレームはバンク 7）。 |
| `panel_put.asm` | `char_put`（`pc_char`）、`needle_put`（`pc_needle`）、`needle_off`（`pc_noff`）：両方のビルド；ターボビルドではバンク 3 にそのグリフと共に、位置は `pn_bits` に、針は `pn_any` に印を付ける。 |
| `lm_rl.asm`、`lm_drot.asm`、`lm_runs.asm`、`lm_draw.asm`、`lm_emit.asm`、`lm_tables.asm`、`late_cq.asm`、`late_deco.asm`、`late_emit.asm` | 部分ごとに分けたライン組み立て、それぞれ 128K ビルドで元あった場所に含める（そのビルドはバイト単位で同じ）；ターボビルドはバンク 4 の $C000 にアセンブルする（`lm_image`）、`render_line` がその入口。 |

## 48K ビルド自身のファイル（`BUILD_48K`、進行中）

| ファイル | 内容 |
|---|---|
| `render48.asm` | 48K の画像：ラインのコードのリング。`render_line`（`rq_make`：最新ラインの色と飾りを `rq_new` へ；16 ライン古いライン（`rl_line`）をその `rq` の項目から：30 バイトを `rl_buf` へ、`pd_put` で飾り、そして `cl_gen`：右からそのコード、15 個の `PUSH` と `JP (IY)`：$0000 は `PUSH AF`、$FFFF は `PUSH BC`、最初の別のワードは一度 DE に入れて `PUSH DE`、残りは HL 経由で `LD HL,nn`、または 1 バイトだけ変わったところは `LD H,n` / `LD L,n`；ワードは B、C に、DE と HL のワードは自身の `CP` に、ロード後にロードへの `JR` を書き換え）、`cl_make`（コードをリングの次の場所へ、`rv_regs` の断片を 32 バイト単位で、断片に `CL_MAX` が足りないところは `cl_tmp` 経由）、`cl_drop`（コードが上書きされた最も古いライン：`cl_black`；`CL_AGE` でそれらを 256 未満に保つ）、`pic_draw`（黒か `rv_draw`；川の属性はライン `RV_TOP` から）、`rv_draw`（スプライトを 128K の順で `CO_LST` へ：`spr_tab` の順、弾・ミサイル・砲弾・戦車はキーで、飛行機は最後；`co_sort`：最初のラインのペアで `co_sq` へ；そして main48.asm の `co_run`：川のラインを偶数ラインから 2 ラインずつ（`rv_rows.two`）、それから `co_mrow`：オンのスプライト（`co_tab`、その位置の順、後ろに $FF）がそれぞれ 2 ライン（`co_resume`）、そこで始まるもの（`co_nk`、`co_nkp`）をその間に（`co_start`、`CO_STK` の空きスタックで）；スプライトのないラインはまとめて）、`rv_rows`（`rv_r1` から A までのライン、ループは裏レジスターで：HL' は画面でのラインの終わり（`rv_ix`）、DE' は `ln_lo` でのそのライン（`rv_ln`）、B' は残りのライン数；それぞれ `JP (IX)` でラインのコード、SP は HL' から、`JP (IY)` で戻る；AF' は $0000 を保持）、`sx_get`、`river_attrs`、`screen_attrs`。INT（`int48.asm`）は SP の下の画面 2 バイトだけを直す；そこに `co_yield`、`co_resume`、`co_done`（スプライトの BC、HL、IX、IY をそのスタックに）；`ih_ahead`：m48 が INT より前に実行したフレーム（その INT はフレームを実行しない）。 |
| `spr_plain.asm`（`PN_48K`） | `spr_one`：1 エントリーを描く（SP 保存、`.drawn`）；`.ei` は NOP；プレイヤーの画像と物体のマップは $80 で見分ける（$8000 のページにあるので）。 |
| `spr_plain_init.asm`、`sprites.asm`、`ds_obj.asm`（`PN_48K`） | `pl_make`：飛行機の偶数ラインと砲弾のラインを `ppl` に、戦車のラインは `tk_make` のために画面（`PL_TMP`）に；`sp_set`、`sp_seta`、`ds_obj` は `sx_get` で。 |
| `unpack.asm`（`PN_48K`） | $6000 で：バンク 0 のストリーム、`load_rom`、プログラムのストリーム、`start`。 |

メモリ（48K ビルド）：$4000 画面；$5B00 スロット 8 個（起動時は使わない `ay_fntsc`）；$5C00 変数（`ay_fpal` $5C8F）、`spr_tab` $5E00、AY のノイズのコード `ay_noise` $5EC0、$6000 の下に 128 バイトのスタック；$6000 Atari の RAM（$60E0 にスロット 1 個、`ln_lo`、`ln_hi` $6100、`rl_dots` $6300、`rq` の変数 $64C8、$64E0 にスロット 1 個、$6560 に 1 個、`rq` $6580、パネルのグリフ `pn_wfont` $6B00、`pn_gmap` $6F00、$6F40 にスロット 6 個、パネルの文字の後ろ $7040 に 5 個、衝突のテーブル $7100）；$8000 プログラム（`render_line` $8291、`rv_draw` $87AC、`spr_draw7` $8F70）から $97B2、スロット 2 個、`sm_map1` $9800、`INT_TABLE` $9B00、`u1` $9C01、`ppl` $A0F9、`TK_AT` $A273、$A620（起動コードが走り終えるまではそこ）から $B47F までスロット 115 個；$B48D カートリッジのデータ；$C000 ゲーム（バンク 0：`ay_frame` $F780、`gf_mid` $FA22、`collide` $FCBD）、$FF00 からスロット 8 個。スロットは全部で 147 個、必要なのは 146 個。

## ツール（`src/pentagon/tools/`）

- `pncheck.cpp`：Xpeccy+ の Pentagon でテストビルド（`-DTEST`）を C++ 版と並べて動かす：各フレームの
  後にゲームの状態、川の生成器、パネル；川の各ラインのコードを解読して元のラインと比較し、各画像の
  ラインをそのラインと比較；リングは画像がまだ必要とするラインを決して使わない。オプションはファイル
  の冒頭にあります。
- `mktrd.py`：RIVERRAI.B、RIVERRAS（速度テスト）、RIVERRAI.C（128K ビルド）、RIVERRAT（ターボビルド）、ROM があれば RIVERRAI.D を入れたディスク（TRD か SCL）。
- `mktap.py`：BASIC のローダー、"Speed"、128K ビルド、ターボビルド、ROM を与えればカートリッジも入れたテープ；`rom2tap.py`、`rom2trd.py`：自分の ROM をテープ、ディスクに追加。
- `pndetect.py`：速度テスト（$8000 で 1 フレームを数える、1 カウント 35 クロック；3 000 以上は 7 MHz 以上）、ディスクとテープ用。
- `over.py`、`slow.py`、`symmap.py`：ルーチンごとの `PNOVER` / `PNSLOW`（`symmap.py`：アドレスと
  $C000 のバンクからルーチン名へ）。
- `cycles.py`：2 つの `PNCYC` ファイルを比較：サイクルのフレーム数と処理量、遅いもの。
- `beam.py`：ビームに対する `PNBEAM` の画像：各画像の窓とそれ自身の開始時刻。 （INT のハンドラから数える、INT の 20〜23 クロック後；ビームの 17 989 は Xpeccy+ の Pentagon の配置）。`PNMACHINE=ZX128`：128K の 14 365 と 1 ライン 228。 `PNTURBO=2`：プロセッサーのクロックで、ビームのクロックの 2 倍。
- `routes.sh`：橋 1 からの仮想プレイヤーのシード 1-27 での遅い画像（FRAMES ゲームフレーム：8 600 でだいたい橋 10 まで、18 500 でだいたい橋 20 まで）、シードごと、その数、合計、最悪のもの：変更の効果は 1 ルートではなく全ルートで測る。
- ターボビルドでの `pncheck`：PNMACHINE=P1024、SCORPTP、ATMTP（PNATMWAIT）；スプライトの書き込みがその位置にあるか、B の表示中に B のパネルが A と同じかを確かめる；PNFRAMES（PNCOUNT）、PNHEAVY と PNFRAMEPROF（PNFRAMEFROM）、PNLONG、PNSHOT/PNSHOTN、PNSHOTHASH（PNHASH31）。
- `pncheck` の計測オプション：PNOVLO/PNOVHI（PNOVER の画像を増やす）、PNPHASE（そのクロックをサイクルの部分ごとに）、PNSPRB、PNSND、PNSKIP（画像ごとに 1 行：処理を省いたら最大でどれだけ得か：空のバイトの上のスプライトのバイト、POKEY が変わらないときの AY、画面にすでにあるワード）。
