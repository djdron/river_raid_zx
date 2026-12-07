# River Raid na Pentagonie 128 — notatki

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | Polski | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Jak zrobiony jest port na Pentagona i co wyszło po drodze, z liczbami. Gra (jej logika, generator
rzeki, rozmieszczanie obiektów i kolizje, sterownik dźwięku) to kod wspólny dla wszystkich portów
w `src/`: czego się o nim dowiedziano, jest w [next/NOTES.pl.md](../next/NOTES.pl.md) Nexta. Tu:
co jest własne Pentagona (`src/pentagon/`). Procedury po kolei są w [CODE.pl.md](CODE.pl.md).

## Maszyna, tak jak jest używana
- **Procesor**: Z80 3,5 MHz, 71 680 taktów na klatkę (320 linii po 224). Na Pentagonie nie ma
  spowalniania: każdy bank jest tak samo szybki. Brak instrukcji Z80N.
- **Pamięć**: $4000-$7FFF to zawsze bank 5 (ekran A, potem zmienne, stos i RAM Atari od $6000),
  $8000-$BFFF zawsze bank 2 (program, kartridż od $A000); zmienia się tylko $C000-$FFFF: bank 0
  (gra), 3 (kod linii rzeki), 7 (obrazy obiektów i ich mapy), 6 (obrazy graczy, znaki panelu).
  Bank włącza się, wpisując na miejscu całą wartość $7FFD (`BANK n`: 48K ROM, ekran A, bank n):
  nic nie pamięta, który bank jest włączony.
- **Ekran**: tylko ekran A. Ekran B (bank 7) nigdy nie jest pokazywany: w jego pamięci są
  sprite'y.
- **Przerwania**: IM 2 (tabela od $5B00, JP pod $5C5C). Są cały czas wyłączone, poza `EI` /
  `HALT`, od których zaczyna się cykl każdego obrazu; INT tylko kończy ten HALT (`irq` to `RET`).

## Cykl (`main_frame`)
Obraz co 2 klatki gry:

1. `EI`, `HALT`: INT, od którego zaczyna się cykl.
2. Reszta klatki poprzedniego obrazu (`gf_c`: `vbi`, `pn_frame` panel, `ay_frame` tony).
3. Początek następnej klatki (`gf_a`: `read_input`, `prepare`, `display`).
4. `pic_sort` (sprite'y według linii), czekanie (niżej), potem `pic_draw`: obraz klatki wcześniej,
   do ekranu A, z wyłączonymi przerwaniami. Kończy się po następnym INT, który nie jest
   przyjmowany.
5. Reszta tej klatki (`gf_b`: `main_loop`; `gf_c`).
6. Klatka następnego obrazu (`gf_a`: jej `display` ustawia wpisy sprite'ów, `spr_on`; `gf_b`),
   potem `pic_start`: obraz gotowy.

Gdy praca trwa dłużej niż 2 klatki, HALT czeka na kolejny INT: obraz zajął 3 klatki i gra idzie
odpowiednio wolniej.

## Rysowanie za promieniem
Na Pentagonie z Xpeccy+ promień czyta linię ekranu r od 17 990 + 224 r taktów po INT, przez 128
taktów. Linię można pisać, gdy promień już ją przeczytał, i trzeba skończyć, zanim przeczyta ją
klatkę później: każda linia ma okno jednej klatki. Rzeka jest rysowana z góry na dół (~290 taktów
na linię: wolniej niż 224 promienia, więc go nie dogania), potem sprite'y posortowane według
pierwszej linii (bez sortowania sprite wysoko, narysowany na końcu, może nie zdążyć przed swoją
linią). `PNBEAM` zapisuje zapisy każdego obrazu według linii, a `tools/beam.py` liczy, jakie
momenty startu pasują: każdy obraz przebiegów pasuje do startu od ~21 100 do ~37 600 taktów po
INT.

Na Spectrum nic nie podaje czasu, więc czekanie przed rysowaniem jest wyliczane z tego, co było
przed nim: `display` kosztuje około 9 500 + 1 750 taktów na sprite obrazu (jego sprite'y), a
czekanie dopełnia resztę do `PIC_AT` (24 000 taktów; całkiem czarny obraz 2 500 więcej: jego
linie są szybsze od wiązki, więc decyduje ostatnia linia). W klatce resetu sprite'y nie są
liczone: jego wyświetlanie nie wykonuje ich pracy (wpisy graczy zostają, jak były). Całkiem
czarny obraz nie ma sprite'ów, a po nim pętla robi go dłuższym niż klatka (`PIC_BLACK_PAD`),
więc jak pozostałe mija następne INT: cykle resetu też trwają 2 klatki, nie 1 (gra nie
przyspiesza, gdy ekran jest czarny). Poza swoim oknem: 0 z 1 499 obrazów w trybie attract, 0 z
7 499 od mostu 5 i z 14 999 od mostu 80 bez rozbić, 1 z 7 499 od mostu 80 z częstymi rozbiciami
(ciężka klatka: jej obraz o 141 taktów za późno). W wolnych obrazach czekanie wynosi średnio ~2
200 taktów; w ciężkich go nie ma.

## Rzeka
- **Obraz linii** (`render_line`, przy `push_line`): `rl_make` bierze liczby linii (jej przerwy
  wody i brzegu, spans.asm, jak na TS-Conf) i jej wzory według jej miejsca (`drot`: brzeg,
  krawędź, woda); `rl_draw` rysuje jej 30 bajtów do `rl_buf` w jednym przejściu od lewej, odcinek
  po odcinku (`rl_run`: całe bajty odcinka i jego końce pod maską); na to linia dekoracji
  (`pn_deco`, `rd_c0`-`rd_c3`).
- **Jej kod** (`cl_line`): od prawej, słowo jak to w DE: `PUSH DE`; $FFFF (czerń): `PUSH BC` (BC
  to $FFFF, gdy rysowany jest obraz); inaczej `LD DE,nn` / `PUSH DE`. Potem `LD HL` z kodem linii
  wcześniejszej (następnej linii ekranu) i `JP (IY)`. Najwyżej 65 bajtów.
- **Pierścień**: bank 3, $C000-$FEFF (16 128 bajtów); kod każdej linii po poprzednim (od początku
  tam, gdzie najdłuższy by się nie zmieścił), jego miejsce w `ln_lo` / `ln_hi` według numeru
  linii. Obraz potrzebuje 161 najnowszych; nowa linia zajmuje miejsce linii sprzed ~256.
- **Obraz** (`pic_draw`): bank 3 włączony, BC $FFFF; górna linia czarna; linie 1-159 po bloku
  (`pp_rows`, zrobione przy starcie: `LD SP` z końcem linii w ekranie A, `LD IY` z następnym
  blokiem, `JP (HL)`), kod linii wypycha linię i skacze z powrotem. Potem `spr_draw`.
- **Koszt**: w wolnym obrazie kod linii ~38 600 taktów, a bloki ~4 500; samo 15 `PUSH` na linię
  to byłoby ~26 400. `PUSH BC` dla czerni zbił kod linii z ~40 200.

## Sprite'y
- **Wpisy** (`sprites.asm`): jeden na slot obiektu (`ds_obj`, z `display`), jeden na gracza
  (`spr_players`: samolot, jego pocisk, czołg, rakieta helikoptera, pocisk czołgu), ustawiane
  tylko w klatce obrazu (`spr_on`): pierwsza linia, linie, bajt, przesunięcie (0-7), szerokość i
  obraz.
- **Ich obrazy** (`shapes_make`, przy starcie): każda linia 1,5 raza szersza i przesunięta w
  prawo o 0-7 punktów, bajt więcej na linię. Pojedynczy rozmiar: 12 punktów, według parzystości
  pierwszego taktu (2, 1, 2, 1… albo 1, 2, 1, 2…), 3 bajty; podwójny 4 bajty; poczwórny 7. Linie
  obiektów według rozmiaru (sm_map1, sm_map2, sm_map4: linia r kształtów kartridża → j) w banku 7:
  168 pojedynczych linii × 16 bloków × 3 bajty, 40 podwójnych × 8 × 4, 80 poczwórnych × 8 × 7.
  Klatki graczy bez pustych linii u góry i u dołu (`pl_make`, `pl_trim`) w banku 6: 207 linii ×
  16 × 3, rakieta × 8 × 4. Jedna linia pocisku na 16 sposobów w `bl_tab`.
- **Rysowanie** (`spr_draw`, bank 2 od $9E00): sprite po sprite'cie według linii (`sd_order`):
  włączany jest jego bank (obiektu 7: jego obraz według mapy, `.place`; gracza 6), potem 3, 4 lub
  7 bajtów na linię przez OR albo 3 przez XOR; 3 bajty pocisku z rejestrów. ~155 taktów na
  pojedynczą linię.
- **Wcześniej**: pojedyncze były przesuwane rejestrami (~225 taktów na linię), podwójne i
  poczwórne tabelami kolizji (HT); przy dwóch ekranach w banku 7 zostawały na obrazy tylko 52
  bajty. Jeden ekran zwolnił bank 7, a przesunięcie wszystkich obrazów zawczasu zbiło spr_draw z
  ~21 400 do ~18 300 taktów w wolnym obrazie.

## Panel
`pn_frame` (po każdej klatce gry): pozycje zmienione przez grę (`pf_dirty`), a po resecie
wszystkie, 10 na klatkę; `char_put` stawia znak szerokości 12 punktów (jego glif poszerzony przy
starcie w banku 6, `pn_widen`) na jego miejscu w ekranie A, nieparzysty od środka bajtu;
`needle_put` igłę paliwa. W liniach 160-191; bez przewijanego napisu i logo.

## Dźwięk
Czyste tony na AY (`sound_ay.asm`, kod wspólny z Nextem i TS-Conf w `src/ay_tones.asm`): kanał 1
POKEY (sygnał startu, zdarzenia, sygnał mało paliwa, silnik) na A, 3 (strzał, życie dodatkowe)
na C, 2 (rakieta helikoptera) i 4 (pocisk czołgu) na B. Po każdej klatce gry, od razu do układu.
Bez szumu: wybuchów ani szumu rzeki.

## Start i dyskietka
- **Dyskietka** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: ładuje następny plik i go uruchamia),
  `RIVERRAI.C` (program i bank 0 spakowane `lz_pack.lua`: ~12 000 bajtów), a z twoim ROM-em
  `RIVERRAI.D`. `.scl` lub `.trd`.
- **Rozpakowywanie** (`unpack.asm`): RIVERRAI.C jest ładowany 4K przed końcem programu;
  rozpakowywacz kopiuje się do $6000 i rozpakowuje najpierw bank 0, potem program na plik.
- **Kartridż** (`load_rom.asm`): przez TR-DOS (#3D13): stacja A, potem B, odczyt katalogu,
  RIVERRAI.D (dowolna wielkość liter) do $A000. Błąd dyskietki (brak dyskietki, niesformatowana)
  wraca bez pytania TR-DOS (jego droga do BASIC przechwycona). Bez pliku: komunikat, potem znowu
  po klawiszu.
- **Ekran**: atrybuty ekranu A czarne od startu do pierwszego obrazu (`pic_draw`); w tym czasie
  robione są obrazy sprite'ów.

## Szybkość
Takty wolnych obrazów (zajmujących 3 klatki), wymyślony gracz od mostu 5, nie może się rozbić
(`PNOVER`, `tools/over.py`): ~151 700 na obraz wobec 143 360 w 2 klatkach.

| część | takty |
|---|---|
| kod linii (rzeka) | 38 100 |
| `spr_draw` | 18 000 |
| `dh_pf` (gracze wobec rzeki) | 9 500 |
| `display` | 9 900 |
| `cl_line` + `rl_run` + `rl_make` + `rl_draw` (nowe linie) | 17 700 |
| `ds_edge_test` | 5 800 |
| bloki między liniami | 4 500 |
| `sp_set` | 4 300 |
| `pic_sort` | 2 700 |
| czekanie przed obrazem | 2 200 |

## Próbowane i odrzucone
- **Dwa ekrany** (rysowanie w B, gdy pokazany jest A, zamiana przy INT): to, co port miał
  wcześniej. Od mostu 5: 23,1 obrazu i 45,9 klatki gry na sekundę; jeden ekran ze wszystkim
  powyżej: 23,2 i 46,1.
- **Rysowanie w INT** po stałym czekaniu ~25 000 taktów: 21,8 i 43,4.
- **Robienie kodu nowych linii w czekaniu**: linia zajmuje 4 000-9 500 taktów, a nic nie mówi, ile
  minęło, więc mieszczą się najwyżej 2 linie i ~10 000 nadal jest czekane.
- **Przygotowanie spr_draw w czekaniu** (adres, obraz i bank każdego sprite'a do listy): 6 100
  taktów za 3 100 mniej rysowania, a ciężkie obrazy startowały za późno: 1 617 z 14 999 poza
  swoimi oknami.
- **Sortowanie sprite'ów od ostatniego wpisu**: drożej (4 000 wobec 2 600): sloty są przeważnie
  już w kolejności od pierwszego.
