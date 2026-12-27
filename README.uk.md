# River Raid для сучасних ZX Spectrum

[English](README.md) | [Русский](README.ru.md) | Українська | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, авторка Керол Шоу) на сьогоднішніх машинах ZX
Spectrum: **ZX Spectrum Next** і **TS-Conf** (ZX Evolution / Pentevo), а також на **Pentagon 128** і **ZX Spectrum 128K** і **48K**.
Усі порти зроблено
на основі C++-порту [djdron/river_raid](https://github.com/djdron/river_raid): у ньому
розібрано, як оригінал робить усе, і його звірено з оригіналом кадр за кадром. Логіка гри —
як в оригіналі, кадр за кадром, у тій самій RAM за тими самими адресами; кожна машина показує
її своїм залізом.

Неофіційний аматорський проєкт з навчальною метою, не пов'язаний з Activision і Microsoft.
Гри в ньому немає: програма читає ваш власний образ картриджа під час роботи.

## Порти

| | [ZX Spectrum Next](next/README.uk.md) | [TS-Conf](tsconf/README.uk.md) (ZX Evolution / Pentevo) | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.uk.md) | [ZX Spectrum 48K](pentagon/README.uk.md) (у роботі) |
|---|---|---|---|---|
| Файл | `river_raid.nex` (відкривається в Browser) | `river_raid.spg` (запускається з Wild Commander) | `river_raid.scl`, диск TR-DOS (`RUN "RIVERRAI"`); `river_raid.tap` на 128K (Tape Loader); на обох збірка 128K і турбо-збірка, вибирає тест швидкості | `river_raid48.tap` (`LOAD ""`) |
| ROM | `River_Raid.rom` у тій самій теці, що й .nex | `River_Raid.rom` будь-де на SD-картці (FAT16/32) | `RIVERRAI.D` на диску в дисководі A або B; на стрічці — CODE-файл після гри | на стрічці — файл CODE після гри |
| Річка | Layer 2, точки берега кожного рядка малюються своїм індексом кольору (одна палітра) | режим 16 кольорів з апаратним прокручуванням, точки берега кожного рядка малюються своїм індексом кольору (одна палітра) | екран Спектрума, у кольорі атрибутами (або чорно-білий, C): кожен рядок один раз перетворюється на код, який його виводить; картинка раз на 2 кадри (на 3, поки у 2 не вміщається) малюється слідом за променем; у турбо-збірки — щокадру, в непоказуваний екран | екран Спектрума, чорно-білий: кожен рядок один раз перетворюється на код, що його виводить (коротший, ніж у 128K), кожна картинка малюється заново слідом за променем, ряди кожного спрайта по два одразу після рядів річки |
| Вороги, літак, ракети | спрайти | спрайти | малюються поверх річки (їхні картинки готуються під час старту; збірка 128K робить їх зсунутими, турбо-збірка зсуває їх під час малювання) | малюються поверх річки, зсуваються під час малювання (як у турбо-збірки) |
| Панель, рядок, що біжить | tilemap | шар тайлів 1 (як tilemap у Next), спрайти | символи панелі; без рядка, що біжить, і логотипа | символи панелі |
| Звук | POKEY емулює програма в ЦАП (zxnDMA), чисті тони на AY | чисті тони на AY, решта (шум, вибухи, ракета) на General Sound, якщо вона є (POKEY емулює власний Z80 карти), інакше на Covox (основний процесор, як на карті); моно | усе на AY: чисті тони, шуми — шумом AY через низький тон | усе на AY, як у 128K (якщо він є) |
| Процесор | 28 МГц (встигає і на 14, майже на 7; на 3,5 увесь звук на першому AY, як у Pentagon) | 14 МГц (на Covox встигає і на 7, з General Sound і на 3,5; на Covox на 3,5 увесь звук на першому AY, як у Pentagon) | 3,5 МГц: 25 картинок за секунду, 21–24 у найнавантаженіших місцях (з 80-го мосту); турбо-збірка на 7 або 14 МГц (Pentagon 1024 SL, Scorpion ZS 256 Turbo+, ZX Evolution): два екрани, 50 картинок за секунду | 3,5 МГц: 12–20 картинок за секунду, гра зі швидкістю Atari |
| ТБ | PAL 50 Гц або NTSC 60 Гц (CAPS + 1) | PAL 50 Гц | PAL 50 Гц | PAL 50 Гц |
| Докладно | [next/README.uk.md](next/README.uk.md) | [tsconf/README.uk.md](tsconf/README.uk.md) | [pentagon/README.uk.md](pentagon/README.uk.md) | [pentagon/README.uk.md](pentagon/README.uk.md) |

Гра готова на всіх трьох: attract mode, ігри 1-8 (старт з мосту 1, 5, 20 або 50; один гравець
або двоє по черзі), літак, пальне й бази, вороги, танки, ракети гелікоптерів, мости, очки,
життя, рекорд, пауза, панель; на Next і TS-Conf ще рядок, що біжить, з райдужним логотипом. Усі
три в кольорі й з усіма звуками. На справжньому залізі поки не запускалися: усі звіряються на емуляторі
[Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (його ядра Next, TSConf і Pentagon). Збірка 48K (у порті Pentagon, у роботі) чорно-біла.

## Де взяти

Програми збираються на GitHub при кожному push:
[Actions](https://github.com/djdron/river_raid_zx/actions), workflow `build`, чотири його артефакти: `river_raid.nex`,
`river_raid.spg`, `river_raid.scl` і `river_raid.tap`. Потрібен свій `River_Raid.rom`: образ картриджа,
8192 байти, без заголовка (як у C++-порту). Без нього з'являється повідомлення з проханням
його покласти, а після натискання клавіші програма шукає знову.

## Керування

| | Клавіатура | Джойстик |
|---|---|---|
| політ | Q A O P | Kempston |
| вогонь | Space або M | вогонь |
| START | Enter | (Next: START на джойпаді Mega Drive) |
| SELECT (гра, 1-8) | G | (Next: A на джойпаді Mega Drive) |
| пауза | H | |

На Next є ще кілька клавіш (PAL/NTSC, звук, частота процесора, час кадру на бордюрі):
[next/README.uk.md](next/README.uk.md). На TS-Conf і Pentagon клавіша T показує роботу кадру на
бордюрі; на TS-Conf CAPS + 3 — частота процесора; на Pentagon C — колір або чорно-біле.
На Next і TS-Conf C перемикає кольори NTSC або PAL, а V — колірну модель Altirra або atari800, як у порті на C++.

## Як перевіряється

Усе, що змінює поведінку гри, робиться спершу в C++-порту, потім у спільному коді всіх
портів (`src/`). У кожного порту своя перевірка: програма йде на ядрі Xpeccy+ без вікна поруч
із C++-портом, з тим самим введенням і тим самим лічильником POKEY, і після кожного кадру вони
порівнюються: стан гри, генератор річки, панель і картинка піксель у піксель (`make check` для
всіх, або `make -C src/next check`, `make -C src/tsconf check`, `make -C src/pentagon check`; вигаданий гравець грає сотні
тисяч кадрів). Програму для Next звірено ще й із самим оригінальним картриджем на libatari800
(`make -C src/next check-original`).

## Збирання

```
make deps          # sjasmplus, C++-порт і Xpeccy+ у deps/ (git, компілятор C/C++, make, cmake, zlib)
make               # усі: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg, src/pentagon/build/river_raid.scl, river_raid.tap
make -C src/next   # лише для Next (make -C src/tsconf, make -C src/pentagon: лише для них)
```

Для збирання потрібен лише sjasmplus; перевіркам — решта і ваш ROM у `rom/River_Raid.rom`.

## Репозиторій

| Шлях | Що |
|---|---|
| `src/` | спільний код всіх портів: логіка гри, генератор річки, розстановка об'єктів і зіткнення, символи панелі, звуковий драйвер та емуляція POKEY (те, чим машини відрізняються, під `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`) |
| `src/next/` | власний код ZX Spectrum Next, його Makefile, інструменти й перевірки ([next/README.uk.md](next/README.uk.md)) |
| `src/tsconf/` | власний код TS-Conf, його Makefile, інструменти й перевірки, програма для General Sound у `gs/` ([tsconf/README.uk.md](tsconf/README.uk.md)) |
| `src/pentagon/` | власний код Pentagon, його Makefile, інструменти й перевірки ([pentagon/README.uk.md](pentagon/README.uk.md)) |
| `Makefile`, `tools/` | `make` і `make check` для всіх портів, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | збирання на GitHub: .nex, .spg, .scl, .tap і .tap 48K |
| [docs/HOW_IT_WORKS.uk.md](docs/HOW_IT_WORKS.uk.md) | як картинку, зіткнення і звук Atari зроблено на Next, на TS-Conf і на Пентагоні, для всіх |
| [next/NOTES.uk.md](next/NOTES.uk.md) | як зроблено програму для Next і що з'ясувалося, з цифрами |
| [tsconf/NOTES.uk.md](tsconf/NOTES.uk.md) | своє в порту для TS-Conf: плата, переривання, General Sound і Covox, старт, з цифрами |
| [pentagon/NOTES.uk.md](pentagon/NOTES.uk.md) | своє в порту для Pentagon: картинка слідом за променем, код рядків річки, спрайти, диск, з цифрами |
| [CODE.uk.md](CODE.uk.md) | спільний код всіх портів за процедурами: гра, річка, зіткнення, звук |
| [next/CODE.uk.md](next/CODE.uk.md) | власні файли Next за процедурами, з цифрами, виміряними на ньому |
| [tsconf/CODE.uk.md](tsconf/CODE.uk.md) | вихідний код для TS-Conf на асемблері за процедурами і чим дві машини відрізняються |
| [pentagon/CODE.uk.md](pentagon/CODE.uk.md) | вихідний код для Pentagon на асемблері за процедурами |
| [HANDOFF.uk.md](HANDOFF.uk.md) | стан проєкту, щоб продовжити роботу |

## Ліцензія

Власний код і документація проєкту під ліцензією MIT, див. [LICENSE](LICENSE).
`src/next/palette.inc`, `palettes.inc` і `src/tsconf/palette_ts.inc`, `palettes_ts.inc` зроблено з моделі палітри C++-порту
(MIT). `src/font.inc` — шрифт AltirraOS (Copyright (C) 2008-2018 Avery Lee; копіювати й
поширювати можна з його повідомленням, яке файл зберігає), як у C++-порту: ROM OS Atari не
входить до картриджа. Перевірки використовують [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) і асемблер [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); до
репозиторію вони не входять, `make deps` їх завантажує. Сам River Raid (ROM, його код, графіка
і звук) належить правовласникам, і ця ліцензія на нього не поширюється.
