# River Raid для современных ZX Spectrum

[English](README.md) | Русский | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, автор Кэрол Шоу) на сегодняшних машинах ZX Spectrum:
**ZX Spectrum Next** и **TS-Conf** (ZX Evolution / Pentevo), а также на **Pentagon 128** и **ZX Spectrum 128K** и **48K**. Все
порты сделаны на основе
C++-порта [djdron/river_raid](https://github.com/djdron/river_raid): в нём разобрано, как
оригинал делает всё, и он сверен с оригиналом кадр за кадром. Логика игры — как в оригинале,
кадр за кадром, в той же RAM по тем же адресам; каждая машина показывает её своим железом.

Неофициальный любительский проект в учебных целях, не связан с Activision и Microsoft. Игры
в нём нет: программа читает ваш собственный образ картриджа во время работы.

## Порты

| | [ZX Spectrum Next](next/README.ru.md) | [TS-Conf](tsconf/README.ru.md) (ZX Evolution / Pentevo) | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.ru.md) | [ZX Spectrum 48K](pentagon/README.ru.md) (в работе) |
|---|---|---|---|---|
| Файл | `river_raid.nex` (открывается в Browser) | `river_raid.spg` (запускается из Wild Commander) | `river_raid.scl`, диск TR-DOS (`RUN "RIVERRAI"`); `river_raid.tap` на 128K (Tape Loader); на обоих сборка 128K и турбо-сборка, выбирает тест скорости | `river_raid48.tap` (`LOAD ""`) |
| ROM | `River_Raid.rom` в той же папке, что и .nex | `River_Raid.rom` где угодно на SD-карте (FAT16/32) | `RIVERRAI.D` на диске в дисководе A или B; на ленте — CODE-файл после игры | на ленте — файл CODE после игры |
| Река | Layer 2, точки берега каждой строки рисуются своим индексом цвета (одна палитра) | режим 16 цветов с аппаратной прокруткой, точки берега каждой строки рисуются своим индексом цвета (одна палитра) | экран Спектрума, в цвете атрибутами (или чёрно-белый, C): каждая строка один раз превращается в код, который её выводит; картинка раз в 2 кадра (в 3, пока в 2 не помещается) рисуется вслед за лучом; у турбо-сборки — каждый кадр, в непоказываемый экран | экран Спектрума, чёрно-белый: каждая строка один раз превращается в код, который её выводит (короче, чем у 128K), каждая картинка рисуется заново вслед за лучом, ряды каждого спрайта по два сразу после рядов реки |
| Враги, самолёт, ракеты | спрайты | спрайты | рисуются поверх реки (их картинки готовятся при старте; сборка 128K делает их сдвинутыми, турбо-сборка сдвигает их при рисовании) | рисуются поверх реки, сдвигаются при рисовании (как у турбо-сборки) |
| Панель, бегущая строка | tilemap | слой тайлов 1 (как tilemap у Next), спрайты | символы панели; без бегущей строки и логотипа | символы панели |
| Звук | POKEY эмулирует программа в ЦАП (zxnDMA), чистые тоны на AY | чистые тоны на AY, остальное (шум, взрывы, ракета) на General Sound, если она есть (POKEY эмулирует свой Z80 карты), иначе на Covox (основной процессор, как на карте); моно | всё на AY: чистые тоны, шумы — шумом AY через низкий тон | всё на AY, как у 128K (если он есть) |
| Процессор | 28 МГц (успевает и на 14, почти на 7; на 3,5 весь звук на первом AY, как у Pentagon) | 14 МГц (на Covox успевает и на 7, с General Sound и на 3,5; на Covox на 3,5 весь звук на первом AY, как у Pentagon) | 3,5 МГц: 25 картинок в секунду, 21–24 в самых нагруженных местах (с 80-го моста); турбо-сборка на 7 или 14 МГц (Pentagon 1024 SL, Scorpion ZS 256 Turbo+, ZX Evolution): два экрана, 50 картинок в секунду | 3,5 МГц: 12–20 картинок в секунду, игра со скоростью Atari |
| ТВ | PAL 50 Гц или NTSC 60 Гц (CAPS + 1) | PAL 50 Гц | PAL 50 Гц | PAL 50 Гц |
| Подробно | [next/README.ru.md](next/README.ru.md) | [tsconf/README.ru.md](tsconf/README.ru.md) | [pentagon/README.ru.md](pentagon/README.ru.md) | [pentagon/README.ru.md](pentagon/README.ru.md) |

Игра готова на всех трёх: attract mode, игры 1-8 (старт с моста 1, 5, 20 или 50; один игрок
или двое по очереди), самолёт, топливо и базы, враги, танки, ракеты вертолётов, мосты, очки,
жизни, рекорд, пауза, панель; на Next и TS-Conf ещё бегущая строка с радужным логотипом. Все три
в цвете и со всеми звуками. На настоящем железе пока не запускались: все сверяются на эмуляторе
[Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (его ядра Next, TSConf и Pentagon). Сборка 48K (в порте Pentagon, в работе) чёрно-белая.

## Где взять

Программы собираются на GitHub при каждом push:
[Actions](https://github.com/djdron/river_raid_zx/actions), workflow `build`, четыре его артефакта: `river_raid.nex`,
`river_raid.spg`, `river_raid.scl` и `river_raid.tap`. Нужен свой `River_Raid.rom`: образ картриджа,
8192 байта, без заголовка (как у C++-порта). Без него появляется сообщение с просьбой его
положить, а после нажатия клавиши программа ищет снова.

## Управление

| | Клавиатура | Джойстик |
|---|---|---|
| полёт | Q A O P | Kempston |
| огонь | Space или M | огонь |
| START | Enter | (Next: START на джойпаде Mega Drive) |
| SELECT (игра, 1-8) | G | (Next: A на джойпаде Mega Drive) |
| пауза | H | |

На Next есть ещё несколько клавиш (PAL/NTSC, звук, частота процессора, время кадра на
бордюре): [next/README.ru.md](next/README.ru.md). На TS-Conf и Pentagon клавиша T показывает
работу кадра на бордюре; на TS-Conf CAPS + 3 — частота процессора; на Pentagon C — цвет или
чёрно-белое.
На Next и TS-Conf C переключает цвета NTSC или PAL, а V — цветовую модель Altirra или atari800, как в порте на C++.

## Как проверяется

Всё, что меняет поведение игры, делается сначала в C++-порте, потом в общем коде всех
портов (`src/`). У каждого порта своя проверка: программа идёт на ядре Xpeccy+ без окна рядом
с C++-портом, с тем же вводом и тем же счётчиком POKEY, и после каждого кадра они
сравниваются: состояние игры, генератор реки, панель и картинка пиксель в пиксель
(`make check` для всех, или `make -C src/next check`, `make -C src/tsconf check`, `make -C src/pentagon check`; придуманный
игрок играет сотни тысяч кадров). Программа для Next сверена ещё и с самим оригинальным
картриджем на libatari800 (`make -C src/next check-original`).

## Сборка

```
make deps          # sjasmplus, C++-порт и Xpeccy+ в deps/ (git, компилятор C/C++, make, cmake, zlib)
make               # все: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg, src/pentagon/build/river_raid.scl, river_raid.tap
make -C src/next   # только для Next (make -C src/tsconf, make -C src/pentagon: только для них)
```

Для сборки нужен только sjasmplus; проверкам — остальное и ваш ROM в `rom/River_Raid.rom`.

## Репозиторий

| Путь | Что |
|---|---|
| `src/` | общий код всех портов: логика игры, генератор реки, расстановка объектов и столкновения, символы панели, звуковой драйвер и эмуляция POKEY (то, чем машины отличаются, под `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`) |
| `src/next/` | свой код ZX Spectrum Next, его Makefile, инструменты и проверки ([next/README.ru.md](next/README.ru.md)) |
| `src/tsconf/` | свой код TS-Conf, его Makefile, инструменты и проверки, программа для General Sound в `gs/` ([tsconf/README.ru.md](tsconf/README.ru.md)) |
| `src/pentagon/` | свой код Pentagon, его Makefile, инструменты и проверки ([pentagon/README.ru.md](pentagon/README.ru.md)) |
| `Makefile`, `tools/` | `make` и `make check` для всех портов, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | сборка на GitHub: .nex, .spg, .scl, .tap и .tap 48K |
| [docs/HOW_IT_WORKS.ru.md](docs/HOW_IT_WORKS.ru.md) | как картинка, столкновения и звук Atari сделаны на Next, на TS-Conf и на Пентагоне, для всех |
| [next/NOTES.ru.md](next/NOTES.ru.md) | как сделана программа для Next и что выяснилось, с цифрами |
| [tsconf/NOTES.ru.md](tsconf/NOTES.ru.md) | своё у порта для TS-Conf: плата, прерывание, General Sound и Covox, старт, с цифрами |
| [pentagon/NOTES.ru.md](pentagon/NOTES.ru.md) | своё у порта для Pentagon: картинка вслед за лучом, код строк реки, спрайты, диск, с цифрами |
| [CODE.ru.md](CODE.ru.md) | общий код всех портов по процедурам: игра, река, столкновения, звук |
| [next/CODE.ru.md](next/CODE.ru.md) | собственные файлы Next по процедурам, с цифрами, измеренными на нём |
| [tsconf/CODE.ru.md](tsconf/CODE.ru.md) | исходный код для TS-Conf на ассемблере по процедурам и чем две машины отличаются |
| [pentagon/CODE.ru.md](pentagon/CODE.ru.md) | исходный код для Pentagon на ассемблере по процедурам |
| [HANDOFF.ru.md](HANDOFF.ru.md) | состояние проекта, чтобы продолжить работу |

## Лицензия

Собственный код и документация проекта под лицензией MIT, см. [LICENSE](LICENSE).
`src/next/palette.inc`, `palettes.inc` и `src/tsconf/palette_ts.inc`, `palettes_ts.inc` сделаны из модели палитры C++-порта
(MIT). `src/font.inc` — шрифт AltirraOS (Copyright (C) 2008-2018 Avery Lee; копировать и
распространять можно с его уведомлением, которое файл сохраняет), как в C++-порте: ROM OS
Atari не входит в картридж. Проверки используют [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) и ассемблер [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); в
репозиторий они не входят, `make deps` их скачивает. Сам River Raid (ROM, его код, графика и
звук) принадлежит правообладателям, и эта лицензия на него не распространяется.
