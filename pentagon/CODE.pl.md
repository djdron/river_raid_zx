# Kod źródłowy portu na Pentagona w asemblerze, plik po pliku

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | Polski | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Dla programistów Z80, którzy chcą czytać kod portu na Pentagona albo go przyspieszyć. Sama gra
(jej logika, generator rzeki, rozmieszczanie obiektów i kolizje, sterownik dźwięku, dźwięk na AY)
to kod wspólny dla wszystkich portów w `src/`; te procedury opisuje [../CODE.pl.md](../CODE.pl.md),
a ten dokument mówi tylko, co tu jest inaczej. To, co własne Pentagona, w `src/pentagon/` (obraz
za promieniem, kod linii rzeki, kolor, sprite'y, panel, start z dyskietki TR-DOS), jest opisane
tu procedura po procedurze, z kosztem. Przegląd jest w [README.pl.md](README.pl.md), dlaczego tak
— w [NOTES.pl.md](NOTES.pl.md).

Te pliki są wspólne dla dwóch buildów (`cfg.inc` wybiera moduły): buildu 128K (jeden ekran, za
promieniem) i buildu turbo (`BUILD_TURBO`: dwa ekrany, 7/14 MHz; *Własne pliki buildu turbo*, niżej).

## Pentagon obok Nexta i TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| Procesor | 28 / 14 MHz | Z80 3,5 MHz, 71 680 taktów na klatkę, bez spowalniania; ZX Spectrum 128K: 70 908, ze spowolnieniem (contention) |
| Klatka | klatka gry co klatkę, obraz włączany od razu (`apply`) | 2 klatki gry na obraz (3, dopóki w 2 się nie mieści): HALT, praca, obraz za promieniem z wyłączonymi przerwaniami (`main_frame`) |
| Pamięć | okna 8K lub 16K gdziekolwiek | $4000 bank 5 i $8000 bank 2 stałe; zmienia się tylko $C000 (`BANK n`: wartość $7FFD wypisywana na miejscu) |
| Rzeka | warstwa koloru przewijana sprzętowo, nowa linia pisana w swoją linię | ekran Spectrum: każda linia raz zamieniona w kod, który wypisuje jej 30 bajtów (bank 6); obraz wykonuje 160 takich |
| Kolor brzegu po liniach | wpis palety na kolor | atrybuty, linia na 8 linii, zamieniona w kod jak linie (w kolorze; C: czarno-biało) |
| Sprite'y | sprite'y sprzętowe | nakładane na rzekę przez OR / XOR / maskę, ich obrazki rozciągnięte i przesunięte przy starcie (banki 7, 3, 4) |
| Panel | tilemap / warstwa kafli 1, przewijany napis, logo | 3 linie znaków w liniach ekranu 160-191, pisane przy zmianie; bez przewijanego napisu i logo |
| Dźwięk | POKEY emulowany (DAC, General Sound, Covox), tony na AY | wszystko na jednym AY: tony, szumy przez niski ton (`src/ay_one.asm`, `src/sound_ay_noise.asm`) |
| Kartridż | esxDOS / karta SD | TR-DOS: RIVERRAI.D w stacji A lub B; taśma: następny blok (`load_tap.asm`) |
| Narzędzia | `nxcheck`, `tscheck` | `pncheck` (rdzeń Pentagona z Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/cycles.py`, `tools/beam.py`; `PNMACHINE=ZX128`, `-tap`: na 128K w Xpeccy+; `P1024`, `SCORPTP`, `ATMTP`: maszyny turbo |

## Liczby

Takty przy 3,5 MHz; obraz ma 2 klatki, 143 360 taktów. `the work` z `pncheck` to takty klatki poza
HALT, w kolorze: ~51 000 w trybie demonstracyjnym, ~56 100 u wymyślonego gracza od mostu 1,
niezniszczalnego, ~61 000 od mostu 80 i przy `-stress` od mostu 80. Wolne obrazy (3 klatki) 24 tras
wymyślonego gracza od mostu 1 do ~20, niezniszczalnego (`PNOVER=file`, potem
`tools/over.py file build/test.sym`): ~145 600 taktów na obraz; obok średni obraz.

| procedura | wolny | średni | plik |
|---|---|---|---|
| kod linii (linie rzeki) | 38 700 | 37 000 | (bank 6) |
| `spr_draw` | 17 500 | 13 400 | spr_draw |
| `display` | 11 300 | 7 900 | display_simple (wspólny) |
| `dh_pf` | 5 200 | 4 400 | dh_pf (wspólny) |
| bloki między liniami (`pp_rows`) | 4 000 | 4 000 | (bank 5) |
| `cq_body` | 3 500 | 500 | render_late |
| `sp_set` | 3 400 | 2 400 | sprites |
| `move_objects` | 3 400 | 2 800 | game (wspólny) |
| `cq_bank` | 3 100 | 700 | render_late |
| `dh_obj` | 2 400 | 700 | display_hits (wspólny) |
| `ds_obj` | 2 200 | 1 500 | sprites |
| `dh_lists` | 2 100 | 2 100 | display_hits (wspólny) |
| `draw_line` | 2 100 | 1 100 | river_gen (wspólny) |
| `rl_make` | 1 900 | 900 | render |
| `at_build` | 1 700 | 600 | colour_a |
| `cq_make` | 1 700 | 800 | render_late |
| `ds_edge_test` | 1 700 | 500 | display_simple (wspólny) |
| `sound_driver` | 1 500 | 1 500 | sound (wspólny) |
| `scroll_objects` | 1 500 | 900 | game (wspólny) |
| `dk_find` | 1 200 | 200 | render |
| `cl_line` | 1 200 | 700 | render |
| `dk_putb` | 1 000 | 100 | render |

(`over.py` nazywa procedurę najbliższą globalną etykietą poniżej adresu; kod w banku 6 to „the
lines' code”, w blokach „(pic_draw blocks)”. Późny kod leży tam, gdzie był kod startu:
`symmap.py` pomija tam etykiety startu (poza etykietami render_late.asm) i nazywa obszary obrazów
danymi. Praca startu liczy się w pierwszym obrazie: pomiń go.) `PNCYC=file` zapisuje klatki, pracę
i czekanie każdego cyklu, a `tools/cycles.py old new` porównuje dwie wersje cykl po cyklu w tej
samej grze: wolne cykle, ich pracę, ile zaoszczędziła każda zmiana.

`PNOVLO`/`PNOVHI` dodają obrazy do PNOVER, `PNPHASE=1` dzieli jego takty według części cyklu
(display, logika i reszta każdej klatki, obraz); `tools/routes.sh` liczy wolne obrazy na ziarnach
1-27 wymyślonego gracza: jedna trasa pokazuje tylko swoje.

## Pamięć w czasie działania (build 128K)

| adres | bank | co |
|---|---|---|
| $4000-$5AFF | 5 | ekran A |
| $5B00-$5C5B | 5 | wolne (tablica IM 2 jest pod $9C00); JP przerwania pod $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`, `rl_mask` (na stronie `rl_buf`), `rl_buf`, zmienne, `ay_regs`, `ay_fpal`, `pl_trim`, `spr_tab` (od $5E00), `bl_tab` |
| $5F00-$5FFF | 5 | stos |
| $6000-$7FFF | 5 | RAM Atari (jego $0000-$1FFF); w jego dziurach `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), zmienne wspólnego kodu (`vars_shared.asm`, $0400-$04BF), `ov_exp4` ($0600), tabele kolizji (HT, $0A00, $1000-$1FFF), `PP_BUILD` ($0B00-$0FFF) |
| $8000-$92F7 | 2 | program: klatka, obraz, linie, zmienne; `ov_exp2` ($8C00), `cq_pieces` ($8F00) |
| $92F8-$9ADA | 2 | późny kod (`render_late.asm`, kopiowany z banku 4 na końcu startu) |
| $92F8-$9CE1 | 2 | kod i tabele startu (dopóki późny kod nie wejdzie na nie) |
| $9C00-$9D00 | 2 | tablica IM 2 (257 bajtów $5C), wstawiana po starcie (`int_init`) |
| $9E00-$9FFF | 2 | `sd_rlo`, `sd_rhi`: pierwszy bajt każdej linii ekranu |
| $A000-$A333 | 2 | `spr_draw`, potem kod koloru (`colour_a.asm`) i `at_rows` ($A45E) do $A4FF |
| $A500-$A7FF | 2 | `sx_dot` (punkt taktu), `ay_noise` ($A600), `dk_tab` ($A700) |
| $A800-$B3FF | 2 | `cq_road`: kawałki brzegów według odcienia brzegu (wcześniej tablice startu) |
| $B400-$B48C | 2 | zmienne koloru i ich stos, `ay_shown` |
| $B48D-$BFFF | 2 | dane kartridża |
| $C000-$FFCA | 0 | najpierw tablice linii, bez straty banku na wyrównanie (`eg_*` z czcionką systemu pod nimi przy starcie, `bg_*`, `edge_*` z `load_rom` pod nimi, `rnd_tab`, `pd_*` z `pn_font` pod nimi przy starcie), gra od $D000, zmienne, `int_init` ($FBDF), `collide` ($FDAC), `ds_obj` ($FF18) |
| $C000-$FEFF | 6 | kod linii rzeki (pierścień, do $EFFF), `pp_rows` ($F000), kod linii koloru (`AT_SLOTS`, $F500) |
| $C000-$FBFF | 7 | `sm_map1/2/4`, obrazki obiektów `o1`, `o2`, `o4` |
| $C000-$EEEF | 3 | `pn_wfont` (rozciągnięte znaki panelu), obrazy graczy `pl`, `pl_missile`, `pn_wofont` (znaki przesunięte o 4 punkty) |
| $C000-$E6FF, $F000-$FF41 | 4 | klatki czołgu z maską; kod rozstawiany przy starcie (`colour.asm` i obrazy `spr_draw`, kodu koloru, `ay_noise`, późnego kodu) |
| $C000-$F91B | 1 | przesunięte dekoracje nałożone na 5 wzorów brzegu (`dk_gen`) |

## Pamięć w czasie działania (build turbo)

| adres | bank | co |
|---|---|---|
| $4000-$5AFF | 5 | ekran A |
| $5B00-$5C00 | 5 | tablica IM 2 (maszyny turbo nie mają śniegu); JP przerwania pod $5C5C |
| $5C01-$5FFF | 5 | zmienne i stos, jak w buildzie 128K |
| $6000-$7FFF | 5 | RAM Atari, jego dziury jak w buildzie 128K; `pp_rows` tworzone i wykonywane pod $6B00 (jego $0B00-$0FFF) |
| $8000-$89CD | 2 | program: `char_put` ($83C3), `pic_flip` ($835A), `pd_rows` ($8444), `pd_end`; `ov_exp2` ($8500); `pn_bits`, `sd_sp` i tablice `spr_draw7` ($87C4); `sx_dot` ($8800), `ay_noise` ($8900) |
| $89CE-$8A76 | 2 | późny kod |
| $8A77-$B3FF | 2 | kod linii rzeki (pierścień, `ln_ring`, 10 633 bajty); wcześniej tam kod i tablice startu ($89CE-$9344) |
| $B400-$B48C | 2 | zmienne koloru (`AT_V`) |
| $B48D-$BFFF | 2 | dane kartridża |
| $C000-$FFC0 | 0 | gra, jak w buildzie 128K: `gf_mid` ($FAFD), `int_init` ($FBA3), `collide` ($FD71), `ds_obj` ($FEDD), `sp_tank` ($FF90) |
| $C000-$DAFF | 7 | ekran B |
| $DB00-$EB17 | 7 | `sm_map1/2/4` (v każdej linii), nieprzesunięte obrazki: `u1` ($DE00), `u2`, `u4`, `ppl`, `pmis`, klatki czołgu (`TK_AT`, $E638: 6 bajtów na linię, obie parzystości) |
| $EB18-$FF79 | 7 | `spr_draw7` (`spr_plain.asm`), kod koloru (`AT_CODE` $F3A9, `at_rows`, `at_rows_b`), `pic_draw7` ($F60C, `pp_end`), `pn_copy` ($F6AF), `AT_SLOTS` ($F75A, 32 × 65) |
| $C000-$DDFF, $F000- | 4 | budowniczy linii (`lm_*.asm`, `late_*.asm`: `cl_line` $C61A, `cq_pieces` $CE00, `cq_road` $D100, `dk_tab` $DD00); kod koloru i startu (`at_make` $F000) |
| $C000- | 3 | `pn_wfont`, `pn_wofont`, kod panelu (`panel_put.asm`: `pc_char` $C800) |
| $C000-$F91B | 1 | dekoracje, jak w buildzie 128K |

W buildzie turbo (dwa ekrany) cykl zaczyna się od obrazu: przy INT (`main_frame`: `EI`, `HALT`,
`pic_flip`) obraz poprzedniego cyklu w niewyświetlany ekran (`pic_draw7`, bank 7, przerwania
wyłączone), chyba że poprzedni jeszcze czeka na pokazanie (`pic_show`: obraz spóźnionego cyklu);
potem `EI` (INT liczone od tego miejsca), `gf_c`, praca klatki (`gf_pre`), `gf_mid`: INT, który już
przyszedł, czyni cykl spóźnionym (bez czekania: następny cykl od razu, jego obrazu nie ma,
spóźniony pokazany przy jego INT); inaczej `DI`, sprawdzenie INT, `EI`, `HALT`, `pic_flip` (najpierw
zmienione znaki panelu kopiowane do B: `pn_copy`). Spóźnione cykle z 1 nie prowadzą do cykli z 2:
`GF_LATE` (3) z rzędu to nowy pomiar szybkości (`gf_speed`). Cykl z 2 skończony przed swoim
pierwszym INT czeka na niego. Liczenie do INT i jego sprawdzanie szybkości należą tylko do buildów
z jednym ekranem.

## Cykl

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: cykl zaczyna się od INT (`irq` liczy go w `ints`, przerwania zostają
   wyłączone); `ints` znów 0.
2. `gf_c` klatki ostatniego obrazu (po pierwszym cyklu, `gf_due`): `vbi`, `pn_frame`,
   `ay_frame`, `step_done` (tam testy porównują grę).
3. `gf_a` następnej klatki (`read_input`, `prepare`), potem `collide`: sama część gry
   wyświetlania, bez obrazu tej klatki.
4. Obraz gotowy (`pic_phase`): policzenie włączonych sprite'ów, czekanie, `pic_draw`.
   Czekanie: (24 000 − 8 440 − 1 100 × sprite'y) taktów, o 2 500 więcej dla całkiem czarnego
   obrazu, przy 0 i mniej żadnego; 26 taktów na krok. W klatce resetu (`gf_busy`) sprite'ów
   się nie liczy.
5. `gf_b` (`main_loop`, a w czasie resetu `clear_layer2_page` i `finish_reset`) i `gf_c`.
6. W cyklu z 3 klatek (`gf_three`) `gf_extra`: klatka bez obrazu (`gf_a`, `collide`,
   przerwania włączone, `gf_b`, `gf_c`; `gf_fit` — INT policzone do jej końca).
7. Klatka następnego obrazu: `gf_a`, `display` (część gry i wpisy sprite'ów w jednej pętli),
   `display_done` (górna linia `rd_top`, wpisy graczy), przerwania włączone, `gf_b`;
   `pic_start`; `gf_mode` (przerwania wyłączone) ustala klatki następnego cyklu.

`gf_mode`: jeśli policzone INT pokazują, że cykl z 2 klatek minął swój drugi INT, następne
`GF_THREE` (16) cykli ma po 3 klatki; liczenie zaczyna się od nowa, dopóki środkowa klatka z 3
kończy się po ich drugim INT (`gf_fit`); cykl z 3 skończony przed swoim drugim INT czeka na
niego (`EI`, `HALT`): gra nigdy szybsza niż na Atari. INT liczy się dopiero od logiki drugiej
klatki: obraz może skończyć się przed pierwszym INT, a ten nie może się liczyć.

Szybciej niż 3,5 MHz (`gf_fast`: liczenie `int_init` od jednego INT do następnego 5 900 lub
więcej — 1: 7 MHz, u Pentagona 7 964, u 128K 7 878; 13 900 lub więcej — 2: 14 MHz, 15 928 i 15
756) cykle z 1 klatki (`gf_one`): `gf_pre` liczy całą klatkę z włączonymi przerwaniami (`gf_a`,
`display`, `display_done`, `gf_b`, `pic_start`), potem czekanie (`PIC1_AT` albo `PIC4_AT`, minus
`PIC1_SPRITE` albo `PIC4_SPRITE` na sprite: praca klatki rośnie razem z nimi) i obraz tej
klatki; `gf_mid` liczy do następnego INT (35 taktów na krok): INT przed obrazem albo 2 200
kroków i więcej przy 7 MHz, 4 400 przy 14 (ten INT to drugi) czynią cykl spóźnionym. Przy 7 MHz
następuje `GF_TWO` cykli z 2 (ich obraz po pierwszej klatce, `PIC2_AT`; przerwania włączone
wszędzie poza obrazem; spóźniony z INT przed obrazem albo dwoma po nim), a 4 400 kroków i więcej
(dłużej niż jego klatka) znaczy, że turbo podniesiono; przy 14 MHz tylko cykle z 1. Po `GF_LATE`
spóźnionych z rzędu cyklach (z 2, przy 14 MHz z 1) i raz w każdym resecie (`gf_calq`: jego
klatki od 3 do 1) `gf_speed` mierzy szybkość od nowa: od jednego INT do następnego (~2 000
kroków przy 3,5 MHz, ~4 000 przy 7, ~8 000 przy 14; granice 3 000 i 7 000), a cykl zaczyna się
od tego INT. Szybciej niż 3,5 MHz pierwszy INT jeszcze trwa, gdy liczenie się zaczyna (jego
impuls dłuższy niż procedura obsługi): poniżej 256 kroków nie jest brany za następny. `pn_waits`
ustawia czekania (`pic_at`, `pic_atb`, `pic_spr`) i dopełnienie czarnego obrazu (`pd_pad`: przy
szybszych brak) według maszyny, szybkości i cyklu. Przy 7 MHz czekanie jest jeszcze krótsze o
`PIC1_LINE` za każdą nową linię rzeki w klatce (`gf_pre`: młodszy bajt `scroll` przed klatką i
po niej); klatka jak w 128K przy 7 MHz, klatka Scorpiona ZS 256 Turbo+, ma własne (`PIC1_128`,
`PIC1_128_SPRITE`, `PIC1_128_LINE`). Spóźnione cykle z 1 i z 2 oraz pomiary szybkości są liczone
cały czas (`gf_n1`, `gf_n2`, `gf_ns`, w kółko), do odczytu debuggerem (bank 0, `$3ACB`–`$3ACD`);
`pncheck` je wypisuje.

Tam, gdzie cykle z 1 spóźniają się raz za razem (Scorpion ZS 256 Turbo+ użytkownika przy 7 MHz: 41 w około półtora ekranu), obraz na przemian co klatkę i co drugą klatkę szarpie bardziej niż przy 3,5 MHz. Dlatego cykle z 2 po spóźnionym są za każdym razem podwajane (do `GF_BACK`, 64), dopóki od ostatniej serii na czas przyszło mniej niż `GF_OK` (32) cykli z 1, a potem znów `GF_TWO`. Pentagon 1024 przy 7 MHz, umowny gracz od mostu 50: było 97 spóźnień, 196 zmian cyklu, 48,4 obrazu na sekundę; teraz 30, 88, 45,3. Scorpion z pracą cięższą o 6 000 taktów, `-stress` od mostu 50: było 248, 498, 45,8; teraz 38, 133, 34,5.

## Pliki wspólne (`src/`)

Takie same dla wszystkich maszyn, poza miejscami pod `PNBUILD`:

- `river_gen.asm`: `dl_deco` woła `pn_deco` (linia dekoracji w obraz linii).
- `spans.asm`: `spans_clear` woła `img_clear` (kod wszystkich linii czarny).
- `play.asm`: `read_input` jak w TS-Conf (bez CAPS + 1, CAPS + 2, drugiego Kempstona, pada Mega
  Drive), oraz C: kolor albo czarno-biało (`colour_on`); jego CAPS + 3 nic tu nie robi.
- `game.asm`: `tm_colour` pisze ramkę (port $FE).
- `vars.inc`: RAM Atari od $6000 (`ATARI_BASE`), `TEXT_LO` przeniesiony do niego, `SLOT_Y` i
  `SLOT_FLAGS` według `SLOT_KIND` (IY + d w `display`).
- `ay_one.asm`, `sound_ay_noise.asm`: dźwięk Pentagona, wspólny z dźwiękiem TS-Conf i Nexta przy
  3,5 MHz.
- `vars_shared.asm`: zmienne wspólnego kodu, tu na 4. stronie RAM-u Atari ($6400-$64BF: gra jej
  nie dotyka), czyszczone przy starcie; bank nie jest tam przełączany, więc `render_line` czyta
  `span_top` i `road_row` przy dowolnym banku. `pokey_audf`, `pokey_audc` obok (w Next i TS-Conf
  muszą stać przed `snd_ch`).
- `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm` (w `unpack.asm`), `lr_msg.asm` (w
  `load_rom.asm`), `dh_tables.asm`: jak na innych maszynach ([../CODE.pl.md](../CODE.pl.md)).

## river_raid.asm: start, cykl, INT

| procedura | skąd | co i jak |
|---|---|---|
| `start` | RIVERRAI.C, po `unpack` | `load_rom` (wersje na dyskietkę), DI, atrybuty ekranu A czarne, ramka czarna przy INT, stos, IM 2; `init_tables`, `screens_init`, `shapes_make`, `bd_make`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `dk_gen`, `cq_roads`, `tk_make`, `zz_make`, `rl_cache`, `ay_tables`, `ay_off`, `at_install`, `ay_resend`, `at_init_slots`, `at_make_rows`, `at_clear`, ziarno RANDOM, potem `lt_install`. |
| `lt_install` | koniec `start` | Późny kod (`render_late.asm`, trzymany w banku 4) na własny kod startu, potem `restart`. `int_init` (bank 0): tablica IM 2, I; maszyna po ramce (`PIC_AT_128`; szybkość: `pn_speed`). |
| `restart` | `lt_install`, reset | `tv_setup`, `img_clear`, zmienne, `start_attract`; przechodzi do `main_frame`. |
| `main_frame` | — | Cykl wyżej. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Klatka gry w trzech częściach (`main_frame` Nexta i TS-Conf bez ich obrazów): jej początek (`read_input`, `prepare`; wyświetlanie po nim wywołuje `main_frame`: `collide` albo `display`), pętla główna, reszta. `gf_busy`: droga resetu dla klatki, wybrana w `gf_a` i zachowana dla `gf_b`. |
| `gf_extra` | `main_frame` | Środkowa klatka cyklu z 3, bez obrazu: `gf_a`, `collide`, `EI`, `gf_b`, `gf_c`; `gf_fit` = `ints`. |
| `gf_mode` | `main_frame` | Na końcu cyklu, przerwania wyłączone: klatki następnego cyklu (`gf_three`; przy szybszych `gf_one`, `gf_two`), wyżej. |
| `gf_pre`, `gf_mid` | `main_frame` | Przed obrazem, po nim: wyżej (cykl z 2 lub 3: `gf_a`, `collide`; `gf_b`, `gf_c`, `gf_extra`). |
| `pn_speed`, `pn_waits` | `int_init`, `gf_speed`; `gf_mid`, `gf_mode` | Szybkość, przy szybszych cykl z 1 lub 2; czekania według nich (`pn_tab`). |
| `gf_speed`, `gf_calq` | `gf_mid`, `gf_mode` | Szybkość zmierzona od nowa; czy już czas (w resecie). |
| `irq` | INT | `ints` + 1, AF zachowany, `RET` (`irq_copy`, to samo: dla testów); przerwania zostają wyłączone. |
| `clear_layer2_page` | `gf_b` w czasie `busy` | Dwie klatki czarnego obrazu TS-Conf, odliczane (`l2_clear`, `l2_wait`): `pic_start` rysuje je czarne. |
| `BANK n`, `BANK_BC n`, `B4_CALL l` (makra) | wszędzie | Bank n od $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC zachowuje BC); B4_CALL: bank 4, wywołanie, z powrotem bank 0. |

## render.asm: linie rzeki, obraz, panel

| procedura | skąd | co i jak | takty |
|---|---|---|---|
| `display_done` | `main_frame` | W klatce obrazu: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Kod każdej linii to `black_code`, pierścień od początku. | |
| `render_line` | `push_line` | `rl_make` (bank 0: liczby linii, jak ją robić); na środkowej linii bloku `at_make` (bank 4); bank 6: `cl_line`, potem `at_build`, gdy kolory bloku są nowe; znowu bank 0. | |
| `rl_make` | `render_line` | 8 liczb linii (przerwy wody i brzegu: `eg_*`, `bg_*` według `span_top`) do `rl_n`; jej wzory (`rl_banks`: brzegu według odcienia i miejsca, krawędzi według bitu 0 miejsca; woda pusta). Brak dekoracji na rzece: `rl_lines`. Inaczej (`dk_find`) prosta linia, której dekoracja leży na jej brzegach (`cq_make`, `cq_deco`; słowa `dk_putb`, na słowie kawałka brzegu `dk_putbx`), albo `rl_draw` do `rl_buf` i na wierzchu jej rząd (`dk_put`). | 1 900 |
| `rl_lines` | `rl_make` | Linia bez dekoracji: `cq_make` (prosta), inaczej `rr_make` (jej odcinki). | |
| `rr_make`, `rr_add` | `rl_lines` | Odcinki linii (brzeg, krawędź, woda) po kolei: wzór każdego (`rr_pat`) i punkt, w którym się kończy (`rr_end`). | |
| `cr_body`, `cw_emit` | `cl_line` | Kod linii według jej odcinków, od prawej: całe słowa jedno `LD DE,nn` (jeśli w DE nie ma tego samego) i po `PUSH DE` (`PUSH BC` $FFFF); słowo z końcami odcinków: wzory wstawiane według `cr_masks`. | |
| `rl_banks`, `rl_cache` | `rl_make` | Wzór brzegu według jasności koloru linii (jak w Atari: zielenie, droga mostu: `rd_pats`, im ciemniej, tym więcej punktów), jego `PUSH` (`PUSH BC` $FFFF; dla wody `PUSH AF`, 0) i kawałki jego brzegów (`cq_pieces`, 4 zestawy `cq_road`); przeliczane tylko przy zmianie koloru. | |
| `rl_draw` | `rl_make` | 30 bajtów linii w jednym przejściu od lewej: brzeg, krawędź po 4 takty z obu stron każdej przerwy wody, woda, każdy odcinek do jego końca (`rl_run`). | |
| `rl_run` | `rl_draw` | Odcinek jednego wzoru od końca poprzedniego do taktu A (`rl_dots`: jego punkt): pierwszy bajt pod maską (`rl_mask`, `rl_mask2`), całe bajty pomiędzy skokiem w rozwinięte wypełnianie, punkty ostatniego trzymane dla następnego odcinka. | |
| `dk_find`, `dk_put` | `rl_make` | Rząd dekoracji na linii: jej bloki w banku 1 (`dk_tab`: według szerokości i miejsca pierwszego punktu, nieparzyste przesunięcie jak następne parzyste, 2 punkty w lewo); ostatnia jest zapamiętana (`dkc_*`): rząd następnej linii to następny blok, jeśli miejsce jest oczekiwane (`dkc_next`; bajt i szerokość jednym porównaniem 16-bitowym), inaczej jej rząd według (miejsce jej bajtów − miejsce pierwszego) / W; jej słowa na rzece (`cq_w0`, `cq_w1`, `dk_n`) i skok w LDI (`dk_jp`). Potem (`dk_put`) na słowa `rl_buf`: każde OR jej obraz, AND jej rząd $FF (maska OR obraz). | 1 200 |
| `dk_putb` | `rl_make` | Słowa dekoracji na prostej linii (`cq_w0` do `cq_w1`) do `rl_buf`: jej rząd nałożony na wzór brzegu (`rl_bank`: $FF, $DD, $77, $AA), kopiowany LDI (`dk_jp`, po 10; bank 1 zostaje, bank 6 ustawia `render_line`); inny wzór (migającej linii, $55): on OR obraz, AND rząd $FF. | 1 000 |
| `dk_putbx` | `rl_make` | `dk_putb`, potem tak samo słowo kawałka brzegu pod nią (`cq_ovw`) do `cq_ovm`, to słowo wyjęte z odcinka brzegu (przesunięte `cq_w0` albo `cq_w1`). | |
| `cl_line` | `render_line` | Kod linii w następnym miejscu pierścienia (od początku, jeśli najdłuższy się nie zmieści), jego miejsce w `ln_lo` / `ln_hi` według numeru. Robi go `cq_body` (prosta linia), `cr_body` (według odcinków) albo według słów `rl_buf` (dekoracja na niej): od prawej do lewej, słowo w DE: `PUSH DE`; $FFFF: `PUSH BC`; 0 (woda): `PUSH AF`; inaczej `LD DE,nn` / `PUSH DE`; potem `LD HL` z kodem poprzedniej linii, `JP (IY)`. | 1 200 |
| `sp_tank`, `sp_tk` | `spr_players`, `sp_set` | Wpis czołgu: jego klatka z maską (bank 4), rysowana przez nią (SE_W 5). | |
| `row_addr` | `pp_make` | Pierwszy bajt rzeki linii B w ekranie A. | |
| `pic_start` | `main_frame` | Wszystko czarne (`pc_black`: dwie klatki resetu) czy nie, w kolorze czy nie (`pc_colour`); `pc_code` kod górnej linii (`ln_lo` przy `rd_top` albo `black_code`); `PIC_READY`. | |
| `pic_draw` | `main_frame` | Bank 6; `at_pic`; jego pierwszy skok (`pd_go`, ustawia `at_kind`): w kolorze `at_go` (linie koloru, potem `pd_rows`), inaczej `pd_rows`: HL kod górnej linii, BC $FFFF, AF 0 (`pd_af` przez POP), `JP pp_rows`; przy `pp_end` stos z powrotem, `spr_draw` (nie na całkiem czarnym obrazie), bank 0. Pierwszy obraz ustawia atrybuty ekranu A (`screen_attrs`). Po całkiem czarnym obrazie pętla do końca klatki (`PIC_BLACK_PAD`), żeby i on minął następny INT. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: czarna linia. | |
| `char_put` | `pn_char` | Znak pozycji panelu A, glif L (`panel_put.asm`, jego kod włączony tutaj; w buildzie turbo w banku 3, `pc_char`, a to wejście do niego): 12 punktów jego linii przy jego bajcie w ekranie A, 8 linii bez pętli, każda następna przez `INC D`, koniec wiersza znaków w znanym miejscu (`PN_CROSS`; miejsca linii to stałe `PN_AT0`-`PN_AT2`, `PN_ATN`) (`CP_EVEN`: bajt i lewa połowa następnego z `pn_wfont`; `CP_ODD`: prawa połowa bajtu i następny z `pn_wofont`, glify przesunięte o 4 punkty przy starcie; bank 3 włączony). Build turbo oznacza pozycję w `pn_bits` (`PN_MARK`). | ~820 |
| `needle_put` | `pn_frame` | Wskazówka paliwa (3 punkty, 10 linii) na takcie A przez OR, 20 bajtów pod nią zapamiętane (`pn_under`, od `pn_uaddr`). | |
| `needle_off` | `pn_frame` | Zdjęcie wskazówki: bajty, nad którymi była, z powrotem. | |
| `screen_attrs` | `pic_draw` | Atrybuty B linii od HL: kolumny rzeki i panelu biały papier, czarny atrament, reszta czarna (pierwszy obraz: linie panelu; linie rzeki `at_kind`). | |

Miejsca obrazków sprite'ów (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`, `SPR_BANK`, `PL_BANK`,
`TK_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pn_wofont`, `pl`, `pl_missile`) też są tutaj.

## render_late.asm: kod niepotrzebny startowi

Asemblowany pod $93F8 (po stałym kodzie), trzymany w obrazie banku 4, kopiowany na kod startu
przez `lt_install`.

| procedura | skąd | co i jak |
|---|---|---|
| `cq_make` | `rl_lines`, `rl_make` | Prosta linia (jak linia oryginału, $AA8C: odcinki z całych bajtów, kawałki krawędzi z tablicy według ich miejsca w bajcie): pierwsze punkty jej brzegów (`cq_x`), 2 lub 4 (`cq_k`), kawałki wzorów (`cq_hi4`); `cq_on` 0, jeśli nie prosta (migająca, mała wyspa, krawędź przy końcu rzeki, dwa brzegi w jednym słowie). `cq_on`: 0 nie prosta (dwie krawędzie w słowie, poza wąską wyspą), 1 prosta, 2 dekoracja na słowie kawałka brzegu (`cq_deco`), 3 wąska wyspa (jej dwa brzegi w jednym słowie). |
| `cq_body` | `cl_line` | Kod prostej linii od prawej: odcinek całych słów każdego brzegu (`CQ_RUN`: `LD DE,nn` i po `PUSH DE`), jego kawałek (1 lub 2 słowa `cq_pieces`), brzeg do początku linii (`cq_bank`). |
| `cq_bank` | `cq_body` | Odcinek brzegu z całych słów, słowa dekoracji w nim z `rl_buf` (`cq_w0` do `cq_w1`, każde `LD DE,nn` / `PUSH DE`), słowa odcinka z obu stron na miejscu (`CQ_RUN`, bez wywołania). |
| `cq_bodyx`, `cq_fix` | `cl_line` (`cq_on` 2) | `cq_body` ze słowem kawałka brzegu pod dekoracją podmienionym w `cq_pieces` (`cq_ovp`, `cq_ovm`), oddanym potem (`cq_fix`, przez spatchowany koniec `cq_body`); bliźniacze brzegi wyspy: `cq_bankb`. |
| `cq_bankb` | środkowy odcinek `cq_body` (`cq_ova`) | Kawałek podmieniony dla jednej pary brzegów wyspy, oddany dla drugiej, potem `cq_bank`. |
| `cq_bodyj`, `cq_join` | `cl_line` (`cq_on` 3) | Wąska wyspa: brzeg 3, słowo brzegów 2 i 1 z `cq_join` (`cr_masks`: punkty wody między nimi), lewe słowo brzegu 1, jeśli jest, brzeg 0, brzeg do początku linii. |
| `pn_deco` | `dl_deco` | Linia dekoracji na robionej linii (jej bajt, szerokość, bitmapa) dla `rl_make` (rejestry przez EXX). |
| `cq_deco` | `rl_make` | Czy słowa dekoracji leżą na brzegach prostej linii (wtedy wstawia je `cq_bank`). Jej ostatnie lub pierwsze słowo to słowo kawałka brzegu (`.ovr`, `.ovl`: `cq_on` 2, słowo kawałka w `cq_ovw`, jego miejsce w `cq_ovp`), inaczej nie prosta. |
| `sd_base` | `spr_draw` | Blok obrazków obiektu według rozmiaru, parzystości i przesunięcia (64 słowa, w jednej stronie). |
| `pl_base` | `sp_set` | Blok klatek gracza według parzystości i przesunięcia (16 słów). |

## colour.asm (bank 4), colour_a.asm (od $A334): kolor

| procedura | skąd | co i jak |
|---|---|---|
| `at_make` | `render_line` (środkowa linia bloku) | Linia atrybutów bloku (`at_buf`): pola brzegu `AT_LAND` (zielony), z wodą `AT_MIXED`, cała woda `AT_WATER` (błękitny), droga `AT_ROAD` (biały); rozwinięte. |
| `at_build` | `render_line` | Linia bloku k w kod (`AT_SLOTS + 80 k`, bank 6) jak linia rzeki: `PUSH BC` zielony, `PUSH AF` błękitny, `LD DE,nn` / `PUSH DE`, potem `LD HL` z następnym blokiem, `JP (IY)`. |
| `at_pic` | `pic_draw` | Rodzaj obrazu (czarny, czarno-biały, kolorowy: `at_state`) się zmienił: `at_kind`; w kolorze kod pierwszego bloku (`at_first`, według `rd_top`). |
| `at_kind` | `at_pic` | Atrybuty rzeki raz (0 albo biały papier) i pierwszy skok `pic_draw` (`pd_go`: `at_go` w kolorze, inaczej `pd_rows`). |
| `at_go` | `pic_draw` | BC zielony, AF błękitny, `JP at_rows`: 18 bloków (`LD SP`, `LD IY`, `JP (HL)`, zrobione przez `at_make_rows`), ostatni skacze do `pd_rows`. |
| `at_install` | `start` | Kod koloru od `AT_CODE`, `spr_draw` od $A000, `ay_noise` od $A600; okres szumu 31; `sd_rlo`, `sd_rhi`. |
| `pp_make` | `start` | `pp_rows`: linie 0-159, po 8 bajtów: `LD SP` z końcem linii w ekranie A, `LD IY` z następnym blokiem (w ostatnim `pp_end`), `JP (HL)`. |
| `cq_roads` | `start` | `cq_road`: `cq_pieces` z 4 jaśniejszymi odcieniami brzegu. |
| `at_init_slots`, `at_make_rows`, `at_clear` | `start` | Kod bloków czarny, `at_rows`, nic jeszcze nie zrobione. |

## render_init.asm: praca startu

| procedura | skąd | co i jak |
|---|---|---|
| `screens_init` | `start` | Bitmapa ekranu A wyczyszczona (atrybuty czarne do pierwszego obrazu). |
| `shapes_make` | `start` | Bank 7. Tablice: `S1_EVEN`, `S1_ODD` (8 punktów bajtu jako 12, według parzystości pierwszego taktu), `D3` (każdy punkt potrójny). Linie obiektów zaznaczane w `sm_map1/2/4` według typu (ich rodzaje, w obie strony, i wybuchy); `.map` daje każdej zaznaczonej linii jej j i ją robi: `.s1` (obie parzystości, 8 przesunięć: `o1 + 3 j` w 16 blokach po `O1_N` × 3; mieszany dla balonu, `.mix`), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`), każda przez `.moved` (bajty, potem 7 razy o punkt w prawo); `.words` przesunięcia map (3 j, 4 j, 7 j). Bank 3: `pl_make`, rakieta (`pl_missile`, 8 × 4 bajty), linia pocisku (`bl_tab`, `.bl8`; na nieparzystym takcie jego punkt i następny). |
| `stretch` | `shapes_make` | 8 punktów bajtu, każdy szerokości według listy, w 24 bity. |
| `pl_make` | `shapes_make` | 10 klatek samolotu, 8 czołgu i 7 pocisku czołgu (wskaźniki kształtów kartridża): linie każdej klatki od pierwszej niepustej do ostatniej, przesunięte, w `pl` (`.single`); w `pl_trim` k pierwszej, puste linie u góry, liczba linii. |
| `bd_make` | `start` | Wiersze mostu (rodzaju 14, `o4`, każde przesunięcie) na zmianę przez AND z $77 i $DD, wzór przesunięty z obrazem (przesunięcie s: obrócony o s punktów), jak `u4` 48K i wersji turbo (przesuwane przy rysowaniu): tak samo w trzech wersjach. |
| `rl_masks` | `start` | `rl_dots` (punkt taktu), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | 64 znaki panelu (`pn_font`) szerokości 12 punktów w `pn_wfont` (bank 3). |
| `dk_gen` | `start` | Przesunięte rzędy dekoracji w banku 1 (`dk_tab`: według szerokości i miejsca pierwszego punktu): dla każdej szerokości i 4 przesunięć (pierwszy punkt 0, 4, 8, 12 w słowie) liczy się maskę i obraz każdego rzędu, potem przechowuje go jako 5 rzędów słów, każdy na swój wzór (`dg_pats`: $FF, 0, wzory brzegu $DD, $77, $AA; wzór AND maska, OR obraz): 14 620 bajtów. |
| `tk_make` | `start` | Klatki czołgu z wierszy `pl` z maską (jego punkty i sąsiednie, wiersz więcej u góry i u dołu), przesunięte, w banku 4: 4 bajty na wiersz (`TK_ROW` 8, `TK_N` 77 wierszy), pierwszy bajt na lewo od niego (tylko maska: punkt na lewo od punktu w bicie 7, jak w 48K i wersji turbo). |
| `zz_make` | `start`, po `tk_make` | Nieparzyste linie obrazków odwrotnie (`o1`, `o2`, `pl`, `pl_missile`: według adresu linii), żeby `spr_draw` rysował linie na zmianę. |

## spr_draw.asm: sprite'y na obrazie

`spr_draw` (obraz w banku 4, stawiany od $A000 przez `at_install`) idzie przez `spr_tab` w jego
kolejności, po włączonych wpisach: pierwszy bajt jego linii przez `sd_rlo` / `sd_rhi`; obrazek
obiektu (bank 7: przesunięcie według mapy + `sd_base` według rozmiaru, parzystości i
przesunięcia); gracza (bank 3, albo 4 dla czołgu). Potem według szerokości (`SE_W` w IYH): `.w3`
(3 bajty na linię przez `POP`, OR), `.w4` (4 przez `POP`), `.x3` (3 przez XOR: odrzutowce), `.m3`
(czołg: maska i obrazek przez `POP DE`, AND, potem OR), `.w7` (7, OR), `.b1` (pocisk: jego 3 bajty
z wpisu, każda linia). `.x3`, `.w3`, `.w4` rysują linie na zmianę od lewej do prawej i z powrotem
(`.a3f`, `.b3r`, `.a3r`, `.b3f`; `.a4f`, `.a4r`: kierunek pierwszej linii według bitu 0 adresu
obrazka, bitu 2 dla 4 bajtów); `SD_CNT` linie do końca komórki znaku, `SD_NX` następna komórka
(jak od pierwszego bajtu linii: K w `SD_ROW`, `SD_NX`), `SD_ROW` linia w dół. Przerwania są
wyłączone: `POP` czyta obrazek (`sd_sp` stos).

## sprites.asm: wpisy sprite'ów

Wpis (8 bajtów, `SE_*`): jego pierwsza linia na rzece ($FF: wyłączony), liczba linii, bajt,
przesunięcie (0-7), dla pocisku jego, szerokość (3, 4, 7; 1: pojedynczy przez XOR; 2: pocisk; 5:
przez maskę), obrazek (obiektu jego linia i rozmiar; gracza adres). `SPR_N` = 16 w kolejności
rysowania: pocisk, rakieta, pocisk czołgu, 11 slotów, czołg, samolot.

| procedura | skąd | co i jak |
|---|---|---|
| `obj_off` | `display` | Wpisy slotów wyłączone (rozwinięte). |
| `ds_obj` | `display`, dla każdego obiektu (`render_late.asm`) | Jego wpis w jednym przebiegu, wartości w rejestrach: linie na rzece (młodszy bajt `ds_rowp`: linia jego obrazu), mapa według rozmiaru (0, 1, 2; + 4 obraz nieparzystego taktu: u pojedynczego według parzystości X, u stacji paliw nigdy, u balonu zawsze), szerokość (3, 4, 7; 1 u odrzutowca przez XOR), punkt X (`sx_dot`). |
| `spr_players` | `display_done` | Wpisy graczy: samolot (klatka według `pl_trim`, `sp_seta`), pocisk (8 linii; jego linia z `bl_tab`), czołg (`sp_tank`), rakieta helikoptera, pocisk czołgu. |
| `sp_set` | `ds_obj`, `spr_players` | Punkt ekranu (`sx_dot` przez DE: jego bajt i przesunięcie), parzystość pojedynczego (+4); linie nad rzeką odrzucane, pod nią nie ma żadnej; obrazek gracza `pl_base` + 3 k; rakiety `pl_missile + 4 s`; czołgu `sp_tk`. |
| `sp_seta` | `spr_players` | `sp_set` zawsze z obrazem parzystych taktów (grubszym). |

## panel_pn.asm: panel, dekoracje

| procedura | skąd | co i jak |
|---|---|---|
| `pn_init` | `start` | Zestaw znaków panelu, jak gra buduje go od $0800 (czcionka systemu i znaki kartridża), w `pn_font`; narysować wszystko. |
| `pn_frame` | `gf_c` | `panel_colours` (src/panel_colours.asm), `pn_reblink`; zmienione pozycje (`pf_dirty`) albo wszystkie po 10 na klatkę (`pn_rest`; najpierw usunięta wskazówka); wskazówka tam, gdzie teraz jest paliwo (przesunięta: `needle_off`, `needle_put`). |
| `pn_char` | `pn_frame` | Kod znaku pozycji do `char_put` (w 128K, `PN_GLYPH_BANK0`: glif tutaj, 0 dla koloru gasnącego; w pozostałych w `char_put`). |
| `pn_reblink` | `pn_frame` | `panel_reblink.asm` (w 128K w późnym kodzie, w wersji turbo w banku 3 przez `panel_put.asm`, w 48K tam też): kolor gasnący się zmienił (`pn_blink`): wskazówka usunięta, znaki tego koloru narysowane od nowa (zgaszone: niewidoczne). |
| `pd_init` | `start` | Dla każdego bajtu z 4 taktów dekoracji: maski jej 6 punktów, czarna, brzegu i krawędzi (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: `src/ay_tones.asm` i `src/ay_one.asm` (jeden AY: POKEY 1 na A, 3 na C, 2 i 4 na
  B, 2 przed 4; `ay_out` tylko zmienione rejestry, `ay_shown`; `ay_resend` wszystkie);
  `ay_noise` (`src/sound_ay_noise.asm`) w obrazie banku 4, od $A600.
- `load_rom.asm`: kartridż przez TR-DOS (#3D13): stacja A, potem B; katalog czytany na miejsce
  RAM-u Atari, RIVERRAI.D (dowolną wielkością liter) znajdowany i czytany na $A000; błąd
  dyskietki wraca przez `lr_derr` (wyjście TR-DOS do BASIC-a przechwycone: `lr_hook`); bez pliku
  `lr_msg` i klawisz.
- `load_tap.asm` (`-DTAPE`, wersja na taśmę): kartridż z taśmy przez LD-BYTES z ROM-u: następny
  blok długości 8192 bajtów (nagłówek przed nim pominięty). W tym czasie komunikat na niebieskim (`lr_msg`, bez czekania na klawisz: `LR_NO_KEYS`), ramka niebieska między paskami; po wczytaniu od razu czarno.
- `unpack.asm`: rozpakowywacz RIVERRAI.C (kopiowany na $6000) i strumienie spakowane przez
  `lz_pack.lua` przy budowaniu: bank 0, program, kod banku 4.

## Własne pliki buildu turbo

| plik | co |
|---|---|
| `cfg.inc` | Moduły buildu: `PN_ONE_SCREEN` / `PN_TWO_SCREENS`, `PN_RING_C000` / `PN_RING_8000`, `PN_SPR_MOVED` / `PN_SPR_PLAIN`, `PN_DECO_MOVED`, `PN_COLOUR`; `BUILD_TURBO` wybiera moduły buildu turbo. |
| `pic_two.asm` (bank 7) | `pic_draw7`: obraz w niewyświetlany ekran (B, gdy wyświetlany jest A, inaczej A): `pt_hi` i `spr_draw7.scr` według ekranu, skok `at_go` do `at_rows` lub `at_rows_b` (18 bloków linii koloru, kopia na ekran), `at_pic`, linie (`pd_rows`), przerwania wyłączone przez cały czas; przy `pp_end` `spr_draw7`, `pic_show`. `pic_flip` (przy INT: `pn_copy`, wyświetlany ekran przez `pn_7ffd`). `pn_copy`, `pn_char2`, `pn_cp2`: miejsce wskazówki w B wtedy (`pn_bwas`) i teraz, oznaczone pozycje, każda z A do B w dwóch prostych pętlach wokół końca wiersza znaków. |
| `render.asm` (`PN_RING_8000`) | `pd_rows` (strona $8000): bank 5 pod $C000 dla linii ekranu A, bank 7 zostawiony dla linii B; `pd_end` (ostatniego bloku: jego stos to strażnik `pd_af`, bank 7, `pp_end`). |
| `spr_plain.asm` (bank 7, `SPR_DRAW_AT`) | `spr_draw7`: wpisy `spr_tab`, obrazki nieprzesunięte, przerwania wyłączone (`.ei`: przywracane, jak były), SP zapisany w `sd_sp`. `.scr`: pierwszy bajt linii w rysowanym ekranie; `.fits`: kod według szerokości i przesunięcia, B i C to linie do końca znaku i po nim, SP to obrazek. Pojedyncze i odrzutowce `SP_ROW2` (`POP DE`, przesunięcie w E, D, A: w prawo o n < 5, w lewo o 8 − n), podwójne `SP_ROW3` (`POP DE`, `DEC SP`, `POP AF`; AF' to część trzeciego), poczwórne `.w6` (3 `POP BC`, każdy bajt przez `HT` według `SP_QB`), linie przez `INC H`, `DJNZ`, `.nx` (następny znak, z powrotem przez `.nxj`), `.nxe` przywraca stos. Czołg `.tk`: jego linie przez `POP` (maska m0-m2, obrazek p0-p2), w prawo (`.tkr`) lub w lewo (`.tkl`) łańcuchami kroków `.tsrm`, `.tsrp`, `.tslm`, `.tslp` (7 bajtów na krok, jedna strona, wejście po młodszym bajcie), ich końce (`.tsrmj` …) do zapisów według jego miejsca (`.tktab`: wszystko na ekranie; za lewą krawędzią bajty 1-3; za prawą 1-3 bajty od kolumny 31 wstecz); `.tkd` następna linia. `.redge` obiekt za prawą krawędzią, `.rbe` pocisk. ~26 300 taktów na obraz (gracz z pełną prędkością od mostu 50). |
| `spr_plain_init.asm` | Obrazki poszerzone 1,5 raza przy starcie, nieprzesunięte: `shapes_make`, `pl_make` (do `u1`, `u2`, `u4`, `ppl`, `pmis`), `tk_make` (6 bajtów na linię: maska i obrazek, obie parzystości, o punkt w prawo), v map. |
| `sp_tank.asm` (bank 0) | `sp_tank`: wpis czołgu (jego klatka w banku 7). |
| `panel_put.asm` | `char_put` (`pc_char`), `needle_put` (`pc_needle`), `needle_off` (`pc_noff`): oba buildy; w buildzie turbo w banku 3 z jego glifami, pozycje oznaczane w `pn_bits`, wskazówka w `pn_any`. |
| `lm_rl.asm`, `lm_drot.asm`, `lm_runs.asm`, `lm_draw.asm`, `lm_emit.asm`, `lm_tables.asm`, `late_cq.asm`, `late_deco.asm`, `late_emit.asm` | Budowniczy linii podzielony na części, każda włączona tam, gdzie była w buildzie 128K (ten build bajt w bajt ten sam); build turbo asembluje je do banku 4 pod $C000 (`lm_image`), `render_line` to wejście tam. |

## Własne pliki wersji 48K (`BUILD_48K`, w toku)

| plik | co |
|---|---|
| `render48.asm` | Obraz 48K: pierścień kodu linii. `render_line` (`rq_make`: kolor i dekoracja najnowszej linii w `rq_new`; linia o 16 starsza (`rl_line`) z jej wpisu `rq`: jej 30 bajtów w `rl_buf`, jej dekoracja przez `pd_put`, potem `cl_gen`: jej kod od prawej, 15 `PUSH` i `JP (IY)`: $0000 przez `PUSH AF`, $FFFF przez `PUSH BC`, pierwsze inne słowo raz w DE i `PUSH DE`, reszta przez HL z `LD HL,nn` albo `LD H,n` / `LD L,n` tam, gdzie zmienił się jeden bajt; słowo w B, C, słowa DE i HL w jego własnych `CP`, `JR` do ich ładowań przestawiane po załadowaniu), `cl_make` (kod w następne miejsce pierścienia, kawałki `rv_regs` w jednostkach po 32 bajty, przez `cl_tmp`, gdzie kawałkowi brakuje `CL_MAX`), `cl_drop` (najstarsze linie, których kod nadpisano: `cl_black`; `CL_AGE` trzyma je poniżej 256), `pic_draw` (czarny albo `rv_draw`; atrybuty rzeki od wiersza `RV_TOP`), `rv_draw` (sprite'y w `CO_LST` w kolejności 128K: kolejność `spr_tab`, pocisk, rakieta, granat i czołg według swoich kluczy, samolot ostatni; `co_sort`: one w `co_sq` według par swoich pierwszych wierszy; potem `co_run` w main48.asm: wiersze rzeki po dwa od parzystego (`rv_rows.two`), potem `co_mrow`: włączone sprite'y (`co_tab`, według swoich miejsc, $FF za nimi) każdy swoje dwa wiersze (`co_resume`), startujące tutaj (`co_nk`, `co_nkp`) wśród nich (`co_start`, na wolnym stosie `CO_STK`); wiersze bez sprite'ów za jednym razem), `rv_rows` (wiersze od `rv_r1` do A, jego pętla w drugich rejestrach: HL' koniec wiersza na ekranie (`rv_ix`), DE' jego linia w `ln_lo` (`rv_ln`), B' pozostałe wiersze; w każdym kod linii przez `JP (IX)`, SP z HL', powrót przez `JP (IY)`; AF' trzyma $0000), `sx_get`, `river_attrs`, `screen_attrs`. INT (`int48.asm`) przywraca tylko 2 bajty ekranu pod SP; tam też `co_yield`, `co_resume`, `co_done` (BC, HL, IX, IY sprite'a na jego stosie); `ih_ahead`: ramka, którą m48 wykonał przed jej INT (ten INT nie wykonuje żadnej). |
| `spr_plain.asm` (`PN_48K`) | `spr_one`: jeden wpis narysowany (SP zachowany, `.drawn`); `.ei` to NOP; obrazy graczy odróżniane od map obiektów przy $80 (są w stronie $8000). |
| `spr_plain_init.asm`, `sprites.asm`, `ds_obj.asm` (`PN_48K`) | `pl_make`: parzyste linie samolotu i linie pocisku czołgu w `ppl`, linie czołgu w ekranie (`PL_TMP`) dla `tk_make`; `sp_set`, `sp_seta`, `ds_obj` przez `sx_get`. |
| `unpack.asm` (`PN_48K`) | Pod $6000: strumień banku 0, `load_rom`, strumień programu, `start`. |

Pamięć (wersja 48K): $4000 ekran; $5B00 8 przegródek (na starcie `ay_fntsc`, nieużywane); $5C00
zmienne (`ay_fpal` $5C8F), `spr_tab` $5E00, kod szumu AY `ay_noise` $5EC0, 128 bajtów stosu poniżej
$6000; $6000 RAM Atari (przegródka pod $60E0, `ln_lo`, `ln_hi` $6100, `rl_dots` $6300, zmienne `rq`
$64C8, przegródka pod $64E0, jedna pod $6560, `rq` $6580, glify panelu `pn_wfont` $6B00, `pn_gmap`
$6F00, 6 przegródek pod $6F40, 5 pod $7040 za znakami panelu, tablice kolizji $7100); $8000 program
(`render_line` $8291, `rv_draw` $87AC, `spr_draw7` $8F70) do $97B2, 2 przegródki, `sm_map1` $9800,
`INT_TABLE` $9B00, `u1` $9C01, `ppl` $A0F9, `TK_AT` $A273, 115 przegródek od $A620 (tam kod startu,
dopóki się nie wykona) do $B47F; $B48D dane kartridża; $C000 gra (bank 0: `ay_frame` $F780,
`gf_mid` $FA22, `collide` $FCBD), 8 przegródek od $FF00. Razem 147 przegródek, potrzeba 146.

## Narzędzia (`src/pentagon/tools/`)

- `pncheck.cpp`: uruchamia wersję testową (`-DTEST`) na Pentagonie z Xpeccy+ obok portu w C++:
  stan gry, generator rzeki i panel po każdej klatce; kod każdej linii rzeki jest dekodowany i
  porównywany z linią, z której powstał, linie każdego obrazu ze swoimi liniami; pierścień nigdy
  nie zajmuje linii jeszcze potrzebnej obrazowi. Jego opcje są w nagłówku pliku.
- `mktrd.py`: dyskietka (TRD lub SCL) z RIVERRAI.B, RIVERRAS (test szybkości), RIVERRAI.C (build
  128K), RIVERRAT (build turbo) i, z ROM-em, RIVERRAI.D.
- `mktap.py`: taśma z loaderem w BASIC-u, "Speed", buildem 128K, buildem turbo i, z ROM-em,
  kartridżem; `rom2tap.py`, `rom2trd.py`: twój ROM dopisany na taśmę, na dysk.
- `pndetect.py`: test szybkości (klatka liczona pod $8000, 35 taktów na jednostkę; 3 000 lub więcej:
  7 MHz i więcej), dla dyskietki i taśmy.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` według procedur (`symmap.py`: adres i
  bank od $C000 na nazwę procedury).
- `cycles.py`: dwa pliki `PNCYC` w porównaniu: klatki i praca cykli, wolne.
- `beam.py`: obrazy `PNBEAM` względem promienia: okno każdego i jego własny start. (liczone od
  obsługi INT, 20-23 takty po INT; 17 989 promienia to układ Pentagona w Xpeccy+).
  `PNMACHINE=ZX128`: 14 365 i 228 na linię dla 128K. `PNTURBO=2`: w taktach procesora, dwa razy więcej niż taktów promienia.
- `routes.sh`: wolne obrazy na ziarnach 1-27 wymyślonego gracza od mostu 1 (FRAMES klatek gry:
  8 600 to mniej więcej do mostu 10, 18 500 mniej więcej do mostu 20), na każde ziarno, ich
  liczba, suma i najgorszy: zysk zmiany mierzy się na wszystkich, nie na jednej trasie.
- `pncheck` z buildem turbo: PNMACHINE=P1024, SCORPTP, ATMTP (PNATMWAIT); zapisy sprite'ów
  sprawdzane pod kątem swoich miejsc, panel B — równości z panelem A, gdy B jest wyświetlany;
  PNFRAMES (PNCOUNT), PNHEAVY z PNFRAMEPROF (PNFRAMEFROM), PNLONG, PNSHOT/PNSHOTN, PNSHOTHASH (PNHASH31).
- Opcje pomiarowe `pncheck`: PNOVLO/PNOVHI (więcej obrazów w PNOVER), PNPHASE (jego takty według
  części cyklu), PNSPRB, PNSND, PNSKIP (linia na obraz: ile w najlepszym razie dałoby pominięcie
  pracy: bajty sprite'ów nad pustymi, AY przy niezmienionym POKEY, słowa, które już są na
  ekranie).
