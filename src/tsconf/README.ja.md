# River Raid：TS-Conf 移植

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | 日本語

TS-Conf（ZX Evolution / Pentevo）への移植：独自のファイル、Makefile、ビルドはここ `src/tsconf/` にあり、ゲームそのもの（ロジック、表示、川の生成器、パネルの文字、サウンドドライバ）は ZX Spectrum Next 移植と共有する `src/` のコード（[src/next/README.ja.md](../next/README.ja.md)；両方は[メインページ](../../README.ja.md)）で、TS-Conf のやり方で表示する。50 Hz（PAL）のみ：ボードのフレーム。

2 つのビルド、どちらも Wild Commander 用（SPG 1.0）：

- `river_raid_gs.spg`：サウンドは General Sound（オリジナルのカードか NeoGS）；なければ純音を TurboSound の AY で。14、7、3.5 MHz（CAPS + 3）。
- `river_raid_covox.spg`：サウンドは Covox（ポート $FB）と AY、General Sound なし。常に 14 MHz。

両方のマシンでどう動いているか（誰にでもわかるように）：[docs/HOW_IT_WORKS.ja.md](../../docs/HOW_IT_WORKS.ja.md)。

このボードでどう作ったか、何がわかったか、数字付き：[NOTES.ja.md](NOTES.ja.md)。

ルーチンごとのソース、Next と共有するコードへの変更、2 つのマシンの違いの表：[CODE.ja.md](CODE.ja.md)。

- 川：16 色モード、320x240、画面の 1 ラインは 256 バイト（先頭 160 バイト）、512 ラインのリングをハードウェアでスクロール（GYOFFS）。川の新しいラインはその行に直接書き込み（`render.asm`）、コピーはしません。
- ラインごとの岸の色：1 つのパレット（PALSEL 0）が岸の色、つまり 2 つの緑と橋のそばの道路の色を持ちます（1 番と 9-15 番、起動時に一度だけ設定）。2 と 3 は縁と水です。新しいラインの岸の点はその色の番号で描くので（`line_bank`、計算は橋のところだけ。ラインごとに切り替えるものはない）、色はラインと一緒に動きます：変化ごとの割り込みも、画像の表示中に設定することもありません。
- 物体、飛行機、その弾、戦車、ミサイル、装飾（岸の家、道路、山）：スプライト（`sprites.asm`）。それぞれ SFILE に自分のエントリを持ち、毎フレーム書いて DMA でコピーします。画像は起動時にカートリッジの形から作り、物体は 16、32、64 ドット幅の 3 通り（スプライトはスケールできない）、装飾は 2 つのスプライト（64 ドットと残り）です。
- パネルとスクロールする文字列（`panel_ts.asm`）：行 184-239 は Next のタイルマップと同じくタイル層 1 です。各文字はタイル 2 枚で、起動時に一度だけ描きます（最初の行とスクロールする文字列は 4 ドットと 1 ドット下に描いたタイルも持つので、層の Y オフセットは変わりません）。ゲームはマップだけを書き、色のビットはタイルのパレットです。スクロールする文字列はマップの 512 ドットにわたる 32 文字のリングで、フレームの INT がその行で設定する T1XOFFS から表示します。タイル層 0 は文字の下の灰色（そこで川のスプライトを隠す）、針とロゴはその上のスプライトです。
- タイルレイヤー 0 は川の上の黒でもあります。
- 操作：Q A O P、スペースまたは M で発射、Enter で START、G で SELECT、H でポーズ、T でフレームの処理をボーダーに表示（部分ごとの色、Next と同じ）、CAPS + 3（General Sound 版） で CPU の速さ：14、7、3.5 MHz を順に。Kempston。
- サウンド：General Sound（オリジナルのカードまたは NeoGS）があれば、すべてそれで鳴らします。カード自身の Z80 が Next の DAC と同じように POKEY を鳴らします（`gs/`：Next の `pokey_frame` とそのパルス。17 ビットカウンターのビットはカードがその漸化式から自分で作ります）。モノラル（同じサンプルを 4 つのチャンネルすべてへ：1 と 2 が左、3 と 4 が右）、毎秒 15 820 サンプル（カードの割り込みは毎秒 37 500 回で、256 回中 108 回でサンプルを取ります）。起動時にファームウェア経由でプログラムをカードに入れ（`gs_load.asm`。もう一度起動すると、プログラムがまだそこにあるのを見つけます）、その後 apply が毎フレーム POKEY のレジスターを送ります（`sound_gs.asm`）。カードがない（または応答しない）場合：純音だけ（エンジン、ビープ音、発射、ボーナス、砲弾の笛の音）を TurboSound の 2 つの AY で、Next と同じように鳴らします（`sound_ay.asm`）：POKEY のチャンネル 1 と 2 は 2 つ目のチップの A と B、3 と 4 は 1 つ目のチップの B と C。Xpeccy では General Sound をオンにしてください（AY には TurboSound NedoPC も）。
- Covox 版：メイン CPU が 1 フレームに 1 回カードのコード（`../pokey_ring.asm`、カードのプログラムと同じ）を動かして $F800 のリングに書き、ボードのライン割り込みが毎ライン（1 フレーム 320 回）次のサンプルをポート $FB に出す：毎秒 15 812、AY と並んで同じ大きさに聞こえるよう 2 倍（255 で頭打ち）。純音は TurboSound の AY のまま（`sound_ay.asm`）。割り込みは 14 MHz の 1 フレームの約 20% を使うので、このビルドには CAPS + 3 がない（`sound_covox.asm`）。Xpeccy では Covox をオンにする（AY には TurboSound NedoPC も）。

14 MHz では 1 フレームの処理はアトラクトモードで平均約 30 000 クロック（最大約 43 000）、橋 80 から全速で常に射撃（-stress）で約 56 000、最大約 78 000（約 287 000 のうち）。7 MHz では橋 80 からの -stress で約 143 400 のうち約 46 000 / 約 61 000。3.5 MHz（CAPS + 3）では約 71 700 のうち約 46 000 / 約 66 000。どの速度でも遅れるフレームはありません。全スロットが埋まった状態で橋 80 から全速で飛ぶときもです。Covox 版は 14 MHz で、割り込み込み：アトラクトモードで約 72 000 / 約 92 000、橋 80 から全速で約 127 000 / 約 175 000。

メモリ（16K のウィンドウ）：$0000 は Atari の RAM（ページ 1。起動処理の間はページ 3）、$4000 はバッファ、$7D00 に OS フォント（ページ 5。`render_line` は描く間そこに画像のページを置く）、$8000 はプログラムと $A000 のカートリッジ（ページ 2）、$C000 はプログラム、バッファ、スタック（ページ 6）。川の画像はページ 32 から、タイルマップはページ 7、タイルのドットはページ 8、スプライトのものは 24 から。

これらのコマンドはここ `src/tsconf/` で実行する（トップから：`make -C src/tsconf …`；`make deps` はトップで）：

    make            build/river_raid_gs.spg と build/river_raid_covox.spg：Wild Commander 用の
                    プログラム（SPG 1.0）；River_Raid.rom は SD カード上で自分で探す（下記）
    make sna        build/river_raid.sna：ROM を入れた 128K スナップショット（../../rom/River_Raid.rom）
    make check      テストビルドを Xpeccy+ の TSConf コアで動かし、C++ 移植とフレームごとに比較：
                    状態と毎フレームの画面（FRAMES=... フレーム数、既定 3000）、General Sound
                    （Xpeccy+ のもの、ファームウェア gs105b.rom）があればカードが受け取るレジスタ；
                    2 つの .spg の展開も
    make check-covox  Covox 版のテストページを同様に、さらにそのサンプル：割り込みが取る数と同じか、
                    純音を除いた C++ 移植の POKEY と比べた音量
    make palette    palette_ts.inc を書き直す（C++ 移植の色をボードのレベルで）

`build/tools/tscheck` は自分でプレイもできます：`-bot N`（nxcheck の架空のプレイヤー）、`-stress`、`-start N`。TSBRIDGE、TSGHOST、NXGAME は nxcheck と同じ。TSSPEED=1 で 7 MHz。TSBORDER=1 で T をオン（TSFULL=1 と TSSHOT=k：ボーダー付きのフレーム）。TSGS=neo で NeoGS、TSGS=0 でカードなし（AY の純音を照合）。TSWAV=ファイル、TSWAVCPP=ファイル：カードのサンプルと、同じレートの C++ 移植の POKEY（聴くための WAV）。TSCOVOX=1 と `build/covox`：Covox 版（そのサンプル；TSWAV と TSWAVCPP もそれに使える）。

2 つの .spg は GitHub でもビルドされる（workflow `build` の成果物）。River_Raid.rom（カートリッジイメージ、8192 バイト）を SD カードのどこかに置いてください。プログラムは起動時にカードを探します（`load_rom.asm`：最初のパーティションまたはカード全体、FAT16 または FAT32、まずルート、次にそのフォルダー、8 階層まで。長い名前は大文字小文字を問わず、または短い名前 RIVER_~1.ROM）。見つからなければ画面中央にメッセージを出し、キーを押すとカードをもう一度探します。起動処理の間、画面は黒です（`screen_black`：Wild Commander がどのモードを残していても CRAM 全体を一度に黒にします。その ZX 画面はページ 5 にあり、ちょうど起動処理がバッファーを書く場所です）。

`build/tools/tscheck -spg build/river_raid_gs.spg 600 out.ppm -sd フォルダー` はホストのフォルダーを SD カードとして .spg を動かします（`-img ファイル`：カードのイメージ）。`-sna build/river_raid.sna 600 out.ppm` はスナップショットを動かします。
