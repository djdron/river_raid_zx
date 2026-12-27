# River Raid na współczesne ZX Spectrum

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | Polski | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, autorka Carol Shaw) na dzisiejszych komputerach ZX
Spectrum: **ZX Spectrum Next** i **TS-Conf** (ZX Evolution / Pentevo), a także na **Pentagon 128** oraz **ZX Spectrum 128K** i **48K**.
Wszystkie porty powstały na
bazie portu C++ w [djdron/river_raid](https://github.com/djdron/river_raid), który ustala, jak
oryginał robi wszystko, i jest z nim porównywany klatka po klatce. Logika gry jest taka jak w
oryginale, klatka po klatce, w tym samym RAM pod tymi samymi adresami; każdy komputer pokazuje
ją własnym sprzętem.

Nieoficjalny projekt fanowski w celach edukacyjnych, niezwiązany z Activision ani Microsoft.
Gry w nim nie ma: program w czasie działania czyta twój własny obraz kartridża.

## Porty

| | [ZX Spectrum Next](next/README.pl.md) | [TS-Conf](tsconf/README.pl.md) (ZX Evolution / Pentevo) | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.pl.md) | [ZX Spectrum 48K](pentagon/README.pl.md) (w toku) |
|---|---|---|---|---|
| Plik | `river_raid.nex` (otwierany w Browserze) | `river_raid.spg` (uruchamiany z Wild Commandera) | `river_raid.scl`, dyskietka TR-DOS (`RUN "RIVERRAI"`); `river_raid.tap` na 128K (Tape Loader); oba zawierają build 128K i build turbo, wybiera test szybkości | `river_raid48.tap` (`LOAD ""`) |
| ROM | `River_Raid.rom` w tym samym folderze co .nex | `River_Raid.rom` gdziekolwiek na karcie SD (FAT16/32) | `RIVERRAI.D` na dyskietce w stacji A lub B; na taśmie plik CODE po grze | na taśmie plik CODE po grze |
| Rzeka | Layer 2, punkty brzegu każdej linii rysowane wpisem jej koloru (jedna paleta) | tryb 16 kolorów przewijany sprzętowo, punkty brzegu każdej linii rysowane wpisem jej koloru (jedna paleta) | ekran Spectrum, w kolorze atrybutami (albo czarno-biały, C): każda linia raz zamieniana w kod, który ją wypisuje; obraz co 2 klatki (co 3, dopóki w 2 się nie mieści) rysowany za promieniem; w buildzie turbo w każdej klatce, w niewyświetlany ekran | ekran Spectrum, czarno-biały: każda linia raz zamieniona na kod, który ją wypycha (krótszy niż w 128K), każdy obraz rysowany od nowa za promieniem, wiersze każdego sprite'a po dwa zaraz po wierszach rzeki |
| Wrogowie, samolot, pociski | sprite'y | sprite'y | rysowane na rzece (ich obrazy robione przy starcie; build 128K robi je już przesunięte, build turbo przesuwa je przy rysowaniu) | rysowane na rzece, przesuwane przy rysowaniu (jak w wersji turbo) |
| Panel, przewijany napis | tilemap | warstwa kafelków 1 (jak tilemap Nexta), sprite'y | znaki panelu; bez przewijanego napisu i logo | znaki panelu |
| Dźwięk | POKEY emulowany przez program do DAC (zxnDMA), czyste tony na AY | czyste tony na AY, reszta (szum, wybuchy, rakieta) na General Sound, jeśli jest (POKEY emuluje własny Z80 karty), inaczej na Covox (główny procesor, jak na karcie); mono | wszystko na AY: czyste tony, szumy szumem AY przez niski ton | wszystko na AY, jak w 128K (jeśli jest) |
| Procesor | 28 MHz (mieści się i w 14, prawie w 7; przy 3,5 cały dźwięk na pierwszym AY, jak u Pentagona) | 14 MHz (na Covoxie mieści się i w 7, z General Sound i w 3,5; na Covoxie przy 3,5 cały dźwięk na pierwszym AY, jak u Pentagona) | 3,5 MHz: 25 obrazów na sekundę, 21–24 w najbardziej obciążonych miejscach (od mostu 80); build turbo przy 7 lub 14 MHz (Pentagon 1024 SL, Scorpion ZS 256 Turbo+, ZX Evolution): dwa ekrany, 50 obrazów na sekundę | 3,5 MHz: 12–20 obrazów na sekundę, gra w tempie Atari |
| TV | PAL 50 Hz lub NTSC 60 Hz (CAPS + 1) | PAL 50 Hz | PAL 50 Hz | PAL 50 Hz |
| Szczegóły | [next/README.pl.md](next/README.pl.md) | [tsconf/README.pl.md](tsconf/README.pl.md) | [pentagon/README.pl.md](pentagon/README.pl.md) | [pentagon/README.pl.md](pentagon/README.pl.md) |

Gra jest kompletna na wszystkich trzech: tryb attract, gry 1-8 (start od mostu 1, 5, 20 lub 50;
jeden gracz albo dwóch na zmianę), samolot, paliwo i składy, wrogowie, czołgi, pociski
helikopterów, mosty, punkty, życia, rekord, pauza, panel; na Next i TS-Conf także przewijany
napis z tęczowym logo. Wszystkie trzy są w kolorze i grają wszystkie dźwięki. Na prawdziwym sprzęcie jeszcze nie były
uruchamiane: wszystkie sprawdzane są na emulatorze
[Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (jego rdzeniach Next, TSConf i Pentagon). Wersja 48K (w porcie Pentagon, w toku) jest czarno-biała.

## Skąd wziąć

Programy są budowane na GitHubie przy każdym pushu:
[Actions](https://github.com/djdron/river_raid_zx/actions), workflow `build`, jego cztery artefakty: `river_raid.nex`,
`river_raid.spg`, `river_raid.scl` i `river_raid.tap`. Potrzebny jest własny `River_Raid.rom`: obraz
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
[next/README.pl.md](next/README.pl.md). Na TS-Conf i Pentagonie klawisz T pokazuje pracę klatki na
ramce; na TS-Conf CAPS + 3 szybkość procesora; na Pentagonie C kolor albo czarno-biało.
Na Next i TS-Conf C przełącza kolory NTSC lub PAL, a V model kolorów Altirra lub atari800, jak w porcie C++.

## Jak to jest sprawdzane

Wszystko, co zmienia zachowanie gry, robi się najpierw w porcie C++, potem we wspólnym kodzie
wszystkich portów (`src/`). Każdy port ma swój test: program działa na rdzeniu Xpeccy+ bez okna obok
portu C++, z tym samym wejściem i tym samym licznikiem POKEY, i po każdej klatce są
porównywane: stan gry, generator rzeki, panel i obraz piksel po pikselu (`make check` dla wszystkich,
albo `make -C src/next check`, `make -C src/tsconf check`, `make -C src/pentagon check`; wymyślony gracz gra setki tysięcy
klatek). Program na Next porównano też z samym oryginalnym kartridżem na libatari800
(`make -C src/next check-original`).

## Budowanie

```
make deps          # sjasmplus, port C++ i Xpeccy+ do deps/ (git, kompilator C/C++, make, cmake, zlib)
make               # wszystkie: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg, src/pentagon/build/river_raid.scl, river_raid.tap
make -C src/next   # tylko na Next (make -C src/tsconf, make -C src/pentagon: tylko na nie)
```

Do budowania potrzebny jest tylko sjasmplus; testom reszta i twój ROM w `rom/River_Raid.rom`.

## Repozytorium

| Ścieżka | Co |
|---|---|
| `src/` | wspólny kod wszystkich portów: logika gry, generator rzeki, rozmieszczanie obiektów i kolizje, znaki panelu, sterownik dźwięku i emulacja POKEY (to, czym maszyny się różnią, pod `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`) |
| `src/next/` | własny kod ZX Spectrum Next, jego Makefile, narzędzia i testy ([next/README.pl.md](next/README.pl.md)) |
| `src/tsconf/` | własny kod TS-Conf, jego Makefile, narzędzia i testy, program dla General Sound w `gs/` ([tsconf/README.pl.md](tsconf/README.pl.md)) |
| `src/pentagon/` | własny kod Pentagona, jego Makefile, narzędzia i testy ([pentagon/README.pl.md](pentagon/README.pl.md)) |
| `Makefile`, `tools/` | `make` i `make check` dla wszystkich portów, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | budowanie na GitHubie: .nex, .spg, .scl, .tap i .tap wersji 48K |
| [docs/HOW_IT_WORKS.pl.md](docs/HOW_IT_WORKS.pl.md) | jak obraz, kolizje i dźwięk Atari zrobiono na Next, na TS-Conf i na Pentagonie, dla wszystkich |
| [next/NOTES.pl.md](next/NOTES.pl.md) | jak zrobiono program na Next i co ustalono, z liczbami |
| [tsconf/NOTES.pl.md](tsconf/NOTES.pl.md) | własne sprawy portu na TS-Conf: płyta, przerwanie, General Sound i Covox, start, z liczbami |
| [pentagon/NOTES.pl.md](pentagon/NOTES.pl.md) | własne sprawy portu na Pentagona: obraz rysowany za promieniem, kod linii rzeki, sprite'y, dyskietka, z liczbami |
| [CODE.pl.md](CODE.pl.md) | wspólny kod wszystkich portów procedura po procedurze: gra, rzeka, kolizje, dźwięk |
| [next/CODE.pl.md](next/CODE.pl.md) | własne pliki Next procedura po procedurze, z liczbami zmierzonymi na nim |
| [tsconf/CODE.pl.md](tsconf/CODE.pl.md) | kod źródłowy w asemblerze na TS-Conf procedura po procedurze i czym obie maszyny się różnią |
| [pentagon/CODE.pl.md](pentagon/CODE.pl.md) | kod źródłowy w asemblerze na Pentagona procedura po procedurze |
| [HANDOFF.pl.md](HANDOFF.pl.md) | stan projektu, by kontynuować pracę |

## Licencja

Własny kod i dokumentacja projektu są na licencji MIT, zob. [LICENSE](LICENSE).
`src/next/palette.inc`, `palettes.inc` i `src/tsconf/palette_ts.inc`, `palettes_ts.inc` zrobiono z modelu palety portu C++ (MIT).
`src/font.inc` to czcionka AltirraOS (Copyright (C) 2008-2018 Avery Lee; wolno kopiować i
rozpowszechniać z jej informacją, którą plik zachowuje), jak w porcie C++: ROM systemu Atari
nie jest częścią kartridża. Testy używają [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) i asemblera [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); nie są
dołączone, `make deps` je pobiera. Sam River Raid (ROM, jego kod, grafika i dźwięk) należy do
właścicieli praw i ta licencja go nie obejmuje.
