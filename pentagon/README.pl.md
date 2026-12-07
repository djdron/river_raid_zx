# River Raid na Pentagona 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | Polski | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Port na Pentagona 128: Z80 z zegarem 3,5 MHz, 128K, jeden AY, TR-DOS. Jego własne pliki, Makefile
i budowanie są w `src/pentagon/`. Sama gra (jej logika, wyświetlanie, generator rzeki, znaki
panelu, sterownik dźwięku) to kod wspólny z portami na ZX Spectrum Next i TS-Conf w `src/`
([strona główna](../README.pl.md)), pokazany po pentagonowemu: czarno-biało, na zwykłym ekranie
Spectrum. 50 Hz: klatka maszyny.

Jedna dyskietka, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. Program sam znajduje twój
kartridż: plik `RIVERRAI.D` w stacji A lub B (niżej).

Jak to zrobiono i co wyszło po drodze, z liczbami: [NOTES.pl.md](NOTES.pl.md). Kod źródłowy
procedura po procedurze: [CODE.pl.md](CODE.pl.md). Jak gra działa na wszystkich maszynach, dla
wszystkich: [docs/HOW_IT_WORKS.pl.md](../docs/HOW_IT_WORKS.pl.md).

- Obraz: jeden ekran (A), czarno-biały: brzeg czarny, krawędź co drugi punkt, woda biała. Rzeka
  ma 240 punktów szerokości (160 taktów koloru Atari 1,5 raza szerszych: takt to 2 punkty, potem
  1) i 160 linii wysokości; pod nią 32 linie panelu. Obraz co 2 klatki gry: 25 na sekundę.
- Nie ma drugiego ekranu: każdy obraz jest rysowany prosto w pokazywany ekran, za promieniem
  (linia dopiero po tym, jak promień ją przeczytał, i gotowa, zanim przeczyta ją klatkę później),
  z wyłączonymi przerwaniami. Bez rozdarć i bez migotania.
- Rzeka: każda linia jest raz, gdy gra ją tworzy, zamieniana w kod, który wypisuje jej 30 bajtów
  (`LD DE,nn` / `PUSH DE`, czerń przez `PUSH BC`), trzymany w pierścieniu w banku 3. Obraz
  wykonuje kod 160 linii, po jednym na linię ekranu.
- Obiekty, samolot, jego pocisk, czołg i rakiety idą na rzekę przez OR (odrzutowce i czołg przez
  XOR: białe na czarnym brzegu). Ich obrazy są robione przy starcie, już poszerzone i przesunięte
  w prawo o 0-7 punktów (banki 7 i 6), i rysowane z góry na dół według ich linii.
- Dekoracje (domy, drogi, góry) są w samym obrazie linii rzeki.
- Panel: punkty, wskaźnik paliwa i jego igła, życia i most, 3 wiersze znaków, pisane, gdy się
  zmieniają. Bez przewijanego napisu i tęczowego logo.
- Dźwięk: czyste tony na AY (sygnał startu, silnik, strzały, rakiety: jeden układ, trzy kanały).
  Szumów (wybuchy, szum rzeki) nie ma.
- Sterowanie: Q A O P, Space lub M strzał, Enter START, G SELECT, H pauza, T praca klatki na
  ramce; joystick Kempston (port $1F).

Szybkość, na Pentagonie z Xpeccy+ (klatki gry na sekundę, z 50 Atari; obrazy na sekundę, z 25):

| przebieg | gra | obrazy |
|---|---|---|
| tryb attract, 3 000 klatek | 48,7 | 25,0 |
| wymyślony gracz, od początku | 48,3 | 24,8 |
| pełna prędkość, ciągle strzelając, od początku (`-stress`) | 47,8 | 24,6 |
| wymyślony gracz od mostu 5, nie może się rozbić, 15 000 klatek | 44,9 | 22,6 |
| wymyślony gracz od mostu 80, 15 000 klatek | 44,5 | 22,4 |
| `-stress` od mostu 80, 15 000 klatek | 43,6 | 21,9 |
| wymyślony gracz od mostu 80, nie może się rozbić, 30 000 klatek (do mostu 106) | 36,8 | 18,4 |
| `-stress` od mostu 80, nie może się rozbić, 30 000 klatek (do mostu 125) | 33,7 | 16,9 |

Gdy praca jednego obrazu zajmuje więcej niż 2 klatki, zajmuje 3, i gra idzie odpowiednio wolniej. Od mostu 80 wymyślony gracz często się rozbija (około 45 razy w 15 000 klatek), a obrazy resetu są lekkie; bez rozbić, przy wszystkich slotach zajętych, to dwa ostatnie wiersze.

Pamięć: $4000 ekran A, zmienne i stos; $6000 RAM Atari (jego $0000-$1FFF) z tabelami portu w jego
dziurach; $8000 program (bank 2; rysowanie sprite'ów od $9E00, kartridż od $A000, jego dane
używane od $B48D); pod $C000 gra (bank 0), kod linii rzeki (bank 3), obrazy sprite'ów (banki 7 i
6). Banki 1 i 4 są wolne.

Te polecenia działają w `src/pentagon/` (z góry: `make -C src/pentagon …`; `make deps` na górze):

    make            build/river_raid.scl: gra na obrazie dyskietki TR-DOS (RUN "RIVERRAI"),
                    bez kartridża
    make trd-rom    build/river_raid_rom.trd: to samo z twoim ROM-em (RIVERRAI.D): tylko twoje,
                    zachowaj dla siebie
    make check      uruchamia testowe budowanie na Pentagonie z Xpeccy+ i porównuje je z portem
                    C++ po każdej klatce (FRAMES=... ile, domyślnie 3000), potem bootuje
                    dyskietkę z twoim ROM-em (ROM-y Pentagona z Xpeccy+ i TR-DOS 5.04T)

.scl jest też budowany na GitHubie (workflow `build`: jego artefakt). Kartridż: połóż
River_Raid.rom (8192 bajty) na dyskietce w stacji A lub B jako plik `RIVERRAI.D` (nazwa i typ w
dowolnej wielkości liter; robi to `make trd-rom`). Bez niego: komunikat ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), a po klawiszu stacje są przeglądane od nowa. Do
pierwszego obrazu ekran jest czarny.

`build/tools/pncheck` też gra: `-bot N` (wymyślony gracz), `-stress`, `-start N`; PNBRIDGE=n
(każda gra od mostu n), PNGHOST=1 (samolot nie może się rozbić), NXGAME=n; PNPROF, PNSLOW,
PNOVER=plik (gdzie idzie czas: `tools/slow.py`, `tools/over.py`), PNBEAM=plik (zapisy każdego
obrazu wobec promienia: `tools/beam.py`), PNLINES=plik, PNWAV/PNWAVCPP=plik (tony AY i portu C++,
do posłuchania). `pncheck -trd dyskietka build klatki out.ppm` bootuje dyskietkę.
