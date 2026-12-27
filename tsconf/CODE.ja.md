# TS-Conf 版のアセンブリソース、ファイルごとの解説

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | 日本語

TS-Conf 移植のコードを読みたい、あるいは速くしたい Z80 プログラマ向け。ゲームそのもの（ロジック、川の生成器、オブジェクトの配置と衝突、サウンドドライバ）は両移植が `src/`で共有するコード；そのルーチンは [../CODE.ja.md](../CODE.ja.md) が説明し、この文書はここで何が違うかだけを述べる。TS-Conf 独自のもの（`src/tsconf/`：画面、ラインごとの岸の色、スプライト、パネル、General Sound か Covox のサウンド、SD カードからの起動）は、ここでルーチンごとにコストとともに説明する。概要は [README.ja.md](README.ja.md)。

## 2 つのマシンの比較

同じゲーム、2 通りの見せ方。何が違い、コードのどこに現れるか：

| | ZX Spectrum Next | TS-Conf（ZX Evolution） |
|---|---|---|
| プロセッサ | Z80N 28 MHz（3.5 / 7 / 14 / 28）、割り込み無効：ラスタ行のポーリングでフレームを刻む | Z80 14 MHz（3.5 / 7 / 14）、キャッシュ有効。フレーム割り込み IM 2 をイベントからイベントへフレームの下方へ動かす |
| Z80N 命令 | `nextreg`、`mul`、`outinb` など | なし：レジスタは `ld bc,ポート / out (c),a`。`mul` は不要 |
| メモリ | 8K スロット（MMU、NR $50–$57） | 16K の窓（PAGE0–PAGE3）。窓 0 は書き込み可能な RAM（MEMCONFIG）なので Atari の RAM は $0000 に置ける |
| 川 | Layer 2、320×256、8 ビット、列単位：1 行は列を下る 320 回の書き込み、10 ページを順に | 16 色、320×240、画像の 1 行 256 バイト（1 バイト 2 点）：1 行は行に沿った 160 バイト、1 ページ、ほとんどを DMA が塗る |
| スクロール | NR $17、256 行のリング | GYOFFS、512 行のリング（`scroll` 9 ビット） |
| 行ごとの岸の色 | Layer 2 の項目 1 と 4–10、一度だけ設定。ラインの岸の点はその色の項目で（`line_bank`） | パレット 1 つ（PALSEL 0、CRAM）の項目 1 と 9–15、一度だけ設定。ラインの岸の点はその色の項目で（`line_bank`） |
| スプライト | 16×16 のパターン 128 個、4 または 8 ビット、拡大 ×2 ×4。1 物体は 16 行ごとに 1 スプライト、装飾は 6 スプライト。リストの場所は固定 | 512×512、4 ビットの画像メモリ 1 枚（SGPAGE）、64×64 までの任意サイズ、拡大なし：各画像を幅 16、32、64 点の 3 通りで持つ。1 物体は 1 スプライト、装飾は 2。SFILE のエントリは固定 |
| 色 | NR $41 など、9 ビット | $E000 の FM 窓経由の CRAM（`CRAM_SHADOW`）：色と $E200 のスプライトリスト（SFILE）は普通のメモリ書き込み |
| パネルとスクロールテキスト | 最前面の tilemap、Y と X のスクロールは Copper から。スクロールテキストはタイルのリング + 継ぎ目の 1 スプライト | タイル層 1：文字は一度だけ描いたタイル（1 文字 2 タイル）、ゲームはマップだけを書く。Y は変わらない（T1YOFFS 6）、X はパネルのもの、スクロールテキストの行からはその X（T1XOFFS はフレーム割り込みが設定）。スクロールテキストはマップの 512 点にわたる 32 文字のリング。タイル層 0 は文字の下の灰色と、川の上下の黒 |
| 音 | POKEY のノイズをリングへ、zxnDMA で DAC へ（メインプロセッサで `apply` の直後に `pokey_frame`、28 MHz で 1 フレーム約 22 000–34 000 クロック）；純音は 3 つの AY | 純音は 2 つの AY（同じコード、`src/ay_tones.asm`）；残りは General Sound 自身の Z80 で（`src/tsconf/gs/`）：メイン CPU は 1 フレームに 8 バイト送る（ドライバーと AY 込みで約 5 000）。カードがなければ Covox で：メイン CPU が `pokey_frame` をリングへ走らせ、ライン INT がポート $FB へ出す（INT は 1 フレーム約 48 000 クロック；リングは DMA が埋める）。 |
| カートリッジ | esxDOS：プログラムのフォルダから River_Raid.rom | SD と FAT16/FAT32 の自前コード：カード全体を探す（Wild Commander はフォルダを渡さない） |
| TV | 50 または 60 Hz（CAPS + 1） | 50 Hz のみ：ボードのフレーム |
| 画面の消去 | PUSH、1 フレーム Layer 2 の 2 ページ | DMA の塗りつぶし、1 フレーム画面の半分 |
| ツール | `nxcheck`（Next コア）、`NXHISTALL` + `tools/prof.py` | `tscheck`（TSConf コア）、`TSHISTALL` + `src/next/tools/prof.py` |

## 数値

時間は TSConf コアの 14 MHz（CPU のクロック）でのティック数で、1 フレームは約 286 800。tscheck のヒストグラム（`TSHISTALL=ファイル`、次に `python3 src/next/tools/prof.py build/test.sym ファイル 60`、フレーム数で割る）から、チェック用ビルド（`-DTEST`：ゲームのコード。どちらにも画面メモリーはない）で。General Sound あり、なのでノイズはメイン CPU に何も負担をかけない。2 つの実行：

- **A**：bot 1、開始から 3 000 フレーム：仕事は 1 フレーム平均約 35 900、最大約 54 500；
- **B**：橋 80 から `-stress`、6 000 フレーム（`TSBRIDGE=80 TSGHOST=1 NXGAME=1 … -bot 1 -stress`：全スロット使用、全速、撃ちっぱなし）：平均約 58 800、最大約 77 900。

処理は `apply` の始め（`wait_frame` の後）から `frame_done` まで：フレーム割り込みの待ち以外すべて。下の各部分はヒストグラムからで、すべての命令を数える：`apply` と割り込みも含む。

部分ごと（A / B）：

| 部分 | A | B |
|---|---|---|
| 表示：物体の配置と衝突、物体のスプライト（`display`、`ds_*`、`dh_*`、`hit_*`、`obj_off`） | 15 000 | 29 400 |
| 新しい川のライン（`river_gen`、`render_line`、`line_done`、`push_line`） | 4 200 | 9 800 |
| ほかのスプライト（`build_sprites`、`pl_*`、`deco_*`、`sfile_put`） | 2 600 | 3 400 |
| `apply`、パネル、割り込み（`apply`、`panel_frame`、`panel_draw`、`irq`、パネル表示） | 5 100 | 5 200 |
| サウンド（`sound_driver`、`snd_*`、`gs_*`、`ay_*`） | 4 900 | 5 200 |
| ゲームロジックとその他（`move_objects`、`main_loop`、`random_step`、`vbi`、…） | 5 600 | 7 200 |

最も重いルーチン（A / B）：

| ルーチン | A | B | ファイル |
|---|---|---|---|
| `display`（自身のコード） | 4 400 | 8 600 | display_simple |
| `ds_obj` | 2 400 | 5 700 | display_objs |
| `ds_edge_test` | 1 700 | 5 400 | display_simple |
| `dh_pf` | 2 100 | 4 500 | dh_pf |
| `render_line` | 1 600 | 3 800 | render |
| `move_objects` | 1 100 | 2 100 | game |
| `gs_send` + `gs_wait_c` + `gs_wait_d` | 2 200 | 2 100 | sound_gs |
| `panel_frame` | 1 600 | 1 600 | panel_ts |
| `dh_lists` | 1 400 | 1 400 | display_hits |
| `scroll_objects` | 500 | 1 100 | river_gen |
| `ay_out` | 1 300 | 1 300 | sound_ay |
| `draw_line` | 500 | 1 200 | river_gen |
| `build_sprites` | 900 | 1 000 | sprites |
| `apply`（自身のコード） | 1 000 | 1 000 | river_raid |
| `pl_sprite` | 500 | 1 000 | sprites |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `dh_obj` | 300 | 800 | display_hits |
| `irq` | 800 | 800 | river_raid |
| `deco_frame` | 600 | 800 | sprites |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 800 | ay_tones |
| `obj_off` | 400 | 400 | sprites |
| `hit_setup` | 100 | 300 | display_hits |
| `sfile_put` | 300 | 300 | river_raid |
| `panel_draw` | 200 | 200 | panel_ts |

7 MHz（`TSSPEED=1`、1 フレーム約 143 400 ティック）では仕事は同じ命令：橋 80 から `-stress` で平均約 47 600、最大約 66 400、遅れなし。3.5 MHz（`TSSPEED=0`、1 フレーム約 71 700）では bot 1 が約 28 000 / 約 43 100、開始から `-stress` が約 27 200 / 約 42 500、3 000 フレーム中遅れなし。橋 80 から `-stress` は約 47 200 / 約 65 800（6 000 フレーム）、こちらも遅れなし。

（`prof.py` はアドレスの下で最も近いグローバルラベルをルーチン名にします。$4000 未満のアドレスは INIT_PAGE での
起動処理なので除外してください。）

## コード実行中のメモリ

16K の窓とその中のページ（ボードの 16K ページ）：

| 窓 | アドレス | 通常 | 切り替える者 |
|---|---|---|---|
| 0 | $0000–$3FFF | 1（`ATARI_PAGE`）：元のアドレスに置いた Atari の RAM | 起動時：3（`INIT_PAGE`：`sprite_pics.asm`、`gs_load.asm`、`load_rom.asm` がそこで動く） |
| 1 | $4000–$7FFF | 5（`WORK_PAGE`）：$4000 は空き（`SPANS`：起動時の load_rom のセクターバッファー）、$6000 からバッファー（`ov_exp2/4`、`eg_*`、`bg_*`、`edge_lo/hi`、`edge2_*`、`rnd_tab`）、$7D00 から OS のフォント | `render_line`：川の画像の 1 ページ（32–47）。`panel_draw`：タイルマップ（7）。起動時はさらにタイル（8）とスプライトの画像（24–31）。必ず 5 に戻す |
| 2 | $8000–$BFFF | 2（`CODE_PAGE`）：コードが約 $9C35 まで、カートリッジが $A000 | — |
| 3 | $C000–$FFFF | 6（`HIGH_PAGE`）：コードが約 $DFF5 まで、次に $E000 から FM ウィンドウ（`CRAM_SHADOW`：CRAM $E000–$E1FF、SFILE $E200–$E3FF。書き込みはその下の RAM にも行く）、テーブルと変数が約 $F59A、その後に `spans.asm`（$E000 より下にはもうコードの余地がない） まで、スタック、$FE00 から IM 2 のベクター | — |

画像：川はページ 32 から（`VID_PAGE`、16 ページ：512 行 × 512 バイト、各行 320 点が見える）、タイルマップ（両方の層）はページ 7、タイルのドット（層 0 のものとパネルの文字）はページ 8 から、スプライトの 512×512 点はページ 24–31（`SGPAGE`）、Covox での `pk_channel` の商はページ 48–79（`DIV_PAGE`）。INIT_PAGE のコードは約 $0D68 で終わり、ワークページのバッファーは $7600 で終わる。FM ウィンドウはずっとオン：$E000–$E3FF はほかの何にも使えず、$E400–$E4FF はそのレジスター（`palette_lo` はそこにあり、読むだけ）。

## 1 フレーム

`main_frame`（river_raid.asm）、毎フレーム：

1. このフレームの画面に映るもの（`scroll`、岸の縁と水の色、プレイヤー）を記録、`read_input`。
2. 通常：`prepare` → `display` → `build_sprites` → `main_loop` → `vbi`。リセット中（`busy`）：`display` → `build_sprites` → `clear_layer2_page` →（最後のフレームで `finish_reset`）→ `vbi`。
3. `wait_frame`：フレーム割り込み（`frame_flag`）が来るまで HALT。パネルの下の `FRAME_LINE` で来る。
4. `apply`：作ったものすべてが有効になる（スクロール、サウンド、色、SFILE、次のフレームの割り込みイベント）。
5. `panel_draw`：変わったパネルの文字とスクロールテキストの新しい文字を、`apply` の直後にタイル層 1 のマップへ：マップは表示中のもので、フレーム INT はパネルのすぐ上で来るので、ビームが来る前に書く必要がある（3.5 MHz では先に作る Covox のサンプルのせいでビームが先に来た）。
6. `snd_frame`：いま表示しているフレームの音。Next の `pokey_frame` が `apply` の直後に動くのと同じ：AY の純音をすぐ出力；Covox ではそのサンプルも（`cvx_frame`）；カードは `apply` がレジスターを送ると自分で作る。

画像が描かれる間、割り込みは `apply` が設定したリスト（`ev_panel`）のイベントで 2 回来る：スクロールテキストの行で EV_T1X（タイル層 1 の X、T1XOFFS）、次にパネルの下でフレームの割り込み（EV_END）。それぞれ前の行の右ボーダーで来て（HSINT = 208）、T1XOFFS は次の次の行から使われるので、どの CPU 速度でも、仕事がどこにあっても、スクロールテキストは正しい位置にある。パネルにほかの割り込みはいらない：タイル層 1 の Y は変わらず、X はフレームの上からパネルのもの（`river_regs`）。岸の色もいらない：各ラインのドットは唯一のパレットのその色のエントリにある。

### 1 フレームの中の音と INT

フレームの共通の順序は [../CODE.ja.md](../CODE.ja.md) の「1 フレームの中の順序」。TS-Conf 独自の部分：

- フレームのコードの上で常に、イベントの INT が来る：スクロール文字の行（EV_T1X）、次にパネルの下でフレームの INT（EV_END）。Covox ではさらに `line_int`：1 フレームに約 320 回、リングから次のサンプルを出す（3.5 MHz では停止）。
- `apply`（`wait_frame` の直後）：`river_regs`（フレームのスクロールと色）、`panel_frame`（パネルの数字、スクロール文字）、`sfile_put`（DMA でスプライトを SFILE へ）；General Sound ではさらに `snd_out`（カードのレジスタ）。
- `panel_draw`：変わった文字を表示中のマップへ、ビームが来る前に。
- `snd_frame`。General Sound では AY のトーンだけ。Covox では `cvx_frame` → `pokey_frame`：POKEY の各チャンネル（`pk_channel`、次に `pk_noise` か `pk_g4`）が変化点をリングへ；AY のトーンを計算する（`ay_frame`）間に DMA がリングの一部をクリア；`snd_sum` が変化点をレベルに変える。

---

## 共有ファイル（`src/`）

ゲームのコード、両機種で 1 つのファイル；違いは `ifdef NEXTBUILD`（Next）か `ifndef NEXTBUILD` の下：

- `river_gen.asm`、`panel.asm`、`display.asm`、`display_simple.asm`、`display_hits.asm`、`dh_pf.asm`、`spans.asm`、`vars.inc`、`font.inc`、`random.inc`、`poly.inc`：両方で同じ。
- `game.asm`：`tm_colour` はここでは BORDER に書く（CRAM のエントリ：`TM_*` はグループ 11 の 2 以降の空きエントリで、色は `tm_cram` が設定）、`TM_COLOUR` は T がオンの間だけそれを呼ぶ；`push_line` は `scroll` を 512 ライン（9 ビット）のリングで進め、画面の `scroll + RIVER_TOP` 行に描く。
- `play.asm`：`clear_layer2_page` は機種ごとに独自（ここでは river_raid.asm、DMA）；ここの `read_input` には CAPS + 1（60 Hz なし）、CAPS + 2（サウンドオフ）、2 つ目の Kempston、メガドライブのパッドがない；その CAPS + 3 は 3 つの速さ（14、7、3.5 MHz）を順に切り替え、Covox のときも同じ（`cpu_spd`：3.5 では `cvx_frame` がサンプルを作らず、すべての音を最初の AY で）。
- `sound.asm`：ここでは `sound_driver` と `sound_random` だけ；Next の `pokey_frame` と DMA は `ifdef NEXTBUILD` の下。
- `sound_pulses.asm`、`sound_handlers.asm`、`pokey_ring.asm`：別のプロセッサでの POKEY のサンプル：General Sound のプログラム（`src/tsconf/gs/gs_pokey.asm`、`-DGSBUILD`）と Covox のサウンド（`sound_covox.asm`）がどちらも `pokey_ring.asm` を取り込む；`mul` なし（加算）、17 ビットカウンタのポインタはカード上では $C0 で（その 16K は $C000）、それ以外では $0000 で折り返す。
- `display_objs.asm`、`render.asm`、`sprites.asm`、`load_rom.asm`、`unpack.asm`、`river_raid.asm`：機種ごとに独自（ここでは `src/tsconf/`、下記）、同じ仕事をするところは Next の名前；`ds_obj` はスロットの SFILE エントリ 1 つ（`spr_obj`）を `obj_pic` から書く（Next のものはスロットの 2 つのスプライト）。
- `vars_shared.asm`、`macros.inc`、`tables.inc`、`checks.asm`、`lz_unpack.asm`、`lr_msg.asm`、`dh_tables.asm`、`game_frame.asm`、`pics.asm`、`vars_pics.asm`、`pl_sprites.asm`、`line_bank.asm`、`char_sets.asm`、`ds_obj.inc`、`pokey_make.asm`、`snd_sum.asm`、`pokey_ch.inc`：Next と TS-Conf（一部は Pentagon も）が同じように書いていた部分、1 つのことに 1 ファイル、ここでは空きのあるどのページにでも（[../CODE.ja.md](../CODE.ja.md)、*移植版が共有するマシン側のコード*）。

共有ルーチンは [../CODE.ja.md](../CODE.ja.md) で説明している；ここでのコストは上の表にある。

## river_raid.asm：フレーム、起動、割り込み、色

メインファイル：ボードのポート、メモリ、ページ、`include`、フレーム、割り込み、`apply`、川のパレット、変数と
バッファ。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `start` | ロード時 | 14 MHz とキャッシュ（SYSCONFIG $06）、ウィンドウ 0 を RAM に（MEMCONFIG $0E）、ページ、`screen_black`、`load_rom`（SPG ビルド）、`init_tables`、`init_video`、スプライトの画像（`obj_pics`、`pl_pics`、`panel_pics`、`deco_pics`）、`gs_load`、次にウィンドウ 0 に Atari の RAM、`panel_init`、`ay_off`、`ay_tables`、RANDOM の種、IM 2（ベクターは $FE00）、`restart`。 | 1 回 |
| `restart` | `start` | `tv_setup`、画像を消す（両半分を DMA で、完了を待つ）、フレーム割り込みを `FRAME_LINE` に、`deco_clear`、`start_attract`、パネルを全部描き、`main_frame` に落ちる。 | 1 回 |
| `main_frame` | 毎フレーム | *1 フレーム* を参照。 | 630 / 630 |
| `wait_frame` | `main_frame` | 次のフレーム割り込みまで HALT（先に `frame_flag` をクリア：処理中に来たものは `apply` には遅すぎる。HALT の直前に来たものは判定へ戻す、`irq.frame`）：待ちであって仕事ではない。 | — |
| `irq` | 割り込み | `ev_ptr` のイベント：EV_T1X は T1XOFFS（スクロールテキストの X）、フレームのもの（EV_END）は `frame_flag`。フレームのイベントでは apply のレジスターとイベントも戻す（`river_regs`、`ap_pal`、`ap_list` からの `ev_go`）：遅れたフレームは前のフレームをもう一度見せる。各イベントのレコードには次のイベントの VSINT 行がある。EV_T1X はまず自分のポートを書き（次の次の行にラッチ：3.5 MHz でちょうど間に合う）、次に VSINT、pop の前に EI。3.5 MHz（1 行 224 ティック）でも何も失われず遅れない。1 フレームに 2 回。 | 800 / 800 |
| `vsint_set` | `irq`、`apply`、`restart` | VSINT = HL（9 ビット）。 | 140 / 140 |
| `apply` | `wait_frame` の後 | GYOFFS = `show_scroll`、タイル層 1 の X はパネルのもの（`river_regs`）；`snd_out`（カードのフレーム）；`panel_frame`（スクロールテキストの X を `ev_panel` に）；砲弾と飛行機の色を CRAM へ；`sfile_put`；PALSEL `PAL_RIVER` でその 2 番と 3 番にこのフレームの縁と水（装飾のもの、`DECO_PAL` にも）、またはリセット後に画像を消している間（その 2 フレーム目から）や色がオフの間（`show_bank` が 0）は `PAL_BLACK`；割り込みを `ev_panel` の最初のイベントに設定（前後に DI）。 | 1 000 / 1 000 |
| `sfile_put` | `apply` | SFILE のエントリはいつも同じ（`spr_list`、*sprites.asm* を参照）。DMA がそれを全部コピーする（DMACTRL $85、RAM から SFILE、1 回のバースト。CPU は設定するだけ）。DMA が使用中の間（リセット時の消去）は CPU が $E200 の FM ウィンドウ経由でコピーする。 | 300 / 300 |
| `clear_layer2_page` | `busy` 中の `main_frame`、`restart` | 1 フレームに川の画像の半分（256 行 × 160 バイト、4 ページ）を DMA の塗りつぶしで（DMACTRL $14、`dma_zero` から 80 ワード × 256 行）。リセットの最初のフレームは何もしない（`l2_wait`）。DMA が使用中なら何もしない。プロセッサは設定するだけ（約 150 サイクル）。 | |
| `dma_wait` | `restart`、`init_video` | DMA が空くまで（DMACTRL ビット 7）。 | |
| `init_tables` | `start` | Next と同じ（`ov_exp2/4`、`edge_lo/hi`、`edge2_*`、`dh_init`）。 | 1 回 |
| `init_video` | `start` | 川のモード（VPAGE 32、VCONFIG $81、PALSEL 0）；タイルマップ（ページ 7：層 0 の 0–23 行はタイル 1 の黒、184 行はタイル 3（灰色の上に黒い線）、185–223 行はタイル 2 の灰色、224–239 行は黒、川の行はなし）とそのタイルのドット（ページ 8）；T1YOFFS 6、T1XOFFS はパネルのもの；スプライトの 128K を DMA で消す；TSCONFIG $E0（タイル層 0 と 1 とスプライトをオン）；FM ウィンドウをずっとオン、CRAM と SFILE をゼロに；`bank_init`；戦車の色；HSINT、フレーム割り込みだけ（INTMASK 1）。 | 1 回 |
| `screen_black` | `start` の最初 | TSCONFIG 0、BORDER 0、FM 窓経由で CRAM と SFILE の 1K 全部をゼロに：Wild Commander がどのモードを残していても黒に（ページ 5 にある ZX の画面がちょうど起動時のバッファの場所）。 | 一度 |
| `tv_setup` | `restart` | PAL のみ：`init_line_tables`、RANDOM の PAL 列、`rnd_tables`。 | |
| `test_ghost` | テストビルド | tscheck の TSGHOST、Next と同じ。 | |


## render.asm：画像への 1 行

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `render_line` | `line_done` | まず `line_bank`。ラインの色クロック 20–179 を画像の行 HL（0–511）へ：ページ `VID_PAGE` + 行 / 64 をウィンドウ 1 に、行は $4000 + (行 & 63) × 256。ラインの数（`span_top` の `eg_*`、`bg_*`、`draw_line` が書いたもの、`rl_n` にコピー）で：ライン全体を岸の値で（その色のエントリ。点滅するラインでは縁のもの）、次にその上に水の隙間、どちらも DMA の塗りつぶし（DMACTRL $04、`rl_word` から、ワード単位：両側に 1 バイト余分に出た分は縁の下になる）；次に CPU で縁（各水の隙間の両側に 4 点ずつ）と小さな島の内側。装飾はスプライト。DMA が使用中なら（リセット時の消去、SFILE）まず待つ。最後に WORK_PAGE に戻す。 | 1 600 / 3 800 |
| `line_bank` | `render_line` | C++ 移植の `lineBankColour`、変わりうるときだけ計算：橋の道路を過ぎたら（`road_row` $7F）何もしない；その次のライン（`road_row` $7E）で新しい緑（`bank_colour`）を一度；道路の行では $B4E5 の表からその色；道路の前（`road_row` が負）は `bank_colour`。前のライン（`rl_colour`）と違う色なら：そのエントリ（`bank_cols` での位置により 1 か 9–15）を両ニブルにして `rl_sub` へ。`road_row` は橋が置かれたとき（`place_object`）か戻されたとき（`restore_checkpoint`：$4A + 高さ − $5E）に $FF にされ、`scroll_objects` で橋の高さまで 1 行ずつ進む。 | 50 / 90 |
| `bank_init` | `init_video` | 岸の色、それぞれ 1 回：$D2、$D6、次に道路の 20 行の色（`bank_cols`、`bank_n`、最大 8）。グループ 0 でのその CRAM エントリ：1、次に 9–15（`cram_set`）。 | 1 回 |

## sprites.asm：川のスプライト

TS-Conf のスプライトには拡大がないので、各画像を幅 16、32、64 点の 3 通りで持つ（Atari の 1 ピクセルは 2 点。player はサイズ ×1、×2、×4 で 8 ピクセル）。物体は最大 24 行の 1 スプライト（Next はスロットごとに 2 つ）。パレット：物体 14 と 15（`OBJ_PAL_A`、`OBJ_PAL_B`、行の色は 1–15 番に）、砲弾とミサイル 8、戦車 9、飛行機と弾 10、装飾 13（`DECO_PAL`：1 黒、2 縁、3 水）。SFILE のエントリ（各 6 バイト：Y と YS と ACT、X と XS と反転ビット、タイルとパレット）はいつも同じで、`spr_list` にある：装飾（`spr_deco`、各 2 つ、`DECO_MAX` 6）、スロットごとの物体（`spr_obj`、`ds_obj` が書く）、飛行機、その弾、戦車、ヘリのミサイル、砲弾（`spr_pl`）、終わりのエントリ、次にパネルの針とロゴ（`spr_s1`）。隠れているものは ACT がオフ。`apply` が全部コピーする。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | `deco_frame`；player のエントリをオフにし、次に飛行機、その弾、戦車、ヘリのミサイル、砲弾（`drawRiver` が描く順）を `pl_pattern` + `pl_sprite` で。リセット中は何もしない：エントリはそのまま残る。 | 900 / 1 000 |
| `obj_off` | `display`（その最初） | 物体のエントリの ACT をオフ（描かれたものは `ds_obj` がオンにする）。 | 400 / 400 |
| `deco_add` | `dl_deco`（装飾の最初の行） | 次の 2 つのエントリ（6 つ全部使用中なら最も古いもののもの）が新しい装飾のものになる：その画像を幅で `deco_pic` から（64 点、次に残り。なければ 2 つ目はオフ）、X はそのバイトから、Y はラインの上の最上行の位置から、前のフレームが見せたスクロールを引いたもの。 | ~20 |
| `deco_frame` | `build_sprites` | 各装飾の Y を前のフレームから川が動いた行数だけ進める（`deco_scroll`、9 ビット：川の上ではタイル層 0 の下にある）、両方のエントリ；最も古いものは全部が川の下に出たら（Y 184 以上）外す。 | 600 / 800 |
| `deco_clear` | `restart`、リセットの終わり | 装飾なし（画像と一緒に消えた）。 | |
| `pl_pattern`、`pl_sprite` | `build_sprites` | テーブルからそのフレームの画像（$FF：なし）。幅 16 点のスプライトを D 行目（川より下ならなし）、位置 E、パレット C で。 | スプライトあたり約 100 |
| `cram_set` | 起動時、`init_video` | CRAM エントリ A × 16 + B = Atari の色 E（`palette_lo`）。 | |

## sprite_pics.asm（INIT_PAGE、起動時）：スプライトの画像

512×512 点の画像メモリ（SGPAGE、1 点 4 ビット、1 行 256 バイト）に窓 1 経由で。画像のタイルは 8×8 で、番号は
(行 / 8) × 64 + x / 8。

| ルーチン | 呼び出し | 何をどうする |
|---|---|---|
| `gfx_alloc` | `pic_set`、`pl_pics`、`panel_pics`、`deco_pics` | 幅 BC 点、A 行（8 の倍数）の画像の場所：入る間は行に沿って、次に次の行（`gfx_cx`、`gfx_cy`、`gfx_rh`）。 |
| `gfx_tile` | | 点のタイル番号。 |
| `gfx_row` | | 画像の C 行目：バイト D の点（ビット 7 から）を色 E で 3 通りの幅（1 ビット 2、4、8 点）、または最初のものだけ（B 1）。 |
| `obj_pics` | `start` | Next の `obj_pics` と同じ：タイプ 7–15 について、とりうる種類（自分のもの、`ROM_NEXT_KIND` のうち $0C 未満、爆発のもの）、それぞれ反転も、DLI が描くとおり高さ + 1 行；各画像を 3 つの幅で 1 回ずつ；ドットの値は行の色のパレット 14 か 15 での位置（新しいとき作る：`cram_set`）；`ds_obj` のための `obj_pic`（種類 + 16 で反転、とタイプで：画像、ビット 7 がパレット）。 |
| `obj_lookup` | `obj_pics` | すでに作った画像を、最上行の形のバイト（$B900 + E）と色のバイト（$B700 + D）で：`obj_head`（形のバイトで）、次に `obj_e` のそのチェーン。 |
| `pic_set` | `obj_pics` | 画像 `op_p` の 3 つのタイル（gfx_x、+ 16、+ 48）とその YS。 |
| `pl_pics` | `start` | 飛行機の 10 フレーム、戦車の 8、砲弾の 7（ROM のポインタテーブルから、`prepare` がコピーする通りに）、弾とヘリのミサイル：幅 16 点、色 1。アドレスごとに 1 画像、空のフレームは $FF。 |
| `panel_pics` | `start` | 針（ミサイル 1：2 カラークロック、10 行）とロゴ：64 点の player 3（データ $FC）、行ごとに 1 クロックずつ左へずれる player 2（データ $FF）（32 点に 7 行）。 |
| `deco_pics` | `start` | 装飾の画像、描かれる幅（3、4、5、6、8、10 バイト）ごとに 1 回：その行は ROM のビットマップから、1 画像最大 64 点（10 バイト：64 + 16）；岸のドットはなし（下に岸の色）、背景のものは 1（黒）、縁は 2、水は 3（`DECO_PAL`）；`deco_pic` は幅で引く。 |

## panel_ts.asm：パネルとスクロールテキスト

文字はタイル層 1：各 8×8 の文字は 2 タイル（Atari の 1 ピクセルは 2 点）、起動時に一度だけ描く。ゲームはマップだけを書く、Atari の文字モードのように：文字のコード、その色ビット（7–6）がタイルのパレット（CRAM グループ 4–7：パネルの PF0–PF3、スクロールテキストはグループ 4）。Y は変わらない（T1YOFFS 6）：パネルの 2 行目と 3 行目はタイルの格子に乗り、1 行目（タイル内で 4 点下）とスクロールテキスト（1 点下）はその分下に描いたタイルを持ち、それぞれマップの 2 行。X はフレームの上からパネルのもの（8）、スクロールテキストの行からはその X（EV_T1X）。その下にタイル層 0：185–223 行は灰色、それ以外は黒、そこで川のスプライト（S0）も隠す。針とロゴはその上のスプライト（S1）。スクロールテキストはマップの 512 点にわたる 32 文字のリング。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `panel_init` | `start` | Atari の 2 つの文字セットを、ゲームがそれを作る RAM の場所へ（A0FB–A143：スクロールテキストのものは $0600、パネルのものは $0800）；色（CRAM：文字のグループ 4–7、針の色、$B48D からのロゴの各行、タイルの黒と灰色）；文字のタイル（`pt_set`：パネルのものは格子上と 4 点下、スクロールテキストのものは 1 点下）；全部を最初のフレームで書くよう印を付ける。 | 1 回 |
| `panel_frame` | `apply` | スクロールテキストの X（`pf_gx` = 16 TEXT_LO + 38 − 2 FINE_SCROLL、9 ビット）を割り込みの EV_T1X 用に；針（missile 1、燃料 / 8 + $5C）とロゴの 2 スプライトを `spr_s1` へ（`.spr`）。 | 1 600 / 1 600 |
| `pf_colours` | `panel_frame` | このフレームのパネルの色（`panel_colours`、src/panel_colours.asm）：CRAM グループ 4-6 の色 1：PF0 $1E、PF1 $8E（点滅中はプレイヤーの色をパネルの灰色 $06）、PF2 $1E（印のついたプレイヤー 2 は $8E）。 | |
| `pal_switch` | `main_frame`（C、V：`pal_toggle`） | pal_switch.asm、作業ページのフォントの前の空きに：パレット `pal_sel` を `pal_tables`（起動ページ）から DMA で `palette_lo` へ（RAM から RAM、256 ワードを 1 回で）、そのあと起動時にそこから設定した CRAM の項目（`.list`：パネル、戦車のもの；ロゴの各行、`op_bankc` による物体、`bank_cols` による岸）。 | 1 回 |
| `panel_draw` | `apply` の後 | マップへ（ページ 7 をウィンドウ 1 に）：`panel_put` が並べた文字（`pf_dirty`、コピー後は 60 個全部）を `panel_frame.char` で（1 文字 2 エントリ、1 行目はその 2 段）；スクロールテキスト：TEXT_LO が 1 進んだらその 24 先の文字、跳んだら 25 個全部（`panel_frame.text`：文字 t をリングの t mod 32 列に）。 | 200 / 200 |
| `pt_set` | `panel_init` | 128 タイル（セットの 64 文字、それぞれ左右の半分）をタイルのページにタイル行から、グリフの行を C だけずらして（0–7 の外は空）、立っているドットを色 B で。 | 1 回 |

## sound.asm、sound_gs.asm、gs_load.asm と src/tsconf/gs/：General Sound での音

Next の `pokey_frame`（サンプル、パルス、17 ビットカウンタ）はカード自身の 12 MHz の Z80 で動きます。メイン
プロセッサは 1 フレームに一度 POKEY のレジスタを送ります。純音はカードの有無にかかわらず AY が鳴らす（`sound_ay.asm`）。

| ルーチン | 呼び出し | 何をどうする | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | 元のドライバ（Next と同じ）。 | 840 / 1 000 |
| `snd_frame` | `main_frame`、`apply` と `panel_draw` の後 | `ay_frame`（AY の純音；カードはサンプルを自分で作る）；Covox のとき（`cv_on`）は `cvx_frame`。 | |
| `snd_out` | `apply` | カードがあれば `gs_send`；なければ何もしない。 | |
| `ay_frame` | `snd_frame`、`cvx_frame` | `src/ay_tones.asm`（[../CODE.ja.md](../CODE.ja.md)）：POKEY のチャンネル 1 は 2 番目のチップの A、2 はその B、3 は 1 番目の B、4 はその C；すぐ出力（`ay_done`：`ay_out`）。 | 600 / 800 |
| `ay_out` | `ay_frame` | `sound_ay.asm`：4 チャンネルが使う 14 個のレジスターを `ay_regs` から：2 番目のチップの 0–3、7–9、1 番目の 2–5、7、9、10（最後に 1 番目を選択）。 | 1 300 / 1 300 |
| `gs_send` | `snd_out` | ポート $BB にコマンド `GS_FRAME`（$A5）、次に AUDF1–4 と AUDC1–4 を $B3 へ。それぞれカードが前のものを読んでから（`gs_wait_c`：$BB のビット 0 がクリア、`gs_wait_d`：ビット 7）。タイムアウト（約 0.2 秒）でカードを諦め（`gs_on` 0）、以後は音なし。時間の大半はカード待ち。 | 2 400 / 2 400 |
| `gs_load` | `start`（INIT_PAGE） | コマンド $F0（ファームウェアの状態）：応答がなければカードなし。`GS_READY`（$5A）なら前回の実行のプログラムが残っているのでそのまま使う。そうでなければファームウェア経由で：#12 でページ 2 を $8000 に、#18 でアドレス、#19/#1B でプログラムのバイト（`gs_prog`：incbin した `build/gs_pokey.bin`）、#13 で `GS_ORG`（$8400）へジャンプ、そして `GS_READY` を待つ（プログラムはまずテーブルを作る）。`gs_on` = 1。 | 一度 |

カードのプログラム、`src/tsconf/gs/gs_pokey.asm`（別に `build/gs_pokey.bin` へビルド；その POKEY 部分は `src/pokey_ring.asm` で、Covox のときはメイン CPU も同じものを動かす）：

| ルーチン | 何をどうする |
|---|---|
| `gs_start` | IM 2（全ベクタを `INT_AT` $4141 へ、ハンドラをそこへコピー）、変数をゼロに、$6000–$63FF の各バイトを自身の値に（$6000 + 256 (n − 1) + v を読むと v が DAC n にラッチされる）、4 つの音量を 63 に。`poly_make`、`tables_make`、リングを無音に、`GS_READY` を出力。 |
| `main` | コマンドを待つ：$F4（`GS_RESET`）は DI、IM 1、JP 0（ファームウェアへ戻る）。$F0（`GS_STATE`）は `GS_READY` で応答。それ以外は 8 データバイトを `pokey_audf`/`pokey_audc` へ読んで `pokey_frame`。 |
| `gs_int` | カードの割り込み、毎秒 37 500 回：DDA（`DDA_STEP` 108/256）が毎秒 15 820 回リングからサンプルを取り、4 つの DAC すべてにラッチする（$6000、$6100、$6200、$6300 + レベルから `ld a,(hl)`）：1 と 2 は左、3 と 4 は右、片側はその 2 つの和。Covox の `line_int` と同じく：DDA の端数（`.f`）とリングの位置（`.p`、`SND_RP` = `gs_int.p` + 1）は LD のオペランド、AF と HL だけ；256 サンプルに 1 回（`.page`）リングの次のページとリース（最後のレジスターから `LEASE_PAGES` ページ、その後 `jr` を止める：無音）。 |
| `poly_make` | POKEY の 17 ビットカウンタのビットを $C000–$FFFF（16K）へ。漸化式 q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) と初期値から作る。Next も同じように作る（`poly_make`）。 |
| `tables_make` | `snd_tables`、`snd_mod15/31`、`g4_tab`（Next の `sound_init7` と同じ）。 |
| `pokey_frame`、`snd_fill`、`snd_sum` | Next のものから AY と zxnDMA を除き、音量 1 段 4（8 ではない）（最大 60 × 4 = 240：8 では爆発が重なると 4 チャンネルが 255 を超えて折り返し、シューという音）、片側 2 つの DAC で同じ大きさ；純音は常に除く（ZX の AY が鳴らす）。また：サンプルは INT の位置（`SND_RP`）より `SND_LEAD`（640、2 フレーム）先まで、最大 `SND_CAP`。`SND_SKIP`（Covox：480）があると、それより多く欲しいフレーム（遅れたフレーム）は `SND_FRAME`（320）個作り、その前を最後のレベルで；`SND_DMA`（Covox）があると埋めはインクルードする側の `snd_dma_fill`（`fill_ring`）で、終わりを待たない：その間に `SND_WHILE`（AY の純音）、それから `dma_wait`；サンプル数は 1 フレーム偶数；カードでは両方 0。 |
| `src/sound_pulses.asm`、`src/sound_handlers.asm` | Next のもの、`pokey_ring.asm` 経由：17 ビットカウンタのポインタはここでは $C0 で折り返し（その 16K は $C000、`GSBUILD`）、`mul` なし。 |

そのメモリ：$4000 ベクタ、$4141 ハンドラ、$4200 から変数、$4300 に `snd_tables`、$4400/$4500 に
`snd_mod15/31`、$4800 で終わる `g4_tab`、$6000 の下にスタック。ページ 2 を $8000 に：リング $8000–$83FF、$8400
からプログラム。$C000 に 17 ビットカウンタのビット。

## sound_covox.asm：カードがないときの Covox のサウンド

起動時にカードが見つからないとき、General Sound の仕事をメイン CPU がする：1 フレームに 1 回 `pokey_frame`（`src/pokey_ring.asm`）でリングに書き、ライン INT が鳴らす。

| ルーチン | 呼び出し元 | 内容と方法 |
|---|---|---|
| `covox_init` | `start`、`gs_load` がカードを見つけなかったとき | ページ 4 を $0000 に：`poly_make`（17 ビットカウンタの 16K）、`tables_make`（`snd_tables`、`snd_mod15/31`、`g4_tab` はページ 5）；リング（$F800–$FBFF）とチャンネルを無音に；`snd_w` と割り込みの位置をリングの先頭に；`cv_on` を 1 に。 |
| `div_make` | `covox_init` | `pk_channel` の商 D / P を、すべての被除数 0–1919（最大 4 × `SND_SKIP` サンプルから最初のパルスのクロック 0–255 を引いたもの）とすべての周期 6–255（AUDF 5–254）について：ページ 48 + P / 8（`DIV_PAGE`）をウィンドウ 1 に、$4000 + (P & 7) × $800 + D に商の下位バイト（ビット 8 は D の上位バイトが P 以上かで、読むときに求める）。INT を止めて PUSH で上から下へ書く：各商の P バイトの並びを PUSH 1 回に 2 バイトずつ（14 MHz で約 0.34 秒）。 | |
| `line_int` | ライン INT（ベクタ $FD）、毎ライン | リングのサンプルをポート $FB へ（`ld a,(nn)`：そのオペランドが `SND_RP`）；DDA（`DDA_STEP` 256 回中 253 回）のキャリーで位置を進める（`adc a,0`、ジャンプなし）：オペランドの下位バイト、上位は 256 回に 1 回、`and $FB` で 1K のリングを回る。約 145 クロック、1 フレーム 320 回。 |
| `cvx_frame` | `snd_frame`（`cv_on` のとき） | 3.5 MHz（`cpu_spd` が 0）では `ay_frame35`、最初の 1 回でライン INT を止める（INTMASK 1、`cv_live` 0）；そこから戻るときはまず `ay_leave35`、`cvx_start`。それ以外はページ 4 を $0000 に、`pokey_frame`（`snd_w` から、INT より `SND_LEAD`（640）先まで；純音は除く）、Atari のページを戻す。 |
| `ay_frame35`、`ay_leave35` | `cvx_frame` | 3.5 MHz で Pentagon の音を最初の AY で（モジュール `pn` の `src/ay_one.asm`、`src/sound_ay_noise.asm`：[../CODE.ja.md](../CODE.ja.md)）：入るとき `ay_off`、ノイズの周期 31、`pn.ay_resend`；次に `pn.ay_frame`。出るとき `ay_off`。 |
| `cvx_start` | `restart`、`cvx_frame` | フレーム INT の直後に：リング、`snd_w`、`SND_RP`、DDA を最初からにし、`cv_live` 1、INTMASK 3（ライン INT も）：起動の長さにかかわらずサンプルとフレームの位置関係は同じ。 | |
| `snd_dma_fill` | `pokey_frame`（その `fill_ring`、`SND_DMA`） | DMA のフィル（モード $04、そのワード `cv_word`）でリングの HL（偶数）から DE バイトを A で埋める：1 回のバースト、リングの端をまたぐときは 2 回（最大 256 ワード：`SND_SKIP` で 1 フレームをその下に保つ）；DMA は前に待ち、後には待たない：その間に `pokey_frame` が AY の純音を作り（`SND_WHILE`）、それから待つ。各フレームの区間を 0 に：`snd_fill` のループ（1 バイト約 49）より 1 フレーム約 17 000 クロック少ない。 |

`restart` は INTMASK 1（フレーム INT）を設定する；`cv_on` なら次のフレーム INT の後（`wait_frame`）に`cvx_start`；ベクタテーブルの $FD には常に `line_int`。`read_input` の CAPS + 3 は Covox でも 14、7、3.5 MHz を順に切り替える：3.5 ではライン INT だけでフレームの約 60% を取るので、そこでは `cvx_frame` がそれを止め、代わりにすべての音を最初の AY で鳴らす。メモリ：ページ 4 は 17 ビットカウンタ（`pokey_frame` の間だけ $0000）、ページ 5 はテーブル（`g4_tab` は $6200 で終わり、`snd_tables`、`snd_mod15/31` は `rnd_tab` の後）、ページ 6 は $F800 のリングとその上のスタック（最低 400 バイト、assert で確認）。`make check` のカードなしの実行（`TSGS=0`）で照合。

## load_rom.asm（INIT_PAGE、SPG ビルド）：SD カードからカートリッジ

Wild Commander は .spg をフォルダも DOS もなしで起動するので、プログラムは Z-controller を通じて自分でカードを
読みます（ポート $77 のビット 1 が /CS、ポート $57 で双方向に 1 バイト）。セクタバッファは SPANS（起動後は空き）。

| ルーチン | 何をどうする |
|---|---|
| `load_rom` | `sd_init`、MBR の最初のパーティション（パーティションテーブルがなければカードそのもの：`lr_bpb`）、FAT ボリュームの値、ルートから `lr_search`。ファイルのクラスタを $A000 へ読む（8192 バイト）。なければ `lr_fail`：`lr_msg`（ページ 5 の ZX 画面に Atari のフォントと色でメッセージ）をキーが押されるまで表示し、もう一度 `load_rom`。 |
| `sd_init`、`sd_cmd`、`sd_read` | SPI モード（CMD0、CMD8、CMD55 + ACMD41、CMD58：SDHC のブロックアドレス、そうでなければ CMD16 512 とバイトアドレス、`lr_hc`）、512 バイトの 1 セクタ。 |
| `lr_bpb` | ブートセクタ：FAT16 か FAT32、クラスタあたりのセクタ数、FAT、ルート、データのアドレス。 |
| `lr_search`、`lr_get`、`lr_advance`、`lr_rewind` | フォルダのエントリを順に（FAT16 の固定ルートかクラスタチェーン）。先にファイル、次にフォルダ、深さ優先で 8 階層まで（`lr_save`/`lr_restore` が経路を保存）。 |
| `lr_lfn`、`lr_name`、`lr_upper` | LFN エントリ（各 13 文字）から長い名前を組み立て、大文字小文字を区別せず RIVER_RAID.ROM と比べる。そうでなければ短い名前 RIVER_~1.ROM。 |
| `lr_next`、`lr_clus_lba` | FAT からのクラスタチェーン（16 または 32 ビット）。クラスタの最初のセクタ。 |

## インクルードとツール

- `palette_ts.inc`：Atari の色 → CRAM のワード（成分あたり 5 ビット、レベル 0–24）、C++ 版の PAL の色（`make palette`：`tools/mkpalette_ts`）。
- `src/vars.inc`、`src/font.inc`、`src/random.inc`：共有。
- `src/poly.inc`：POKEY の 4 ビットと 5 ビットの系列（`src/next/tools/mkpoly`）。
- `src/tsconf/tools/mkspg.py`：2 つのブロックから SPG 1.0 ファイルを作る：ページ 3（`spg_page3.bin`、INIT_PAGE のコード）とページ 4（`spg_page4.bin`、末尾のゼロは落とす：`unpack.asm` と、`lz_pack.lua`（Next と同じ）で詰めたページ 5、2、6 の $7C00–$FFFF）。ヘッダーはページ 4 を $C000 に置いてそこの `unpack` から始め、`unpack` はページ 4 を $0000 にも置き、ウィンドウ 1–3 へ展開して `start` へ飛ぶ。
- `src/tsconf/tools/tscheck.cpp`：Xpeccy+ の TSConf コア（とその General Sound）を C++ 版と並べて毎フレーム比較。`TSGS=0`：カードなし、Covox のサンプルはメインメモリのリングから。

## コードを変える前に知っておくこと

- **共有コード**：ゲームの変更（ロジック、生成器、表示、衝突）はまず C++ 移植に入れ、次に `src/` に入れ、両移植を照合する；TS-Conf だけに必要なものはそこで `ifndef NEXTBUILD` の下か、`src/tsconf/` に入れる。TS-Conf の表示方法の変更はここに残る。
- **窓 1** は、`render_line`、`panel_draw`、起動コードが別のページをマップしている間を除いて WORK_PAGE です。どれも WORK_PAGE に戻します（バッファーがそこにある）。
- **$E000 の FM 窓**は常に開いています：$E000–$E3FF への書き込みは CRAM と SFILE へ行く（下の RAM にも行き、`apply` はそれで読み返す）。そこに他のものを置かないこと。
- **割り込みのリスト**は 1 つ（`ev_panel`）：`apply` がスクロール文字の X を書き込み、DI の下でセットする。その割り込みはその後、表示中のフレームで来る。
- **行の終わりで取り込まれるレジスター**（GYOFFS、T1XOFFS）：前の行の割り込みで設定する。割り込みは HSINT 208（右ボーダー）で来るので、3.5–14 MHz で時間がある。
- **DMA** は画像の消去（`clear_layer2_page`）、SFILE のコピー（`sfile_put`、DMA が使用中なら CPU で）、新しいラインの塗りつぶし（`render_line`、DMA を待つ）で共有する。
- **検証**：`make check`（3 000 フレーム、`FRAMES=`）、さらに bot、`-stress`、TSBRIDGE、TSSPEED=1（7 MHz）か 0（3.5：`cpu_spd` も）、TSGS=neo または 0 で、[README.ja.md](README.ja.md) の通り。変更のたびに毎フレーム：状態、行ごとの岸の色、General Sound のレジスタ、マシンの画像をピクセル単位で。
- **計測**：`TSHISTALL=ファイル`（実行全体での各命令の時間、起動・割り込み・待ちを含む）、次に `python3 src/next/tools/prof.py build/test.sym ファイル 60`；仕事の平均と最大は tscheck の最後の行にある。`TSMSHOT=k` はフレーム k からマシンの各フレームを書き出す（32 枚：遅れたフレームの 2 枚目も）；`TSBORDER=1` で T をオン；`TSSHOT=k` と `TSFULL=1` でフレーム k.. をボーダー付きで書き出す（実行の最後の画像はボーダーに 1 色しか出ない：`apply_done` で止まるため）。`TSTIME=N` はフレーム N−2..N+2 の仕事を表示。`TSVOL=1`：フレームごとの POKEY の音量の合計とカードの最高レベル（255 以下でなければならない）。`TSHISTMIN=n` と `TSHISTALL`：仕事が n ティック以上のフレームだけ（重いもの。その数を表示）。`TSHISTN=ファイル`（`TSHISTALL` と）：各命令の実行回数。`TSPAGES=1`：フレームごとの PAGE0–3 への書き込みとその出どころ。`TSTRACE=n`：フレーム n − 1 と n の各命令のクロックと PC、その間の DMA の転送（`D 開始 長さ ctrl src dst len num`）、フレームの区切り（`E`）を `TSTRACEOUT`（既定は /tmp/tstrace.txt）へ：1 フレームのタイムライン、DMA と CPU を並べて。
