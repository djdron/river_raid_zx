# River Raid na Pentagona 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | Polski | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Port na Pentagona 128: Z80 z zegarem 3,5 MHz, 128K, jeden AY, TR-DOS. Jego własne pliki, Makefile
i budowanie są w `src/pentagon/`. Sama gra (jej logika, wyświetlanie, generator rzeki, znaki
panelu, sterownik dźwięku) to kod wspólny z portami na ZX Spectrum Next i TS-Conf w `src/`
([strona główna](../README.pl.md)), pokazany po pentagonowemu: na zwykłym ekranie Spectrum, w
kolorze (atrybutami) albo czarno-biało. 50 Hz: klatka maszyny.

Jedna dyskietka, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. Program sam znajduje twój
kartridż: plik `RIVERRAI.D` w stacji A lub B (niżej).

Jedna taśma, `river_raid.tap`, dla ZX Spectrum 128K i +2 (Tape Loader w menu 128): ten sam
program, który przy starcie rozpoznaje maszynę po długości ramki i rysuje obraz według jej
promienia. Kartridż idzie na taśmę po grze jako plik CODE (`tools/rom2tap.py` go dopisuje;
`tools/rom2trd.py` kładzie go na dysk).

Jak to zrobiono i co wyszło po drodze, z liczbami: [NOTES.pl.md](NOTES.pl.md). Kod źródłowy
procedura po procedurze: [CODE.pl.md](CODE.pl.md). Jak gra działa na wszystkich maszynach, dla
wszystkich: [docs/HOW_IT_WORKS.pl.md](../docs/HOW_IT_WORKS.pl.md).

- Obraz: jeden ekran (A). Punkty są te same w kolorze i czarno-biało: na brzegu niewiele punktów
  (według jego odcienia), krawędź co drugi punkt, woda pusta. W kolorze (przełącza C; program
  startuje w kolorze) atrybuty dają papier: pola brzegu zielone, pola z wodą błękitne, droga mostu
  biała, atrament czarny; bez BRIGHT; górne 16 linii rzeki zostaje czarne. Rzeka ma 240 punktów
  szerokości (160 taktów koloru Atari 1,5 raza szersze: takt to 2 punkty, następny 1) i 160 linii
  wysokości; pod nią 32 linie panelu. Obraz co 2 klatki gry, 25 na sekundę, albo co 3, dopóki w 2
  się nie mieści (16,7 na sekundę): gra trzyma tempo Atari.
  Szybciej niż 3,5 MHz (turbo 7 MHz Pentagona 1024, 14 w ZX Evolution) obraz co klatkę, 50 na sekundę, i co 2,
  dopóki w 1 się nie mieści.
- Bez drugiego ekranu: każdy obraz jest rysowany prosto w pokazywany ekran za promieniem (linia
  dopiero gdy promień ją przeczytał, i zanim przeczyta ją klatkę później), z wyłączonymi
  przerwaniami: najpierw linie koloru, potem linie rzeki, potem sprite'y. Bez rwania, bez
  migotania.
- Rzeka: każda linia raz, gdy gra ją robi, zamienia się w kod, który wypisuje jej 30 bajtów
  (`LD DE,nn` / `PUSH DE`, czarne `PUSH BC`); leży w pierścieniu w banku 6. Obraz to 160 takich
  kodów, jeden na linię ekranu. Linie koloru (jedna na 8 linii) to kod tego samego rodzaju.
- Obiekty, samolot, jego pocisk, czołg i rakiety nakładane są na rzekę przez OR (odrzutowce
  przez XOR, czołg przez maskę: widoczny na każdym wzorze). Ich obrazki robione są przy starcie,
  już rozciągnięte i przesunięte w prawo o 0-7 punktów (banki 7, 3 i 4), i rysowane linia po
  linii, na zmianę od lewej do prawej i z powrotem. Skład paliwa i samolot zawsze w grubszej
  wersji, balon z cienkimi linkami po obu stronach, pocisk zawsze 2 punkty szerokości, most z
  ditheringiem (ciemniejszy niż droga) zamiast czarnego.
- Dekoracje (domy, drogi, góry) są po prostu w obrazie linii rzeki.
- Panel: punkty, wskaźnik paliwa i jego igła, życia i most, 3 linie znaków, pisane, gdy się
  zmieniają. Bez przewijanego napisu i tęczowego logo.
- Dźwięk: wszystko na AY. Czyste tony (sygnał startu, silnik, strzały, rakiety) jak na innych
  maszynach; szumy POKEY (dudnienie silnika, katastrofa, wybuchy, rozerwanie pocisku) szumem AY
  przez niski ton, rakieta helikoptera brzęczy (ton i szum). Ten sam kod gra dźwięk TS-Conf i
  Nexta przy 3,5 MHz.
- Sterowanie: Q A O P, spacja lub M ogień, Enter START, G SELECT, H pauza, C kolor albo
  czarno-biało, T praca klatki na ramce; joystick Kempston (port $1F).

Szybkość na Pentagonie i ZX Spectrum 128K w Xpeccy+, w kolorze (klatki gry na sekundę, z 50 u Atari;
obrazy na sekundę, z 25; czas startu liczy się w pierwszych dwóch wierszach; wymyślony gracz się
nie rozbija):

| przebieg | Pentagon: gra | obrazy | 128K: gra | obrazy |
|---|---|---|---|---|
| tryb demonstracji, 3 000 klatek | 47,5 | 24,8 | 47,3 | 24,9 |
| pełna prędkość, ciągle strzelając, od startu (`-stress`), 3 000 klatek | 47,5 | 24,7 | 47,3 | 24,7 |
| wymyślony gracz od mostu 1, 9 000 klatek | 49,1 | 24,9 | 49,0 | 24,6 |
| wymyślony gracz od mostu 5, 15 000 klatek | 49,4 | 24,7 | 49,3 | 24,1 |
| wymyślony gracz od mostu 80, 30 000 klatek | 49,6 | 23,1 | 49,5 | 21,4 |
| `-stress` od mostu 80, 30 000 klatek | 49,3 | 19,5 | 49,5 | 17,6 |

Gdy praca obrazu nie mieści się w 2 klatkach, następne cykle trwają po 3 klatki, dopóki pracy
jest dużo: gra trzyma tempo Atari, a obrazów rysuje się mniej. Na 24 trasach mostów 1-20
(ziarna wymyślonego gracza 1-24, po 18 500 klatek): na Pentagonie 3 828 cykli po 3 z 220 211,
w sumie stracone 173 klatki gry; na 128K 13 240 i 603. Z pracy cyklu kod linii rzeki to ćwierć
(~37 000 taktów), rysowanie sprite'ów ~13 400.

Przy 7 MHz (Pentagon w Xpeccy+ z włączonym turbo, `PNTURBO=2`), po 3 000 klatek, obrazów na
sekundę z 50: tryb demonstracji 50,0; wymyślony gracz od mostu 1 49,8, od mostu 20 49,3;
`-stress` od mostu 20 49,2, od mostu 50 47,8; gra wszędzie 48,6 (z czasem startu). Przy 14 MHz
(`PNTURBO=4`) 50,0 we wszystkich tych przebiegach, także `-stress` od mostu 50 (u wymyślonego
gracza 49,8–49,9: klatka w każdym resecie na pomiar szybkości); gra 49,1–49,3. Każdy obraz za
promieniem, także na 128K. Szybkość procesora jest mierzona na starcie, jeszcze raz w każdym
resecie (rozbicie, nowa gra), gdy cykle z 2 klatek (przy 14 MHz z 1) raz po raz się spóźniają, i
przy 7 MHz, gdy cykl z 1 jest dłuższy niż jego klatka: turbo przełączone w dół albo z 7 na 14
jest zauważane po kilku klatkach, włączone z 3,5 MHz przy najbliższym rozbiciu. Na Scorpionie ZS
256 Turbo+ w Xpeccy+ przy 7 MHz (`PNMACHINE=SCORPTP`) 49,4–50,0 we wszystkich tych przebiegach.

Pamięć: $4000 ekran A, zmienne i stos; $6000 RAM Atari ($0000-$1FFF) z tablicami portu w jego
dziurach; $8000 program (bank 2; kod niepotrzebny startowi jest na końcu startu kopiowany na
kod startu, rysowanie sprite'ów od $A000, kartridż na $A000-$BFFF, jego dane używane od $B48D);
od $C000 gra (bank 0), kod linii rzeki i linii koloru (bank 6), obrazki sprite'ów (banki 7 i 3),
klatki czołgu i kod kopiowany przy starcie (bank 4), dekoracje (bank 1).

Te polecenia działają w `src/pentagon/` (z góry: `make -C src/pentagon …`; `make deps` w
katalogu głównym):

    make            build/river_raid.scl: gra na obrazie dyskietki TR-DOS (RUN "RIVERRAI"),
                    bez kartridża
    make trd-rom    build/river_raid_rom.trd: to samo z twoim ROM-em na dyskietce
                    (RIVERRAI.D): tylko twoje, nie rozdawaj
    make check      uruchamia testową wersję na Pentagonie w Xpeccy+ i porównuje ją z portem w
                    C++ po każdej klatce (FRAMES=... ile, domyślnie 3000), potem bootuje
                    dyskietkę z twoim ROM-em (ROM Pentagona z Xpeccy+ i TR-DOS 5.04T)
    make tap        build/river_raid.tap: gra na taśmie (ZX Spectrum 128K, +2), bez
                    kartridża
    make tap-rom    build/river_raid_rom.tap: to samo z twoim ROM-em: tylko dla ciebie
    make check128   testowa wersja na ZX Spectrum 128K w Xpeccy+ wobec portu C++, potem
                    taśma z twoim ROM-em odtworzona tamże (jego ROM-y 128K)

.scl jest budowany też na GitHubie (workflow `build`: jego artefakt). Kartridż: połóż
River_Raid.rom (8192 bajty) na dyskietce w stacji A lub B jako plik `RIVERRAI.D` (nazwa i typ
dowolną wielkością liter; robi to `make trd-rom`). Bez niego komunikat ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), a po klawiszu stacje są przeszukiwane znowu.
Do pierwszego obrazu ekran jest czarny.

`build/tools/pncheck` też gra: `-bot N` (wymyślony gracz), `-stress`, `-start N`; PNBRIDGE=n (każda
gra od mostu n), PNGHOST=1 (samolot się nie rozbija), NXGAME=n; PNPROF, PNSLOW, PNOVER=file (dokąd
idzie czas: `tools/slow.py`, `tools/over.py`), PNCYC=file (klatki i praca każdego cyklu:
`tools/cycles.py` porównuje dwie wersje cykl po cyklu), PNBEAM=file (zapisy każdego obrazu względem
promienia: `tools/beam.py`), PNCOLOUR=n (kolor i czarno-białe na zmianę co n klatek), PNLINES=file,
PNWAV/PNWAVCPP=file (dźwięk AY i portu w C++, do odsłuchania), PNSPR (wpisy sprite'ów na końcu).
`pncheck -trd disk build frames out.ppm` bootuje dyskietkę. `PNMACHINE=ZX128` uruchamia to wszystko
na 128K; `pncheck -tap taśma build ramki out.ppm` odtwarza tam taśmę.

PNTURBO=2: turbo włączone (procesor dwa razy szybszy, klatka ta sama); PNTURBOAT=f:m:
przełączone na m w klatce gry f, szybkość i cykle, jak je widzi program, wypisywane przy każdej
zmianie. PNMACHINE=P1024 albo SCORPTP: Pentagon 1024 SL albo Scorpion ZS 256 Turbo+ z Xpeccy+,
turbo płyty (włączane po resecie).

PNOVLO/PNOVHI (więcej obrazów w PNOVER), PNPHASE=1 (takty PNOVER także według części cyklu),
PNSPRB=1, PNSND=1, PNSKIP=1 (ile w najlepszym razie dałoby pominięcie pracy: bajty sprite'ów nad
pustymi, AY przy niezmienionym POKEY, słowa, które już są na ekranie); `tools/routes.sh`
(FRAMES=n) gra ziarnami 1-27 wymyślonego gracza od mostu 1 i liczy wolne obrazy na wszystkich.
