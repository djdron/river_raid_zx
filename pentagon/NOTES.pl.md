# River Raid na Pentagonie 128 — notatki

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | Polski | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Jak zrobiono port na Pentagona i co wyszło po drodze, z liczbami. Gra (jej logika, generator
rzeki, rozstawianie obiektów i kolizje, sterownik dźwięku) to kod wspólny dla wszystkich portów,
w `src/`: co o nim wiadomo, jest w [next/NOTES.pl.md](../next/NOTES.pl.md) przy Nexcie. Tu to, co
własne Pentagona (`src/pentagon/`). Procedury po kolei: [CODE.pl.md](CODE.pl.md).

## Maszyna, tak jak jest używana
- **Procesor**: Z80 3,5 MHz, 71 680 taktów na klatkę (320 linii po 224). Na Pentagonie nie ma
  spowalniania: każdy bank jest tak samo szybki. Brak instrukcji Z80N.
- **Pamięć**: $4000-$7FFF to zawsze bank 5 (ekran A, potem zmienne, stos i RAM Atari od $6000),
  $8000-$BFFF zawsze bank 2 (program, kartridż od $A000); zmienia się tylko $C000-$FFFF: bank 0
  (gra), 3 (kod linii rzeki i linii koloru), 7 (obrazki obiektów i ich mapy), 6 (obrazki graczy,
  znaki panelu), 4 (klatki czołgu, kod kopiowany przy starcie), 1 (dekoracje). Bank włącza się
  zapisem całej wartości $7FFD na miejscu (`BANK n`: ROM 48K, ekran A, bank n): który bank jest
  włączony, nigdzie nie jest zapisane.
- **Ekran**: tylko ekran A. Ekran B (bank 7) nigdy nie jest pokazywany: w jego pamięci są
  sprite'y.
- **Przerwania**: IM 2 (tablica od $5B00, JP od $5C5C). Są wyłączone cały czas poza `EI` /
  `HALT`, od których zaczyna się cykl każdego obrazu; INT tylko kończy ten HALT (`irq` to `RET`).

## Cykl (`main_frame`)
Obraz co 2 klatki gry:

1. `EI`, `HALT`: INT, od którego zaczyna się cykl.
2. Reszta klatki poprzedniego obrazu (`gf_c`: `vbi`, `pn_frame` panel, `ay_frame` dźwięk).
3. Początek następnej klatki (`gf_a`: `read_input`, `prepare`, `display`).
4. Czekanie (niżej), potem `pic_draw`: obraz poprzedniej klatki w ekran A, przerwania
   wyłączone. Kończy się po następnym INT, który nie jest przyjmowany.
5. Reszta tej klatki (`gf_b`: `main_loop`; `gf_c`).
6. Klatka następnego obrazu (`gf_a`: jego `display` wypełnia wpisy sprite'ów, `spr_on`; `gf_b`),
   potem `pic_start`: obraz gotowy.

Gdy praca nie mieści się w 2 klatkach, HALT czeka na następny INT: obraz zajął 3 klatki, a gra
idzie o tyle wolniej.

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

Na Spectrum nic nie mówi, która jest godzina, więc czekanie przed rysowaniem liczy się z tego, co
było przed nim: `display` kosztuje około 9 500 + 1 750 taktów na sprite obrazu (jego sprite'y), a
czekanie dopełnia resztę do `PIC_AT` (24 000 taktów; całkiem czarny obraz 2 500 więcej: jego
linie są szybsze niż promień, więc decyduje ostatnia linia). W klatce resetu sprite'y nie są
liczone: jej display nie robi ich pracy (wpisy graczy zostają, jak były). Całkiem czarny obraz
nie ma sprite'ów, a po nim cykl robi go dłuższym niż klatka (`PIC_BLACK_PAD`), żeby mijał
następny INT jak inne: cykle resetu też trwają 2 klatki, nie 1 (póki ekran jest czarny, gra nie
jest szybsza).

## Rzeka
- **Obraz linii** (`render_line`, w `push_line`): `rl_make` bierze liczby linii (przerwy wody i
  brzegu, spans.asm, jak w TS-Conf), jej wzory według odcienia i miejsca (niewiele punktów
  brzegu, krawędź co drugi punkt, woda pusta); prosta linia (dwa lub cztery brzegi, bez
  dekoracji: `cq_make`) od razu zamienia się w kod według swoich brzegów (`cq_body`: odcinki
  całych słów, krawędź każdego brzegu to gotowy kawałek, `cq_pieces`, `cq_road` według odcienia
  brzegu); inaczej `rl_draw` rysuje jej 30 bajtów w `rl_buf` odcinek po odcinku (`rl_run`), a na
  wierzchu linię dekoracji (`pn_deco`, `dk_put` z dekoracji przesuniętych przy starcie w banku 1).
- **Jej kod** (`cl_line`): od prawej do lewej, słowo takie jak w DE: `PUSH DE`; $FFFF (czarne):
  `PUSH BC` (BC = $FFFF, póki rysowany jest obraz); $AAAA (jasny brzeg): `PUSH AF`; inaczej
  `LD DE,nn` / `PUSH DE`. Potem `LD HL` z kodem poprzedniej linii (następnej linii ekranu) i
  `JP (IY)`. Najwyżej 65 bajtów.
- **Pierścień**: bank 3, $C000-$F4FF; kod każdej linii po poprzednim (od początku znowu, gdzie
  najdłuższa by się nie zmieściła), jego miejsce w `ln_lo` / `ln_hi` według numeru linii. Obraz
  potrzebuje 161 najnowszych; nowa linia zajmuje miejsce linii sprzed ~256.
- **Kolor** (w kolorze: `colour_on`, klawisz C): blok 8 linii ma jedną linię atrybutów, liczoną
  na jego środkowej linii (`at_make`: pola brzegu zielone, pola z wodą błękitne, droga biała) i
  zamienianą w kod jak linia (`at_build`: `PUSH BC` zielony, `PUSH AF` błękitny, `LD DE,nn` /
  `PUSH DE`), 32 miejsca od $F500 w banku 3. Obraz wykonuje je pierwsze (`at_go`, `at_rows`:
  własne bloki); górne 16 linii rzeki jest czarnych.
- **Obraz** (`pic_draw`): bank 3 włączony; jego pierwszy skok ustawia się, gdy zmienia się rodzaj
  obrazu (`at_kind`: w kolorze linie koloru, inaczej od razu rzeka); BC $FFFF, AF $AAAA; linie
  0-159 przez blok (`pp_rows`, zrobione przy starcie: `LD SP` z końcem linii w ekranie A, `LD IY`
  z następnym blokiem, `JP (HL)`), kod linii wypisuje ją i skacze z powrotem. Potem `spr_draw`.
- **Koszt**: w wolnym obrazie kod linii ~37 600 taktów i bloki ~4 000; samo 15 `PUSH` na linię to
  ~26 400. Zrobienie nowej linii ~3 300 taktów; większość obrazów ma 2-3 nowe linie, wolne do 6.

## Sprite'y
- **Wpisy** (`sprites.asm`): po jednym na slot obiektu (`ds_obj`, z `display`), po jednym na
  gracza (`spr_players`: samolot, jego pocisk, czołg, rakieta helikoptera, pocisk czołgu),
  wypełniane tylko w klatce obrazu (`spr_on`), w kolejności rysowania: pierwsza linia, liczba
  linii, bajt, przesunięcie (0-7), szerokość i obrazek.
- **Ich obrazki** (`shapes_make`, przy starcie): każda linia 1,5 raza szersza i przesunięta w
  prawo o 0-7 punktów, o bajt więcej na linię. Pojedyncze: 12 punktów, według parzystości
  pierwszego taktu (2, 1, 2, 1… albo 1, 2, 1, 2…), 3 bajty; podwójne 4 bajty; poczwórne 7. Linie
  obiektów według rozmiaru (sm_map1, sm_map2, sm_map4: linia r kształtów kartridża na j) w banku
  7: 168 pojedynczych linii × 16 bloków × 3 bajty, 40 podwójnych × 8 × 4, 80 poczwórnych × 8 × 7.
  Klatki graczy bez pustych linii u góry i u dołu (`pl_make`, `pl_trim`) w banku 6: 207 linii ×
  16 × 3, rakieta × 8 × 4. Klatki czołgu z maską (jego punkty i sąsiednie) w banku 4 (`tk_make`).
  Linia pocisku na 16 sposobów w `bl_tab`, 2 punkty szerokości przy każdej parzystości.
- **Według obrazka**: skład paliwa i samolot gracza zawsze według obrazka parzystych taktów
  (grubszego), balon według mieszanego (linki cienkie z obu stron: `sp_seta`, `sp_setb`); linie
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
  zmianę: teraz ~13 200.

## Panel
`pn_frame` (po każdej klatce gry): pozycje, które zmieniła gra (`pf_dirty`), a po resecie
wszystkie, po 10 na klatkę; `char_put` stawia znak szerokości 12 punktów (jego glif rozciągnięty
przy starcie w banku 6, `pn_widen`) na jego miejsce w ekranie A, nieparzysty od połowy bajtu;
`needle_put` igłę paliwa. W liniach 160-191; bez przewijanego napisu i logo.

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
- **Dyskietka** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: ładuje następny plik i go uruchamia),
  `RIVERRAI.C` (program, bank 0 i kod banku 4, spakowane przez `lz_pack.lua`), a z twoim ROM-em
  `RIVERRAI.D`. `.scl` albo `.trd`.
- **Rozpakowanie** (`unpack.asm`): RIVERRAI.C ładuje się poniżej końca programu; rozpakowywacz
  kopiuje się na $6000 i rozpakowuje najpierw bank 0, potem program na plik.
- **Kartridż** (`load_rom.asm`): przez TR-DOS (#3D13): stacja A, potem B, czytanie katalogu,
  RIVERRAI.D (dowolną wielkością liter) na $A000. Błąd dyskietki (brak dyskietki, niesformatowana)
  wraca bez pytania TR-DOS (jego wyjście do BASIC-a jest przechwycone). Bez pliku komunikat,
  potem znowu po klawiszu. Potrzebna mu czcionka systemu ładuje się na tablice, które są
  wypełniane dopiero, gdy rzeka płynie.
- **Praca startu**: obrazki sprite'ów, znaki panelu, przesunięte dekoracje, klatki czołgu,
  odwrócone nieparzyste linie obrazków, most z ditheringiem; potem kod banku 4 trafia na swoje
  miejsce (`at_install`: `spr_draw`, kod koloru, szum AY), a na końcu `lt_install` kopiuje kod
  niepotrzebny startowi (`render_late.asm`: kod prostych linii, dekoracje na linii, `sd_base`,
  `pl_base`) na własny kod startu. Atrybuty ekranu A są czarne do pierwszego obrazu.

## Szybkość
W kolorze, wymyślony gracz od mostu 5, niezniszczalny, 15 000 klatek: 97 obrazów z 7 499 zajmuje
3 klatki; ich praca (`PNOVER`, `tools/over.py`) ~149 200 taktów na obraz wobec 143 360 w 2
klatkach.

| część | takty |
|---|---|
| kod linii (rzeka) | 37 600 |
| `spr_draw` | 13 200 |
| `display` | 9 400 |
| robienie nowych linii (`cq_body`, `cq_bank`, `cq_make`, `cl_line`, `rl_make`, `rl_run`, `draw_line`) | 16 000 |
| `dh_pf` (gracze przeciw rzece) | 4 900 |
| `ds_edge_test` | 4 400 |
| bloki między liniami | 4 000 |
| `sp_set` | 2 900 |
| kolor (`at_go` i jego linie, `at_build`) | 3 900 |
| czekanie przed obrazem | 3 000 |

`PNCYC` (klatki i praca każdego cyklu) i `tools/cycles.py` porównują dwie wersje cykl po cyklu w
tej samej grze; tak zmierzono każdą zmianę poniżej.

Co przyspieszyło pracę od pierwszej wersji (części wspólnego kodu w [../CODE.pl.md](../CODE.pl.md)):
sprawdzanie krawędzi obiektu trzyma na slot najwęższą wodę na jego liniach (`es_tab`: obie
przerwy, jego szerokość), czołg na przybrzeżnej drodze trzyma przerwy brzegu na swoich liniach i
swój wynik, póki stoi, linie samolotu i czołgu przeciw rzece własną krótką pętlą, rakiety i
pociski jednym prostokątem, obiekty powyżej wszystkich trzech sprite'ów pomijają swoje testy
kolizji (`ds_lmin`), linie sprite'ów na zmianę (wyżej), linie koloru przed liniami rzeki.

## Wypróbowane i odrzucone
- **Dwa ekrany** (rysowanie w B, póki pokazywany jest A, przełączanie przy INT): tak było w porcie
  wcześniej. Od mostu 5: 23,1 obrazu i 45,9 klatki gry na sekundę; jeden ekran wtedy: 23,2 i 46,1.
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
