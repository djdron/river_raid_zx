# River Raid na Pentagonie 128 — notatki

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | Polski | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Jak zrobiono port na Pentagona i co wyszło po drodze, z liczbami. Gra (jej logika, generator
rzeki, rozstawianie obiektów i kolizje, sterownik dźwięku) to kod wspólny dla wszystkich portów,
w `src/`: co o nim wiadomo, jest w [next/NOTES.pl.md](../next/NOTES.pl.md) przy Nexcie. Tu to, co
własne Pentagona (`src/pentagon/`). Procedury po kolei: [CODE.pl.md](CODE.pl.md).

## Maszyna, tak jak jest używana
- **Procesor**: Z80 3,5 MHz, 71 680 taktów na klatkę (320 linii po 224). Na Pentagonie nie ma
  spowalniania: każdy bank jest tak samo szybki. Brak instrukcji Z80N. ZX Spectrum 128K (+2)
  wykonuje ten sam program: 70 908 taktów na ramkę (311 linii po 228), banki 1, 3, 5, 7 i
  $4000-$7FFF zwalniają, gdy promień rysuje ekran (contention).
- **Pamięć**: $4000-$7FFF to zawsze bank 5 (ekran A, potem zmienne, stos i RAM Atari od $6000),
  $8000-$BFFF zawsze bank 2 (program, kartridż od $A000); zmienia się tylko $C000-$FFFF: bank 0
  (gra), 6 (kod linii rzeki i linii koloru), 7 (obrazki obiektów i ich mapy), 3 (obrazki graczy,
  znaki panelu), 4 (klatki czołgu, kod kopiowany przy starcie), 1 (dekoracje). Bank włącza się
  zapisem całej wartości $7FFD na miejscu (`BANK n`: ROM 48K, ekran A, bank n): który bank jest
  włączony, nigdzie nie jest zapisane.
- **Ekran**: wersja 128K tylko ekran A: ekran B (bank 7) nigdy nie jest pokazywany, w jego pamięci
  są sprite'y. Wersja turbo oba (*Wersja turbo*, niżej).
- **Przerwania**: IM 2 (tablica od $9C00, w wersji turbo od $5B00; JP pod $5C5C). Wyłączone poza `EI` / `HALT` na początku
  każdego cyklu i od logiki drugiej klatki do końca cyklu, gdzie `irq` je liczy (`ints`, dla
  `gf_mode`). Tablica (257 bajtów $5C) jest wstawiana po starcie, na jego kod (`int_init`); do tego
  czasu I zostaje takie, jak zostawił je BASIC (przerwania są wyłączone): I z $40-$7F daje na 128K
  śnieg ULA.

## Cykl (`main_frame`)
Obraz na każde 2 klatki gry albo na każde 3, dopóki 2 się nie mieszczą:

1. `EI`, `HALT`: INT, od którego zaczyna się cykl.
2. Reszta klatki ostatniego obrazu (`gf_c`: `vbi`, `pn_frame` panel, `ay_frame` dźwięk).
3. Początek następnej klatki (`gf_a`: `read_input`, `prepare`) i tylko jej kolizje (`collide`:
   bez obrazu tej klatki).
4. Czekanie (niżej), potem `pic_draw`: obraz poprzedniej klatki na ekran A, przerwania
   wyłączone. Kończy się po następnym INT, który nie jest przyjmowany.
5. Reszta tej klatki (`gf_b`: `main_loop`; `gf_c`).
6. W cyklu z 3 (`gf_three`): jeszcze jedna klatka bez obrazu (`gf_extra`).
7. Klatka następnego obrazu (`gf_a`; `display`: kolizje i wpisy sprite'ów w jednej pętli;
   `display_done`; `gf_b`), potem `pic_start`: obraz gotowy.

Od logiki drugiej klatki przerwania są włączone i liczone (`irq`, `ints`). Gdy cykl z 2 minął
swój drugi INT (pracy na więcej niż 2 klatki: szybki lot na dalszych mostach, 4 nowe linie na
cykl po ~5 300 taktów), następne cykle mają 3 klatki (`gf_mode`, `GF_THREE`): gra trzyma
szybkość Atari, obrazów jest 16,7 na sekundę zamiast 25, dopóki jest ciężko. Zostają po 3,
dopóki środkowa klatka kończy się po drugim INT, potem jeszcze 16 cykli; cykl z 3 skończony
przed swoim drugim INT czeka na niego. Wcześniej cykl, który się nie mieścił, zajmował 3 klatki
na 2 klatki gry: gra zwalniała (27 tras od mostu 50: 48,6 jej klatek na sekundę, teraz 49,8;
obrazów 24,3 na sekundę, teraz 23,0).

## Rysowanie za promieniem
Na Pentagonie w Xpeccy+ promień czyta linię ekranu r od 17 990 + 224 r taktów po INT, przez 128
taktów. Linię można pisać, gdy promień już ją przeczytał, i trzeba skończyć, zanim przeczyta ją
klatkę później: każda linia ma okno jednej klatki. W kolorze najpierw idą linie koloru (ich kod,
18 linii po 30 atrybutów), potem rzeka z góry na dół (~290 taktów na linię: wolniej niż promień
z jego 224, więc nigdy jej nie dogania), potem sprite'y w stałej kolejności, górne pierwsze
(pocisk, rakieta, pocisk czołgu, sloty obiektów z góry na dół, czołg, samolot na dole): sprite'y
są rysowane wcześniej, dalej od promienia. `PNBEAM` zapisuje zapisy każdego obrazu po liniach, a
`tools/beam.py` liczy, które momenty startu pasują: z kolejnością rzeki i sprite'ów jak teraz
każdy obraz trybu demo pasuje do startu od ~20 500 do ~31 100 taktów po INT, wymyślonego gracza
od mostu 80, niezniszczalnego, od ~21 500 do ~22 600.
Początek promienia sprawdzono z układem klatki Pentagona w Xpeccy+ (448 × 320 punktów: INT w
linii 287, punkcie 384; ekran od linii 48, punktu 74: 17 989 taktów); `beam.py` liczy od obsługi
INT (`INT_AT`), 20-23 takty później, więc jego okna są o tyle ostrożniejsze, niż trzeba.

Na Spectrum nic nie podaje czasu, więc czekanie przed rysowaniem liczy się z tego, co było przed
nim: (`PIC_AT` 24 000 − `PIC_BASE` 8 440 − `PIC_SPRITE` 1 100 na sprite obrazu) taktów, 26 na krok,
przy 0 i mniej żadnego (licznik równy 0 dawał kiedyś 65 536 kroków, ~24 klatki); całkiem czarny
obraz o 2 500 więcej (jego linie są szybsze niż promień, decyduje ostatnia). W klatce resetu
sprite'ów się nie liczy. Praca przed obrazem przy tych samych sprite'ach bywa różna, więc wzór jest
kompromisem: w obrazie zaczętym za wcześnie górne linie są zapisywane, zanim promień je przeczytał
(szew: góra rzeki o klatkę za wcześnie), albo linia sprite'a przeczytana z nową rzeką, a sprite
jeszcze nienarysowany (w tej klatce sprite'a brak: obiekty migoczą); obraz zaczęty późno wydłuża
cykl. Cykl skraca tylko praca po początku obrazu; zaoszczędzone przed nim idzie w czekanie. 27 tras
od mostu 50: 423 obrazy ze szwem, 292 z brakującym sprite'em z ~110 000; na mostach 1-10 żadnego.
Mierzą to `PNBEAM` i `tools/beam.py`, czwarta kolumna `PNCYC` to czekanie każdego cyklu. Całkiem
czarny obraz nie ma sprite'ów, a po nim pętla wydłuża go ponad klatkę (`PIC_BLACK_PAD`), by mijał
następny INT jak inne (gra nie szybsza, gdy ekran jest czarny). Na 128K promień jest ~3 600 taktów
wcześniej, a linia trwa 228 taktów, więc tam `PIC_AT` to 19 000 (`PIC_AT_128`): przy starcie
`int_init` liczy od jednego INT do następnego (18 taktów na krok: Pentagon ~3 982, 128K ~3 939) i
poniżej 3 960 ustawia czekanie dla 128K.

Zmierzona praca przed obrazem to ~7 300 + 1 000-1 150 taktów na sprite, a przy tych samych
sprite'ach waha się o ±5 000: wzór jest za długi dla kilku sprite'ów (2 500-4 000 czekane na
darmo; takie obrazy i tak są szybkie) i od 8 sprite'ów nie daje czekania wcale. Wolny obraz zaczyna
się późno przez swoją pracę przed nim (`gf_c`, `gf_a`: najbardziej `display`), nie przez czekanie,
które prawie u wszystkich jest najmniejsze (842 takty: liczenie sprite'ów). Czekanie nie może
wiedzieć, ile trwała ta praca: część obrazów zaczyna się za wcześnie, ich górne linie zapisane,
zanim promień je przeczytał (od mostu 80, niezniszczalny, 407 z 15 000, o ~470 taktów, najwyżej
~2 400, 10 linii; na mostach 1-10 133 z 4 500). Czwarta kolumna `PNCYC` to czekanie każdego
cyklu.

## ZX Spectrum 128K
Ten sam program działa na ZX Spectrum 128K i +2, z taśmy (`river_raid.tap`). Zmierzone na 128K
w Xpeccy+ (`PNMACHINE=ZX128`: jego układ ULA.128, jego contention), 27 tras od mostu 50:

- Z czasami Pentagona: 8 020 szwów (na Pentagonie 423). Tam promień czyta linię r po
  14 365 + 228 r taktach od INT; spowolniony obraz rysował się (mediana) 73 000 taktów (na
  Pentagonie 61 300).
- Najbardziej zwalniał kod linii wykonywany z banku 3: przeniesiony do banku 6 (obrazy graczy do
  banku 3, czytane dużo rzadziej), z `PIC_AT` 19 000: 2 879 szwów; `pp_rows` przeniesione z
  $6B00 do banku pierścienia: 2 124. Reszta to zapisy do ekranu, zwalniane na każdym 128K.
- Teraz: gra 49,8 ramki na sekundę, 21,2 obrazu na sekundę (na Pentagonie 23,0), 2 081 szwów,
  288 brakujących sprite'ów.
- Śnieg ULA: z tablicą IM 2 pod $5B00 (I = $5B) każde odświeżanie czytało wolną pamięć, 8,2
  miliona w grze; z tablicą pod $9C00 ani jedno.

## Szybciej niż 3,5 MHz
Na maszynach z turbo dyskietka i taśma wczytują wersję turbo (*Wersja turbo*, niżej); wersja
128K i tak sobie radzi, gdy turbo włączy się pod nią, jak opisuje ta część.
Pentagon 1024 w Xpeccy+ ma turbo 7 MHz (Alt+T): procesor dwa razy szybszy, klatka i promień te
same. Wcześniej program o tym nie wiedział: cykl z 2 klatek kończył się przed pierwszym INT,
HALT łapał ten INT i gra szła do 95 swoich klatek na sekundę.

Obraz co klatkę nie mieści się w starej kolejności (obraz, potem praca klatki): za promieniem
ostatnią linię rzeki można pisać dopiero po tym, jak promień ją przeczytał, ~107 000 z 143 360
taktów procesora po INT, więc obraz kończy się przy ~130 000, a praca (20 000–55 000) wychodzi
za następny INT. Dlatego w cyklu z 1 praca idzie pierwsza, a obraz po niej: jego początek to
czas pracy plus czekanie. Pracę zmierzono po częściach (`PNLSEG`, `PNLSYM`): rośnie ze
sprite'ami (2 250 na sprite: `PIC1_SPRITE`) i z każdą nową linią rzeki (0–2 na klatkę, po 6 000:
`PIC1_LINE`); reszta waha się o ~2 600 taktów (według samych sprite'ów ~3 300–4 000), rozłożona
na dekoracje rzeki. `PIC1_AT` (77 000) i te liczby dobrano według `PNBEAM` (mosty 1, 20 i 50,
`-stress` i wymyślony gracz: każdy obraz w swoim oknie z zapasem ~1 800 taktów, najmniej
spóźnionych). Wcześniej, według samych sprite'ów, u wymyślonego gracza od mostu 50 97 obrazów z
2 790 zaczynało się przed swoim oknem (z rozdarciem); teraz żaden. Po spóźnionym cyklu z 1 idzie
`GF_TWO` (1) cykl z 2 (przy 2: 47,0 obrazu na sekundę w `-stress` od mostu 50, przy 4: 45,6;
zupełnie bez nich gra zwalniała do 45 swoich klatek na sekundę i szybkość była mierzona od
nowa).

Tam, gdzie cykle z 1 spóźniają się raz za razem (Scorpion ZS 256 Turbo+ użytkownika przy 7 MHz: 41 w około półtora ekranu), obraz na przemian co klatkę i co drugą klatkę szarpie bardziej niż przy 3,5 MHz. Dlatego cykle z 2 po spóźnionym są za każdym razem podwajane (do `GF_BACK`, 64), dopóki od ostatniej serii na czas przyszło mniej niż `GF_OK` (32) cykli z 1, a potem znów `GF_TWO`. Pentagon 1024 przy 7 MHz, umowny gracz od mostu 50: było 97 spóźnień, 196 zmian cyklu, 48,4 obrazu na sekundę; teraz 30, 88, 45,3. Scorpion z pracą cięższą o 6 000 taktów, `-stress` od mostu 50: było 248, 498, 45,8; teraz 38, 133, 34,5.

Następnie początek przesunięto o 2 000 taktów wcześniej (`PIC1_AT` 77 000; w Scorpionie o 1 000: `PIC1_AT` minus 19 200). To, co ze rozrzutu pracy zostaje po sprite'ach i nowych liniach, dzieli się na wiele procedur (cyfry wyniku, dekoracje rzeki, zderzenia, brzegi), żadna nie daje nawet dziesiątej części, więc kilka liczników nie da lepszego oszacowania pracy; przy równie rzadkich rozdartych obrazach (0,2%) wcześniej zaczynać nie można. Spóźnione cykle z 1 przy 7 MHz, umowny gracz od mostu 50 (3 000 klatek): Pentagon 1024 30 → 17, Scorpion 19 → 14.

Po taktach cyklu szybkości nie poznać: cykl z 2 przy 3,5 MHz i cykl z 1 przy 7 mają tyle samo
taktów do swojego INT, a pierwszy INT cyklu z 2 ginie w obrazie (przerwania wyłączone). Dlatego
jest mierzona: klatka liczona od jednego INT do następnego, na starcie (`int_init`), raz w
każdym resecie (traci się klatkę, ekran jest wtedy czarny) i po `GF_LATE` (3) spóźnionych z
rzędu cyklach z 2 (turbo wyłączone: widać po ~10 klatkach, `PNTURBOAT=500:1`). Turbo włączone w
trakcie gry jest zauważane przy najbliższym rozbiciu (`PNTURBOAT=500:2`: przy rozbiciu 526
klatek później).

Przy 14 MHz (`PNTURBO=4`, turbo ZX Evolution) promień mija ostatnią linię rzeki dopiero ~214 000
z 286 720 taktów klatki po INT, ale praca klatki i obraz (razem poniżej 130 000) mieszczą się po
tym z zapasem: tylko cykle z 1, `PIC4_AT` dobrane jak wyżej (każdy obraz w swoim oknie z zapasem
~8 800 taktów, ostatni kończy się ~11 000 przed następnym INT), w żadnym zmierzonym przebiegu
ani jednego spóźnienia. Dwie rzeczy wyszły tylko tam: impuls INT trwa dłużej niż procedura
obsługi `int_init` i HALT pomiaru, więc ten sam INT był brany dwa razy i liczenie dawało ~0
(teraz poniżej 256 kroków nie jest brany); a przy przejściu z 7 na 14 MHz cykl z 1 wychodził
„spóźniony” (liczenie ponad 2 200) i cykle z 2 szły potem po 2 klatki w 1, dopóki liczenie ponad
4 400 przy 7 MHz nie stało się znakiem szybszego turbo.

Scorpion ZS 256 Turbo+ (`PNMACHINE=SCORPTP`): 316 linii na klatkę, jego promień na ekranie 14 404
takty po INT, jak w 128K (jego liczenie od INT do INT jest jak w 128K: jego oczekiwania obowiązują).
Jego turbo czeka przy każdym dostępie do RAM, gdy promień jest na ekranie (*Oczekiwania pamięci*,
niżej), więc praca jest dłuższa: własne dopasowanie (`PIC1_128`: `PIC1_AT` minus 19 200; 2 500 na
sprite, 7 000 na linię), 49,4–50,0 obrazu na sekundę przy 7 MHz, wcześniej 35,9–45,5. Jego turbo
włączone przed początkiem gry jest zauważane przy resecie tej gry.

## Wersja turbo (dwa ekrany)
Za promieniem, przy obrazie co klatkę przy 7 MHz, ostatnią linię rzeki można zapisać dopiero
~107 000 ze 143 360 taktów klatki po INT, a początek obrazu trzeba zgadywać z pracy przed nim.
Wersja turbo (`BUILD_TURBO`, `cfg.inc`: `PN_TWO_SCREENS`, `PN_RING_8000`, `PN_SPR_PLAIN`) rysuje w
niepokazywany ekran (ekran B, bank 7 pod $C000, gdy pokazany jest A, potem A) i pokazuje go od
następnego INT (`pic_flip`, w oczekiwaniu `gf_mid`): bez promienia, bez oczekiwania, nigdy nie
rozdarty. Obraz jest rysowany jako pierwszy w cyklu, zaraz po INT, przy wyłączonych przerwaniach:
cała klatka na niego, i żaden INT nie może w nim przyjść.

- **Miejsce.** Ekran B to bank 7, widoczny tylko pod $C000, gdzie wersja 128K trzyma kod linii
  (bank 6) i obrazki sprite'ów (banki 7, 3, 4: ~27 KB, przesunięte z góry). Więc wszystko, czego
  obraz potrzebuje, przeniosło się: pierścień linii na stronę $8000 ($8A77-$B3FF, 10 633 bajty, na
  kod startu; tablica IM 2 pod $5B00: maszyny z turbo nie mają śniegu), budowniczy linii do banku 4
  (`lm_*.asm`, `late_*.asm`), kod panelu do banku 3 (`panel_put.asm`), kod koloru (`colour_a.asm`,
  `AT_SLOTS` 32 × 65) i rysowanie sprite'ów (`spr_draw7`) do banku 7 za ekranem B. Bank 7: ekran B
  $C000-$DAFF, mapy $DB00, nieprzesunięte obrazki (`u1`, `u2`, `u4`, `ppl`, `pmis`), klatki czołgu,
  `spr_draw7` ($EB18), kod koloru, ~90 bajtów wolnych.
- **Linie rzeki** są wypisywane przez $C000 dla obu ekranów: `pd_rows` (na stronie $8000) wstawia
  pod $C000 bank 5, ekran A, dla linii A i zostawia bank 7 dla linii B; `LD SP` bloków to $C000 i
  wyżej; ostatni blok idzie do `pd_end` (znów bank 7, `pp_end`). 18 bloków linii koloru jest w dwóch kopiach, po jednej na ekran (`at_rows`, `at_rows_b`: `at_go` skacze do kopii rysowanego ekranu; przełączanie ich stosu, `pt_swap`, kosztowało ~800 taktów na obraz).
  Przerwania są wyłączone przez cały obraz (wcześniej w liniach były włączone: `irq_pic` odkładał
  tylko swój adres powrotu w wypisywaną linię, a ramkę linii koloru potem znów robiło się czarną; z
  obrazem pierwszym w cyklu nie trzeba ani jednego, ani drugiego: praca na Pentagonie 1024 SL od
  mostu 80 90 018 → 89 082 taktów na klatkę).
- **Sprite'y** są trzymane takie, jakie są, i przesuwane podczas rysowania (`spr_plain.asm`,
  przerwania w nim wyłączone, `POP` na obrazkach): linia pojedynczego (2 bajty, odrzutowców też)
  przez `POP DE`, przesuwana w E, D, A (w prawo o n < 5, inaczej w lewo o 8 − n), podwójnego (3)
  przez `POP DE`, `DEC SP`, `POP AF` (AF' część trzeciego), poczwórnego (6) przez 3 `POP BC` przez
  tablice przesunięć (`HT`), czołgu (maska i obrazek, po 3 bajty) przez `POP`, przesuwana w E, D, C, A
  łańcuchem kroków, do którego wchodzi się według przesunięcia, AND NOT, potem OR. Linie idą w dół
  przez `INC H` i są liczone według pola znaku (`DJNZ`, `.nx` na jego końcu). Nic poza krawędzie
  ekranu: obiekt za prawą `.redge`, czołg tylko swoimi bajtami na ekranie (jego zapis zaczyna się i
  kończy tam, gdzie krawędź: `.tktab`), pocisk `.rbe`. `spr_draw7` u gracza na pełnej szybkości od
  mostu 50: 29 400 taktów na obraz z tablicami przesunięć, teraz 26 300.
- **Panel** jest rysowany w ekran A (`panel_put.asm`, obie wersje: linie znaku przez `INC D`,
  miejsca linii to stałe); zmienione pozycje są zaznaczane w `pn_bits` (8 bajtów, po bicie; igła to
  bit `pn_any`) i kopiowane do B przez `pn_copy` (bank 7), zanim B zostanie pokazany (`pic_flip`).
  Kopiowanie całego panelu (~24 500 taktów) dawało większość spóźnień.
- **Cykl**: przy INT obraz poprzedniego cyklu w niepokazywany ekran (przerwania wyłączone), potem
  przerwania włączone i praca klatki; `gf_mid` czeka na następny INT przez `HALT` i pokazuje obraz
  (`pic_flip`). Spóźniony cykl z 1 (INT przyszedł przed jego końcem) nie czeka: następny cykl
  zaczyna się od razu, nie rysuje obrazu (poprzedni jeszcze nie pokazany) i pokazuje go przy swoim
  INT; cykle z 1 trwają dalej. 3 spóźnienia z rzędu (`GF_LATE`) to nowy pomiar szybkości.
  Wcześniej obraz szedł po pracy: INT spóźnionego cyklu mógł przyjść, gdy sprite'y były rysowane
  przy wyłączonych przerwaniach, i przepaść, a spóźnione cykle z 1 prowadziły do cykli z 2
  (wycofanie, po `GF_TWOS` z nich na stałe, `GF_STAY`); na Scorpionie od mostu 80 gra miała 48,0
  klatki na sekundę, teraz 49,6.
- **Ciężkie klatki** (gracz na pełnej szybkości od mostu 80, 60 000 klatek; praca od 130 000 taktów
  wobec reszty): +27 000 taktów, z tego sprite'y +10 400 (14-16 na ekranie wobec 10, czołg w prawie
  wszystkich, często przy krawędzi), wpisy i testy obiektów +4 800, nowe linie rzeki +3 300 (dwie na
  klatkę, obie z dekoracją), linie koloru +1 500. Czołg kosztuje ~5 200 taktów (~10 linii na
  ekranie, po ~440: zapis ~270, przesuwanie ~130); przy krawędzi jego linie szły przez bufor (+268
  na linię), teraz tylko jego bajty na ekranie: najcięższa klatka 141 500 → 139 700 taktów. Odcinki
  brzegu w liniach z dekoracją (~140 taktów na linię na darmo przez `cq_bank`) i `ds_obj` (~370 na
  slot) zostawiają do wygrania po ~0,2K.
- **Na Pentagonie 1024 SL przy 7 MHz** żaden cykl się nie spóźnia w 110 000 klatek od mostu 80 na
  pełnej szybkości; 50,0 obrazu na sekundę w każdym zmierzonym przebiegu (README.pl.md), przy
  14 MHz też.

## Oczekiwania pamięci na maszynach z turbo
„7 MHz” działa tak szybko, jak pozwala pamięć:

- **Pentagon 1024 SL** (ten z Xpeccy+): przy 7 MHz bez oczekiwań.
- **Scorpion ZS 256 Turbo+**: jego pamięć (41256, ekran też w niej) jest dzielona z wideo, 4 cykle
  pamięci na 8 punktów. PLD jego turbo (`turbo.jed`, TURBO 15.3, w
  [romychs/Scorpion256TPlus](https://github.com/romychs/Scorpion256TPlus)) taktuje procesor zegarem
  punktów 7 MHz i trzyma WAIT przy dostępie do RAM (nie do ROM), aż `RAS_` jest w wolnej fazie, a na
  liniach ekranu także `H1`: jeden punkt z czterech tam, jeden z dwóch na ramce; każdy dostęp do
  portów też czeka, a gdy INT jest w górze, turbo jest wyłączone. Przy 3,5 MHz dostępy procesora same
  trafiają w wolne fazy. Xpeccy+ odwzorowuje to według tego samego repozytorium
  (`hardware/scorpion.c`, `scotp_cont`). Praca wersji turbo jest tam ~12% większa niż na Pentagonie
  1024, a klatka to 70 784 × 2 takty: 49,0 obrazu na sekundę od mostu 80 (157 spóźnionych cykli na
  20 000 klatek), gra 49,8 klatki na sekundę.
- **ATM Turbo 2+** (schemat v7.10): jego pamięć ma 16 bitów szerokości (dwa rzędy po 8 565RU7,
  `WE0`, `WE1`, ich dane zatrzaskiwane w D40-D44), cykl co 4 takty 14 MHz (D15 z `F1`), zegar
  procesora (`FZ`) z tego samego rejestru. W turbo dostęp do RAM (`RAMCS`, nie odświeżanie)
  ustawia D69, który trzyma WAIT; żądanie jest przejmowane na granicy następnego cyklu (D68 przez
  `R`), ten cykl należy do procesora (`DIS`), a `WRES` (`R` LUB `DIS`) je kasuje; odświeżania idą
  do wideo. Czeka więc tylko na następny cykl swojej pamięci, 0-1 takt albo 1-2 (decydują
  opóźnienia bramek; jedną polaryzację przyjęto według tego, co układ musi robić). Klatka to
  69 888 × 2 takty. Zmierzone na rdzeniu Pentagona z jego klatką i oczekiwaniami
  (`PNMACHINE=ATMTP`, gracz na pełnej szybkości od mostu 80, 20 000 klatek): bez oczekiwań 50,0
  obrazu na sekundę; 0-1 takt (0,34 na dostęp, 8% taktów) 29,7, program przy starcie wybrał cykle z
  2; gdy wideo dodatkowo trzyma jeden cykl z czterech 46,5; 1-2 takty (29%) ~24, szybkość wzięta za
  wolniejszą klasę, a gra za szybka (69-73 jej klatki na sekundę). Pomiar szybkości przy
  oczekiwaniach pamięci nie jest stabilny: na później. ATM Turbo 2+ w Xpeccy+ nie ma oczekiwań
  turbo. Program nie włącza żadnego turbo: włącza je użytkownik przed wczytaniem.

## Rzeka
- **Obraz linii** (`render_line`, w `push_line`): `rl_make` bierze liczby linii (przerwy wody i
  brzegu, spans.asm, jak w TS-Conf), jej wzory według odcienia i miejsca (niewiele punktów
  brzegu, krawędź co drugi punkt, woda pusta); prosta linia (dwa lub cztery brzegi, bez
  dekoracji: `cq_make`) od razu zamienia się w kod według swoich brzegów (`cq_body`: odcinki
  całych słów, krawędź każdego brzegu to gotowy kawałek, `cq_pieces`, `cq_road` według odcienia
  brzegu); inaczej `rl_draw` rysuje jej 30 bajtów w `rl_buf` odcinek po odcinku (`rl_run`), a na
  wierzchu linię dekoracji (`pn_deco`, `dk_put` z dekoracji przesuniętych przy starcie w banku 1).
- **Jej kod** (`cl_line`): od prawej do lewej, słowo takie jak w DE: `PUSH DE`; $FFFF (czarne):
  `PUSH BC` (BC = $FFFF, póki rysuje się obraz); 0 (woda): `PUSH AF`; inaczej
  `LD DE,nn` / `PUSH DE`. Potem `LD HL` z kodem poprzedniej linii (następnej linii ekranu) i
  `JP (IY)`. Najwyżej 65 bajtów.
- **Pierścień**: bank 6, $C000-$EFFF; kod każdej linii po poprzednim (od początku znowu, gdzie
  najdłuższa by się nie zmieściła), jego miejsce w `ln_lo` / `ln_hi` według numeru linii. Obraz
  potrzebuje 161 najnowszych; nowa linia zajmuje miejsce linii sprzed ~256.
- **Kolor** (w kolorze: `colour_on`, klawisz C): blok 8 linii ma jedną linię atrybutów, liczoną
  na jego środkowej linii (`at_make`: pola brzegu zielone, pola z wodą błękitne, droga biała) i
  zamienianą w kod jak linia (`at_build`: `PUSH BC` zielony, `PUSH AF` błękitny, `LD DE,nn` /
  `PUSH DE`), 32 miejsca od $F500 w banku 6. Obraz wykonuje je pierwsze (`at_go`, `at_rows`:
  własne bloki); górne 16 linii rzeki jest czarnych.
- **Obraz** (`pic_draw`): bank 6 włączony; jego pierwszy skok ustawia się, gdy zmienia się rodzaj
  obrazu (`at_kind`: w kolorze linie koloru, inaczej od razu rzeka); BC $FFFF, AF 0; linie 0-159
  przez blok (`pp_rows`, zrobione przy starcie: `LD SP` z końcem linii w ekranie A, `LD IY` z
  następnym blokiem, `JP (HL)`), kod linii wypisuje ją i skacze z powrotem. Potem `spr_draw`. Bloki
  są robione pod $6B00 i kopiowane pod $F000 banku 6, gdzie się wykonują ($4000-$7FFF na 128K
  zwalnia).
- **Dekoracje** (`dk_gen`, przy starcie, w banku 1): dla każdej szerokości (3, 4, 5, 6, 8, 10
  bajtów) i 4 przesunięć (pierwszy punkt 0, 4, 8, 12 w swoim słowie; nieparzyste przesunięcie
  bierze się jak następne parzyste, 2 punkty w lewo: `dk_find`) każdy rząd jest przechowywany jako
  słowa już nałożone na każdy wzór brzegu ($FF, 0, $DD, $77, $AA: wzór AND maska, OR obraz),
  14 620 bajtów. Dekoracja prostej linii to wtedy kopia LDI do `rl_buf` (`dk_putb`), inny wzór
  (migającej linii, $55) liczy się z rzędów $FF i 0. `dk_find` pamięta rząd ostatniej dekoracji
  (`dkc_*`): rząd następnej linii to następny blok, znaleziony według jej miejsca.
- **Proste linie** (`cq_make`, `cq_body`): dwa brzegi albo cztery (wyspa), słowa dekoracji na
  odcinku brzegu (`cq_deco`, `dk_putb`; `cq_bank` stawia je jako `LD DE,nn` / `PUSH DE`, słowa
  odcinka z obu stron na miejscu, bez wywołania), albo na słowie kawałka brzegu (`dk_putbx`,
  `cq_bodyx`: to słowo jest podmieniane w `cq_pieces`, póki powstaje kod linii, `cq_fix` je
  przywraca; parzyste brzegi wyspy `cq_bankb`), i wąska wyspa, której dwa brzegi są w jednym słowie
  (`cq_bodyj`, `cq_join`: słowo z obu według `cr_masks`, która musi zaczynać się od początku
  strony). Strona kawałków według fazy linii (`cq_hi4`, według `rl_cache`).
- **Koszt**: w wolnym obrazie kod linii ~38 700 taktów i bloki ~4 000; samo 15 `PUSH` na linię to
  byłoby ~26 400. Nowa linia ~5 300 taktów razem z jej częścią gry w wolnym obrazie (~4 100
  średnio): tam 4 nowe linie, prawie zawsze wszystkie z dekoracją (jej słowa przez `rl_buf`: bank
  dekoracji i bank pierścienia są oba na $C000; każde to `LD DE,nn` / `PUSH DE` w kodzie), i znów
  linia koloru.

## Sprite'y
- **Wpisy** (`sprites.asm`): po jednym na slot obiektu (`ds_obj`, z `display`), po jednym na
  gracza (`spr_players`: samolot, jego pocisk, czołg, rakieta helikoptera, pocisk czołgu),
  wypełniane tylko w klatce obrazu (`display`), w kolejności rysowania: pierwsza linia, liczba
  linii, bajt, przesunięcie (0-7), szerokość i obrazek.
- **Ich obrazki** (`shapes_make`, przy starcie): każda linia 1,5 raza szersza i przesunięta w
  prawo o 0-7 punktów, o bajt więcej na linię. Pojedyncze: 12 punktów, według parzystości
  pierwszego taktu (2, 1, 2, 1… albo 1, 2, 1, 2…), 3 bajty; podwójne 4 bajty; poczwórne 7. Linie
  obiektów według rozmiaru (sm_map1, sm_map2, sm_map4: linia r kształtów kartridża na j) w banku
  7: 168 pojedynczych linii × 16 bloków × 3 bajty, 40 podwójnych × 8 × 4, 80 poczwórnych × 8 × 7.
  Klatki graczy bez pustych linii u góry i u dołu (`pl_make`, `pl_trim`) w banku 3: 207 linii ×
  16 × 3, rakieta × 8 × 4. Klatki czołgu z maską (jego punkty i sąsiednie) w banku 4 (`tk_make`).
  Linia pocisku na 16 sposobów w `bl_tab`, 2 punkty szerokości przy każdej parzystości.
- **Według obrazka**: skład paliwa i samolot gracza zawsze według obrazka parzystych taktów
  (grubszego), balon według mieszanego (linki cienkie z obu stron: `sp_seta`, `ds_obj`); linie
  mostu z ditheringiem $77 / $DD (`bd_make`), ciemniejsze niż droga.
- **Rysowanie** (`spr_draw`, od $A000, kopiowane z banku 4 przy starcie): każdy wpis adres swojej
  linii w ekranie A przez `sd_rlo` / `sd_rhi`, jego bank włączony (obiekt 7: obrazek przez mapę i
  `sd_base`; gracz 6), potem według szerokości: 3 lub 4 bajty na linię przez `POP` i OR, 7 przez
  OR, odrzutowce 3 przez XOR, czołg przez maskę (AND, potem OR), 3 bajty pocisku z rejestrów.
  Linie idą na zmianę od lewej do prawej i z powrotem (nieparzyste linie obrazków przy starcie
  zapisane odwrotnie, `zz_make`; kierunek pierwszej linii według bitu jej adresu): żadnego
  `DEC L` z powrotem do początku linii.
- **Wcześniej**: pojedyncze przesuwano rejestrami (~225 taktów na linię), podwójne i poczwórne
  tablicami kolizji; potem wszystkie obrazki stały się gotowe przesunięte (~18 300 taktów w
  wolnym obrazie), `POP` i adresy linii z tablicy, bez sortowania (kolejność stała), i linie na
  zmianę: teraz ~16 500 w wolnym obrazie (liczone wcześniej ~13 200 to profil nazywający ich część etykietami
  startu: `tools/symmap.py` teraz je pomija).

## Panel
`pn_frame` (po każdej klatce gry): pozycje, które gra zmieniła (`pf_dirty`), a po resecie
wszystkie po 10 na klatkę; `char_put` stawia znak szerokości 12 punktów na jego miejscu w ekranie
A, 8 linii bez pętli: parzysty od bajtu (`pn_wfont`, poszerzony przy starcie w banku 3,
`pn_widen`, każdy punkt po 2, 1, 2, 1…), nieparzysty od środka bajtu (`pn_wofont`: to samo
przesunięte o 4 punkty przy starcie): każda jego linia to następna przez `INC D`, koniec pola znaku w znanym miejscu (`panel_put.asm`,
`PN_CROSS`; miejsca linii to stałe): ~820 taktów (~950 z wyliczanym adresem linii, ~1 900 przed
rozciągniętymi znakami). `needle_put` stawia
wskazówkę paliwa przez OR, zapamiętując 20 bajtów pod nią (`pn_under`); gdy się przesuwa,
`needle_off` je oddaje (wcześniej rysowano od nowa znaki skali: ~1 200 taktów mniej na ruch,
~3 400 na krawędzi znaku). Wskazówka jest rysowana od nowa tylko gdy się przesunęła i po
narysowaniu całego panelu (najpierw zdjęta): zmieniające się znaki (wynik, most) nigdy nie są pod
nią. W liniach 160-191; bez przewijanego napisu i logo.

## Dźwięk
Wszystko na AY (`src/ay_one.asm`, `src/sound_ay_noise.asm`, wspólne z dźwiękiem TS-Conf i Nexta
przy 3,5 MHz; czyste tony przez `src/ay_tones.asm`, jak na wszystkich maszynach): kanał POKEY 1
(sygnał startu, zdarzenia, sygnał małego paliwa, silnik) na A, 3 (strzały, dodatkowe życie) na
C, 2 (rakieta helikoptera, wybuchy) i 4 (pocisk czołgu) na B, 2 przed 4. Szum POKEY (17-bitowy
licznik: dudnienie silnika, katastrofa, wybuchy, rozerwanie pocisku) to szum AY (najwolniejszy,
okres 31) przez niski ton 16 × (AUDF + 1): szum tylko póki ton jest wysoki, więc dudni mniej
więcej na tej samej wysokości co na Atari. Rakieta (4-bitowy licznik POKEY) to ton 27 × (AUDF +
1) z szumem: brzęczenie. Po każdej klatce gry wypisywane są tylko zmienione rejestry (`ay_out`,
`ay_shown`).

## Start i dyskietka
- **Dyskietka** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC), `RIVERRAS` (test szybkości,
  `tools/pndetect.py`: klatka liczona pod $8000, 35 taktów na krok), `RIVERRAI.C` (wersja 128K:
  program, bank 0 i kod banku 4 spakowane przez `lz_pack.lua`), `RIVERRAT` (wersja turbo, spakowana
  tak samo) i z twoim ROM `RIVERRAI.D`. BASIC uruchamia test: licznik 3 000 lub więcej (7 MHz i
  wyżej) wczytuje `RIVERRAT`, w przeciwnym razie `RIVERRAI.C`. `.scl` lub `.trd`. Na taśmie to samo:
  "Speed" (test), wersja 128K, potem wersja turbo (`-DTAPE -DBUILD_TURBO`), wczytywana na nią przy
  7 MHz lub więcej, w przeciwnym razie przeskakiwana przez wczytywanie kartridża wersji 128K.
- **Rozpakowanie** (`unpack.asm`): RIVERRAI.C ładuje się poniżej końca programu; rozpakowywacz
  kopiuje się na $6000 i rozpakowuje najpierw bank 0, potem program na plik.
- **Kartridż** (`load_rom.asm`): przez TR-DOS (#3D13): stacja A, potem B, czytanie katalogu,
  RIVERRAI.D (dowolną wielkością liter) na $A000. Błąd dyskietki (brak dyskietki, niesformatowana)
  wraca bez pytania TR-DOS (jego wyjście do BASIC-a jest przechwycone). Bez pliku komunikat,
  potem znowu po klawiszu. Potrzebna mu czcionka systemu ładuje się na tablice, które są
  wypełniane dopiero, gdy rzeka płynie.
- **Taśma** (`tools/mktap.py`, budowana z `-DTAPE`): loader w BASIC-u (`CLEAR`, `LOAD "" CODE`,
  `RANDOMIZE USR`) i spakowany program, jak na dysku; kartridż z taśmy (`load_tap.asm`:
  LD-BYTES z ROM-u, następny blok długości 8192 bajtów, nagłówek przed nim pominięty).
  `tools/rom2tap.py` dopisuje twój ROM na taśmę, `tools/rom2trd.py` na dysk (TRD lub SCL). Gdy wczytuje się program, wszystko jest czarne (`BORDER 0`, `PAPER 0`, `INK 0`, `CLS`, `POKE 23624,0`: „Bytes:” też niewidoczne); gdy czeka na kartridż, komunikat na niebieskim („Insert the cassette with the cartridge River_Raid.rom”), potem znów czarno do pierwszego obrazu (`PNTAPSHOT=prefiks` w `pncheck`: ekran co 100 klatek).
- **Praca startu**: obrazki sprite'ów, znaki panelu, przesunięte dekoracje, klatki czołgu,
  odwrócone nieparzyste linie obrazków, most z ditheringiem; potem kod banku 4 trafia na swoje
  miejsce (`at_install`: `spr_draw`, kod koloru, szum AY), a na końcu `lt_install` kopiuje kod
  niepotrzebny startowi (`render_late.asm`: kod prostych linii, dekoracje na linii, `sd_base`,
  `pl_base`) na własny kod startu. Atrybuty ekranu A są czarne do pierwszego obrazu.
  Pierwszy obraz ustawia linie panelu (biały papier); linie rzeki ustawia `at_kind` od
  następnego (w kolorze 16 linii nad rzeką zostaje czarnych).

## Szybkość
W kolorze, na Pentagonie i ZX Spectrum 128K w Xpeccy+ (`pncheck`: klatki gry na sekundę z 50,
obrazy na sekundę z 25; wymyślony gracz się nie rozbija; czas startu też się liczy):

| przebieg | Pentagon: gra | obrazy | cykle po 3 | 128K: gra | obrazy | cykle po 3 |
|---|---|---|---|---|---|---|
| tryb demonstracji, 3 000 klatek | 47,5 | 24,8 | 24 z 1 482 | 47,3 | 24,9 | 17 z 1 488 |
| od mostu 1, 9 000 klatek | 49,1 | 24,9 | 46 z 4 479 | 49,0 | 24,6 | 153 z 4 428 |
| od mostu 5, 15 000 klatek | 49,4 | 24,7 | 157 z 7 427 | 49,3 | 24,1 | 557 z 7 235 |
| od mostu 80, 30 000 klatek | 49,6 | 23,1 | 2 286 z 13 907 | 49,5 | 21,4 | 4 375 z 12 877 |
| `-stress` od mostu 80, 30 000 klatek | 49,3 | 19,5 | 6 610 z 11 818 | 49,5 | 17,6 | 8 938 z 10 589 |

Gra trzyma tempo Atari: co nie mieści się w 2 klatkach, idzie w cykle po 3 (*Cykl*, wyżej).
Tracone są klatki cykli po 2, które się nie zmieściły przed przejściem na cykle po 3. 24 trasy
mostów 1-20 (ziarna 1-24, po 18 500 klatek), Pentagon: gra 50,0 klatki na sekundę (straconych
173), 24,8 obrazu na sekundę, 3 828 cykli po 3 z 220 211, 30 obrazów ze szwem i 18 z brakującym
sprite'em; 128K: 49,9 (straconych 603), 24,3, 13 240, 470 i 222. `tools/routes.sh` gra ziarna
1-27 od mostu 1: zmianę mierzy się na wszystkich, nie na jednej trasie.

Cykl po 3 zdarza się tam, gdzie rzeka płynie z pełną prędkością (4 nowe linie na cykl), z
dekoracjami i wieloma obiektami naraz; jego praca to ~158 700 taktów (trzy klatki gry i jeden
obraz), cykl średnio ~145 900 razem z czekaniem przed obrazem. Według procedur (`PNOVER`,
`PNPROF`, Pentagon, te same 24 trasy):

| procedura | cykl po 3 | średnio |
|---|---|---|
| kod linii (rzeka) | 38 000 | 37 000 |
| `spr_draw` | 15 600 | 13 400 |
| `collide` | 8 300 | 3 700 |
| czekanie przed obrazem | 7 800 | 9 000 |
| `dh_pf` (gracze wobec rzeki) | 6 800 | 4 500 |
| `cq_bodyp` | 5 000 | 2 200 |
| `display` | 4 400 | 3 700 |
| bloki między wierszami (`pp_rows`) | 4 000 | 4 000 |
| `move_objects` | 4 000 | 2 500 |
| `dh_lists` | 3 100 | 2 200 |
| `draw_line` | 2 600 | 1 100 |
| `ds_obj` | 2 500 | 2 000 |
| `sound_driver` | 2 200 | 1 500 |
| `scroll_objects` | 2 200 | 900 |
| `cq_make` | 2 200 | 800 |
| `rl_make` | 2 100 | 900 |

`test_ghost` testowej wersji to ~340 taktów na obraz, których gra nie ma. `PNCYC` (klatki, praca i
czekanie każdego cyklu) i `tools/cycles.py` porównują dwie wersje cykl po cyklu w tej samej grze.

Co przyspieszyło pracę od pierwszej wersji (części wspólnego kodu w [../CODE.pl.md](../CODE.pl.md)):
sprawdzanie krawędzi obiektu trzyma na slot najwęższą wodę na jego liniach (`es_tab`: obie
przerwy, jego szerokość), także gdy jest ucięty końcem rzeki, i jest robione tylko tam, gdzie gra
je czyta (`moveObjects`: co drugą klatkę obiektu, obudzonego; tak też port C++), czołg na
przybrzeżnej drodze trzyma przerwy brzegu na swoich liniach i swój wynik, póki stoi (jako swoją
pierwszą dotykającą linię, więc i ucięty końcem rzeki), brak kolizji z wybuchami (gra nie reaguje
na żaden; tak też port C++), linie samolotu i czołgu przeciw rzece własną krótką pętlą, rakiety i
pociski jednym prostokątem, obiekty powyżej wszystkich trzech sprite'ów pomijają swoje testy
kolizji (`.lmin`), linie sprite'ów na zmianę (wyżej), linie koloru przed liniami rzeki; rzędy
dekoracji znajdowane od poprzedniego i wstawiane w słowa prostej linii (także na słowo kawałka
brzegu), wąskie wyspy jako proste linie, znaki panelu przesunięte z góry i wskazówka zdejmowana
bajtami spod niej.

Od tego czasu: rzędy dekoracji są przechowywane nałożone na wzory brzegu i kopiowane LDI,
następny znajduje się według miejsca ostatniego, odcinki brzegu obok nich bez wywołania; słowa
wody to `PUSH AF` (0); liczby panelu najpierw porównuje się z tym, co już jest na ekranie; pętla
linii koloru przez DJNZ; końce sprite'ów w `dh_lists` rozwinięte.

## Wersja na ZX Spectrum 48K (w toku)
`BUILD_48K` (`cfg.inc`: `PN_48K`, `PN_ONE_SCREEN`, `PN_SPR_PLAIN`, `PN_DECO_PLAIN`; `make z48`,
`make tap48`): duszki wersji turbo (nieprzesunięte, przesuwane przy rysowaniu) i jeden ekran
wersji 128K, w 48K bez przełączania banków: banki 5, 2 i 0 na stałe, makra `BANK` puste. W
kolorze jak na 128K (atrybuty blokami po 8 linii: `colour48.asm`; C czarno-biała, papier rzeki
biały), dźwięk AY jak na 128K.

- **Pamięć.** Strona $8000 trzyma program (`render48.asm`, `panel_put.asm`, `spr_plain.asm`,
  późny kod), mapy obiektów, tablicę IM 2, obrazy duszków (`u1`, `u2`, `u4`, `ppl`, `pmis`,
  klatki czołgu); bank 0 grę. Odpadły dane trzymane podwójnie: nieparzyste linie samolotu (jest
  zawsze parzysty), linie czołgu (budowane w ekranie dla `tk_make`), zapas klatek czołgu (77
  linii), `sx_dot` (liczone z `rl_dots`: `sx_get`), dziura wyrównania tablicy IM 2. Dźwięk AY
  (~1 000 bajtów: kod ~530, `ay_fpal` 256, kod szumu 168) wrócił, gdy pierścień potrzebował 16
  slotów mniej (niżej): `ay_fpal` w dolnych zmiennych, kod szumu za nimi ($5EC0, kopiowany tam
  przez `start`; miejsce stosu 128 bajtów, najwięcej widziane 64: PNSPLOW, PNFREE), `ay_fntsc`
  (nieużywane) budowane na slotach $5B00, zanim one powstaną. Potem wolne: 13 bajtów i slot.
  Kawałki RAM Atari, w które w długich przebiegach nic nie zapisano (PNFREE: $60CC-$60FF,
  $64C6-$64FF, $6557-$65FF, $7040-$70FE), trzymają 8 slotów, `rq` i jego zmienne;
  `start_attract` czyści strony $6000, $6500 i $7000 (`clear_atari_vars`, stronę panelu) przed
  `spans_clear`, więc nic, co tam leży, nie może być potem potrzebne (kod szumu tam przepadał).
  Kod kolorów (`colour48.asm`, razem z kodem `main48.asm`) jest kopiowany przy starcie do danych
  kartridża, których gra nie czyta ($B500-$B7F3), ich tablica `AK` pod $B800.
- **Obraz.** Pierścień kodu linii, jak na 128K, ale krótszy (`cl_gen`, z `rl_buf` po `rl_draw` i
  `pd_put`): od prawej 15 `PUSH`, potem `JP (IY)`; $0000 przez `PUSH AF`, $FFFF przez `PUSH BC`
  (AF, BC takie, dopóki obraz jest rysowany), pierwsze inne słowo linii raz w DE i `PUSH DE`,
  reszta przez HL: `LD HL,nn` albo `LD H,n` / `LD L,n` tam, gdzie zmienił się jeden bajt.
  Policzone na 718 liniach w grze: 207,9 taktu na linię wobec 225,5 w kodzie 128K (`LD DE,nn` /
  `PUSH DE` i jego `LD HL,nn` / `JP (IY)`); zysk to głównie miejsce. `cl_gen` ~165 taktów na
  słowo (słowo w B, C, słowa DE i HL w jego własnych `CP`, `JR` do ich ładowań przestawiane po
  załadowaniu: tak samo szybko jak z nimi w zmiennych, o 8 miejsc więcej; krótka droga dla słowa
  takiego jak poprzednie była wolniejsza: takich jest mało). `cl_make` kładzie go w następne
  miejsce pierścienia (kawałki `rv_regs`, jednostki po 32 bajty: strona $8000 do danych
  kartridża, zwolniony `ov_exp4` pod $6600, strona `pd_edge`, koniec banku 0, $5B00, wolne bity
  RAM Atari), przez `cl_tmp`, gdzie kawałkowi brakuje `CL_MAX` (62) bajtów; `cl_drop` zamienia
  najstarsze linie, których kod nadpisano, w `cl_black` (15 `PUSH BC`), a `CL_AGE` (240) trzyma
  je poniżej 256. Wiersze rzeki tylko od `RV_TOP` (16), górne 16 czarne; linia zamieniana w kod
  16 linii później (`RQ_LAG`), jej kolor i dekoracja trzymane w `rq` (16 wpisów po 8 bajtów).
  `pic_draw` → `rv_draw` → `rv_rows`: jego pętla w drugich rejestrach (kod linii ich nie używa):
  HL' koniec wiersza na ekranie, DE' jego linia w `ln_lo`/`ln_hi`, B' pozostałe wiersze; każdy
  wiersz kod jego linii przez `JP (IX)`, SP z HL', powrót przez `JP (IY)` (AF' trzyma $0000):
  116 taktów na krok wiersza (131 z ekranem w IX i linią w kodzie samej pętli); INT
  (`int48.asm`) przywraca tylko 2 bajty ekranu pod SP. Przesunięte strony kolizji (`HT_LO`,
  `HT_HI`) to też poczwórne obrazy `spr_plain` (most): dane raz pierścieniowi, rysowały mosty na
  czarno; nie ma ich w pierścieniu.
- **Sprite'y** są rysowane po dwa wiersze zaraz po dwóch wierszach rzeki (`co_run` w
  main48.asm): każdy sprite (`spr_one`) na własnym małym stosie (`CO_STK`, `CO_SN` 3 naraz,
  czwarty czeka na wolny), oddaje sterowanie przed parzystym wierszem (`co_yield`, w krokach
  wierszy `spr_plain.asm`; dalej przez `co_resume`), więc promień może złapać między wierszami
  rzeki a jego własnymi najwyżej dwa jego wiersze, nigdy kawałek. Ich kolejność jest taka jak na
  128K (`rv_draw` układa je w `CO_LST`: miejsca obiektów w kolejności `spr_tab`, pocisk, rakieta
  i granat przed pierwszym obiektem nie wyżej od nich, czołg po ostatnim nie niżej od niego,
  samolot ostatni), a każda para wierszy rysuje włączone w tej kolejności (`co_tab`, według
  swoich miejsc), startujące tutaj wśród nich, więc tam, gdzie się nakładają, na wierzchu jest
  ten sam (obrazy 128K: 0 różnic). `co_sort` raz na obraz układa je w `co_sq` według par
  pierwszych wierszy (`co_scan`, szukający następnego przy każdym starcie: 2 600 taktów na
  obraz, teraz 1 200). Wiersz po wierszu: 15,0/12,3/11,2/9,4 obrazu na sekundę (start, mosty 1,
  20, 50), po dwa 18,6/15,3/13,9/11,6, teraz 20,4/16,5/14,9/12,5; każdy sprite po wierszach
  rzeki do swojego ostatniego (znikał cały kawałek, gdy promień przechodził pomiędzy: 3,9
  wiersza na obraz przy moście 20) 25,0/22,1/19,9/17,1. Teraz ~1 wiersz na obraz znika na ramkę
  (1,9–2,3% wierszy sprite'ów). Przy moście 20 praca listy ~14 000 taktów na obraz (następny
  startujący 1 700, przejście 4 000, starty 2 600, końce 900, `co_run` 3 500, `co_sort` 1 200),
  przełączenia stosów ~3 700.
- **Promień.** Obraz zaczyna się po części gry w klatce (czekanie wersji 128K, skrócone o duszki,
  o `PIC_TOPW` (16 linii) później), jego pierwsza linia ~16 700–35 700 taktów po INT; promień
  czyta linię r w 14 340 + 224 r (linię 16 w 17 924). Linię trzeba zapisać po tym, jak promień ją
  przeczytał, i zanim przeczyta ją znowu: koniec obrazu najpóźniej ~119 600 taktów po INT. Obraz
  trwa średnio ~93 000–111 000 taktów, do ~131 000 (rzeka ~80 000, reszta to duszki: ~2 400 na
  duszka, ~730 z tego przed pierwszą linią; kolejność `rv_draw` ~2 600), więc promień dogania
  ciężkie przy dole, który jest pokazany klatkę później (rozdarcie): 39–59% obrazów na pierwszych
  mostach, 98–99% od mostów 50–80, średnio od linii ~130–141 (z rzeką od linii 0: 74–99%). Z
  wyłączonymi w obrazie przerwaniami INT-y w nim przepadają: gra ~35–43 swoich klatek na sekundę.
  Dźwięk (`ay_frame`, przed obrazem) przesuwa jego początek o ~1 000 taktów: rozdartych ~7% więcej. Wszystko to ze slotami linii, przed kodem linii; z kodem linii gra 49,1-49,6 swoich klatek na sekundę, 25,7-27,1 obrazu (start, mosty 1 i 20).
- **Bez czekania po obrazie.** Dane obrazu (`spr_tab`, `rd_top`: kopia do rysowania, robi ją
  `display`; ramki w trakcie obrazu wykonują tylko `collide`) robi ramka gry po nim
  (`PIC_NEED`): jedna kopia, czytana, dopóki obraz jest rysowany. Ramki przychodziły tylko od
  INT, więc gdy ramka ostatniego INT już przeszła, m48 czekał na następny (~6 000 taktów na
  obraz). Teraz m48 od razu wykonuje tę ramkę (gdy żadna nie czeka i żadna nie jest zrobiona z
  góry), a następny INT nie wykonuje żadnej (`ih_ahead`): gra najwyżej o ramkę przed swoimi INT,
  ramek tyle, ile INT (582 obrazy w 1 500 ramkach przy moście 20, teraz 594). W krótkich
  przebiegach gra wygląda na wolniejszą (48,3 w 1 500 ramkach): inicjalizacja przy starcie, ~54
  ramki, idzie z wyłączonymi przerwaniami (PNMISS).
- **Obejrzane, nie wzięte** (most 20, takty na obraz). Ramki gry ~50 000 (według czasu: 49,6 na
  sekundę niezależnie od obrazów), rozproszone: kolizje ~15 000 (pętla po slotach `collide` ~5
  800, `dh_lists`, `dh_pf`, `dh_sprites`, `dh_obj`), żadna instrukcja ponad ~250; wskaźnik
  kształtu (`ds_rowp`) liczony tylko tam, gdzie jest czytany, oszczędził ~150 (i kosztował
  miejsce w pierścieniu). Kolory (`ak_batch`, przy każdym przesunięciu o blok, wtedy ~15 000): 4
  800 z kawałkami wprost do `ak_wfill` przez `JP (IY)` (6 100 z wywołaniem i samomodyfikującymi
  się skokami na kawałek); `PUSH` przyspieszyłyby dwukrotnie tylko 330 taktów komórek z ~900
  wiersza (reszta to 5 kawałków), kod na blok jak na 128K to 1–2K bajtów. Przełączenie sprite'a
  (~200 taktów) zachowuje BC, HL, IX, IY: po nim żyją wszystkie cztery, poza IX pocisku. Żadna
  zrobiona linia nie jest cała lądem (wiersze na `cl_black`: zapełnianie rzeki po rozbiciu i na
  starcie). Zapas pierścienia (PNRING, 3 000 ramek): najstarsza rysowana linia sprzed 158 linii,
  najmłodsza nadpisana 176/176/162 od mostów 1/20/50: 4 linie zapasu.
- **Sprawdzane wobec obrazów 128K** (`check48`): przebieg 128K zapisuje 144 wiersze każdego
  obrazu (kolor każdego punktu, jak go widać: atrament, gdzie punkt świeci, papier, gdzie nie,
  żaden w komórce, której atrament jest jej papierem) i jego klatkę (`PNPICROWS`), przebieg 48K
  porównuje te same klatki (`PNPICCMP`; `PNPICALL`, `PNPICDIFF`, `PNPICAT`: różne klatki, ich
  obrazy); wersji turbo też (`check-turbo`). Znalazł wzór mostu: w 128K był ekranowy, w 48K i
  wersji turbo poruszał się z obrazem (2 punkty różnicy na mostach na nieparzystym takcie: teraz
  przesuwa go `bd_make`), i maskę czołgu: w 128K kończyła się na jego 3 bajtach, punkt na lewo od
  bitu 7 nie gasł (teraz 4 bajty, pierwszy bajt na lewo od niego). Teraz 0 różnych klatek.
- **Najpierw wypróbowano:** rzekę trzymaną na ekranie i tam przesuwaną (8 najnowszych linii w
  `rcl`, tła sprite'ów zachowywane i przywracane): ~545 taktów na linię z czytaniem i zapisem
  ekranu, ~10 obrazów na sekundę, rozdarcie w połowie ekranu; linie spakowane w pierścieniu (serie
  słów brzegu i wody): do 3 278 bajtów na 161 linii, bez miejsca przy AY. Obraz jako pierwszy, w
  stałym czasie po INT: rozdarcie ~10 linii niżej, ale o 5–8% mniej obrazów (puste oczekiwanie).
  Obraz zaczęty 1 000 lub 2 000 taktów wcześniej (`PIC_TOPW` mniejsze): rozdartych 2 911 lub
  2 684 z 7 300 zamiast 3 286, ale 86 lub 1 377 zaczęło się, zanim promień minął linię 16
  (zgadywanie czekania myli się do ~5 000). Samolot zaraz po jego liniach, jak czołg: tyle samo
  rozdartych. Linie, które już są na ekranie (obraz wobec poprzedniego): tylko 12%.
- **Policzone, nie zbudowane:** slot następnej linii w 2 wolnych bajtach slotu zamiast szukania:
  506 taktów na linię, nie 502 (wskaźnik zapisywany i wczytywany przez pamięć); pętla linii
  rozwinięta po wierszu znaków (tylko `INC IXH`, `INC IYH`): ~19 taktów na linię, ~2 500 na obraz,
  ale ~500 bajtów kodu; przygotowanie duszków i kolejność `rv_draw` krótsze: ~1 000 na obraz.
  Tablica IM 2 w ROM ($FF od $386E, I $39, JR pod $FFFF): 257 bajtów, ale nie na ROM-ach klonów.
- **Taśma** (część 48K w `unpack.asm`): BASIC wczytuje plik pod $6000; najpierw rozpakowywany jest
  strumień banku 0, potem `load_rom` wczytuje kartridż pod $A000, potem strumień programu (w pliku
  poniżej $8000, jego własne wyjście do niego nie dochodzi) jest rozpakowywany na kod 6502 kartridża.

## Wypróbowane i odrzucone
- **Dwa ekrany** (rysowanie w B, póki pokazywany jest A, przełączanie przy INT): tak było w porcie
  wcześniej. Od mostu 5: 23,1 obrazu i 45,9 klatki gry na sekundę; jeden ekran wtedy: 23,2 i 46,1. To było przy 3,5 MHz; wersja
  turbo ma dwa ekrany (wyżej): przy 7 MHz więcej kosztuje promień.
- **Rysowanie w INT** po stałym czekaniu ~25 000 taktów: 21,8 i 43,4.
- **Robienie kodu nowych linii w czasie czekania**: linia zajmuje 4 000-9 500 taktów, a nic nie
  mówi, ile minęło, więc mieszczą się najwyżej 2 linie, a ~10 000 i tak się czeka.
- **Przygotowanie spr_draw w czasie czekania** (adres, obrazek i bank każdego sprite'a do listy):
  6 100 taktów za 3 100 mniej rysowania, a ciężkie obrazy zaczynały się za późno.
- **Sortowanie sprite'ów według linii**: stała kolejność (górne pierwsze) tak samo mieści się w
  promieniu i nic nie kosztuje.
- **Rozkładanie pracy na następne klatki** (część obrazu rysowana później): niepotrzebne; samej
  pracy ma być mniej.
- **Ponowne użycie kodu linii** zrobionej już wcześniej: sąsiednie linie różnią się wzorem
  brzegu; takie same jak 2-4 linie wcześniej tylko w 13-20% przypadków.
- **Rozwinięte `PUSH` odcinków** (wejście przez obliczony `JR`): większość odcinków ma 1-3
  słowa, więc wyszło wolniej.
- **Obcinanie pustych linii sprite'ów** do kolizji, według klatki albo największej klatki:
  wolniejsze niż ich sprawdzanie.
- **Niebieska woda** (papier 1): schodki atrybutów wzdłuż brzegu są zbyt widoczne.
- **Ciaśniejszy wzór czekania**: wolne obrazy mają już najmniejsze czekanie; zmniejszyłby tylko
  liczbę za wczesnych startów (wyżej) i przyspieszył szybkie obrazy.
- **Rzędy dekoracji jako kod** (gotowe `LD DE,nn` / `PUSH DE`, kopiowane LDI do kodu linii zamiast
  składane): z banku 1 do pierścienia w banku 6 nie da się kopiować wprost, więc pierścień
  przeniesiono na stronę $8000 (niżej). Tylko szerokość 10 (góra): najwolniejszy obraz jednej
  trasy na mostach 1-10 z przekroczeniem 2 012 → 1 718; wszystkie szerokości (jako dane tylko
  rzędy $FF i 0: 14 620 → 5 848 bajtów): w szumie. W wolnych obrazach dekoracja ma zwykle
  szerokość 3, 2 słowa na linię: jej kopia kosztowała mało.
- **Dekoracja gotowa dla każdego z 3 wzorów brzegu** (jej słowa albo kod): 18 000 albo 36 000
  bajtów zamiast obecnych 12 000 masek i obrazów (w banku 1 wolne ~4 300).
- **Odpowiedź `cq_deco` zachowana dla następnej linii**: ~230 taktów na linię, a jej klucz (słowa
  dekoracji i brzegów) taki sam tylko w 44%: brzegi wyspy biegną ukośnie.
- **`ds_edge_test` próbuje najpierw przerwy, w której obiekt był ostatnio**, najwęższą wodę każdej
  przerwy licząc tylko gdy trzeba: linie przerwy 1 zostawały w tyle, a przypadek uciętego końcem
  rzeki (który na nich polega) się gubił: wolniej.
- **Pierścień linii na stronie $8000** (fabryka linii, jej tabele i kod koloru w banku 6, kod panelu
  w banku 3, `spr_draw` w bankach 4, 6 i 7 pod tym samym adresem): przełączanie banków i droga do
  tabel banku 0 kosztują 200-300 taktów na nową linię; na 27 trasach mostów 1-10 33 wolne obrazy
  wobec 27, łączne przekroczenie 100 100 taktów wobec 83 400. Wycofane.
- **Rząd dekoracji prosto z banku 1** do kodu linii: kopia do `rl_buf` to 32 takty na słowo;
  przełączanie banków i liczenie miejsca na linię kosztują więcej.
- **Odpowiedź `cq_make` dla następnej linii**: w najcięższych obrazach mostów 1-10 żadna z 71 linii
  nie powtórzyła liczb poprzedniej (brzegi idą ukośnie).
- **Przyspieszyć `cq_body`** (rozwinąć odcinki, wpisywać wzór i stronę kawałków do kodu raz na
  linię, tabele zamiast arytmetyki): w wolnych obrazach jego odcinki mają 0-1 słowa (dekoracja
  zajmuje brzeg), a co linia zyska, to kosztuje przygotowanie.
- **LDI w `cq_bank`** (kod słów rozłożony z góry): ~300-450 taktów w najcięższym obrazie, a słowo
  kawałka brzegu pod dekoracją przesuwa granice słów na linię.
- **Bajty sprite'ów nad pustymi zapisywać zamiast OR**: takich jest 77%, ale całkiem nad pustymi
  bajtami leży tylko 3,3 sprite'a z 8,3 w wolnym obrazie: ~1 100 taktów w najlepszym razie, bez
  sprawdzania.
- **Rejestry AY liczyć tylko przy zmianie POKEY**: zmienia się w 96% klatek wolnych obrazów.
- **Praca pierwszej z dwóch klatek tylko dla obrazu**: nie ma takiej: wpisy sprite'ów powstają tylko
  w drugiej, display pierwszej klatki to same kolizje, linia koloru powstaje raz na blok.
- **Kolizje** (`display`, `dh_pf`, `dh_obj`, `dh_lists`: ćwierć wolnego obrazu) i
  **`ds_edge_test`**: równy kod, czas według liczby obiektów i ich linii (+4 200 w jednym obrazie:
  obiekt przy brzegu, jego najwęższe przerwy są doliczane według nowych linii, potem każda linia
  według liczb linii): nie ma czego ciąć.
- **Nie wypisywać słów, które już są na ekranie** (drugi kod każdej linii: słowa różne od linii 4
  wcześniej): 67% słów wolnego obrazu już jest na miejscu (13 700 taktów w najlepszym razie), ale
  przeskok kosztuje 27 taktów (`LD HL,-n` / `ADD HL,SP` / `LD SP,HL`: kod linii nie zna swojego
  miejsca), linie, których dotykają sprite'y (połowa), idą w całości (zostaje 5 100), a drugi kod,
  oznaczanie linii sprite'ów i wybór kosztują ~4 600-6 600: nie zostaje nic, a na jego 4-7K nie ma
  miejsca.
- **Obraz co 3 klatki tam, gdzie nie zdąża, gra nie czeka**: gra uciekłaby przed obrazem, a ten by
  jej nie dogonił.
