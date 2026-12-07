# Kod źródłowy portu na Pentagona w asemblerze, plik po pliku

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | Polski | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Dla programistów Z80, którzy chcą czytać kod portu na Pentagona albo go przyspieszyć. Sama gra
(jej logika, generator rzeki, rozmieszczanie obiektów i kolizje, sterownik dźwięku) to kod
wspólny dla wszystkich portów w `src/`; te procedury opisuje [../CODE.pl.md](../CODE.pl.md), a
ten dokument mówi tylko, co tu jest inaczej. To, co własne Pentagona, w `src/pentagon/` (obraz za
promieniem, kod linii rzeki, sprite'y, panel, tony AY, start z dyskietki TR-DOS), jest opisane tu
procedura po procedurze, z kosztem. Przegląd jest w [README.pl.md](README.pl.md), dlaczego tak —
w [NOTES.pl.md](NOTES.pl.md).

## Pentagon obok Nexta i TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| Procesor | 28 / 14 MHz | Z80 3,5 MHz, 71 680 taktów na klatkę, bez spowalniania |
| Klatka | klatka gry co klatkę, obraz włączany od razu (`apply`) | 2 klatki gry na obraz: HALT, praca, obraz za promieniem z wyłączonymi przerwaniami (`main_frame`) |
| Pamięć | okna 8K lub 16K gdziekolwiek | $4000 bank 5 i $8000 bank 2 na stałe; zmienia się tylko $C000 (`BANK n`: wartość $7FFD wypisywana na miejscu) |
| Rzeka | warstwa kolorowa przewijana sprzętowo, nowa linia pisana do swojego wiersza | ekran Spectrum, czarno-biały: każda linia raz zamieniana w kod wypisujący jej 30 bajtów (bank 3); obraz wykonuje 160 takich |
| Kolor brzegu według linii | wpis palety na kolor | brak: czerń, krawędź co drugi punkt, woda biała |
| Sprite'y | sprzętowe sprite'y | nakładane na rzekę przez OR / XOR, ich obrazy poszerzone i przesunięte przy starcie (banki 7, 6) |
| Panel | tilemap / warstwa kafelków 1, przewijany napis, logo | 3 wiersze znaków w liniach ekranu 160-191, pisane przy zmianie; bez przewijanego napisu i logo |
| Dźwięk | emulacja POKEY (DAC, General Sound, Covox), tony na AY | tylko czyste tony na AY |
| Kartridż | esxDOS / karta SD | TR-DOS: RIVERRAI.D w stacji A lub B |
| Narzędzia | `nxcheck`, `tscheck` | `pncheck` (rdzeń Pentagona z Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/beam.py` |

## Liczby

Takty przy 3,5 MHz; obraz ma 2 klatki, 143 360 taktów. `the work` z `pncheck` to takty bez HALT na
klatkę: ~56 900 w trybie attract, ~58 600 dla wymyślonego gracza od mostu 80, ~59 400 przy
`-stress` od mostu 80. Wolne obrazy (zajmujące 3 klatki) wymyślonego gracza od mostu 5, nie może
się rozbić (`PNOVER=plik`, potem `tools/over.py plik build/test.sym`): ~151 700 taktów na obraz.

| procedura | takty | plik |
|---|---|---|
| kod linii (linie rzeki) | 38 100 | (bank 3) |
| `spr_draw` | 18 000 | render_init |
| `dh_pf` | 9 500 | dh_pf (wspólny) |
| `display` | 9 900 | display_simple (wspólny) |
| `cl_line` | 6 900 | render |
| `rl_run` | 6 800 | render |
| `ds_edge_test` | 5 800 | display_simple (wspólny) |
| bloki między liniami (`pp_rows`) | 4 500 | (bank 5) |
| `sp_set` | 4 300 | sprites |
| `move_objects` | 3 000 | game (wspólny) |
| `pic_sort` | 2 700 | render |
| `rl_make` | 2 400 | render |
| `dh_lists` | 2 200 | display_hits (wspólny) |
| czekanie przed obrazem (`main_frame`) | 2 200 | river_raid |
| `ds_obj` | 1 800 | sprites |
| `rl_draw` | 1 600 | render |
| `sound_driver` | 1 500 | sound (wspólny) |
| `ay_out` | 1 200 | sound_ay |

(`over.py` nazywa procedurę według najbliższej globalnej etykiety poniżej adresu; kod w banku 3 to
„the lines' code", w blokach „(pic_draw blocks)". Praca startu liczy się do pierwszego obrazu:
pomiń ją.)

## Pamięć podczas działania

| adres | bank | co |
|---|---|---|
| $4000-$5AFF | 5 | ekran A |
| $5B00-$5C00 | 5 | tabela IM 2 (257 bajtów $5C), JP przerwania pod $5C5C |
| $5C01-$5EEF | 5 | `rl_mask2`, `rl_mask` (na stronie `rl_buf`), `rl_buf`, zmienne, `ay_fpal`, `pl_trim`, `spr_tab` (od $5E00), `bl_tab`, `sd_order`, `sd_rows` |
| $5F00-$5FFF | 5 | stos |
| $6000-$7FFF | 5 | RAM Atari (jego $0000-$1FFF); w jego dziurach `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), `ov_exp4` ($0600), tabele kolizji (HT, $0A00, $1000-$1FFF), `pp_rows` ($0B00-$0FFF) |
| $8000-$8A2B | 2 | program: klatka, obraz, zmienne; `ov_exp2` od $8800 |
| $8A2C-$9DFF | 2 | kod i tabele startu (`S1_ODD`, `D3`, `S1_EVEN`): wolne, gdy start się skończy |
| $9E00-$9FF1 | 2 | `spr_draw`, kopiowany tam przy starcie |
| $A000-$BFFF | 2 | kartridż; jego dane używane od $B48D |
| $C000-$FFFF | 0 | gra (do $ECF6), tabele linii (`eg_*`, `bg_*`, `edge_*`, ...), zmienne, `pn_font` (tylko dla startu) |
| $C000-$FEFF | 3 | kod linii rzeki (pierścień) |
| $C000-$F8FF | 7 | `sm_map1/2/4`, obrazy obiektów `o1`, `o2`, `o4` |
| $C000-$EAEF | 6 | `pn_wfont` (poszerzone znaki panelu), obrazy graczy `pl`, `pl_missile` |

Banki 1 i 4 są wolne, podobnie $F900-$FFFF banku 7 i $EAF0-$FFFF banku 6.

## Cykl

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: cykl zaczyna się od INT; INT tylko kończy HALT (`irq`: `RET`, przerwania zostają
   wyłączone).
2. `gf_c` klatki poprzedniego obrazu (po pierwszym cyklu, `gf_due`): `vbi`, `pn_frame`,
   `ay_frame`, `step_done` (tam testy porównują grę).
3. `gf_a` następnej klatki (`spr_on` 0): `read_input`, `prepare`, `display`, `display_done`.
4. Obraz gotowy (`pic_phase`): `pic_sort`, czekanie, `pic_draw`. Czekanie: (24 000 − 9 500 −
   1 750 × sprite'y) taktów, 2 500 więcej dla całkiem czarnego obrazu, nie poniżej 0; krok 26
   taktów. W klatce resetu (`gf_busy`) sprite'y nie są liczone.
5. `gf_b` (`main_loop`, albo podczas resetu `clear_layer2_page` i `finish_reset`) i `gf_c`.
6. Klatka następnego obrazu (`spr_on` 1): `gf_a` (jej `display` ustawia wpisy sprite'ów,
   `display_done` górną linię `rd_top` i wpisy graczy), `gf_b`; `pic_start`.

## Pliki wspólne (`src/`)

Takie same dla wszystkich maszyn, poza miejscami oznaczonymi `PNBUILD`:

- `river_gen.asm`: `dl_deco` wywołuje `pn_deco` (linię dekoracji do obrazu linii).
- `spans.asm`: `spans_clear` wywołuje `img_clear` (kod każdej linii czarny).
- `play.asm`: `read_input` jak na TS-Conf (bez CAPS + 1, CAPS + 2, drugiego Kempstona, pada Mega
  Drive); jego CAPS + 3 tu nic nie robi.
- `game.asm`: `tm_colour` pisze ramkę (port $FE).
- `vars.inc`: RAM Atari od $6000 (`ATARI_BASE`), `TEXT_LO` przeniesiony do niego wyżej.

## river_raid.asm: start, cykl, przerwanie

| procedura | wywoływana | co i jak |
|---|---|---|
| `start` | RIVERRAI.C, po `unpack` | `load_rom` (budowania dyskietkowe), DI, atrybuty ekranu A czarne, ramka czarna przy INT, stos, IM 2; `init_tables`, `screens_init`, `shapes_make`, `spr_install`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `ay_tables`, `ay_off`, ziarno RANDOM, potem `restart`. |
| `restart` | `start`, reset | `tv_setup`, `img_clear`, zmienne, `start_attract`; przechodzi do `main_frame`. |
| `main_frame` | — | Cykl powyżej. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Klatka gry w trzech częściach (`main_frame` Nexta i TS-Conf bez ich obrazów): od początku do display, pętla główna, reszta. `gf_busy`: ścieżka resetu klatki, wybrana w `gf_a` i zachowana dla `gf_b`. |
| `irq` | INT | `RET` (`irq_copy`, to samo: dla testów). |
| `clear_layer2_page` | `gf_b` podczas `busy` | Dwie klatki czarnego obrazu jak na TS-Conf, odliczane (`l2_clear`, `l2_wait`): `pic_start` rysuje je na czarno. |
| `BANK n`, `BANK_BC n` (makra) | wszędzie | Bank n pod $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC zachowuje BC). |

## render.asm: linie rzeki, obraz, panel

| procedura | wywoływana | co i jak | takty |
|---|---|---|---|
| `display_done` | `gf_a` | W klatce obrazu: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Kod każdej linii `black_code`, pierścień od początku. | |
| `render_line` | `push_line` | `rl_make` (bank 0 włączony: liczby linii), potem bank 3 dla `cl_line`, znowu bank 0. | |
| `rl_make` | `render_line` | 8 liczb linii (przerwy wody i brzegu: `eg_*`, `bg_*` przy `span_top`) do `rl_n`; jej wzory według 2 ostatnich bitów miejsca (`drot`: brzeg, krawędź, woda); `rl_draw` do `rl_buf`; linia dekoracji (`pd_on`: ustawił ją `pn_deco`) na wierzch przez `rd_c0`-`rd_c3` (ich stałe ustawiane dla linii: co brzeg, krawędź, czerń zmieniają we wzorze wody). | 1 200 na linię |
| `rl_draw` | `rl_make` | 30 bajtów linii w jednym przejściu od lewej: brzeg, 4 takty krawędzi po obu stronach każdej przerwy wody, woda, każdy odcinek do jego końca (`rl_run`). | |
| `rl_run` | `rl_draw` | Odcinek jednego wzoru od końca poprzedniego do taktu A (`rl_dots`: jego punkt): pierwszy bajt pod maską (`rl_mask`, `rl_mask2`), całe bajty pomiędzy skokiem w rozwinięte wypełnianie (`.fill`, 2 bajty kodu na bajt), punkty ostatniego zostają dla następnego odcinka. | |
| `cl_line` | `render_line` | Kod linii w następnym miejscu pierścienia (od początku, gdzie najdłuższy by się nie zmieścił), jego miejsce do `ln_lo` / `ln_hi` według numeru. Od prawej: słowo jak w DE: `PUSH DE`; $FFFF: `PUSH BC`; inaczej `LD DE,nn` / `PUSH DE`; potem `LD HL` z kodem linii wcześniejszej, `JP (IY)`. | 3 500 na linię |
| `row_addr` | panel, `pp_make` | Pierwszy bajt rzeki linii B w ekranie A. | |
| `pic_start` | `main_frame` | Cały czarny (`pc_black`: dwie klatki resetu, kolory wyłączone) czy nie; `pc_code` kod linii drugiego wiersza (`ln_lo` przy `rd_top + 1` albo `black_code`); `PIC_READY`. | |
| `pic_sort` | `main_frame`, przed czekaniem | Włączone wpisy sprite'ów według pierwszej linii (wstawianie, stabilne) do `sd_order`, potem $FF; ich linie w `sd_rows` (32 dalej), ile — pod `sd_order + 31` (dla czekania). | 2 700 |
| `pic_draw` | `main_frame` | Bank 3; górna linia czarna; BC $FFFF; stos zapamiętany; `JP pp_rows` (blok linii 1); w `pp_end` stos z powrotem, `spr_draw`, bank 0. Pierwszy obraz ustawia atrybuty ekranu A (`screen_attrs`). Na całkiem czarnym obrazie bez sprite'ów; po nim pętla do ponad klatki (`PIC_BLACK_PAD`), żeby też mijał następne INT. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: czarna linia. | |
| `char_put` | `pn_char` | Znak pozycji A panelu, glif L: 12 punktów jego linii (`pn_wfont`, bank 6 włączony) w jego bajcie ekranu A (nieparzysty od środka bajtu), 8 linii. | |
| `needle_put` | `pn_frame` | Igła paliwa (3 punkty, 10 linii) przy takcie A przez OR. | |
| `screen_attrs` | `pic_draw` | Atrybuty: kolumny rzeki i panelu biały papier, czarny atrament, reszta czarna. | |

Są tu też miejsca obrazów sprite'ów (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`, `SPR_BANK`,
`PL_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pl`, `pl_missile`) i `sd_list`.

## render_init.asm: praca startu i spr_draw

| procedura | wywoływana | co i jak |
|---|---|---|
| `screens_init` | `start` | Bitmapa ekranu A wyczyszczona (jego atrybuty czarne do pierwszego obrazu). |
| `shapes_make` | `start` | Bank 7 włączony. Tabele: `S1_EVEN`, `S1_ODD` (8 punktów bajtu jako 12, według parzystości pierwszego taktu), `D3` (każdy punkt ×3). Linie obiektów oznaczane w `sm_map1/2/4` według typu (ich rodzaje, w obie strony, i wybuchy); `.map` daje każdej oznaczonej linii jej j i ją robi: `.s1` (`.single`: obie parzystości, 8 przesunięć: `o1 + 3 j` w 16 blokach po `O1_N` × 3), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`: dwa bajty `ov_exp2`, każdy przez D3), każda przez `.moved` (bajty, potem 7 razy o punkt dalej w prawo). Bank 6 włączony: `pl_make`, rakieta (`pl_missile`, 8 × 4 bajty), linia pocisku (`bl_tab`, `.bl8`). |
| `stretch` | `shapes_make` | 8 punktów bajtu, każdy tak szeroki, jak mówi lista, w 24 bity. |
| `pl_make` | `shapes_make` | 10 klatek samolotu, 8 czołgu i 7 pocisku czołgu (według wskaźników kształtów kartridża): linie każdej klatki od pierwszej niepustej do ostatniej przesunięte do `pl` (jedna za drugą, k od 0, `.single`); w `pl_trim` k pierwszej, puste linie nad nią, linie. |
| `pp_make` | `start` | `pp_rows`: linie 1-159 po 8 bajtów: `LD SP` z końcem linii w ekranie A, `LD IY` z następnym blokiem (ostatni: `pp_end`), `JP (HL)`. |
| `rl_masks` | `start` | `rl_dots` (punkt taktu), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | 64 znaki panelu (`pn_font`) szerokości 12 punktów do `pn_wfont` (bank 6). |
| `spr_install` | `start` | `spr_draw` do $9E00 (za tabelami startu). |
| `spr_draw` | `pic_draw` | Dla każdego wpisu z `sd_order`: adres jego linii w ekranie A liczony na miejscu; jego pola (`spr_tab`, jedna strona); obraz obiektu: bank 7, `.place` (j z jego mapy, potem `o1 + 3 j` według parzystości i przesunięcia, `o2 + 4 j`, `o4 + 7 j` według przesunięcia: tabele `.t1`, `.t2`, `.t4`); gracza: bank 6, obraz z jego wpisu. Potem według szerokości: `.w3` (3 bajty przez OR), `.x3` (3 przez XOR), `.w4`, `.w7`, `.b1` (pocisk: jego 3 bajty z wpisu, w każdej linii); linia niżej (`SD_ROW`). |

## sprites.asm: wpisy sprite'ów

Wpis (8 bajtów, `SE_*`): jego pierwsza linia na rzece ($FF: wyłączony), linie, bajt, przesunięcie
(0-7), bajt pocisku, szerokość (3, 4, 7; 1: pojedynczy przez XOR; 2: pocisk), obraz (obiektu: jego
linia i rozmiar; gracza: adres w banku 6). `SPR_N` = 16: 11 slotów, 5 graczy.

| procedura | wywoływana | co i jak |
|---|---|---|
| `obj_off` | `display` | W klatce obrazu: wpisy slotów wyłączone. |
| `ds_obj` | `display`, na obiekt | Jego wpis: linia (`ds_rowp`), mapa jego rozmiaru (0, 1, 2), szerokość (3, 4, 7), `sp_set`; odrzutowca przez XOR (`sp_xor`). |
| `spr_players` | `display_done` | Wpisy graczy: samolot (jego klatka według `pl_trim`), pocisk (8 linii; jego linia z `bl_tab` do wpisu), czołg (XOR), rakieta helikoptera, pocisk czołgu. |
| `sp_set` | `ds_obj`, `spr_players` | Punkt ekranu (jak rzeki: 8 + k + (k + 1) / 2, k = X − 48), jego bajt i przesunięcie; parzystość pojedynczego (+4); linie nad rzeką pominięte, żadnej pod nią; obraz gracza: `pl + (8 p + s) PL_N 3 + 3 k`; rakiety `pl_missile + 4 s`. |

## panel_pn.asm: panel, dekoracje

| procedura | wywoływana | co i jak |
|---|---|---|
| `pn_init` | `start` | Zestaw znaków panelu, jak gra buduje go od $0800 (czcionka OS i symbole kartridża), do `pn_font`; cały panel do narysowania. |
| `pn_frame` | `gf_c` | Zmienione pozycje (`pf_dirty`) albo wszystkie, 10 na klatkę (`pn_rest`); igła tam, gdzie teraz jest paliwo. |
| `pn_char` | `pn_frame` | Kod znaku pozycji → jego glif, `char_put`. |
| `pn_deco` | `dl_deco` | Linia dekoracji na robionej linii (jej bajt, szerokość, bitmapa) dla `rl_make`. |
| `pd_init` | `start` | Na każdy bajt 4 taktów dekoracji: maski czerni, brzegu i krawędzi jej 6 punktów (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: rejestry AY dla `ay_tones.asm` (jeden układ: 1 POKEY na A, 3 na C, 2 i 4 na B, 2
  przed 4); `ay_out` (10 używanych rejestrów), `ay_off`; `ay_fpal`, tabela tonów.
- `load_rom.asm`: kartridż przez TR-DOS (#3D13): stacja A, potem B; katalog czytany w miejsce RAM
  Atari, RIVERRAI.D (dowolna wielkość liter) znaleziony i wczytany do $A000; błąd dyskietki wraca
  przez `lr_derr` (droga TR-DOS do BASIC przechwycona: `lr_hook`); bez pliku `lr_msg` i klawisz.
- `unpack.asm`: rozpakowywacz RIVERRAI.C (kopiowany do $6000) i strumienie spakowane przez
  `lz_pack.lua` przy asemblacji: bank 0, potem program.

## Narzędzia (`src/pentagon/tools/`)

- `pncheck.cpp`: uruchamia testowe budowanie (`-DTEST`) na rdzeniu Pentagona z Xpeccy+ obok portu
  C++: stan gry, generator rzeki i panel po każdej klatce; kod każdej linii rzeki dekodowany i
  sprawdzany z linią, z której powstał, linie każdego obrazu z ich liniami; pierścień nigdy nie
  zajmuje linii, której obraz jeszcze potrzebuje. Jego opcje są w nagłówku pliku.
- `mktrd.py`: dyskietka (TRD lub SCL) z RIVERRAI.B, RIVERRAI.C i, z ROM-em, RIVERRAI.D.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` według procedur (`symmap.py`: adres i bank
  pod $C000 → nazwa procedury).
- `beam.py`: obrazy `PNBEAM` wobec promienia: okno każdego i jego własny start.
