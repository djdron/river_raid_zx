# River Raid для сучасних ZX Spectrum

[English](README.md) | [Русский](README.ru.md) | Українська | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, авторка Керол Шоу) на сьогоднішніх машинах ZX
Spectrum: **ZX Spectrum Next** і **TS-Conf** (ZX Evolution / Pentevo). Обидва порти зроблено
на основі C++-порту [djdron/river_raid](https://github.com/djdron/river_raid): у ньому
розібрано, як оригінал робить усе, і його звірено з оригіналом кадр за кадром. Логіка гри —
як в оригіналі, кадр за кадром, у тій самій RAM за тими самими адресами; кожна машина показує
її своїм залізом.

Неофіційний аматорський проєкт з навчальною метою, не пов'язаний з Activision і Microsoft.
Гри в ньому немає: програма читає ваш власний образ картриджа під час роботи.

## Порти

| | [ZX Spectrum Next](next/README.uk.md) | [TS-Conf](tsconf/README.uk.md) (ZX Evolution / Pentevo) |
|---|---|---|
| Файл | `river_raid.nex` (відкривається в Browser) | `river_raid_gs.spg` або `river_raid_covox.spg` (запускається з Wild Commander) |
| ROM | `River_Raid.rom` у тій самій теці, що й .nex | `River_Raid.rom` будь-де на SD-картці (FAT16/32) |
| Річка | Layer 2, точки берега кожного рядка малюються своїм індексом кольору (одна палітра) | режим 16 кольорів з апаратним прокручуванням, точки берега кожного рядка малюються своїм індексом кольору (одна палітра) |
| Вороги, літак, ракети | спрайти | спрайти |
| Панель, рядок, що біжить | tilemap | шар тайлів 1 (як tilemap у Next), спрайти |
| Звук | POKEY емулює програма в ЦАП (zxnDMA), чисті тони на AY | `_gs`: увесь на General Sound (POKEY емулює власний Z80 карти, моно), без неї — чисті тони на AY TurboSound; `_covox`: увесь на Covox (POKEY емулює основний процесор, як на карті, моно) |
| Процесор | 28 МГц (встигає і на 14) | 14 МГц (збірка для General Sound встигає і на 7, для Covox потрібно 14) |
| ТБ | PAL 50 Гц або NTSC 60 Гц (CAPS + 1) | PAL 50 Гц |
| Докладно | [next/README.uk.md](next/README.uk.md) | [tsconf/README.uk.md](tsconf/README.uk.md) |

Гра готова на обох: attract mode, ігри 1-8 (старт з мосту 1, 5, 20 або 50; один гравець або
двоє по черзі), літак, пальне й бази, вороги, танки, ракети гелікоптерів, мости, очки, життя,
рекорд, пауза, панель і рядок, що біжить, з райдужним логотипом. На справжньому залізі поки не
запускалися: обидва звіряються на емуляторі [Xpeccy+](https://github.com/dotkoval/xpeccy-plus)
(його ядра Next і TSConf).

## Де взяти

Програми збираються на GitHub при кожному push:
[Actions](https://github.com/djdron/river_raid_zx/actions), workflow `build`, три його артефакти: `river_raid.nex`,
`river_raid_gs.spg` і `river_raid_covox.spg`. Потрібен свій `River_Raid.rom`: образ картриджа,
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
[next/README.uk.md](next/README.uk.md).

## Як перевіряється

Усе, що змінює поведінку гри, робиться спершу в C++-порту, потім у спільному коді обох
портів (`src/`). У кожного порту своя перевірка: програма йде на ядрі Xpeccy+ без вікна поруч
із C++-портом, з тим самим введенням і тим самим лічильником POKEY, і після кожного кадру вони
порівнюються: стан гри, генератор річки, панель і картинка піксель у піксель (`make check` для
обох, або `make -C src/next check`, `make -C src/tsconf check`; вигаданий гравець грає сотні
тисяч кадрів). Програму для Next звірено ще й із самим оригінальним картриджем на libatari800
(`make -C src/next check-original`).

## Збирання

```
make deps          # sjasmplus, C++-порт і Xpeccy+ у deps/ (git, компілятор C/C++, make, cmake, zlib)
make               # обидва: src/next/build/river_raid.nex, src/tsconf/build/river_raid_gs.spg і river_raid_covox.spg
make -C src/next   # лише для Next (make -C src/tsconf: лише для TS-Conf)
```

Для збирання потрібен лише sjasmplus; перевіркам — решта і ваш ROM у `rom/River_Raid.rom`.

## Репозиторій

| Шлях | Що |
|---|---|
| `src/` | спільний код обох портів: логіка гри, генератор річки, розстановка об'єктів і зіткнення, символи панелі, звуковий драйвер та емуляція POKEY (те, чим машини відрізняються, під `ifdef NEXTBUILD` / `TSBUILD`) |
| `src/next/` | власний код ZX Spectrum Next, його Makefile, інструменти й перевірки ([next/README.uk.md](next/README.uk.md)) |
| `src/tsconf/` | власний код TS-Conf, його Makefile, інструменти й перевірки, програма для General Sound у `gs/` ([tsconf/README.uk.md](tsconf/README.uk.md)) |
| `Makefile`, `tools/` | `make` і `make check` для обох портів, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | збирання на GitHub: .nex і обидва .spg |
| [docs/HOW_IT_WORKS.uk.md](docs/HOW_IT_WORKS.uk.md) | як картинку, зіткнення і звук Atari зроблено на Next і на TS-Conf, для всіх |
| [next/NOTES.uk.md](next/NOTES.uk.md) | як зроблено програму для Next і що з'ясувалося, з цифрами |
| [tsconf/NOTES.uk.md](tsconf/NOTES.uk.md) | своє в порту для TS-Conf: плата, переривання, General Sound і Covox, старт, з цифрами |
| [CODE.uk.md](CODE.uk.md) | спільний код обох портів за процедурами: гра, річка, зіткнення, звук |
| [next/CODE.uk.md](next/CODE.uk.md) | власні файли Next за процедурами, з цифрами, виміряними на ньому |
| [tsconf/CODE.uk.md](tsconf/CODE.uk.md) | вихідний код для TS-Conf на асемблері за процедурами і чим дві машини відрізняються |
| [HANDOFF.uk.md](HANDOFF.uk.md) | стан проєкту, щоб продовжити роботу |

## Ліцензія

Власний код і документація проєкту під ліцензією MIT, див. [LICENSE](LICENSE).
`src/next/palette.inc` і `src/tsconf/palette_ts.inc` зроблено з моделі палітри C++-порту
(MIT). `src/font.inc` — шрифт AltirraOS (Copyright (C) 2008-2018 Avery Lee; копіювати й
поширювати можна з його повідомленням, яке файл зберігає), як у C++-порту: ROM OS Atari не
входить до картриджа. Перевірки використовують [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) і асемблер [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); до
репозиторію вони не входять, `make deps` їх завантажує. Сам River Raid (ROM, його код, графіка
і звук) належить правовласникам, і ця ліцензія на нього не поширюється.
