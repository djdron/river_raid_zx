# River Raid для современных ZX Spectrum

[English](README.md) | Русский | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, автор Кэрол Шоу) на сегодняшних машинах ZX Spectrum:
**ZX Spectrum Next** и **TS-Conf** (ZX Evolution / Pentevo). Оба порта сделаны на основе
C++-порта [djdron/river_raid](https://github.com/djdron/river_raid): в нём разобрано, как
оригинал делает всё, и он сверен с оригиналом кадр за кадром. Логика игры — как в оригинале,
кадр за кадром, в той же RAM по тем же адресам; каждая машина показывает её своим железом.

Неофициальный любительский проект в учебных целях, не связан с Activision и Microsoft. Игры
в нём нет: программа читает ваш собственный образ картриджа во время работы.

## Порты

| | [ZX Spectrum Next](next/README.ru.md) | [TS-Conf](tsconf/README.ru.md) (ZX Evolution / Pentevo) |
|---|---|---|
| Файл | `river_raid.nex` (открывается в Browser) | `river_raid_gs.spg` или `river_raid_covox.spg` (запускается из Wild Commander) |
| ROM | `River_Raid.rom` в той же папке, что и .nex | `River_Raid.rom` где угодно на SD-карте (FAT16/32) |
| Река | Layer 2, точки берега каждой строки рисуются своим индексом цвета (одна палитра) | режим 16 цветов с аппаратной прокруткой, точки берега каждой строки рисуются своим индексом цвета (одна палитра) |
| Враги, самолёт, ракеты | спрайты | спрайты |
| Панель, бегущая строка | tilemap | слой тайлов 1 (как tilemap у Next), спрайты |
| Звук | POKEY эмулирует программа в ЦАП (zxnDMA), чистые тоны на AY | `_gs`: весь на General Sound (POKEY эмулирует свой Z80 карты, моно), без неё — чистые тоны на AY TurboSound; `_covox`: весь на Covox (POKEY эмулирует основной процессор, как на карте, моно) |
| Процессор | 28 МГц (успевает и на 14) | 14 МГц (сборка для General Sound успевает и на 7, для Covox нужно 14) |
| ТВ | PAL 50 Гц или NTSC 60 Гц (CAPS + 1) | PAL 50 Гц |
| Подробно | [next/README.ru.md](next/README.ru.md) | [tsconf/README.ru.md](tsconf/README.ru.md) |

Игра готова на обоих: attract mode, игры 1-8 (старт с моста 1, 5, 20 или 50; один игрок или
двое по очереди), самолёт, топливо и базы, враги, танки, ракеты вертолётов, мосты, очки,
жизни, рекорд, пауза, панель и бегущая строка с радужным логотипом. На настоящем железе пока
не запускались: оба сверяются на эмуляторе [Xpeccy+](https://github.com/dotkoval/xpeccy-plus)
(его ядра Next и TSConf).

## Где взять

Программы собираются на GitHub при каждом push:
[Actions](https://github.com/djdron/river_raid_zx/actions), workflow `build`, три его артефакта: `river_raid.nex`,
`river_raid_gs.spg` и `river_raid_covox.spg`. Нужен свой `River_Raid.rom`: образ картриджа,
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
бордюре): [next/README.ru.md](next/README.ru.md).

## Как проверяется

Всё, что меняет поведение игры, делается сначала в C++-порте, потом в общем коде обоих
портов (`src/`). У каждого порта своя проверка: программа идёт на ядре Xpeccy+ без окна рядом
с C++-портом, с тем же вводом и тем же счётчиком POKEY, и после каждого кадра они
сравниваются: состояние игры, генератор реки, панель и картинка пиксель в пиксель
(`make check` для обоих, или `make -C src/next check`, `make -C src/tsconf check`; придуманный
игрок играет сотни тысяч кадров). Программа для Next сверена ещё и с самим оригинальным
картриджем на libatari800 (`make -C src/next check-original`).

## Сборка

```
make deps          # sjasmplus, C++-порт и Xpeccy+ в deps/ (git, компилятор C/C++, make, cmake, zlib)
make               # оба: src/next/build/river_raid.nex, src/tsconf/build/river_raid_gs.spg и river_raid_covox.spg
make -C src/next   # только для Next (make -C src/tsconf: только для TS-Conf)
```

Для сборки нужен только sjasmplus; проверкам — остальное и ваш ROM в `rom/River_Raid.rom`.

## Репозиторий

| Путь | Что |
|---|---|
| `src/` | общий код обоих портов: логика игры, генератор реки, расстановка объектов и столкновения, символы панели, звуковой драйвер и эмуляция POKEY (то, чем машины отличаются, под `ifdef NEXTBUILD` / `TSBUILD`) |
| `src/next/` | свой код ZX Spectrum Next, его Makefile, инструменты и проверки ([next/README.ru.md](next/README.ru.md)) |
| `src/tsconf/` | свой код TS-Conf, его Makefile, инструменты и проверки, программа для General Sound в `gs/` ([tsconf/README.ru.md](tsconf/README.ru.md)) |
| `Makefile`, `tools/` | `make` и `make check` для обоих портов, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | сборка на GitHub: .nex и оба .spg |
| [docs/HOW_IT_WORKS.ru.md](docs/HOW_IT_WORKS.ru.md) | как картинка, столкновения и звук Atari сделаны на Next и на TS-Conf, для всех |
| [next/NOTES.ru.md](next/NOTES.ru.md) | как сделана программа для Next и что выяснилось, с цифрами |
| [tsconf/NOTES.ru.md](tsconf/NOTES.ru.md) | своё у порта для TS-Conf: плата, прерывание, General Sound и Covox, старт, с цифрами |
| [CODE.ru.md](CODE.ru.md) | общий код обоих портов по процедурам: игра, река, столкновения, звук |
| [next/CODE.ru.md](next/CODE.ru.md) | собственные файлы Next по процедурам, с цифрами, измеренными на нём |
| [tsconf/CODE.ru.md](tsconf/CODE.ru.md) | исходный код для TS-Conf на ассемблере по процедурам и чем две машины отличаются |
| [HANDOFF.ru.md](HANDOFF.ru.md) | состояние проекта, чтобы продолжить работу |

## Лицензия

Собственный код и документация проекта под лицензией MIT, см. [LICENSE](LICENSE).
`src/next/palette.inc` и `src/tsconf/palette_ts.inc` сделаны из модели палитры C++-порта
(MIT). `src/font.inc` — шрифт AltirraOS (Copyright (C) 2008-2018 Avery Lee; копировать и
распространять можно с его уведомлением, которое файл сохраняет), как в C++-порте: ROM OS
Atari не входит в картридж. Проверки используют [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) и ассемблер [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); в
репозиторий они не входят, `make deps` их скачивает. Сам River Raid (ROM, его код, графика и
звук) принадлежит правообладателям, и эта лицензия на него не распространяется.
