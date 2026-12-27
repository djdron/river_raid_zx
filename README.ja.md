# River Raid：現代の ZX Spectrum へ

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | 日本語

River Raid（Activision、Atari 8 ビット、1983、作者 Carol Shaw）を今日の ZX Spectrum マシンで：**ZX Spectrum Next** と **TS-Conf**（ZX Evolution / Pentevo）、そして **Pentagon 128** と **ZX Spectrum 128K**、**48K**。どれも [djdron/river_raid](https://github.com/djdron/river_raid) の C++ 移植をもとにしています。C++ 移植はオリジナルがすべてをどう行っているかを解き明かし、オリジナルとフレームごとに照合されています。ゲームのロジックはオリジナルどおり、フレームごとに同じで、同じ RAM の同じアドレスを使います。表示はそれぞれのマシンが自分のハードウェアで行います。

学習目的の非公式なファンプロジェクトで、Activision や Microsoft とは関係ありません。ゲーム自体は含まれていません。プログラムは実行時にあなた自身のカートリッジイメージを読み込みます。

## 移植

| | [ZX Spectrum Next](next/README.ja.md) | [TS-Conf](tsconf/README.ja.md)（ZX Evolution / Pentevo） | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.ja.md) | [ZX Spectrum 48K](pentagon/README.ja.md)（進行中） |
|---|---|---|---|---|
| ファイル | `river_raid.nex`（Browser で開く） | `river_raid.spg`（Wild Commander から起動） | `river_raid.scl`、TR-DOS ディスク（`RUN "RIVERRAI"`）；128K では `river_raid.tap`（Tape Loader）；どちらにも 128K ビルドとターボビルドが入り、速度テストが選ぶ | `river_raid48.tap`（`LOAD ""`） |
| ROM | `River_Raid.rom` を .nex と同じフォルダーに | `River_Raid.rom` を SD カードのどこにでも（FAT16/32） | ドライブ A または B のディスク上の `RIVERRAI.D`；テープではゲームの後の CODE ファイル | テープ上、ゲームの後の CODE ファイル |
| 川 | Layer 2、各ラインの岸の点をその色のパレット項目で描く（パレット 1 つ） | 16 色モード、ハードウェアスクロール、各ラインの岸の点をその色のパレット項目で描く（パレット 1 つ） | Spectrum 本来の画面、アトリビュートでカラー（または白黒、C）：各行を一度だけそれを出力するコードに変換；2 フレームに 1 枚（収まらない間は 3 フレームに 1 枚）の画面をビームの後ろから描く；ターボビルドでは毎フレーム、表示していない画面へ | Spectrum の画面、白黒：各ラインを一度だけ、それを書き出すコードに変える（128K より短い）、毎回の画像をビームの後を追って描き直し、各スプライトのラインを 2 ラインずつ川のラインのすぐ後に |
| 敵、飛行機、ミサイル | スプライト | スプライト | 川の上に描く（画像は起動時に作る；128K ビルドはあらかじめずらし、ターボビルドは描きながらずらす） | 川の上に描く、描くときにシフト（ターボビルドと同じ） |
| パネル、スクロール文字 | タイルマップ | タイル層 1（Next のタイルマップと同じ）、スプライト | パネルの文字；スクロール文字とロゴはなし | パネルの文字 |
| サウンド | プログラムが POKEY をエミュレートして DAC へ（zxnDMA）、純音は AY | 純音は AY、残り（ノイズ、爆発、ミサイル）は General Sound があればそれで（カード自身の Z80 が POKEY をエミュレート）、なければ Covox で（メイン CPU がカードと同じように）；モノラル | すべて AY：純音、ノイズは低い音を通した AY のノイズ | すべて AY で、128K と同じ（AY があれば） |
| CPU | 28 MHz（14 MHz でも間に合い、7 MHz でもほぼ間に合う；3.5 MHz ではすべての音を最初の AY で、Pentagon と同じ） | 14 MHz（Covox でも 7 MHz で間に合い、General Sound なら 3.5 MHz でも間に合う；Covox の 3.5 MHz ではすべての音を最初の AY で、Pentagon と同じ） | 3.5 MHz：毎秒 25 枚、最も混む場面（橋 80 から）では 21–24 枚；ターボビルドは 7 か 14 MHz（Pentagon 1024 SL、Scorpion ZS 256 Turbo+、ZX Evolution）：画面 2 枚、毎秒 50 枚 | 3.5 MHz：毎秒 12–20 枚の画像、ゲームは Atari の速さ |
| テレビ方式 | PAL 50 Hz または NTSC 60 Hz（CAPS + 1） | PAL 50 Hz | PAL 50 Hz | PAL 50 Hz |
| 詳細 | [next/README.ja.md](next/README.ja.md) | [tsconf/README.ja.md](tsconf/README.ja.md) | [pentagon/README.ja.md](pentagon/README.ja.md) | [pentagon/README.ja.md](pentagon/README.ja.md) |

3 機種すべてでゲームは完成しています：アトラクトモード、ゲーム 1-8（橋 1、5、20、50 から開始、1 人または 2 人交代）、飛行機、燃料と補給基地、敵、戦車、ヘリコプターのミサイル、橋、得点、残機、ハイスコア、ポーズ、パネル。Next と TS-Conf ではさらに虹色のロゴ付きのスクロール文字。3 つともカラーで、すべてのサウンドを鳴らします。実機ではまだ動かしていません。どれもエミュレーター [Xpeccy+](https://github.com/dotkoval/xpeccy-plus)（その Next、TSConf、Pentagon コア）で照合しています。48K ビルド（Pentagon 移植の一部、進行中）は白黒です。

## 入手方法

プログラムは push のたびに GitHub でビルドされる：
[Actions](https://github.com/djdron/river_raid_zx/actions)、workflow `build` の 4 つの成果物：`river_raid.nex`、
`river_raid.spg`、`river_raid.scl`、`river_raid.tap`。自分の `River_Raid.rom`（カートリッジのイメージ、8192
バイト、ヘッダなし、C++ 移植と同じもの）が必要。ないとそれを求めるメッセージが出て、キーを押すとプログラムが再び探す。

## 操作

| | キーボード | ジョイスティック |
|---|---|---|
| 飛行 | Q A O P | Kempston |
| 発射 | スペースまたは M | 発射 |
| START | Enter | （Next：メガドライブパッドの START） |
| SELECT（ゲーム 1-8） | G | （Next：メガドライブパッドの A） |
| ポーズ | H | |

Next にはさらにいくつかのキーがあります（PAL/NTSC、サウンド、CPU 速度、フレームの処理時間のボーダー表示）：[next/README.ja.md](next/README.ja.md)。TS-Conf と Pentagon では T でフレームの処理をボーダーに表示します。TS-Conf では CAPS + 3 で CPU の速度、Pentagon では C でカラーか白黒を切り替えます。
Next と TS-Conf では C で NTSC と PAL の色、V で Altirra と atari800 の色モデルを切り替えます（C++ 移植版と同じ）。

## 照合の方法

ゲームの動作を変えるものはすべて、まず C++ 移植で行い、次に各移植が共有するコード（`src/`）に入れる。各移植には照合があり、プログラムを Xpeccy+ のコア上でウィンドウなしに動かし、同じ入力・同じ POKEY カウンタの C++ 移植と並べて、毎フレーム後に比較する：ゲームの状態、川の生成器、パネル、そして画面をピクセル単位で（`make check` ですべて、または `make -C src/next check`、`make -C src/tsconf check`、`make -C src/pentagon check`；架空のプレイヤーが数十万フレームをプレイする）。Next のプログラムは libatari800 上で動かした元のカートリッジそのものとも比較してある（`make -C src/next check-original`）。

## ビルド

```
make deps          # sjasmplus, C++ 移植、Xpeccy+ を deps/ へ（git、C/C++ コンパイラ、make、cmake、zlib が必要）
make               # すべて：src/next/build/river_raid.nex、src/tsconf/build/river_raid.spg、src/pentagon/build/river_raid.scl、river_raid.tap
make -C src/next   # Next のものだけ（make -C src/tsconf、make -C src/pentagon：それぞれのものだけ）
```

ビルドに必要なのは sjasmplus だけ。照合には残りと `rom/River_Raid.rom` に置いた自分の ROM が必要。

## リポジトリ

| パス | 内容 |
|---|---|
| `src/` | 各移植が共有するコード：ゲームロジック、川の生成器、オブジェクトの配置と衝突、パネルの文字、サウンドドライバと POKEY のエミュレーション（機種ごとの違いは `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD` の下） |
| `src/next/` | ZX Spectrum Next 独自のコード、その Makefile、ツール、照合（[next/README.ja.md](next/README.ja.md)） |
| `src/tsconf/` | TS-Conf 独自のコード、その Makefile、ツール、照合、`gs/` に General Sound 用プログラム（[tsconf/README.ja.md](tsconf/README.ja.md)） |
| `src/pentagon/` | Pentagon 独自のコード、その Makefile、ツール、照合（[pentagon/README.ja.md](pentagon/README.ja.md)） |
| `Makefile`、`tools/` | 全移植の `make` と `make check`、`make deps`（`tools/get_deps.sh`）、`tools/doc_languages.py` |
| `.github/workflows/build.yml` | GitHub でのビルド：.nex、.spg、.scl、.tap、48K の .tap |
| [docs/HOW_IT_WORKS.ja.md](docs/HOW_IT_WORKS.ja.md) | Atari の画面・衝突・サウンドを Next、TS-Conf、Pentagon でどう作っているか、誰にでも読める説明 |
| [next/NOTES.ja.md](next/NOTES.ja.md) | Next のプログラムの作り方と分かったこと、数値つき |
| [tsconf/NOTES.ja.md](tsconf/NOTES.ja.md) | TS-Conf 移植独自の部分：ボード、割り込み、General Sound と Covox、起動、数値つき |
| [pentagon/NOTES.ja.md](pentagon/NOTES.ja.md) | Pentagon 移植独自の部分：ビームの後ろから描く画面、川の行のコード、スプライト、ディスク、数値つき |
| [CODE.ja.md](CODE.ja.md) | 各移植が共有するコードをルーチンごとに：ゲーム、川、衝突、サウンド |
| [next/CODE.ja.md](next/CODE.ja.md) | Next 独自のファイルをルーチンごとに、Next で測った数値つき |
| [tsconf/CODE.ja.md](tsconf/CODE.ja.md) | TS-Conf 移植のアセンブリソースをルーチンごとに、そして 2 機種の違い |
| [pentagon/CODE.ja.md](pentagon/CODE.ja.md) | Pentagon 移植のアセンブリソースをルーチンごとに |
| [HANDOFF.ja.md](HANDOFF.ja.md) | プロジェクトの状態、作業を引き継ぐために |

## ライセンス

プロジェクト自身のコードとドキュメントは MIT ライセンス、[LICENSE](LICENSE) を参照。`src/next/palette.inc`, `palettes.inc` と `src/tsconf/palette_ts.inc`, `palettes_ts.inc` は C++ 移植のパレットモデル（MIT）から作られている。`src/font.inc` は AltirraOS のフォント（Copyright (C) 2008-2018 Avery Lee；その告知とともに自由に複製・配布でき、ファイルはその告知を残している）で、C++ 移植と同じもの：Atari の OS ROM はカートリッジに含まれない。照合には [Xpeccy+](https://github.com/dotkoval/xpeccy-plus)（MIT）とアセンブラ [sjasmplus](https://github.com/z00m128/sjasmplus)（BSD-3）を使う；どちらも同梱しておらず、`make deps` が取得する。River Raid そのもの（ROM、そのコード、グラフィック、サウンド）は権利者に属し、このライセンスの対象ではない。
