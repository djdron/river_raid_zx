# River Raid na Pentagona 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | Polski | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Port na Pentagona 128: Z80 z zegarem 3,5 MHz, 128K, jeden AY, TR-DOS. Jego własne pliki, Makefile
i budowanie są w `src/pentagon/`. Sama gra (jej logika, wyświetlanie, generator rzeki, znaki
panelu, sterownik dźwięku) to kod wspólny z portami na ZX Spectrum Next i TS-Conf w `src/`
([strona główna](../README.pl.md)), pokazany po pentagonowemu: na zwykłym ekranie Spectrum, w
kolorze (atrybutami) albo czarno-biało. 50 Hz: klatka maszyny.

Są dwie wersje: wersja 128K (3,5 MHz: Pentagon 128, ZX Spectrum 128K i +2) rysuje obraz w jedyny
ekran za promieniem; wersja turbo (7 lub 14 MHz: Pentagon 1024 SL, Scorpion ZS 256 Turbo+, ZX
Evolution) rysuje w niepokazywany ekran i pokazuje go od następnego INT, obraz co klatkę (niżej).
Obie są na dyskietce i na taśmie: test szybkości przy starcie wczytuje tę, która pasuje. Włącz
turbo przed wczytaniem.

Jedna dyskietka, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. BASIC wczytuje `RIVERRAS`, test
szybkości (klatka liczona pod $8000), a potem przy 7 MHz lub więcej `RIVERRAT` (wersję turbo), w
przeciwnym razie `RIVERRAI` (wersję 128K). Program sam znajduje twój kartridż: plik `RIVERRAI.D`
w stacji A lub B (niżej).

Jedna taśma, `river_raid.tap`, dla ZX Spectrum 128K i +2 (Tape Loader w menu 128) i dla maszyn z
turbo: najpierw test szybkości, potem wersja 128K, potem wersja turbo, wczytywana na nią przy
7 MHz lub więcej (szybkie wczytywanie emulatora albo płyta wczytująca z włączonym turbo); przy
3,5 MHz wersja 128K przeskakuje blok wersji turbo (na prawdziwym 128K około 100 s taśmy więcej).
Wersja 128K przy starcie rozpoznaje maszynę po długości ramki i rysuje obraz według jej
promienia. Kartridż idzie na taśmę po grze jako plik CODE (`tools/rom2tap.py` go dopisuje;
`tools/rom2trd.py` kładzie go na dysk).

Trzecia wersja, dla ZX Spectrum 48K, jest w toku: `river_raid48.tap` (`make tap48`), kolorowa
(atrybutami; C czarno-biała), z dźwiękiem AY, gdzie jest. `LOAD ""` ją wczytuje, a ona prosi o
kartridż na taśmie za nią, jak wersja 128K. Bez stronicowania i z jednym ekranem rysuje każdy
obraz od nowa z pierścienia kodu linii rzeki (każda linia raz zamieniona na kod, który ją
wypycha, krótszy niż w 128K: najczęstsze słowa w rejestrach), za promieniem, po dwa wiersze, dwa
wiersze każdego sprite'a zaraz po wierszach rzeki (każdy sprite na własnym małym stosie), więc
sprite nigdy nie migocze kawałkami: promień może złapać bez niego najwyżej dwa jego wiersze
(około jednego wiersza na obraz, na ramkę). Górne 16 wierszy rzeki zostaje czarnych (jak w
kolorze na 128K), każda linia jest robiona, gdy dochodzi do wiersza 16. Obraz jest dłuższy niż
ramka, więc dolne wiersze czasem pokazują się ramkę później; gra trzyma prawie szybkość Atari:
49,5–49,6 swoich ramek na sekundę, 20,4, 16,5, 14,9 i 12,5 obrazu (start, wymyślony gracz od
mostów 1, 20 i 50; [NOTES.pl.md](NOTES.pl.md), *Wersja na ZX Spectrum 48K*).

Jak to zrobiono i co wyszło po drodze, z liczbami: [NOTES.pl.md](NOTES.pl.md). Kod źródłowy
procedura po procedurze: [CODE.pl.md](CODE.pl.md). Jak gra działa na wszystkich maszynach, dla
wszystkich: [docs/HOW_IT_WORKS.pl.md](../docs/HOW_IT_WORKS.pl.md).

- Obraz: punkty są te same w kolorze i czarno-biało: na brzegu niewiele punktów (według jego
  odcienia), krawędź co drugi punkt, woda pusta. W kolorze (przełącza C; program startuje w
  kolorze) atrybuty dają papier: pola brzegu zielone, pola z wodą błękitne, droga mostu biała,
  atrament czarny; bez BRIGHT; górne 16 linii rzeki zostaje czarne. Rzeka ma 240 punktów
  szerokości (160 taktów koloru Atari 1,5 raza szersze: takt to 2 punkty, następny 1) i 160 linii
  wysokości; pod nią 32 linie panelu. Obraz co 2 klatki gry, 25 na sekundę, albo co 3, dopóki w 2
  się nie mieści (16,7 na sekundę): gra trzyma tempo Atari. Wersja turbo: obraz co klatkę, 50 na
  sekundę (spóźniony pokazany klatkę później, następny nie rysowany).
- Wersja 128K nie ma drugiego ekranu: każdy obraz jest rysowany prosto w pokazywany ekran za
  promieniem (linia dopiero gdy promień ją przeczytał, i zanim przeczyta ją klatkę później), z
  wyłączonymi przerwaniami: najpierw linie koloru, potem linie rzeki, potem sprite'y. Bez rwania,
  bez migotania.
- Wersja turbo ma dwa: obraz idzie w niepokazywany (ekran B, bank 7, gdy pokazany jest A, potem A),
  w tej samej kolejności, jako pierwszy w cyklu, zaraz po INT, przy wyłączonych przerwaniach, i jest
  pokazywany od następnego INT; bez czekania na promień. Panel jest
  rysowany w A i kopiowany do B po zmienionych znakach.
- Rzeka: każda linia raz, gdy gra ją robi, zamienia się w kod, który wypisuje jej 30 bajtów
  (`LD DE,nn` / `PUSH DE`, czarne `PUSH BC`); leży w pierścieniu (w banku 6; w wersji turbo na
  stronie $8000, widocznej, jakikolwiek ekran jest pod $C000). Obraz to 160 takich kodów, jeden na
  linię ekranu. Linie koloru (jedna na 8 linii) to kod tego samego rodzaju.
- Obiekty, samolot, jego pocisk, czołg i rakiety nakładane są na rzekę przez OR (odrzutowce
  przez XOR, czołg przez maskę: widoczny na każdym wzorze). Ich obrazki robione są przy starcie
  rozciągnięte; wersja 128K robi je też przesunięte w prawo o 0-7 punktów (banki 7, 3 i 4) i rysuje
  linia po linii, na zmianę od lewej do prawej i z powrotem; wersja turbo trzyma je
  nieprzesunięte obok ekranu B w banku 7 i przesuwa każdą linię podczas rysowania (w rejestrach,
  czytaną przez `POP`), nic poza krawędzie ekranu. Skład paliwa i samolot zawsze w grubszej
  wersji, balon z cienkimi linkami po obu stronach, pocisk zawsze 2 punkty szerokości, most z
  ditheringiem (ciemniejszy niż droga) zamiast czarnego. Wzór mostu porusza się razem z jego obrazem, tak samo we wszystkich trzech wersjach.
- Dekoracje (domy, drogi, góry) są po prostu w obrazie linii rzeki.
- Panel: punkty, wskaźnik paliwa i jego igła, życia i most, 3 linie znaków, pisane, gdy się
  zmieniają. Bez przewijanego napisu i tęczowego logo. Znaki gracza są pomijane, gdy na Atari migają (gdy samolot czeka albo rzeka się zapełnia).
- Dźwięk: wszystko na AY. Czyste tony (sygnał startu, silnik, strzały, rakiety) jak na innych
  maszynach; szumy POKEY (dudnienie silnika, katastrofa, wybuchy, rozerwanie pocisku) szumem AY
  przez niski ton, rakieta helikoptera brzęczy (ton i szum). Ten sam kod gra dźwięk TS-Conf i
  Nexta przy 3,5 MHz.
- Sterowanie: Q A O P, spacja lub M ogień, Enter START, G SELECT, H pauza, C kolor albo
  czarno-biało, T praca klatki na ramce (biały INT i przygotowanie, zielony panel, błękitny dźwięk
  i duszki na obrazie, czerwony wyświetlanie, żółty obraz, niebieski logika, purpurowy linia rzeki,
  czarny czekanie); joystick Kempston (port $1F).

Szybkość wersji 128K na Pentagonie i ZX Spectrum 128K w Xpeccy+, w kolorze (klatki gry na
sekundę, z 50 u Atari; obrazy na sekundę, z 25; czas startu liczy się w pierwszych dwóch
wierszach; wymyślony gracz się nie rozbija):

| przebieg | Pentagon: gra | obrazy | 128K: gra | obrazy |
|---|---|---|---|---|
| tryb demonstracyjny, 3 000 klatek | 47,5 | 24,8 | 47,3 | 24,9 |
| pełna szybkość, ciągle strzelając, od startu (`-stress`), 3 000 klatek | 47,4 | 24,7 | 47,1 | 24,1 |
| wymyślony gracz od mostu 1, 9 000 klatek | 49,1 | 24,8 | 49,0 | 24,6 |
| wymyślony gracz od mostu 5, 15 000 klatek | 49,4 | 24,7 | 49,3 | 23,9 |
| wymyślony gracz od mostu 80, 30 000 klatek | 49,6 | 23,1 | 49,5 | 21,1 |
| `-stress` od mostu 80, 30 000 klatek | 49,3 | 19,5 | 49,5 | 17,6 |

Gdy praca obrazu nie mieści się w 2 klatkach, następne cykle trwają po 3 klatki, dopóki pracy
jest dużo: gra trzyma tempo Atari, a obrazów rysuje się mniej. Na 24 trasach mostów 1-20 (ziarna
wymyślonego gracza 1-24, po 18 500 klatek): na Pentagonie 3 828 cykli z 3 z 220 211, łącznie 173
klatki gry stracone; na 128K 13 240 i 603. Z pracy cyklu kod linii rzeki to ćwierć (~37 000
taktów), rysowanie sprite'ów ~13 400.

Wersja turbo (obrazy na sekundę, z 50; wymyślony gracz się nie rozbija; po 3 000 klatek, gra z
czasem startu 49,1–49,5; od mostu 80 20 000 klatek):

| przebieg | Pentagon 1024 SL, 7 MHz | przy 14 MHz | Scorpion ZS 256 Turbo+, 7 MHz |
|---|---|---|---|
| tryb demonstracyjny | 50,0 | 50,0 | 50,0 |
| wymyślony gracz od mostu 1 | 50,0 | 50,0 | 50,0 |
| wymyślony gracz od mostu 20 | 50,0 | 50,0 | 50,0 |
| `-stress` od mostu 20 | 50,0 | 50,0 | 50,0 |
| `-stress` od mostu 50 | 50,0 | 50,0 | 48,1 |
| wymyślony gracz od mostu 80 | 50,0 | 50,0 | 49,0 |

Na Pentagonie 1024 SL przy 7 MHz żaden cykl się nie spóźnia: praca klatki średnio ~82 000–107 000
taktów ze 143 360, najcięższa z 60 000 klatek przy pełnej szybkości od mostu 80 (do mostu 136)
139 700. Turbo Scorpiona czeka przy każdym dostępie do RAM, gdy promień jest na ekranie (jego PLD:
niżej), więc praca jest tam ~12% większa i najcięższe klatki się nie mieszczą: 157 spóźnionych
cykli z 1 na 20 000 klatek od mostu 80. Obraz spóźnionego cyklu jest pokazywany klatkę później, a
następny cykl obrazu nie rysuje, więc gra trzyma tempo: 49,8 klatki gry na sekundę od mostu 80,
48,9 w `-stress` od mostu 50 (z czasem startu; wcześniej 44,6, gdy późny INT przychodził podczas
rysowania sprite'ów i przepadał).

Wersja 48K (w toku) na ZX Spectrum 48K z Xpeccy+, z dźwiękiem (wymyślony gracz nie może się
rozbić od mostów 50 i 80; rozdarte obrazy: dolne linie pokazane klatkę później):

| przebieg | gra | obrazy | rozdarte | od linii (średnio) |
|---|---|---|---|---|
| tryb demonstracyjny, 3 000 klatek | 42,8 | 16,0 | 39% | 141 |
| wymyślony gracz od startu, 9 000 klatek | 43,2 | 17,8 | 59% | 141 |
| `-stress` od startu, 20 000 klatek | 43,3 | 17,7 | 48% | 140 |
| wymyślony gracz od mostu 80, 20 000 klatek | 35,0 | 14,8 | 99% | 130 |
| `-stress` od mostu 50, 20 000 klatek | 35,1 | 12,9 | 98% | 130 |

Obraz trwa tam średnio ~93 000–111 000 taktów, do ~131 000 (144 linie rzeki po ~556, reszta to
duszki), klatka 69 888: rysuje się go z wyłączonymi przerwaniami, więc INT-y w nim przepadają, a
gra jest wolniejsza niż na Atari. Z taktowaniem Pentagona ta sama wersja od mostu 80: 15,2 obrazu
na sekundę, gra 35,2.

Szybkość procesora jest mierzona przy starcie, jeszcze raz w każdym resecie (katastrofa, nowa
gra) i gdy cykle z 2 klatek (przy 14 MHz z 1) raz po raz się spóźniają: turbo przełączone w dół
lub z 7 na 14 jest zauważane po kilku klatkach, włączone od 3,5 MHz przy najbliższej katastrofie.
Wersja turbo zostaje przy cyklach z 1: obraz spóźnionego jest pokazywany przy następnym INT, a 3
spóźnienia z rzędu to nowy pomiar szybkości.

„7 MHz” to nie to samo na każdej maszynie: Pentagon 1024 SL (taki, jaki ma Xpeccy+) działa w turbo
bez oczekiwań; Scorpion ZS 256 Turbo+ (jego PLD `turbo.jed`, 15.3) trzyma WAIT przy dostępie do
RAM, aż wideo zwolni pamięć: jeden punkt z czterech na liniach ekranu, jeden z dwóch na ramce;
ATM Turbo 2+ (według schematu v7.10) czeka na następny cykl swojej pamięci (co 2 punkty), ile
taktów — decydują opóźnienia bramek (`PNMACHINE=ATMTP`, niżej); jego klatka jest też najkrótsza,
69 888 taktów przy 3,5 MHz. Klatki: Pentagon 71 680, Scorpion Turbo+ 70 784 (316 linii).

Pamięć (wersja 128K): $4000 ekran A, zmienne i stos; $6000 RAM Atari ($0000-$1FFF) z tablicami
portu w jego dziurach; $8000 program (bank 2; kod, którego start nie potrzebuje, kopiowany jest
na końcu startu na kod startu, rysowanie sprite'ów pod $A000, kartridż pod $A000-$BFFF, jego
dane używane od $B48D); pod $C000 gra (bank 0), kod linii rzeki i linii koloru (bank 6), obrazki
sprite'ów (banki 7 i 3), klatki czołgu i kod kopiowany przy starcie (bank 4), dekoracje (bank 1).
Wersja turbo: tablica IM 2 pod $5B00; pierścień linii rzeki na stronie $8000 ($8A77-$B3FF) obok
programu; bank 7 ekran B, obrazki sprite'ów i ich mapy, klatki czołgu, rysowanie sprite'ów, kod
koloru (bloki jego linii w dwóch kopiach, po jednej na ekran); bank 4 budowniczy linii, bank 3 kod i znaki panelu, bank 1 dekoracje.
Wersja 48K: bez przełączania banków (banki 5, 2, 0 pod $4000, $8000, $C000); program w stronie
$8000 i w banku 0; obrazy linii rzeki w 172 przegródkach po 32 bajty, gdzie jest miejsce (strona
$8000 do danych kartridża pod $B48D, na kodzie startu; koniec banku 0; $5B00; $6F40 w RAM-ie Atari);
kod 6502 kartridża pod $A000-$B48C nieużywany, program leży na nim.

Te polecenia działają w `src/pentagon/` (z góry: `make -C src/pentagon …`; `make deps` w
katalogu głównym):

    make            build/river_raid.scl: gra na obrazie dyskietki TR-DOS (RUN "RIVERRAI"), obie
                    wersje i test szybkości, bez kartridża; i taśma make tap
    make trd-rom    build/river_raid_rom.trd: to samo z twoim ROM na dyskietce (RIVERRAI.D):
                    tylko twoje, nie rozdawaj
    make check      uruchamia wersję testową na Pentagonie w Xpeccy+ i porównuje ją z portem
                    C++ po każdej klatce (FRAMES=... ile, domyślnie 3000), potem bootuje
                    dyskietkę z twoim ROM (ROM-y Pentagona z Xpeccy+ i TR-DOS 5.04T), na
                    Pentagonie i na Pentagonie 1024 SL przy 7 MHz (wersja turbo)
    make tap        build/river_raid.tap: gra na taśmie (ZX Spectrum 128K, +2 i maszyny z turbo),
                    bez kartridża
    make tap-rom    build/river_raid_rom.tap: to samo z twoim ROM: tylko dla ciebie
    make check128   wersja testowa na ZX Spectrum 128K w Xpeccy+ wobec portu C++, potem taśma z
                    twoim ROM odtworzona tam (jego ROM-y 128K), potem szybko wczytana przy
                    7 MHz (wersja turbo)
    make turbo      sama wersja turbo i jej wersja testowa (build/turbo/build)
    make check-turbo  jej przebieg na Pentagonie 1024 SL i Scorpionie ZS 256 Turbo+ z Xpeccy+ przy 7 MHz
                    jej obrazy wobec obrazów 128K w tych samych przebiegach (start, most 2)
    make tap48      build/river_raid48.tap: wersja 48K na taśmie (LOAD ""), bez kartridża
    make tap48-rom  build/river_raid48_rom.tap: to samo z twoim ROM-em: tylko dla ciebie
    make z48        testowa kompilacja wersji 48K (build/z48/build)
    make check48    jej przebieg na ZX Spectrum 48K z Xpeccy+ wobec portu w C++, potem taśma 48K
                    z twoim ROM-em odtworzona tam (LOAD "" wpisywane)
                    jej obrazy wobec obrazów 128K w tych samych przebiegach (start, most 2)

.scl jest budowany też na GitHubie (workflow `build`: jego artefakt). Kartridż: połóż
River_Raid.rom (8192 bajty) na dyskietce w stacji A lub B jako plik `RIVERRAI.D` (nazwa i typ w
dowolnej wielkości liter; robi to `make trd-rom`). Bez niego komunikat ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), a po klawiszu stacje są przeglądane ponownie. Do
pierwszego obrazu ekran jest czarny.

`build/tools/pncheck` także gra: `-bot N` (wymyślony gracz), `-stress`, `-start N`; PNBRIDGE=n
(każda gra od mostu n), PNGHOST=1 (samolot się nie rozbija), NXGAME=n; PNPROF, PNSLOW, PNOVER=file
(dokąd idzie czas: `tools/slow.py`, `tools/over.py`; PNLONG=n: cykle dłuższe niż n klatek, 1 dla
wersji turbo), PNCYC=file (klatki i praca każdego cyklu: `tools/cycles.py` porównuje dwie wersje
cykl po cyklu), PNBEAM=file (zapisy każdego obrazu względem promienia: `tools/beam.py`),
PNCOLOUR=n (kolor i czarno-biało na zmianę co n klatek), PNLINES=file, PNWAV/PNWAVCPP=file (dźwięk
AY i portu C++, do posłuchania), PNSPR (wpisy sprite'ów na końcu).
`pncheck -trd disk build frames out.ppm` bootuje dyskietkę. `PNMACHINE=ZX128` uruchamia to
wszystko na 128K; `pncheck -tap taśma build klatki out.ppm` odtwarza tam taśmę (PNTAPEFLASH=1:
wczytana od razu, turbo włączone od początku).

PNTURBO=2: turbo włączone (procesor dwa razy szybszy, klatka ta sama; 4: 14 MHz); PNTURBOAT=f:m:
przełączone na m przy klatce gry f, szybkość i cykle, jak je widzi program, wypisywane przy każdej
zmianie. PNMACHINE=P1024 lub SCORPTP: Pentagon 1024 SL lub Scorpion ZS 256 Turbo+ z Xpeccy+, ich
turbo to turbo płyty (ustawiane po resecie); PNMACHINE=ATMTP: klatka ATM Turbo 2+ i oczekiwania
jego turbo na rdzeniu Pentagona (PNATMWAIT=bv: b 0 lub 1 oczekiwanie więcej na dostęp, v 1: wideo
zatrzymuje jeden cykl z czterech na liniach ekranu; n bez oczekiwań). Z wersją turbo pncheck
sprawdza też, czy każdy zapis sprite'a trafia na jego miejsce i czy panel ekranu B jest taki jak
w A, gdy jest pokazywany.

Praca każdej klatki: PNFRAMES=file (wiersz na klatkę: praca, takty kodu linii rzeki, obrazy,
cykle; PNCOUNT=nazwa@bank,...: także wywołania każdego), PNHEAVY=n z PNFRAMEPROF=file (takty pod
każdym adresem w klatkach od n taktów osobno od reszty; PNFRAMEFROM=n od klatki n). Ekrany:
PNSHOT=prefiks (pokazany ekran co PNSHOTN klatek), PNSHOTHASH=file (jego hash co klatkę;
PNHASH31=1: bez kolumny 31, pod czernią), PNTAPSHOT=prefiks (podczas wczytywania taśmy).

PNOVLO/PNOVHI (więcej obrazów w PNOVER), PNPHASE=1 (takty PNOVER także według części cyklu),
PNSPRB=1, PNSND=1, PNSKIP=1 (ile w najlepszym razie dałoby pominięcie pracy: bajty sprite'ów nad
pustymi, AY przy niezmienionym POKEY, słowa, które już są na ekranie); `tools/routes.sh`
(FRAMES=n) gra ziarnami 1-27 wymyślonego gracza od mostu 1 i liczy wolne obrazy ze wszystkich.

Wersja 48K: `PNMACHINE=ZX48` (rdzeń ZX Spectrum 48K z Xpeccy+: jego układ, $4000-$7FFF
spowalniane, bez przełączania banków; `-tap` z nim odtwarza taśmę 48K, wpisując `LOAD ""`); pncheck
sprawdza przegródkę każdej linii i każdą linię każdego obrazu wobec jej linii według pasów obrazu, a
promień według linii (rozdarte obrazy, linia rozdarcia). PNSPAN=a,b (takty od INT do etykiety a i od
a do etykiety b), PNSPR=1 (czas sprite'ów według rodzaju, ich przygotowanie i linie), PNSHOTTANK=1
(PNSHOT tylko tam, gdzie czołg styka się z obiektem), PNBMDBG=1 (czasy pierwszej rozdartej linii),
PNWATCH=hex (zmiany bajtu i PC), PNROWS=1 (błędne linie i sprite'y nad nimi), PNDUMP=file (64K na
końcu). PNSTART=1 (początek pierwszej linii rzeki po INT, w tysiącach). Każda wersja: PNFREE=a-b,c-d
(hex; te bajty w klatce 30 wypełnione szumem, na końcu odcinki, w które nic nie zapisano: pamięć,
której gra nie używa, jeśli przebieg wciąż jest ten sam), PNSPLOW=1 (najniższy punkt stosu powyżej
$5C00), PNBORDER=file (T włączone, każda zmiana koloru ramki i każdy INT, według taktów).
