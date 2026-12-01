# River Raid na współczesne ZX Spectrum

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | Polski | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, autorka Carol Shaw) na dzisiejszych komputerach ZX
Spectrum: **ZX Spectrum Next** i **TS-Conf** (ZX Evolution / Pentevo). Oba porty powstały na
bazie portu C++ w [djdron/river_raid](https://github.com/djdron/river_raid), który ustala, jak
oryginał robi wszystko, i jest z nim porównywany klatka po klatce. Logika gry jest taka jak w
oryginale, klatka po klatce, w tym samym RAM pod tymi samymi adresami; każdy komputer pokazuje
ją własnym sprzętem.

Nieoficjalny projekt fanowski w celach edukacyjnych, niezwiązany z Activision ani Microsoft.
Gry w nim nie ma: program w czasie działania czyta twój własny obraz kartridża.

## Porty

| | [ZX Spectrum Next](next/README.pl.md) | [TS-Conf](tsconf/README.pl.md) (ZX Evolution / Pentevo) |
|---|---|---|
| Plik | `river_raid.nex` (otwierany w Browserze) | `river_raid_gs.spg` lub `river_raid_covox.spg` (uruchamiany z Wild Commandera) |
| ROM | `River_Raid.rom` w tym samym folderze co .nex | `River_Raid.rom` gdziekolwiek na karcie SD (FAT16/32) |
| Rzeka | Layer 2, punkty brzegu każdej linii rysowane wpisem jej koloru (jedna paleta) | tryb 16 kolorów przewijany sprzętowo, punkty brzegu każdej linii rysowane wpisem jej koloru (jedna paleta) |
| Wrogowie, samolot, pociski | sprite'y | sprite'y |
| Panel, przewijany napis | tilemap | warstwa kafelków 1 (jak tilemap Nexta), sprite'y |
| Dźwięk | POKEY emulowany przez program do DAC (zxnDMA), czyste tony na AY | `_gs`: całość na General Sound (POKEY emuluje własny Z80 karty, mono), bez niej czyste tony na AY TurboSound; `_covox`: całość na Covox (POKEY emuluje główny procesor, jak na karcie, mono) |
| Procesor | 28 MHz (mieści się i w 14) | 14 MHz (wersja na General Sound mieści się i w 7, wersja na Covox wymaga 14) |
| TV | PAL 50 Hz lub NTSC 60 Hz (CAPS + 1) | PAL 50 Hz |
| Szczegóły | [next/README.pl.md](next/README.pl.md) | [tsconf/README.pl.md](tsconf/README.pl.md) |

Gra jest kompletna na obu: tryb attract, gry 1-8 (start od mostu 1, 5, 20 lub 50; jeden gracz
albo dwóch na zmianę), samolot, paliwo i składy, wrogowie, czołgi, pociski helikopterów, mosty,
punkty, życia, rekord, pauza, panel i przewijany napis z tęczowym logo. Na prawdziwym sprzęcie
jeszcze nie były uruchamiane: oba sprawdzane są na emulatorze
[Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (jego rdzeniach Next i TSConf).

## Skąd wziąć

Programy są budowane na GitHubie przy każdym pushu:
[Actions](https://github.com/djdron/river_raid_zx/actions), workflow `build`, jego trzy artefakty: `river_raid.nex`,
`river_raid_gs.spg` i `river_raid_covox.spg`. Potrzebny jest własny `River_Raid.rom`: obraz
kartridża, 8192 bajty, bez nagłówka (jak w porcie C++). Bez niego pojawia się komunikat z
prośbą o niego, a po naciśnięciu klawisza program szuka ponownie.

## Sterowanie

| | Klawiatura | Joystick |
|---|---|---|
| lot | Q A O P | Kempston |
| ogień | Spacja lub M | ogień |
| START | Enter | (Next: START na padzie Mega Drive) |
| SELECT (gra, 1-8) | G | (Next: A na padzie Mega Drive) |
| pauza | H | |

Next ma jeszcze kilka klawiszy (PAL/NTSC, dźwięk, szybkość procesora, czas klatki na ramce):
[next/README.pl.md](next/README.pl.md).

## Jak to jest sprawdzane

Wszystko, co zmienia zachowanie gry, robi się najpierw w porcie C++, potem we wspólnym kodzie
obu portów (`src/`). Każdy port ma swój test: program działa na rdzeniu Xpeccy+ bez okna obok
portu C++, z tym samym wejściem i tym samym licznikiem POKEY, i po każdej klatce są
porównywane: stan gry, generator rzeki, panel i obraz piksel po pikselu (`make check` dla obu,
albo `make -C src/next check`, `make -C src/tsconf check`; wymyślony gracz gra setki tysięcy
klatek). Program na Next porównano też z samym oryginalnym kartridżem na libatari800
(`make -C src/next check-original`).

## Budowanie

```
make deps          # sjasmplus, port C++ i Xpeccy+ do deps/ (git, kompilator C/C++, make, cmake, zlib)
make               # oba: src/next/build/river_raid.nex, src/tsconf/build/river_raid_gs.spg i river_raid_covox.spg
make -C src/next   # tylko na Next (make -C src/tsconf: tylko na TS-Conf)
```

Do budowania potrzebny jest tylko sjasmplus; testom reszta i twój ROM w `rom/River_Raid.rom`.

## Repozytorium

| Ścieżka | Co |
|---|---|
| `src/` | wspólny kod obu portów: logika gry, generator rzeki, rozmieszczanie obiektów i kolizje, znaki panelu, sterownik dźwięku i emulacja POKEY (to, czym maszyny się różnią, pod `ifdef NEXTBUILD` / `TSBUILD`) |
| `src/next/` | własny kod ZX Spectrum Next, jego Makefile, narzędzia i testy ([next/README.pl.md](next/README.pl.md)) |
| `src/tsconf/` | własny kod TS-Conf, jego Makefile, narzędzia i testy, program dla General Sound w `gs/` ([tsconf/README.pl.md](tsconf/README.pl.md)) |
| `Makefile`, `tools/` | `make` i `make check` dla obu portów, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | budowanie na GitHubie: .nex i oba .spg |
| [docs/HOW_IT_WORKS.pl.md](docs/HOW_IT_WORKS.pl.md) | jak obraz, kolizje i dźwięk Atari zrobiono na Next i na TS-Conf, dla wszystkich |
| [next/NOTES.pl.md](next/NOTES.pl.md) | jak zrobiono program na Next i co ustalono, z liczbami |
| [tsconf/NOTES.pl.md](tsconf/NOTES.pl.md) | własne sprawy portu na TS-Conf: płyta, przerwanie, General Sound i Covox, start, z liczbami |
| [CODE.pl.md](CODE.pl.md) | wspólny kod obu portów procedura po procedurze: gra, rzeka, kolizje, dźwięk |
| [next/CODE.pl.md](next/CODE.pl.md) | własne pliki Next procedura po procedurze, z liczbami zmierzonymi na nim |
| [tsconf/CODE.pl.md](tsconf/CODE.pl.md) | kod źródłowy w asemblerze na TS-Conf procedura po procedurze i czym obie maszyny się różnią |
| [HANDOFF.pl.md](HANDOFF.pl.md) | stan projektu, by kontynuować pracę |

## Licencja

Własny kod i dokumentacja projektu są na licencji MIT, zob. [LICENSE](LICENSE).
`src/next/palette.inc` i `src/tsconf/palette_ts.inc` zrobiono z modelu palety portu C++ (MIT).
`src/font.inc` to czcionka AltirraOS (Copyright (C) 2008-2018 Avery Lee; wolno kopiować i
rozpowszechniać z jej informacją, którą plik zachowuje), jak w porcie C++: ROM systemu Atari
nie jest częścią kartridża. Testy używają [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) i asemblera [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); nie są
dołączone, `make deps` je pobiera. Sam River Raid (ROM, jego kod, grafika i dźwięk) należy do
właścicieli praw i ta licencja go nie obejmuje.
