# Pentagon 移植版のアセンブリソース、ファイルごと

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | 日本語

Pentagon 移植版のコードを読みたい、あるいは速くしたい Z80 プログラマ向け。ゲーム本体（ロジック、
川の生成器、物体の配置と衝突、サウンドドライバ）は全移植版が `src/` で共有するコードで、
[../CODE.ja.md](../CODE.ja.md) がそのルーチンを説明しています。この文書はここで変わる点だけを
述べます。Pentagon 固有の部分は `src/pentagon/`（ビームの後ろの画像、川のラインのコード、
スプライト、パネル、AY の音、TR-DOS ディスクからの起動）にあり、ここでルーチンごとにコスト付きで
説明します。概要は [README.ja.md](README.ja.md)、理由は [NOTES.ja.md](NOTES.ja.md) にあります。

## Pentagon と Next、TS-Conf の比較

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | 3.5 MHz の Z80、1 フレーム 71 680 サイクル、コンテンションなし |
| フレーム | 1 フレームに 1 ゲームフレーム、アクティブな画像を一度に（`apply`） | 1 画像に 2 ゲームフレーム：HALT、処理、割り込みオフでビームの後ろに画像（`main_frame`） |
| メモリ | 任意の位置に 8K / 16K の窓 | $4000 bank 5 と $8000 bank 2 は固定；切り替わるのは $C000 のみ（`BANK n`：$7FFD の値をその場で書く） |
| 川 | ハードウェアスクロールのカラーレイヤー、新しいラインはその行に書く | Spectrum の画面、白黒：各ラインを 1 度だけ 30 バイトを push するコードに（bank 3）；1 画像で 160 本実行 |
| ラインごとの岸の色 | 色ごとにパレットエントリ 1 つ | なし：黒、1 ドットおきの縁、白い水 |
| スプライト | ハードウェアスプライト | 川の上に OR / XOR で、画像は起動時に広げてずらしたもの（bank 7、6） |
| パネル | タイルマップ / タイルレイヤー 1、スクロールテキスト、ロゴ | 画面ライン 160-191 の 3 行の文字、変化時に書く；スクロールテキストとロゴなし |
| サウンド | POKEY のエミュレーション（DAC、General Sound、Covox）、AY の音 | AY の純音のみ |
| カートリッジ | esxDOS / SD カード | TR-DOS：ドライブ A または B の RIVERRAI.D |
| ツール | `nxcheck`、`tscheck` | `pncheck`（Xpeccy+ の Pentagon コア）、`tools/over.py`、`tools/slow.py`、`tools/beam.py` |

## 数値

3.5 MHz でのサイクル；1 画像は 2 フレーム、143 360 サイクル。`pncheck` の `the work` は HALT を
除いた 1 フレームのサイクル：アトラクトモードで約 56 900、仮想プレイヤー橋 80 からで約 58 600、
`-stress` 橋 80 からで約 59 400。仮想プレイヤー橋 5 から、墜落なしの遅い画像（3 フレームかかる
もの）（`PNOVER=ファイル`、続いて `tools/over.py ファイル build/test.sym`）：1 画像約 151 700
サイクル。

| ルーチン | サイクル | ファイル |
|---|---|---|
| ラインのコード（川のライン） | 38 100 | （bank 3） |
| `spr_draw` | 18 000 | render_init |
| `dh_pf` | 9 500 | dh_pf（共通） |
| `display` | 9 900 | display_simple（共通） |
| `cl_line` | 6 900 | render |
| `rl_run` | 6 800 | render |
| `ds_edge_test` | 5 800 | display_simple（共通） |
| ライン間のブロック（`pp_rows`） | 4 500 | （bank 5） |
| `sp_set` | 4 300 | sprites |
| `move_objects` | 3 000 | game（共通） |
| `pic_sort` | 2 700 | render |
| `rl_make` | 2 400 | render |
| `dh_lists` | 2 200 | display_hits（共通） |
| 画像前の待ち（`main_frame`） | 2 200 | river_raid |
| `ds_obj` | 1 800 | sprites |
| `rl_draw` | 1 600 | render |
| `sound_driver` | 1 500 | sound（共通） |
| `ay_out` | 1 200 | sound_ay |

（`over.py` はアドレスの下で最も近いグローバルラベルでルーチンを名付けます；bank 3 のコードは
"the lines' code"、ブロックのコードは "(pic_draw blocks)"。起動時の処理は最初の画像に数えられる
ので除外してください。）

## コード実行中のメモリ

| アドレス | bank | 内容 |
|---|---|---|
| $4000-$5AFF | 5 | 画面 A |
| $5B00-$5C00 | 5 | IM 2 テーブル（$5C が 257 バイト）、INT の JP は $5C5C |
| $5C01-$5EEF | 5 | `rl_mask2`、`rl_mask`（`rl_buf` と同じページ）、`rl_buf`、変数、`ay_fpal`、`pl_trim`、`spr_tab`（$5E00）、`bl_tab`、`sd_order`、`sd_rows` |
| $5F00-$5FFF | 5 | スタック |
| $6000-$7FFF | 5 | Atari の RAM（その $0000-$1FFF）；隙間に `ln_lo`、`ln_hi`（$0100、$0200）、`rl_dots`（$0300）、`ov_exp4`（$0600）、衝突用テーブル（HT、$0A00、$1000-$1FFF）、`pp_rows`（$0B00-$0FFF） |
| $8000-$8A2B | 2 | プログラム：フレーム、画像、変数；`ov_exp2` は $8800 |
| $8A2C-$9DFF | 2 | 起動用のコードとテーブル（`S1_ODD`、`D3`、`S1_EVEN`）：実行後は空き |
| $9E00-$9FF1 | 2 | `spr_draw`、起動時にここへコピー |
| $A000-$BFFF | 2 | カートリッジ；そのデータは $B48D から使用 |
| $C000-$FFFF | 0 | ゲーム（$ECF6 まで）、ラインのテーブル（`eg_*`、`bg_*`、`edge_*` など）、変数、`pn_font`（起動時のみ） |
| $C000-$FEFF | 3 | 川のラインのコード（リング） |
| $C000-$F8FF | 7 | `sm_map1/2/4`、物体の画像 `o1`、`o2`、`o4` |
| $C000-$EAEF | 6 | `pn_wfont`（広げたパネルの文字）、プレイヤーの画像 `pl`、`pl_missile` |

bank 1 と 4 は空き、bank 7 の $F900-$FFFF と bank 6 の $EAF0-$FFFF も空きです。

## サイクル

`main_frame`（river_raid.asm）：

1. `EI`、`HALT`：サイクルは INT で始まる；INT は HALT を終わらせるだけ（`irq`：`RET`、割り込みは
   オフのまま）。
2. 前の画像のフレームの `gf_c`（最初の周回の後、`gf_due`）：`vbi`、`pn_frame`、`ay_frame`、
   `step_done`（チェックはここでゲームを比較）。
3. 次のフレームの `gf_a`（`spr_on` 0）：`read_input`、`prepare`、`display`、`display_done`。
4. 画像の準備ができていれば（`pic_phase`）：`pic_sort`、待ち、`pic_draw`。待ち：（24 000 − 9 500 −
   1 750 × スプライト数）サイクル、全黒の画像は 2 500 追加、0 未満にはしない；1 ステップ 26 サイクル。リセットのフレーム（`gf_busy`）ではスプライトを数えない。
5. `gf_b`（`main_loop`、リスタート中は `clear_layer2_page` と `finish_reset`）と `gf_c`。
6. 次の画像のフレーム（`spr_on` 1）：`gf_a`（その `display` がスプライトのエントリを、
   `display_done` が一番上のライン `rd_top` とプレイヤーのエントリを設定）、`gf_b`；`pic_start`。

## 共通ファイル（`src/`）

`PNBUILD` で示す箇所以外は全マシン共通：

- `river_gen.asm`：`dl_deco` が `pn_deco` を呼ぶ（装飾のラインをラインの画像へ）。
- `spans.asm`：`spans_clear` が `img_clear` を呼ぶ（各ラインのコードを黒に）。
- `play.asm`：`read_input` は TS-Conf と同じ（CAPS + 1、CAPS + 2、2 つ目の Kempston、メガドライブ
  パッドなし）；その CAPS + 3 はここでは何もしない。
- `game.asm`：`tm_colour` がボーダー（ポート $FE）を書く。
- `vars.inc`：Atari の RAM は $6000（`ATARI_BASE`）、`TEXT_LO` はその中で上へ移動。

## river_raid.asm：起動、サイクル、INT

| ルーチン | 呼び出し元 | 内容と方法 |
|---|---|---|
| `start` | RIVERRAI.C、`unpack` の後 | `load_rom`（ディスクビルド）、DI、画面 A の属性を黒、INT でボーダーを黒、スタック、IM 2；`init_tables`、`screens_init`、`shapes_make`、`spr_install`、`pp_make`、`rl_masks`、`pn_init`、`pn_widen`、`pd_init`、`ay_tables`、`ay_off`、RANDOM のシード、そして `restart`。 |
| `restart` | `start`、リスタート | `tv_setup`、`img_clear`、変数、`start_attract`；`main_frame` へ落ちる。 |
| `main_frame` | — | 上記のサイクル。 |
| `gf_a`、`gf_b`、`gf_c` | `main_frame` | 1 ゲームフレームを 3 つに分けたもの（Next と TS-Conf の `main_frame` から画像部分を除いたもの）：開始から display まで、メインループ、残り。`gf_busy`：フレームのリスタート経路、`gf_a` で選び `gf_b` のために保存。 |
| `irq` | INT | `RET`（`irq_copy` も同じ：チェック用）。 |
| `clear_layer2_page` | `busy` 中の `gf_b` | TS-Conf の黒い画像の 2 フレームをカウントダウン（`l2_clear`、`l2_wait`）：`pic_start` がそれを黒で描く。 |
| `BANK n`、`BANK_BC n`（マクロ） | あちこち | bank n を $C000 へ：`LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A`（BANK_BC は BC を保存）。 |

## render.asm：川のライン、画像、パネル

| ルーチン | 呼び出し元 | 内容と方法 | サイクル |
|---|---|---|---|
| `display_done` | `gf_a` | 画像のフレームで：`rd_top` = `span_top`、`spr_players`。 | |
| `img_clear` | `spans_clear` | 各ラインのコードを `black_code` に、リングを先頭から。 | |
| `render_line` | `push_line` | `rl_make`（bank 0：ラインの数値）、続いて bank 3 で `cl_line`、また bank 0。 | |
| `rl_make` | `render_line` | ラインの 8 つの数値（水と岸の隙間：`span_top` の `eg_*`、`bg_*`）を `rl_n` へ；位置の下位 2 ビットによる模様（`drot`：岸、縁、水）；`rl_draw` で `rl_buf` へ；装飾のライン（`pd_on`：`pn_deco` が設定）を `rd_c0`-`rd_c3` で上に重ねる（そのライン用に設定した定数：岸、縁、黒が水の模様で変える部分）。 | 1 ライン 1 200 |
| `rl_draw` | `rl_make` | ラインの 30 バイトを左から 1 回で：岸、各水の隙間の両側に 4 クロックずつの縁、水、各区間をその末尾まで（`rl_run`）。 | |
| `rl_run` | `rl_draw` | 1 つの模様の区間を前の区間の末尾からクロック A（`rl_dots`：そのドット）まで：最初のバイトはマスク付き（`rl_mask`、`rl_mask2`）、間の完全なバイトは展開した塗りつぶし（`.fill`、1 バイトにつきコード 2 バイト）へジャンプ、最後のバイトのドットは次の区間のために保存。 | |
| `cl_line` | `render_line` | ラインのコードをリングの次の位置へ（最長のものが入らないところでは先頭から）、ライン番号ごとの位置を `ln_lo` / `ln_hi` へ。右から：DE と同じワード：`PUSH DE`；$FFFF：`PUSH BC`；それ以外は `LD DE,nn` / `PUSH DE`；続いて `LD HL` に前のラインのコード、`JP (IY)`。 | 1 ライン 3 500 |
| `row_addr` | パネル、`pp_make` | ライン B の川の最初のバイトの画面 A でのアドレス。 | |
| `pic_start` | `main_frame` | 全黒（`pc_black`：リスタートの 2 フレーム、色オフ）かどうか；`pc_code` に 2 行目のラインのコード（`rd_top + 1` の `ln_lo`、または `black_code`）；`PIC_READY`。 | |
| `pic_sort` | `main_frame`、待ちの前 | オンのスプライトエントリを最初のラインで（挿入、安定）`sd_order` へ、続いて $FF；そのライン数を `sd_rows`（32 先）、個数を `sd_order + 31`（待ち用）。 | 2 700 |
| `pic_draw` | `main_frame` | bank 3；一番上のラインは黒；BC $FFFF；スタックを保存；`JP pp_rows`（ライン 1 のブロック）；`pp_end` でスタックを戻し、`spr_draw`、bank 0。最初の画像で画面 A の属性を設定（`screen_attrs`）。全黒の画像の上にはスプライトを描かない；その後 1 フレームを越えるまでのループ（`PIC_BLACK_PAD`）で、これも次の INT を越える。 | 43 000 |
| `black_code` | `pic_draw` | `PUSH BC` 15 個、`JP (IY)`：黒いライン 1 本。 | |
| `char_put` | `pn_char` | パネルの位置 A の文字、グリフ L：各ラインの 12 ドット（`pn_wfont`、bank 6）を画面 A のそのバイトへ（奇数の位置はバイトの途中から）、8 ライン。 | |
| `needle_put` | `pn_frame` | 燃料の針（3 ドット、10 ライン）をクロック A に OR で。 | |
| `screen_attrs` | `pic_draw` | 属性：川とパネルの列は白い紙と黒いインク、残りは黒。 | |

スプライト画像の位置（`SHAPES_FROM`、`O1_N`、`O2_N`、`O4_N`、`PL_N`、`SPR_BANK`、`PL_BANK`、
`sm_map*`、`o1`、`o2`、`o4`、`pn_wfont`、`pl`、`pl_missile`）と `sd_list` の位置もここにあります。

## render_init.asm：起動時の処理と spr_draw

| ルーチン | 呼び出し元 | 内容と方法 |
|---|---|---|
| `screens_init` | `start` | 画面 A のビットマップを消去（属性は最初の画像まで黒）。 |
| `shapes_make` | `start` | bank 7。テーブル：`S1_EVEN`、`S1_ODD`（1 バイトの 8 ドットを 12 に、最初のクロックの偶奇により）、`D3`（各ドット 3 倍）。物体のラインを種類ごとに `sm_map1/2/4` に印付け（そのクラス、両方向、爆発のもの）；`.map` が印付きの各ラインに j を割り当てて作成：`.s1`（`.single`：両方の偶奇、8 シフト：`o1 + 3 j`、`O1_N` × 3 の 16 ブロック）、`.s2`（`o2 + 4 j`）、`.s4`（`o4 + 7 j`：`ov_exp2` の 2 バイト、それぞれ D3）、いずれも `.moved` 経由（バイト、続いて 7 回 1 ドットずつ右へ）。bank 6：`pl_make`、ミサイル（`pl_missile`、8 × 4 バイト）、弾のライン（`bl_tab`、`.bl8`）。 |
| `stretch` | `shapes_make` | 1 バイトの 8 ドットを、リストの幅で各々広げて 24 ビットに。 |
| `pl_make` | `shapes_make` | 飛行機の 10 フレーム、戦車の 8、砲弾の 7（カートリッジの形のポインタ）：各フレームの最初の空でないラインから最後までをずらして `pl` へ（順に、k は 0 から、`.single`）；`pl_trim` に最初の k、上の空ライン数、ライン数。 |
| `pp_make` | `start` | `pp_rows`：ライン 1-159、各 8 バイト：`LD SP` に画面 A でのラインの末尾、`LD IY` に次のブロック（最後のものは `pp_end`）、`JP (HL)`。 |
| `rl_masks` | `start` | `rl_dots`（クロックのドット）、`rl_mask`、`rl_mask2`。 |
| `pn_widen` | `start` | パネルの 64 文字（`pn_font`）を 12 ドット幅にして `pn_wfont`（bank 6）へ。 |
| `spr_install` | `start` | `spr_draw` を $9E00 へ（起動用テーブルの後）。 |
| `spr_draw` | `pic_draw` | `sd_order` の各エントリについて：画面 A でのラインのアドレスをその場で計算；そのフィールド（`spr_tab`、1 ページ）；物体の画像：bank 7、`.place`（マップの j、続いて偶奇とシフトで `o1 + 3 j`、シフトで `o2 + 4 j`、`o4 + 7 j`：テーブル `.t1`、`.t2`、`.t4`）；プレイヤーの：bank 6、エントリの画像。続いて幅により：`.w3`（3 バイト OR）、`.x3`（3 バイト XOR）、`.w4`、`.w7`、`.b1`（弾：エントリの 3 バイトを各ラインに）；1 ライン下へ（`SD_ROW`）。 |

## sprites.asm：スプライトのエントリ

エントリ（8 バイト、`SE_*`）：川の上での最初のライン（$FF：オフ）、ライン数、バイト、シフト
（0-7）、弾のシフト、幅（3、4、7；1：等倍 XOR；2：弾）、画像（物体：そのラインとサイズ；プレイ
ヤー：bank 6 のアドレス）。`SPR_N` = 16：スロット 11、プレイヤー 5。

| ルーチン | 呼び出し元 | 内容と方法 |
|---|---|---|
| `obj_off` | `display` | 画像のフレームで：スロットのエントリをオフに。 |
| `ds_obj` | `display`、物体ごと | そのエントリ：ライン（`ds_rowp`）、サイズのマップ（0、1、2）、幅（3、4、7）、`sp_set`；ジェット機は XOR（`sp_xor`）。 |
| `spr_players` | `display_done` | プレイヤーのエントリ：飛行機（`pl_trim` によるフレーム）、弾（8 ライン；`bl_tab` のラインをエントリへ）、戦車（XOR）、ヘリコプターのミサイル、戦車の砲弾。 |
| `sp_set` | `ds_obj`、`spr_players` | 画面上のドット（川の：8 + k + (k + 1) / 2、k = X − 48）、そのバイトとシフト；等倍の偶奇（+4）；川より上のラインは除き、下を越えるものは描かない；プレイヤーの画像：`pl + (8 p + s) PL_N 3 + 3 k`；ミサイルは `pl_missile + 4 s`。 |

## panel_pn.asm：パネル、装飾

| ルーチン | 呼び出し元 | 内容と方法 |
|---|---|---|
| `pn_init` | `start` | パネルの文字セットを、ゲームが $0800 に作るとおり（OS のフォントとカートリッジの記号）`pn_font` へ；パネル全体を描画対象に。 |
| `pn_frame` | `gf_c` | 変わった位置（`pf_dirty`）、またはすべてを 1 フレーム 10 個ずつ（`pn_rest`）；針は現在の燃料の位置に。 |
| `pn_char` | `pn_frame` | 位置の文字コードをグリフへ、`char_put`。 |
| `pn_deco` | `dl_deco` | 作成中のラインにある装飾のライン（そのバイト、幅、ビットマップ）を `rl_make` のために。 |
| `pd_init` | `start` | 装飾の 4 クロックの各バイトについて：その 6 ドットの黒、岸、縁のマスク（`pd_black`、`pd_bank`、`pd_edge`）。 |

## sound_ay.asm、load_rom.asm、unpack.asm

- `sound_ay.asm`：`ay_tones.asm` 用の AY レジスタ（チップ 1 個：POKEY 1 を A、3 を C、2 と 4 を
  B、2 が 4 より優先）；`ay_out`（使う 10 レジスタ）、`ay_off`；`ay_fpal`、音のテーブル。
- `load_rom.asm`：TR-DOS（#3D13）でカートリッジを読む：ドライブ A、次に B；カタログを Atari RAM の
  場所に読み、RIVERRAI.D（大文字小文字どちらでも）を見つけて $A000 へ；ディスクエラーは `lr_derr`
  で戻る（TR-DOS の BASIC への経路を横取り：`lr_hook`）；ない場合は `lr_msg` とキー待ち。
- `unpack.asm`：RIVERRAI.C の展開器（$6000 へコピー）と、アセンブル時に `lz_pack.lua` で圧縮した
  ストリーム：bank 0、続いてプログラム。

## ツール（`src/pentagon/tools/`）

- `pncheck.cpp`：テストビルド（`-DTEST`）を Xpeccy+ の Pentagon コアで C++ 移植版と並べて実行：
  毎フレーム後にゲームの状態、川の生成器、パネルを比較；川の各ラインのコードをデコードして作成元
  のラインと比較、各画像のラインをそのラインと比較；リングは画像がまだ必要とするラインを決して
  使わない。オプションはファイルの先頭にあります。
- `mktrd.py`：ディスク（TRD または SCL）、RIVERRAI.B、RIVERRAI.C、ROM があれば RIVERRAI.D。
- `over.py`、`slow.py`、`symmap.py`：`PNOVER` / `PNSLOW` をルーチンごとに（`symmap.py`：アドレスと
  $C000 の bank からルーチン名へ）。
- `beam.py`：`PNBEAM` の画像とビームの比較：各画像の窓と実際の開始時刻。
