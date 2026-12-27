# River Raid：TS-Conf 移植

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | 日本語

TS-Conf（ZX Evolution / Pentevo）への移植：独自のファイル、Makefile、ビルドは `src/tsconf/` にあり、ゲームそのもの（ロジック、表示、川の生成器、パネルの文字、サウンドドライバ）は ZX Spectrum Next 移植と共有する `src/` のコード（[next/README.ja.md](../next/README.ja.md)；両方は[メインページ](../README.ja.md)）で、TS-Conf のやり方で表示する。50 Hz（PAL）のみ：ボードのフレーム。

プログラムは 1 つ、`river_raid.spg`、Wild Commander 用（SPG 1.0）。純音は TurboSound の AY で；ノイズは起動時に General Sound（オリジナルのカードか NeoGS）が見つかればそれで：14、7、3.5 MHz（CAPS + 3）。なければノイズは Covox（ポート $FB）で、メイン CPU がサンプルを作る：14 か 7 MHz（3.5 MHz ではすべての音を最初の AY で、Pentagon と同じ）。

両方のマシンでどう動いているか（誰にでもわかるように）：[docs/HOW_IT_WORKS.ja.md](../docs/HOW_IT_WORKS.ja.md)。

このボードでどう作ったか、何がわかったか、数字付き：[NOTES.ja.md](NOTES.ja.md)。

ルーチンごとのソース、Next と共有するコードへの変更、2 つのマシンの違いの表：[CODE.ja.md](CODE.ja.md)。

- 川：16 色モード、320x240、画面の 1 ラインは 256 バイト（先頭 160 バイト）、512 ラインのリングをハードウェアでスクロール（GYOFFS）。川の新しいラインはその行に直接書き込み（`render.asm`）、コピーはしません。
- ラインごとの岸の色：1 つのパレット（PALSEL 0）が岸の色、つまり 2 つの緑と橋のそばの道路の色を持ちます（1 番と 9-15 番、起動時に一度だけ設定）。2 と 3 は縁と水です。新しいラインの岸の点はその色の番号で描くので（`line_bank`、計算は橋のところだけ。ラインごとに切り替えるものはない）、色はラインと一緒に動きます：変化ごとの割り込みも、画像の表示中に設定することもありません。
- 物体、飛行機、その弾、戦車、ミサイル、装飾（岸の家、道路、山）：スプライト（`sprites.asm`）。それぞれ SFILE に自分のエントリを持ち、毎フレーム書いて DMA でコピーします。画像は起動時にカートリッジの形から作り、物体は 16、32、64 ドット幅の 3 通り（スプライトはスケールできない）、装飾は 2 つのスプライト（64 ドットと残り）です。
- パネルとスクロールする文字列（`panel_ts.asm`）：行 184-239 は Next のタイルマップと同じくタイル層 1 です。各文字はタイル 2 枚で、起動時に一度だけ描きます（最初の行とスクロールする文字列は 4 ドットと 1 ドット下に描いたタイルも持つので、層の Y オフセットは変わりません）。ゲームはマップだけを書き、色のビットはタイルのパレットです。スクロールする文字列はマップの 512 ドットにわたる 32 文字のリングで、フレームの INT がその行で設定する T1XOFFS から表示します。タイル層 0 は文字の下の灰色（そこで川のスプライトを隠す）、針とロゴはその上のスプライトです。 飛行機が待っている間や川が埋まり直す間、プレイヤーの文字は Atari と同じく点滅します（その色は毎フレーム設定）。
- タイルレイヤー 0 は川の上の黒でもあります。
- 操作：Q A O P、スペースまたは M で発射、Enter で START、G で SELECT、H でポーズ、T でフレームの処理をボーダーに表示（部分ごとの色、Next と同じ）、CAPS + 3 で CPU の速さ：14、7、3.5 MHz を順に（Covox の 3.5 ではすべての音を最初の AY で）。Kempston。 C で NTSC か PAL の色、V で Altirra か atari800 の色モデル（C++ 移植版と同じ；起動時は PAL と Altirra）。
- サウンド：純音は Next と同じく TurboSound の 2 つの AY で（`sound_ay.asm`；Next と共用の AY のコード `src/ay_tones.asm`）；残り（ノイズ、爆発、ミサイル）は General Sound（オリジナルのカードか NeoGS）があればそれで：カード自身の Z80 が Next の DAC と同じように鳴らす（`src/tsconf/gs/`、Next の `pokey_frame` とそのパルス、17 ビットカウンターのビットはカードが漸化式から作る）、モノラル（同じサンプルを 4 チャンネルすべてへ：1 と 2 は左、3 と 4 は右）、1 秒 15 820 サンプル（カードの INT は 1 秒 37 500 回、256 回に 108 回取る）。起動時にカードのファームウェアを通してプログラムをカードに入れる（`gs_load.asm`；再実行するとプログラムはまだそこにある）；その後 apply が 1 フレームに 1 回 POKEY のレジスターを送り（`sound_gs.asm`）、カードはそのフレームのサンプルを INT より 2 フレーム先に作る；apply の直後に AY がフレームの純音を受け取る。カードがなければ Covox（下記）；応答しなくなったカード：音なし。Xpeccy では General Sound をオンに。
- General Sound がないとき（起動時の `covox_init`）：メイン CPU が apply の直後にカードのコード（`src/pokey_ring.asm`、カードのプログラムと同じ）を $F800 のリングへ 2 フレーム先まで走らせ、純音はカードのときと同じく AY へ；ボードのライン INT が毎ライン（1 フレーム 320 回）次のサンプルをポート $FB へ出す：1 秒 15 812 個。INT は 14 MHz のフレームの約 16%、7 MHz のフレームの約 31% を使う：どちらも間に合い、橋 80 から全速でも遅れない。3.5 MHz では約 60% になるので、そこではサンプルを止め、Pentagon と同じくすべての音を最初の AY で鳴らす：ノイズは低い音を通して（`sound_covox.asm` の `ay_frame35`、`src/ay_one.asm`、`src/sound_ay_noise.asm`）。リングはボードの DMA が埋める。Xpeccy では Covox をオンに（Xpeccy+ の Covox は AY と並べると本来の 4 分の 1 の音量だった：その issue 24、修正済み）。各チャンネルの 1 フレームのパルス数は商の表から取る（ページ 48-79、起動時に作る：約 0.3 秒）、割り算はしない。

14 MHz では 1 フレームの処理（apply から次のフレームができるまで、待ち以外のすべて）はアトラクトモードで平均約 36 500 クロック（最大約 50 300）、橋 80 から全速で撃ち続けて（-stress）約 58 800、最大約 77 900、約 287 000 のうち；7 MHz では橋 80 からの -stress で約 47 600 / 約 66 400、約 143 400 のうち；3.5 MHz（CAPS + 3）では約 47 200 / 約 65 800、約 71 700 のうち。どの速度でも遅れるフレームはありません。橋 80 から全速で枠がすべて埋まっていても同じです。Covox では、その割り込み込みで：14 MHz でアトラクトモード約 53 500 / 約 69 800、橋 80 から全速で約 101 000 / 約 131 500；7 MHz で約 101 700 / 約 135 400（約 143 400 のうち）；3.5 MHz（サンプルなし）で約 46 400 / 約 60 200。遅れはありません。

メモリ（16K のウィンドウ）：$0000 は Atari の RAM（ページ 1。起動処理の間はページ 3）、$4000 はバッファ、$7D00 に OS フォント（ページ 5。`render_line` は描く間そこに画像のページを置く）、$8000 はプログラムと $A000 のカートリッジ（ページ 2）、$C000 はプログラム、バッファ、スタック（ページ 6）。川の画像はページ 32 から、タイルマップはページ 7、タイルのドットはページ 8、スプライトのものは 24 から。

これらのコマンドは `src/tsconf/` で実行する（トップから：`make -C src/tsconf …`；`make deps` はトップで）：

    make            build/river_raid.spg：Wild Commander 用のプログラム（SPG 1.0）；River_Raid.rom
                    は SD カード上で自分で探す（下記）
    make sna        build/river_raid.sna：ROM を入れた 128K スナップショット（rom/River_Raid.rom）
    make check      テストビルドを Xpeccy+ の TSConf コアで動かし、C++ 移植とフレームごとに比較：
                    状態と毎フレームの画面（FRAMES=... フレーム数、既定 3000）；2 回：General Sound
                    あり（Xpeccy+ のもの、ファームウェア gs105b.rom：カードが受け取るレジスタ）と
                    なし（Covox：そのサンプル、割り込みが取る数と同じか、C++ 移植の POKEY と比べた
                    音量）；.spg の展開も
    make palette    palette_ts.inc, palettes_ts.inc を書き直す（C++ 移植の色をボードのレベルで）

`build/tools/tscheck` は自分でプレイもできます：`-bot N`（nxcheck の架空のプレイヤー）、`-stress`、`-start N`。TSBRIDGE、TSGHOST、NXGAME は nxcheck と同じ。TSSPEED=1 で 7 MHz、0 で 3.5。TSTRACE=n でフレーム n − 1 と n の各命令のクロックと PC、DMA の転送（1 フレームのタイムライン、TSTRACEOUT か /tmp/tstrace.txt へ）。TSBORDER=1 で T をオン（TSFULL=1 と TSSHOT=k：ボーダー付きのフレーム）。TSGS=neo で NeoGS、TSGS=0 でカードなし（Covox：そのサンプル）。TSWAV=ファイル、TSWAVCPP=ファイル：カードのサンプルと、同じレートの C++ 移植の POKEY（聴くための WAV）。

.spg は GitHub でもビルドされる（workflow `build` の成果物）。River_Raid.rom（カートリッジイメージ、8192 バイト）を SD カードのどこかに置いてください。プログラムは起動時にカードを探します（`load_rom.asm`：最初のパーティションまたはカード全体、FAT16 または FAT32、まずルート、次にそのフォルダー、8 階層まで。長い名前は大文字小文字を問わず、または短い名前 RIVER_~1.ROM）。見つからなければ画面中央にメッセージを出し、キーを押すとカードをもう一度探します。起動処理の間、画面は黒です（`screen_black`：Wild Commander がどのモードを残していても CRAM 全体を一度に黒にします。その ZX 画面はページ 5 にあり、ちょうど起動処理がバッファーを書く場所です）。

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd フォルダー` はホストのフォルダーを SD カードとして .spg を動かします（`-img ファイル`：カードのイメージ）。`-sna build/river_raid.sna 600 out.ppm` はスナップショットを動かします。
