# Pentagon 128 版 River Raid

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | 日本語

Pentagon 128 への移植：3.5 MHz の Z80、128K、AY 1 個、TR-DOS。独自のファイル、Makefile、ビルドは
`src/pentagon/` にあります。ゲーム本体（ロジック、表示、川の生成器、パネルの文字、サウンド
ドライバ）は ZX Spectrum Next 版と TS-Conf 版と共通の `src/` のコード（[メインページ](../README.ja.md)）
で、Pentagon のやり方で表示します：白黒で、通常の Spectrum 画面に。50 Hz：マシンのフレームです。

ディスク 1 枚、`river_raid.scl`（TR-DOS）：`RUN "RIVERRAI"`。プログラムはカートリッジを自分で
見つけます：ドライブ A または B の `RIVERRAI.D` ファイル（下記）。

作り方と分かったこと（数値付き）：[NOTES.ja.md](NOTES.ja.md)。ルーチンごとのソースコード：
[CODE.ja.md](CODE.ja.md)。全マシンでゲームがどう動くか（誰にでも）：
[docs/HOW_IT_WORKS.ja.md](../docs/HOW_IT_WORKS.ja.md)。

- 画面：画面 1 枚（A）、白黒：黒い岸、1 ドットおきの岸の縁、白い水。川は幅 240 ドット（Atari の
  160 カラークロックを 1.5 倍に：1 クロック 2 ドット、次が 1 ドット）、高さ 160 ライン；その下に
  32 ラインのパネル。ゲーム 2 フレームごとに 1 画像：毎秒 25 枚。
- 2 枚目の画面はありません：各画像は表示中の画面に、ビームの後ろで描きます（ある行はビームが
  読んだ後にだけ書き、1 フレーム後にビームが再び読む前に書き終える）。割り込みはオフ。ティアリ
  ングもちらつきもありません。
- 川：各ラインはゲームが作るときに 1 度だけ、その 30 バイトを push するコードに変換されます
  （`LD DE,nn` / `PUSH DE`、黒は `PUSH BC`）。コードは bank 3 のリングに置かれます。1 画像は
  160 ライン分のコードを、画面の 1 行に 1 つずつ実行します。
- 物体、飛行機、弾、戦車、ミサイルは川の上に OR で重ねます（ジェット機と戦車は XOR：黒い岸の上
  で白）。その画像は起動時に作られ、幅を広げて 0-7 ドット右にずらしたもの（bank 7 と 6）で、
  ラインごとに上から下へ描かれます。
- 装飾（家、道路、山）は川のラインの画像そのものに入っています。
- パネル：スコア、燃料計とその針、残機、橋。3 行の文字で、変化したときに書きます。スクロール
  テキストと虹色のロゴはありません。
- サウンド：AY の純音（起動時のビープ、エンジン、射撃、ミサイル：チップ 1 個、3 チャンネル）。
  ノイズ（爆発、川のざわめき）はありません。
- 操作：Q A O P、スペースまたは M で射撃、Enter で START、G で SELECT、H でポーズ、T でフレーム
  の処理量をボーダーに表示；Kempston ジョイスティック（ポート $1F）。

速度、Xpeccy+ の Pentagon で（毎秒のゲームフレーム、Atari の 50 中；毎秒の画像、25 中）：

| テスト | ゲーム | 画像 |
|---|---|---|
| アトラクトモード、3 000 フレーム | 48.7 | 25.0 |
| 仮想プレイヤー、最初から | 48.7 | 25.0 |
| 全速、常に射撃、最初から（`-stress`） | 48.5 | 24.9 |
| 仮想プレイヤー、橋 5 から、墜落なし、15 000 フレーム | 46.1 | 23.2 |
| 仮想プレイヤー、橋 80 から、15 000 フレーム | 45.4 | 22.8 |
| `-stress`、橋 80 から、15 000 フレーム | 44.2 | 22.2 |

1 画像の処理が 2 フレームを超えると 3 フレームかかり、その分ゲームが遅くなります。

メモリ：$4000 画面 A、変数、スタック；$6000 Atari の RAM（その $0000-$1FFF）、隙間に移植版の
テーブル；$8000 プログラム（bank 2；スプライト描画は $9E00、カートリッジは $A000、そのデータは
$B48D から使用）；$C000 にはゲーム（bank 0）、川のラインのコード（bank 3）、スプライト画像
（bank 7 と 6）。bank 1 と 4 は空きです。

以下のコマンドは `src/pentagon/` で実行します（ルートからは `make -C src/pentagon …`；ルートで
`make deps`）：

    make            build/river_raid.scl：ゲームの TR-DOS ディスクイメージ（RUN "RIVERRAI"）、
                    カートリッジなし
    make trd-rom    build/river_raid_rom.trd：同じものにあなたの ROM（RIVERRAI.D）付き：
                    あなた専用、手元に保管してください
    make check      Xpeccy+ の Pentagon でテストビルドを実行し、毎フレーム後に C++ 移植版と比較
                    （FRAMES=... フレーム数、既定 3000）、続いてあなたの ROM でディスクを起動
                    （Xpeccy+ の Pentagon ROM と TR-DOS 5.04T）

.scl は GitHub でもビルドされます（`build` ワークフロー：その成果物）。カートリッジ：
River_Raid.rom（8192 バイト）をドライブ A または B のディスクに `RIVERRAI.D` として置きます
（名前と型は大文字小文字どちらでも；`make trd-rom` がそうします）。ない場合：メッセージ（"Put the
cartridge file River_Raid.rom onto disk A or B as RIVERRAI.D"）が出て、キーを押すとドライブを
もう一度調べます。最初の画像までは画面は黒です。

`build/tools/pncheck` でも遊べます：`-bot N`（仮想プレイヤー）、`-stress`、`-start N`；
PNBRIDGE=n（毎回橋 n から）、PNGHOST=1（飛行機が墜落しない）、NXGAME=n；PNPROF、PNSLOW、
PNOVER=ファイル（時間の行き先：`tools/slow.py`、`tools/over.py`）、PNBEAM=ファイル（各画像の書き
込みとビームの比較：`tools/beam.py`）、PNLINES=ファイル、PNWAV/PNWAVCPP=ファイル（AY と C++ 移植版
の音、聞き比べ用）。`pncheck -trd ディスク ビルド フレーム数 out.ppm` でディスクを起動します。
