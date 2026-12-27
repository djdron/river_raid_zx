# Kod źródłowy portu na TS-Conf w asemblerze, plik po pliku

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | Polski | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Dla programistów Z80, którzy chcą czytać kod portu na TS-Conf albo go przyspieszać. Sama gra (logika, generator rzeki, rozmieszczanie obiektów i kolizje, sterownik dźwięku) to wspólny kod obu portów w `src/`; [../CODE.pl.md](../CODE.pl.md) opisuje te procedury, a ten dokument mówi tylko, co jest tu inne. To, co własne TS-Conf, w `src/tsconf/` (obraz, kolor brzegu linia po linii, sprite'y, panel, dźwięk na General Sound lub Covox, start z karty SD), jest opisane tu procedura po procedurze, z tym, ile kosztuje. Przegląd jest w [README.pl.md](README.pl.md).

## Dwie maszyny obok siebie

Ta sama gra, dwa sposoby jej pokazania. Co się różni i gdzie widać to w kodzie:

| | ZX Spectrum Next | TS-Conf (ZX Evolution) |
|---|---|---|
| Procesor | Z80N na 28 MHz (3,5 / 7 / 14 / 28), przerwania wyłączone: klatka przez odpytywanie linii rastra | Z80 na 14 MHz (3,5 / 7 / 14), pamięć podręczna włączona; przerwanie klatki, IM 2, przesuwane w dół klatki od zdarzenia do zdarzenia |
| Instrukcje Z80N | `nextreg`, `mul`, `outinb`… | brak: rejestr to `ld bc,port / out (c),a`; `mul` niepotrzebne |
| Pamięć | sloty 8K (MMU, NR $50–$57) | okna 16K (PAGE0–PAGE3); okno 0 to RAM z zapisem (MEMCONFIG), więc RAM Atari leży od $0000 |
| Rzeka | Layer 2, 320×256, 8 bitów, kolumnami: linia to 320 zapisów w dół kolumn, 10 stron po kolei | 16 kolorów, 320×240, linia obrazu 256 bajtów (2 punkty w bajcie): linia to 160 bajtów wzdłuż wiersza, jedna strona, wypełniana głównie przez DMA |
| Przewijanie | NR $17, pierścień 256 linii | GYOFFS, pierścień 512 linii (`scroll` 9 bitów) |
| Kolor brzegu linia po linii | wpisy 1 i 4–10 Layer 2, ustawiane raz; punkty brzegu linii wpisem jej koloru (`line_bank`) | wpisy 1 i 9–15 jednej palety (PALSEL 0, CRAM), ustawiane raz; punkty brzegu linii wpisem jej koloru (`line_bank`) |
| Sprite'y | 128 wzorów 16×16, 4 lub 8 bitów, skala ×2 ×4; obiekt to sprite na każde 16 wierszy, dekoracja 6 sprite'ów; miejsca na liście stałe | jedna pamięć obrazków 512×512 po 4 bity (SGPAGE), dowolny rozmiar do 64×64, bez skalowania: każdy obrazek trzymany w szerokości 16, 32 i 64 punktów; obiekt to jeden sprite, dekoracja dwa; wpisy SFILE stałe |
| Kolory | NR $41 itd., 9 bitów | CRAM przez okno FM pod $E000 (`CRAM_SHADOW`): kolory i lista sprite'ów (SFILE) pod $E200 to zwykłe zapisy do pamięci |
| Panel i przewijany napis | tilemapa nad wszystkim, jej przewinięcie Y i X przez Copper; napis to pierścień kafelków + jeden sprite na złączu | warstwa kafelków 1: znaki jako kafelki narysowane raz (znak to dwa kafelki), gra pisze tylko mapę; jej Y się nie zmienia (T1YOFFS 6), X panelu, a od wiersza napisu — napisu (T1XOFFS ustawia przerwanie klatki); napis to pierścień 32 znaków na 512 punktach mapy; warstwa kafelków 0 to szarość pod znakami i czerń nad rzeką i pod nią |
| Dźwięk | szumy POKEY do pierścienia, zxnDMA do DAC (`pokey_frame` na głównym procesorze zaraz po `apply`, ~22 000–34 000 jego taktów 28 MHz na klatkę); czyste tony na 3 AY | czyste tony na 2 AY (ten sam kod, `src/ay_tones.asm`); reszta na własnym Z80 General Sound (`src/tsconf/gs/`): główny procesor wysyła 8 bajtów na klatkę (~5 000 ze sterownikiem i AY). Bez karty, na Covox: główny procesor wykonuje `pokey_frame` do pierścienia, liniowe INT wysyła go do portu $FB (~48 000 taktów na klatkę INT; pierścień wypełnia DMA). |
| Kartridż | esxDOS: River_Raid.rom z folderu programu | własny kod SD i FAT16/FAT32: karta jest przeszukiwana (Wild Commander nie daje folderu) |
| TV | 50 lub 60 Hz (CAPS + 1) | tylko 50 Hz: klatka płyty |
| Czyszczenie obrazu | PUSH, dwie strony Layer 2 na klatkę | wypełnienie DMA, pół obrazu na klatkę |
| Narzędzia | `nxcheck` (rdzeń Next), `NXHISTALL` + `tools/prof.py` | `tscheck` (rdzeń TSConf), `TSHISTALL` + `src/next/tools/prof.py` |

## Liczby

Czasy to takty rdzenia TSConf przy 14 MHz (zegar CPU), klatka ma ~286 800. Z histogramu tscheck
(`TSHISTALL=plik`, potem `python3 src/next/tools/prof.py build/test.sym plik 60`, podzielone przez
liczbę klatek), na kompilacji do sprawdzania (`-DTEST`: kod gry; pamięci ekranu nie ma w
żadnej). Z General Sound, więc szumy nic nie kosztują głównego CPU. Dwa przebiegi:

- **A**: bot 1, 3 000 klatek od startu: praca ~35 900 na klatkę średnio, ~54 500 najwyżej;
- **B**: `-stress` od mostu 80, 6 000 klatek (`TSBRIDGE=80 TSGHOST=1 NXGAME=1 … -bot 1
  -stress`: wszystkie sloty zajęte, pełna prędkość, ogień bez przerwy): ~58 800 średnio,
  ~77 900 najwyżej.

Praca to czas od początku `apply` (po `wait_frame`) do `frame_done`: wszystko oprócz czekania na INT klatki. Części niżej pochodzą z histogramu, który liczy każdą instrukcję: także `apply` i INT.

Według części (A / B):

| część | A | B |
|---|---|---|
| wyświetlanie: rozmieszczenie obiektów i kolizje, sprite'y obiektów (`display`, `ds_*`, `dh_*`, `hit_*`, `obj_off`) | 15 000 | 29 400 |
| nowe linie rzeki (`river_gen`, `render_line`, `line_done`, `push_line`) | 4 200 | 9 800 |
| pozostałe sprite'y (`build_sprites`, `pl_*`, `deco_*`, `sfile_put`) | 2 600 | 3 400 |
| `apply`, panel i przerwania (`apply`, `panel_frame`, `panel_draw`, `irq`, drukowanie panelu) | 5 100 | 5 200 |
| dźwięk (`sound_driver`, `snd_*`, `gs_*`, `ay_*`) | 4 900 | 5 200 |
| logika gry i reszta (`move_objects`, `main_loop`, `random_step`, `vbi`, …) | 5 600 | 7 200 |

Najdroższe procedury (A / B):

| procedura | A | B | plik |
|---|---|---|---|
| `display` (własny kod) | 4 400 | 8 600 | display_simple |
| `ds_obj` | 2 400 | 5 700 | display_objs |
| `ds_edge_test` | 1 700 | 5 400 | display_simple |
| `dh_pf` | 2 100 | 4 500 | dh_pf |
| `render_line` | 1 600 | 3 800 | render |
| `move_objects` | 1 100 | 2 100 | game |
| `gs_send` + `gs_wait_c` + `gs_wait_d` | 2 200 | 2 100 | sound_gs |
| `panel_frame` | 1 600 | 1 600 | panel_ts |
| `dh_lists` | 1 400 | 1 400 | display_hits |
| `scroll_objects` | 500 | 1 100 | river_gen |
| `ay_out` | 1 300 | 1 300 | sound_ay |
| `draw_line` | 500 | 1 200 | river_gen |
| `build_sprites` | 900 | 1 000 | sprites |
| `apply` (własny kod) | 1 000 | 1 000 | river_raid |
| `pl_sprite` | 500 | 1 000 | sprites |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `dh_obj` | 300 | 800 | display_hits |
| `irq` | 800 | 800 | river_raid |
| `deco_frame` | 600 | 800 | sprites |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 800 | ay_tones |
| `obj_off` | 400 | 400 | sprites |
| `hit_setup` | 100 | 300 | display_hits |
| `sfile_put` | 300 | 300 | river_raid |
| `panel_draw` | 200 | 200 | panel_ts |

Przy 7 MHz (`TSSPEED=1`, ~143 400 taktów na klatkę) praca to te same instrukcje: `-stress` od
mostu 80 ~47 600 średnio, ~66 400 najwyżej, żadna spóźniona; przy 3,5 MHz (`TSSPEED=0`, ~71 700
na klatkę) bot 1 ~28 000 / ~43 100 i `-stress` od startu ~27 200 / ~42 500, z 3 000 żadna
spóźniona; `-stress` od mostu 80 ~47 200 / ~65 800 na 6 000 klatkach, też żadna spóźniona.

(`prof.py` bierze nazwę procedury z najbliższej globalnej etykiety poniżej adresu. Adresy poniżej
$4000 to praca startu w INIT_PAGE: pomijać.)

## Pamięć podczas działania kodu

Okna 16K i strony w nich (strony 16K płyty):

| okno | adres | zwykle | kto przemapowuje |
|---|---|---|---|
| 0 | $0000–$3FFF | 1 (`ATARI_PAGE`): RAM Atari pod adresami oryginału | przy starcie: 3 (`INIT_PAGE`: tam działają `sprite_pics.asm`, `gs_load.asm`, `load_rom.asm`) |
| 1 | $4000–$7FFF | 5 (`WORK_PAGE`): $4000 wolne (`SPANS`: bufor sektorów load_rom przy starcie), bufory od $6000 (`ov_exp2/4`, `eg_*`, `bg_*`, `edge_lo/hi`, `edge2_*`, `rnd_tab`), czcionka OS od $7D00 | `render_line`: strona obrazu rzeki (32–47); `panel_draw`: mapa kafelków (7); przy starcie też kafelki (8) i obrazki sprite'ów (24–31); zawsze wraca 5 |
| 2 | $8000–$BFFF | 2 (`CODE_PAGE`): kod do ~$9C35, cartridge od $A000 | — |
| 3 | $C000–$FFFF | 6 (`HIGH_PAGE`): kod do ~$DFF5, potem od $E000 okno FM (`CRAM_SHADOW`: CRAM $E000–$E1FF, SFILE $E200–$E3FF; zapisy idą też do RAM pod nim), tablice i zmienne do ~$F59A, potem `spans.asm` (poniżej $E000 nie ma już miejsca na kod), stos, wektory IM 2 od $FE00 | — |

Obrazy: rzeka od strony 32 (`VID_PAGE`, 16 stron: 512 linii po 512 bajtów, z każdej widać 320
punktów), mapa kafelków (obu warstw) w stronie 7, punkty kafelków (warstwy 0 i znaków panelu)
od strony 8, 512×512 punktów sprite'ów w stronach 24–31 (`SGPAGE`), ilorazy `pk_channel` na Covox w stronach 48–79 (`DIV_PAGE`). Kod INIT_PAGE kończy się na
~$0D68, bufory strony roboczej na $7600. Okno FM jest włączone na stałe: nic innego nie może
używać $E000–$E3FF, a $E400–$E4FF to jego rejestry (jest tam `palette_lo`, tylko do odczytu).

## Klatka

`main_frame` (river_raid.asm), co klatkę:

1. Utrwala to, co pokazuje obraz tej klatki (`scroll`, kolory krawędzi i wody, gracz), `read_input`.
2. Zwykle: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Podczas resetu (`busy`): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` w ostatniej) → `vbi`.
3. `wait_frame`: HALT, aż przyjdzie przerwanie klatki (`frame_flag`), na `FRAME_LINE`, pod panelem.
4. `apply`: wszystko zbudowane zaczyna działać (przewinięcie, dźwięk, kolory, SFILE i zdarzenie
   przerwania dla następnej klatki).
5. `panel_draw`: zmienione znaki panelu i nowe znaki napisu do mapy warstwy kafelków 1, zaraz
   po `apply`: mapa jest tą pokazywaną, a INT klatki przychodzi tuż nad panelem, więc trzeba je
   zapisać, zanim dojdzie tam promień (przy 3,5 MHz próbki Covox, robione najpierw, przepuszczały
   go).
6. `snd_frame`: dźwięk klatki teraz pokazanej, jak `pokey_frame` Next zaraz po jego `apply`: tony AY wysyłane od razu; na Covox także jej próbki (`cvx_frame`); karta robi swoje, gdy `apply` wyśle jej rejestry.

Podczas rysowania obrazu przerwanie przychodzi dwa razy, na zdarzeniach listy, którą uzbroił
`apply` (`ev_panel`): EV_T1X na wierszu napisu (X warstwy kafelków 1, T1XOFFS), potem
przerwanie klatki (EV_END) pod panelem. Każde przychodzi na prawym brzegu linii poprzedniej
(HSINT = 208), a T1XOFFS jest brany od linii po następnej, więc napis jest na miejscu przy
każdym zegarze CPU i gdziekolwiek jest praca. Panel nie potrzebuje innego przerwania: Y warstwy
kafelków 1 się nie zmienia, a jej X od góry klatki jest panelu (`river_regs`). Kolory brzegu
też nie: punkty każdej linii są w pozycji jej koloru jedynej palety.

### Dźwięk i INT w klatce

Wspólna kolejność klatki jest w „Kolejność w klatce” w [../CODE.pl.md](../CODE.pl.md). Własne TS-Conf:

- Cały czas, ponad kodem klatki, przychodzi INT na zdarzeniach: przewijany napis (EV_T1X), potem klatkowy (EV_END) pod panelem. Na Covoksie jeszcze `line_int`: ~320 razy na klatkę podaje kolejną próbkę z pierścienia (przy 3,5 MHz wyłączony).
- `apply`, zaraz po `wait_frame`: `river_regs` (przewijanie i kolory klatki), `panel_frame` (liczby panelu, przewijany napis), `sfile_put` (sprite'y do SFILE przez DMA); z General Sound jeszcze `snd_out` (rejestry karty).
- `panel_draw`: zmienione znaki do pokazywanej mapy, zanim dotrze tam promień.
- `snd_frame`. Na General Sound tylko tony AY. Na Covoksie `cvx_frame` → `pokey_frame`: kanały POKEY (`pk_channel`, potem `pk_noise` lub `pk_g4`) kładą skoki do pierścienia; DMA zeruje kawałek pierścienia, gdy liczą się tony AY (`ay_frame`); `snd_sum` zamienia skoki na poziomy.

---

## Pliki wspólne (`src/`)

Kod gry, jeden plik dla obu maszyn; to, co się różni, jest pod `ifdef NEXTBUILD` (Next) albo `ifndef NEXTBUILD`:

- `river_gen.asm`, `panel.asm`, `display.asm`, `display_simple.asm`, `display_hits.asm`, `dh_pf.asm`, `spans.asm`, `vars.inc`, `font.inc`, `random.inc`, `poly.inc`: takie same dla obu.
- `game.asm`: `tm_colour` pisze tu BORDER (wpis CRAM: `TM_*` to wolne wpisy grupy 11 od 2, ich kolory ustawia `tm_cram`), a `TM_COLOUR` wywołuje go tylko, gdy T jest włączone; `push_line` przesuwa `scroll` w pierścieniu 512 linii (9 bitów) i rysuje w linię obrazu `scroll + RIVER_TOP`.
- `play.asm`: `clear_layer2_page` każda maszyna ma swój (tu w river_raid.asm, DMA); `read_input` tu bez CAPS + 1 (brak 60 Hz), CAPS + 2 (wyłączenie dźwięku), drugiego Kempstona i pada Mega Drive; jego CAPS + 3 przełącza po kolei trzy szybkości (14, 7, 3,5 MHz), na Covox też (`cpu_spd`: przy 3,5 `cvx_frame` nie robi próbek, cały dźwięk na pierwszym AY).
- `sound.asm`: tu tylko `sound_driver` i `sound_random`; `pokey_frame` i DMA z Next są pod `ifdef NEXTBUILD`.
- `sound_pulses.asm`, `sound_handlers.asm`, `pokey_ring.asm`: próbki POKEY na innym procesorze: program dla General Sound (`src/tsconf/gs/gs_pokey.asm`, `-DGSBUILD`) i dźwięk na Covox (`sound_covox.asm`) obie dołączają `pokey_ring.asm`; bez `mul` (dodawania), a wskaźnik licznika 17-bitowego zawija się na karcie przy $C0 (jego 16K pod $C000), gdzie indziej przy $0000.
- `display_objs.asm`, `render.asm`, `sprites.asm`, `load_rom.asm`, `unpack.asm`, `river_raid.asm`: każda maszyna ma swoje (tu w `src/tsconf/`, niżej), z nazwami z Next tam, gdzie robią to samo; `ds_obj` pisze jeden wpis SFILE swojego slotu (`spr_obj`) z `obj_pic` (ten z Next — dwa sprite'y slotu).
- `vars_shared.asm`, `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm`, `lr_msg.asm`, `dh_tables.asm`, `game_frame.asm`, `pics.asm`, `vars_pics.asm`, `pl_sprites.asm`, `line_bank.asm`, `char_sets.asm`, `ds_obj.inc`, `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc`: to, co Next i TS-Conf (część też Pentagon) robiły tak samo, po pliku na każdą rzecz, tu na dowolnej stronie z miejscem ([../CODE.pl.md](../CODE.pl.md), *Kod maszynowy wspólny dla portów*).

Wspólne procedury są opisane w [../CODE.pl.md](../CODE.pl.md); ich koszty tutaj są w tabeli wyżej.

## river_raid.asm: klatka, start, przerwanie, kolory

Plik główny: porty płyty, pamięć, strony, `include`, klatka, przerwanie, `apply`, palety rzeki,
zmienne i bufory.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `start` | przy załadowaniu | 14 MHz i cache (SYSCONFIG $06), okno 0 jako RAM (MEMCONFIG $0E), strony, `screen_black`, `load_rom` (kompilacje SPG), `init_tables`, `init_video`, obrazki sprite'ów (`obj_pics`, `pl_pics`, `panel_pics`, `deco_pics`), `gs_load`, potem RAM Atari w oknie 0, `panel_init`, `ay_off`, `ay_tables`, ziarno RANDOM, IM 2 (wektory od $FE00), `restart`. | raz |
| `restart` | `start` | `tv_setup`, obraz wyczyszczony (obie połowy przez DMA, z czekaniem), przerwanie klatki na `FRAME_LINE`, `deco_clear`, `start_attract`, panel narysowany w całości, przechodzi w `main_frame`. | raz |
| `main_frame` | co klatkę | Zob. *Klatka*. | 630 / 630 |
| `wait_frame` | `main_frame` | HALT do następnego przerwania klatki (`frame_flag` najpierw zerowany: to, które przyszło w trakcie pracy, jest dla `apply` za późne; to tuż przed HALT odsyła go do testu, `irq.frame`): bezczynność, nie praca. | — |
| `irq` | przerwanie | Zdarzenie spod `ev_ptr`: EV_T1X T1XOFFS (X napisu); zdarzenie klatki (EV_END) `frame_flag`. Przy zdarzeniu klatki przywraca też rejestry i zdarzenia apply (`river_regs`, `ap_pal`, `ev_go` z `ap_list`): spóźniona klatka pokazuje poprzednią jeszcze raz. Rekord każdego zdarzenia zawiera linię VSINT następnego. EV_T1X najpierw pisze swój port (zatrzaskiwany na linię po następnej: przy 3,5 MHz w samą porę), potem VSINT, EI przed pop-ami. Przy 3,5 MHz (linia to 224 takty) nic się nie gubi ani nie spóźnia. Dwa na klatkę. | 800 / 800 |
| `vsint_set` | `irq`, `apply`, `restart` | VSINT = HL (9 bitów). | 140 / 140 |
| `apply` | po `wait_frame` | GYOFFS = `show_scroll` i X warstwy kafelków 1 panelu (`river_regs`); `snd_out` (klatka karty); `panel_frame` (X napisu do `ev_panel`); kolory pocisku czołgu i samolotu do CRAM; `sfile_put`; PALSEL `PAL_RIVER` z brzegiem i wodą tej klatki w jej pozycjach 2 i 3 (i dekoracji, `DECO_PAL`) albo `PAL_BLACK`, gdy obraz jest czyszczony po resecie (od jego drugiej klatki) lub kolory są wyłączone (`show_bank` 0); przerwanie ustawione na pierwsze zdarzenie `ev_panel` (wokół DI). | 1 000 / 1 000 |
| `sfile_put` | `apply` | Wpisy SFILE są zawsze te same (`spr_list`, zob. *sprites.asm*); DMA kopiuje je wszystkie (DMACTRL $85, RAM do SFILE, jedna seria; procesor tylko go programuje). Gdy DMA jest zajęty (czyszczenie przy resecie), procesor kopiuje je przez okno FM pod $E200. | 300 / 300 |
| `clear_layer2_page` | `main_frame` podczas `busy`, `restart` | Połowa obrazu rzeki (256 linii × 160 bajtów, 4 strony) na klatkę przez wypełnienie DMA (DMACTRL $14, 80 słów × 256 linii z `dma_zero`); żadnej w pierwszej klatce resetu (`l2_wait`); nic, gdy DMA jest zajęty. Procesor tylko go programuje (~150 taktów). | |
| `dma_wait` | `restart`, `init_video` | Aż DMA będzie wolny (DMACTRL bit 7). | |
| `init_tables` | `start` | Jak na Next (`ov_exp2/4`, `edge_lo/hi`, `edge2_*`, `dh_init`). | raz |
| `init_video` | `start` | Tryb rzeki (VPAGE 32, VCONFIG $81, PALSEL 0); mapa kafelków (strona 7: wiersze warstwy 0 0–23 kafelek 1 czarny, 184 kafelek 3 czarna linia nad szarym, 185–223 kafelek 2 szary, 224–239 czarny, wiersze rzeki puste) i punkty jej kafelków (strona 8); T1YOFFS 6, T1XOFFS panelu; 128K sprite'ów czyszczone przez DMA; TSCONFIG $E0 (warstwy kafelków 0 i 1 oraz sprite'y włączone); okno FM włączone na stałe, CRAM i SFILE wyzerowane; `bank_init`; kolor czołgu; HSINT, tylko przerwanie klatki (INTMASK 1). | raz |
| `screen_black` | jako pierwsze w `start` | TSCONFIG 0, BORDER 0, cały 1K CRAM i SFILE wyzerowany przez okno FM: czerń, jakikolwiek tryb zostawił Wild Commander (jego ekran ZX w stronie 5 jest tam, gdzie idą bufory startu). | raz |
| `tv_setup` | `restart` | Tylko PAL: `init_line_tables`, kolumny RANDOM dla PAL, `rnd_tables`. | |
| `test_ghost` | wersje testowe | TSGHOST z tscheck, jak w Next. | |


## render.asm: linia do obrazu

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Najpierw `line_bank`. Takty kolorów 20–179 linii do linii obrazu HL (0–511): strona `VID_PAGE` + linia / 64 w okno 1, linia pod $4000 + (linia & 63) × 256. Według liczb linii (`eg_*`, `bg_*` pod `span_top`, tak jak je zapisał `draw_line`, skopiowane do `rl_n`): cała linia wartością brzegu (pozycja jego koloru; na migającej linii — krawędzi), potem na niej przerwy wody, oba wypełnieniem DMA (DMACTRL $04 z `rl_word`, słowami: bajt więcej z każdej strony idzie pod krawędź); potem procesorem krawędzie (po 4 punkty z każdej strony każdej przerwy wody) i środek małej wyspy. Dekoracje to sprite'y. Jeśli DMA jest zajęty (czyszczenie przy resecie, SFILE), najpierw czeka. Na końcu wraca WORK_PAGE. | 1 600 / 3 800 |
| `line_bank` | `render_line` | `lineBankColour` portu C++, liczone tylko gdy może się zmienić: za drogą mostu (`road_row` $7F) nic; na pierwszej linii za nią (`road_row` $7E) raz nowa zieleń (`bank_colour`); na wierszu drogi jej kolor z tablicy pod $B4E5; przed drogą (`road_row` ujemny) `bank_colour`. Kolor inny niż linii poprzedniej (`rl_colour`): jego pozycja (1 albo 9–15, wg miejsca w `bank_cols`) w obu półbajtach do `rl_sub`. `road_row` ustawiany na $FF, gdy most jest stawiany (`place_object`) lub przywracany (`restore_checkpoint`: $4A + wysokość − $5E), i przesuwany o linię w `scroll_objects` do wysokości mostu. | 50 / 90 |
| `bank_init` | `init_video` | Kolory brzegu, każdy raz: $D2, $D6, potem 20 wierszy drogi (`bank_cols`, `bank_n`, najwyżej 8); ich pozycje CRAM w grupie 0: 1, potem 9–15 (`cram_set`). | raz |

## sprites.asm: sprite'y rzeki

Sprite'y TS-Conf nie mają skalowania, więc każdy obrazek trzymany jest w szerokości 16, 32 i 64
punktów (piksel Atari to 2 punkty; player to 8 pikseli przy rozmiarze ×1, ×2, ×4). Obiekt to
jeden sprite do 24 wierszy (Next robi dwa na slot). Palety: obiekty 14 i 15 (`OBJ_PAL_A`,
`OBJ_PAL_B`, kolory wierszy na miejscach 1–15), pocisk czołgu i rakieta 8, czołg 9, samolot i
pocisk 10, dekoracje 13 (`DECO_PAL`: 1 czarny, 2 krawędź, 3 woda). Wpisy SFILE (po 6 bajtów: Y
z YS i ACT, X z XS i bitami odbicia, kafelek i paleta) są zawsze te same, w `spr_list`:
dekoracje (`spr_deco`, po dwa, `DECO_MAX` 6), obiekty wg slotu (`spr_obj`, pisze je `ds_obj`),
samolot, jego pocisk, czołg, rakieta helikoptera i pocisk czołgu (`spr_pl`), wpis końcowy,
potem wskazówka i logo panelu (`spr_s1`); ukryty ma ACT wyłączone. `apply` kopiuje je
wszystkie.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | `deco_frame`; wpisy graczy wyłączone, potem samolot, jego pocisk, czołg, rakieta helikoptera, pocisk czołgu (w kolejności, w jakiej rysuje je `drawRiver`) przez `pl_pattern` + `pl_sprite`. Podczas resetu nic: wpisy zostają, jak były. | 900 / 1 000 |
| `obj_off` | `display` (na jego początku) | ACT wpisów obiektów wyłączone (`ds_obj` włącza narysowane). | 400 / 400 |
| `deco_add` | `dl_deco` (pierwszy wiersz dekoracji) | Następne dwa wpisy (najstarszej, gdy zajęte są wszystkie 6) stają się wpisami nowej dekoracji: jej obrazki z `deco_pic` wg szerokości (64 punkty, potem reszta; drugi wyłączony, gdy go nie ma), X z jej bajtu, Y miejsce jej górnego wiersza nad linią minus przewinięcie pokazane w poprzedniej klatce. | ~20 |
| `deco_frame` | `build_sprites` | Y każdej dekoracji przesunięte o tyle linii, o ile rzeka przesunęła się od poprzedniej klatki (`deco_scroll`, 9 bitów: nad rzeką są pod warstwą kafelków 0), oba wpisy; najstarsza odpada, gdy cała jest pod rzeką (Y od 184). | 600 / 800 |
| `deco_clear` | `restart`, koniec resetu | Brak dekoracji (zniknęły z obrazem). | |
| `pl_pattern`, `pl_sprite` | `build_sprites` | Obrazek klatki z jej tablicy ($FF: brak); sprite szeroki na 16 punktów na linii D (brak poniżej rzeki), pozycja E, paleta C. | ~100 na sprite |
| `cram_set` | start, `init_video` | Wpis CRAM A × 16 + B = kolor Atari E (`palette_lo`). | |

## sprite_pics.asm (INIT_PAGE, przy starcie): obrazki sprite'ów

Do pamięci obrazków 512×512 punktów (SGPAGE, 4 bity na punkt, linia 256 bajtów) przez okno 1;
kafelki obrazka mają 8×8, numerowane (linia / 8) × 64 + x / 8.

| procedura | wywołanie | co i jak |
|---|---|---|
| `gfx_alloc` | `pic_set`, `pl_pics`, `panel_pics`, `deco_pics` | Miejsce na obrazek szeroki na BC punktów, A wierszy (wielokrotność 8): wzdłuż linii, póki się mieści, potem następne linie (`gfx_cx`, `gfx_cy`, `gfx_rh`). |
| `gfx_tile` | | Numer kafelka punktu. |
| `gfx_row` | | Wiersz C obrazka: punkty bajtu D (bit 7 pierwszy) w kolorze E w trzech szerokościach (2, 4, 8 punktów na bit) albo tylko w pierwszej (B 1). |
| `obj_pics` | `start` | Jak `obj_pics` na Next: dla typów 7–15 rodzaje, jakie mogą mieć (własny, `ROM_NEXT_KIND` poniżej $0C, wybuchu), każdy też odbity, wysokość + 1 wierszy, tak jak rysuje je DLI; każdy obrazek raz w trzech szerokościach; wartość punktu to miejsce koloru jego wiersza w palecie 14 lub 15 (zakładane, gdy nowe: `cram_set`); `obj_pic` (wg rodzaju + 16 dla odbitego i typu: obrazek, bit 7 paleta) dla `ds_obj`. |
| `obj_lookup` | `obj_pics` | Obrazek już zrobiony, wg bajtu kształtu górnego wiersza ($B900 + E) i bajtu koloru ($B700 + D): `obj_head` (wg bajtu kształtu), potem jego łańcuch w `obj_e`. |
| `pic_set` | `obj_pics` | Trzy kafelki obrazka `op_p` (przy gfx_x, + 16, + 48) i jego YS. |
| `pl_pics` | `start` | 10 klatek samolotu, 8 czołgu, 7 pocisku czołgu (z ich tablic wskaźników w ROM, jak kopiuje je `prepare`), pocisk i rakieta helikoptera: szerokość 16 punktów, kolor 1; jeden obrazek na adres, $FF dla pustej klatki. |
| `panel_pics` | `start` | Wskazówka (missile 1: 2 takty koloru, 10 wierszy) i logo: player 3 o szerokości 64 punktów (dane $FC), player 2 (dane $FF) w każdym wierszu o takt dalej w lewo (7 wierszy w 32 punktach). |
| `deco_pics` | `start` | Obrazki dekoracji, raz dla każdej rysowanej szerokości (3, 4, 5, 6, 8, 10 bajtów): ich wiersze z bitmap ROM, najwyżej 64 punkty na obrazek (10 bajtów: 64 + 16); punkt brzegu żaden (pod nim kolor brzegu), tła 1 (czarny), krawędzi 2, wody 3 (`DECO_PAL`); `deco_pic` wg szerokości. |

## panel_ts.asm: panel i przewijany napis

Znaki to warstwa kafelków 1: każdy znak 8×8 to dwa kafelki (piksel Atari to 2 punkty),
narysowane raz przy starcie; gra pisze tylko mapę, jak w trybie znakowym Atari: kod znaku, jego
bity koloru (7–6) to paleta kafelków (grupy CRAM 4–7: PF0–PF3 panelu, napis w grupie 4). Jej Y
się nie zmienia (T1YOFFS 6): drugi i trzeci wiersz panelu leżą na siatce kafelków, dla
pierwszego wiersza (w swoich kafelkach 4 punkty niżej) i napisu (1 niżej) kafelki narysowano o
tyle niżej, po dwa wiersze mapy. Jej X od góry klatki to X panelu (8), od wiersza napisu —
napisu (EV_T1X). Pod nią warstwa kafelków 0: szarość na liniach 185–223, czerń na pozostałych,
która też zasłania tam sprite'y rzeki (S0); wskazówka i logo to sprite'y nad nią (S1). Napis to
pierścień 32 znaków na 512 punktach mapy.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `panel_init` | `start` | Dwa zestawy znaków Atari do jego RAM, gdzie buduje je gra (A0FB–A143: napisu pod $0600, panelu pod $0800); kolory (CRAM: grupy 4–7 znaków, wskazówki, wiersze logo z $B48D, czerń i szarość kafelków); kafelki znaków (`pt_set`: panelu na siatce i 4 punkty niżej, napisu 1 niżej); wszystko oznaczone do zapisania w pierwszej klatce. | raz |
| `panel_frame` | `apply` | X napisu (`pf_gx` = 16 TEXT_LO + 38 − 2 FINE_SCROLL, 9 bitów) dla zdarzenia przerwania EV_T1X; wskazówka (missile 1 na paliwo / 8 + $5C) i dwa sprite'y logo do `spr_s1` (`.spr`). | 1 600 / 1 600 |
| `pf_colours` | `panel_frame` | Kolory panelu w tej klatce (`panel_colours`, src/panel_colours.asm): grupy CRAM 4-6, kolor 1: PF0 $1E, PF1 $8E (szary panelu $06 dla koloru gracza, gdy miga), PF2 $1E ($8E dla oznaczonego gracza 2). | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | pal_switch.asm, w wolnym miejscu strony roboczej przed fontem: paleta `pal_sel` z `pal_tables` (strona startu) do `palette_lo` przez DMA (RAM do RAM, jedna paczka 256 słów), potem wpisy CRAM ustawione z niej na starcie (`.list`: panelu, czołgu; wiersze logo, obiekty według `op_bankc`, brzeg według `bank_cols`). | raz |
| `panel_draw` | po `apply` | Do mapy (strona 7 w oknie 1): znaki wypisane przez `panel_put` (`pf_dirty`, po kopii wszystkie 60) przez `panel_frame.char` (dwie pozycje na znak, dla pierwszego wiersza dwa ich rzędy); napis: gdy TEXT_LO przesunął się o jeden, jego znak 24 dalej; gdy skoczył, wszystkie 25 (`panel_frame.text`: znak t w kolumnie pierścienia t mod 32). | 200 / 200 |
| `pt_set` | `panel_init` | 128 kafelków (64 znaki zestawu, każdy lewa i prawa połowa) do strony kafelków od wiersza kafelków, wiersze glifu przesunięte o C (poza 0–7 puste), jego punkty w kolorze B. | raz |

## sound.asm, sound_gs.asm, gs_load.asm i src/tsconf/gs/: dźwięk na General Sound

`pokey_frame` z Next (jego próbki, impulsy, 17-bitowy licznik) działa na własnym Z80 karty przy
12 MHz; główny procesor raz na klatkę wysyła rejestry POKEY. Czyste tony grają AY (`sound_ay.asm`), z kartą czy bez.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | Sterownik oryginału (jak w Next). | 840 / 1 000 |
| `snd_frame` | `main_frame`, po `apply` i `panel_draw` | `ay_frame` (tony AY; karta robi swoje próbki sama); na Covox (`cv_on`) `cvx_frame`. | |
| `snd_out` | `apply` | Z kartą `gs_send`; inaczej nic. | |
| `ay_frame` | `snd_frame`, `cvx_frame` | `src/ay_tones.asm` ([../CODE.pl.md](../CODE.pl.md)): kanał POKEY 1 to A drugiego układu, 2 jego B, 3 B pierwszego, 4 jego C; wysyłane od razu (`ay_done`: `ay_out`). | 600 / 800 |
| `ay_out` | `ay_frame` | `sound_ay.asm`: 14 rejestrów, których używają cztery kanały, z `ay_regs`: drugiego układu 0–3, 7–9, pierwszego 2–5, 7, 9, 10 (na końcu wybrany pierwszy). | 1 300 / 1 300 |
| `gs_send` | `snd_out` | Komenda `GS_FRAME` ($A5) do portu $BB, potem AUDF1–4 i AUDC1–4 do $B3, każdy gdy karta przeczyta poprzedni (`gs_wait_c`: bit 0 $BB wyzerowany; `gs_wait_d`: bit 7). Przekroczenie czasu (~0,2 s): karta porzucona (`gs_on` 0), od tej pory bez dźwięku. Większość czasu to czekanie na kartę. | 2 400 / 2 400 |
| `gs_load` | `start` (INIT_PAGE) | Komenda $F0 (status firmware'u): brak odpowiedzi, brak karty; `GS_READY` ($5A) program jest tam z poprzedniego uruchomienia, działamy z nim. Inaczej przez firmware: #12 strona 2 pod $8000, #18 adres, #19/#1B bajty programu (`gs_prog`: `build/gs_pokey.bin` przez incbin), #13 skok do `GS_ORG` ($8400), potem czekanie na `GS_READY` (program najpierw buduje tablice). `gs_on` = 1. | raz |

Program karty, `src/tsconf/gs/gs_pokey.asm` (budowany osobno do `build/gs_pokey.bin`; jego część z POKEY to `src/pokey_ring.asm`, który na Covox wykonuje też główny procesor):

| procedura | co i jak |
|---|---|
| `gs_start` | IM 2 (wszystkie wektory na `INT_AT` $4141, procedura obsługi tam skopiowana), zmienne wyzerowane, $6000–$63FF każdy bajt równy swojej wartości (odczyt pod $6000 + 256 (n − 1) + v zatrzaskuje v w DAC n), wszystkie cztery głośności na 63; `poly_make`, `tables_make`, pierścień wyciszony, `GS_READY` na zewnątrz. |
| `main` | Czeka na komendę: $F4 (`GS_RESET`) DI, IM 1, JP 0 (znowu firmware); $F0 (`GS_STATE`) w odpowiedzi `GS_READY`; każda inna — 8 bajtów danych do `pokey_audf`/`pokey_audc`, potem `pokey_frame`. |
| `gs_int` | INT karty, 37 500 na sekundę: DDA (`DDA_STEP` 108 z 256) 15 820 razy na sekundę bierze próbkę z pierścienia i zatrzaskuje ją we wszystkich czterech DAC (`ld a,(hl)` z $6000, $6100, $6200, $6300 + poziom): 1 i 2 z lewej, 3 i 4 z prawej, każda strona to suma swoich dwóch. Jak `line_int` Covox: ułamek DDA (`.f`) i miejsce w pierścieniu (`.p`, `SND_RP` = `gs_int.p` + 1) to argumenty jego LD, tylko AF i HL; raz na 256 próbek (`.page`) następna strona pierścienia i dzierżawa (`LEASE_PAGES` po ostatnich rejestrach, potem jego `jr` wyłączony: cisza). |
| `poly_make` | Bity 17-bitowego licznika POKEY do $C000–$FFFF (16K), z rekurencji q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) i jej wartości startowych; Next robi je tak samo (`poly_make`). |
| `tables_make` | `snd_tables`, `snd_mod15/31`, `g4_tab` (jak `sound_init7` w Next). |
| `pokey_frame`, `snd_fill`, `snd_sum` | Te z Next, bez AY i zxnDMA, po 4 na stopień głośności zamiast 8 (do 60 × 4 = 240: przy 8 cztery kanały zawijały się za 255, gdy spotykały się wybuchy, syk), dwa DAC na stronę dają tę samą głośność; czyste tony zawsze pomijane (grają je AY komputera). Także: próbki przed miejscem INT (`SND_RP`) do `SND_LEAD` (640, 2 klatki), najwyżej `SND_CAP`. Z `SND_SKIP` (Covox: 480) klatka, która chce więcej (spóźniona), robi `SND_FRAME` (320) i przed nimi ostatni poziom; z `SND_DMA` (Covox) wypełnianie to `snd_dma_fill` pliku włączającego (`fill_ring`), bez czekania: w tym czasie idzie `SND_WHILE` (tony AY), potem `dma_wait`; próbek na klatkę parzyście; na karcie oba 0. |
| `src/sound_pulses.asm`, `src/sound_handlers.asm` | Te z Next, przez `pokey_ring.asm`: wskaźnik licznika 17-bitowego zawija się tu przy $C0 (jego 16K pod $C000, `GSBUILD`), i bez `mul`. |

Jej pamięć: $4000 wektory, $4141 procedura obsługi, od $4200 zmienne, `snd_tables` pod $4300,
`snd_mod15/31` pod $4400/$4500, `g4_tab` kończy się na $4800, stos poniżej $6000; strona 2 pod
$8000: pierścień $8000–$83FF, program od $8400; pod $C000 bity 17-bitowego licznika.

## sound_covox.asm: dźwięk na Covox, bez karty

Praca General Sound wykonywana przez główny procesor, gdy start nie znajdzie karty: `pokey_frame` (`src/pokey_ring.asm`) raz na klatkę do pierścienia, który gra przerwanie liniowe.

| procedura | wywoływana | co i jak |
|---|---|---|
| `covox_init` | `start`, gdy `gs_load` nie znalazł karty | Strona 4 pod $0000: `poly_make` (16K licznika 17-bitowego), `tables_make` (`snd_tables`, `snd_mod15/31`, `g4_tab` w stronie 5); pierścień ($F800–$FBFF) i kanały wyciszone; `snd_w` i miejsce przerwania na początek pierścienia; `cv_on` 1. |
| `div_make` | `covox_init` | Ilorazy D / P `pk_channel` dla każdej dzielnej 0–1919 (najwyżej 4 × `SND_SKIP` próbek minus takt pierwszego impulsu, 0–255) i okresu 6–255 (AUDF 5–254): strona 48 + P / 8 (`DIV_PAGE`) przez okno 1, $4000 + (P & 7) × $800 + D — młodszy bajt ilorazu (jego bit 8: starszy bajt D nie mniejszy niż P, liczony przy odczycie). Zapisywane przez PUSH z góry w dół przy wyłączonych INT: seria P bajtów każdego ilorazu, po dwa na PUSH (~0,34 s przy 14 MHz). | |
| `line_int` | przerwanie liniowe (wektor $FD), każda linia | Próbka z pierścienia do portu $FB (`ld a,(nn)`: jego argument to `SND_RP`); DDA (`DDA_STEP` 253 z 256) przesuwa miejsce swoim przeniesieniem (`adc a,0`, bez skoku): młodszy bajt argumentu, starszy raz na 256, w pierścieniu 1K przez `and $FB`. ~145 taktów, 320 na klatkę. |
| `cvx_frame` | `snd_frame` (przy `cv_on`) | Przy 3,5 MHz (`cpu_spd` 0) `ay_frame35`, za pierwszym razem INT linii wyłączone (INTMASK 1, `cv_live` 0); po powrocie najpierw `ay_leave35`, `cvx_start`. Inaczej strona 4 pod $0000, `pokey_frame` (próbki od `snd_w`, do `SND_LEAD` (640) przed INT; tony pominięte), strona Atari z powrotem. |
| `ay_frame35`, `ay_leave35` | `cvx_frame` | Przy 3,5 MHz dźwięk Pentagona na pierwszym AY (`src/ay_one.asm`, `src/sound_ay_noise.asm` w module `pn`: [../CODE.pl.md](../CODE.pl.md)): przy wejściu `ay_off`, okres szumu 31, `pn.ay_resend`; potem `pn.ay_frame`. Przy wyjściu `ay_off`. |
| `cvx_start` | `restart`, `cvx_frame` | Zaraz po INT klatki: pierścień, `snd_w`, `SND_RP` i DDA od początku, `cv_live` 1, INTMASK 3 (także INT linii): próbki stoją względem klatek tak samo, jakkolwiek długo trwał start. | |
| `snd_dma_fill` | `pokey_frame` (jego `fill_ring`, `SND_DMA`) | DE bajtów wartości A od HL (parzystego) w pierścieniu wypełnieniem DMA (tryb $04, jego słowo `cv_word`): jednym pakietem, dwoma przez koniec pierścienia (najwyżej 256 słów: `SND_SKIP` trzyma klatkę poniżej); czeka na DMA przed, nie po: `pokey_frame` robi w tym czasie tony AY (`SND_WHILE`), a potem czeka. Odcinek każdej klatki zerowany: ~17 000 taktów na klatkę mniej niż pętla `snd_fill` (~49 na bajt). |

`restart` ustawia INTMASK 1 (INT klatki); przy `cv_on` po następnym INT klatki (`wait_frame`) `cvx_start`; tablica wektorów ma `line_int` pod $FD zawsze. CAPS + 3 w `read_input` przełącza 14, 7 i 3,5 MHz także na Covox: przy 3,5 samo INT linii zajęłoby ~60% klatki, więc tam `cvx_frame` je wyłącza i zamiast tego gra cały dźwięk na pierwszym AY. Pamięć: strona 4 licznik 17-bitowy (pod $0000 tylko w czasie `pokey_frame`), strona 5 tablice (`g4_tab` kończy się na $6200, `snd_tables`, `snd_mod15/31` za `rnd_tab`), strona 6 pierścień pod $F800 ze stosem nad nim (co najmniej 400 bajtów, sprawdzane przez assert). Sprawdzane przebiegiem `make check` bez karty (`TSGS=0`).

## load_rom.asm (INIT_PAGE, wersje SPG): kartridż z karty SD

Wild Commander uruchamia .spg bez folderu i bez DOS, więc program sam czyta kartę przez
Z-kontroler (port $77 bit 1 jego /CS, port $57 bajt w każdą stronę). Bufor sektora to SPANS (wolny po starcie).

| procedura | co i jak |
|---|---|
| `load_rom` | `sd_init`, pierwsza partycja MBR (albo cała karta bez tablicy partycji: `lr_bpb`), parametry woluminu FAT, `lr_search` od katalogu głównego; klastry pliku czytane pod $A000 (8192 bajty). Bez niego `lr_fail`: `lr_msg` (komunikat na ekranie ZX w stronie 5, czcionką i kolorami Atari) do naciśnięcia klawisza, potem ponownie `load_rom`. |
| `sd_init`, `sd_cmd`, `sd_read` | Tryb SPI (CMD0, CMD8, CMD55 + ACMD41, CMD58: adresy bloków SDHC, inaczej CMD16 512 i adresy bajtowe, `lr_hc`), sektor 512 bajtów. |
| `lr_bpb` | Sektor rozruchowy: FAT16 lub FAT32, sektorów na klaster, adresy FAT, katalogu głównego i danych. |
| `lr_search`, `lr_get`, `lr_advance`, `lr_rewind` | Wpisy folderu po kolei (stały katalog główny FAT16 albo łańcuch klastrów); najpierw pliki, potem foldery, w głąb, do 8 poziomów (`lr_save`/`lr_restore` odkładają przejście). |
| `lr_lfn`, `lr_name`, `lr_upper` | Długa nazwa z jej wpisów LFN (po 13 znaków), porównana z RIVER_RAID.ROM w dowolnej wielkości liter; inaczej krótka nazwa RIVER_~1.ROM. |
| `lr_next`, `lr_clus_lba` | Łańcuch klastrów z FAT (16 lub 32 bity); pierwszy sektor klastra. |

## Pliki dołączane i narzędzia

- `palette_ts.inc`: kolor Atari → słowo CRAM (5 bitów na składową, poziomy 0–24), kolory PAL portu C++ (`make palette`: `tools/mkpalette_ts`).
- `src/vars.inc`, `src/font.inc`, `src/random.inc`: wspólne.
- `src/poly.inc`: 4- i 5-bitowe sekwencje POKEY (`src/next/tools/mkpoly`).
- `src/tsconf/tools/mkspg.py`: plik SPG 1.0 z dwóch bloków: strona 3 (`spg_page3.bin`, kod INIT_PAGE) i strona 4 (`spg_page4.bin` bez zer na końcu: `unpack.asm` i $7C00–$FFFF stron 5, 2, 6 spakowane przez `lz_pack.lua`, ten sam co w Next); nagłówek mapuje stronę 4 pod $C000 i startuje tam od `unpack`, który mapuje stronę 4 także pod $0000, rozpakowuje do okien 1–3 i skacze do `start`.
- `src/tsconf/tools/tscheck.cpp`: rdzeń TSConf z Xpeccy+ (i jego General Sound) obok portu C++, co klatkę. `TSGS=0`: bez karty, próbki Covox z pierścienia w pamięci głównej.

## Co warto wiedzieć, zanim zmieni się kod

- **Wspólny kod**: zmiana gry (logika, generator, wyświetlanie, kolizje) idzie najpierw do portu C++, potem do `src/`, i sprawdzane są oba porty; to, czego potrzebuje tylko TS-Conf, idzie tam pod `ifndef NEXTBUILD` albo do `src/tsconf/`. Zmiana tego, jak TS-Conf to pokazuje, zostaje tutaj.
- **Okno 1** to WORK_PAGE, poza chwilami, gdy `render_line`, `panel_draw` albo start mapują tam inną stronę; każde z nich przywraca WORK_PAGE (tam są bufory).
- **Okno FM** pod $E000 jest włączone cały czas: zapisy do $E000–$E3FF idą do CRAM i SFILE (i do RAM pod nimi, tak `apply` je odczytuje); nigdy nie kłaść tam niczego innego.
- **Lista przerwań** jest jedna (`ev_panel`): `apply` wpisuje do niej X przewijanego napisu i uzbraja ją pod DI; jej przerwania przychodzą potem, w pokazywanej klatce.
- **Rejestry brane na końcu linii** (GYOFFS, T1XOFFS): ustawiaj je w przerwaniu linii
  poprzedniej; przerwanie przychodzi na HSINT 208 (prawy brzeg), więc przy 3,5–14 MHz jest
  czas.
- **DMA** dzielą czyszczenie obrazu (`clear_layer2_page`), kopia SFILE (`sfile_put`,
  procesorem, gdy DMA jest zajęty) i wypełnienia nowej linii (`render_line`, który na niego
  czeka).
- **Testy**: `make check` (3 000 klatek; `FRAMES=`), a także z botem, `-stress`, TSBRIDGE, TSSPEED=1 (7 MHz) lub 0 (3,5: także `cpu_spd`), TSGS=neo albo 0, jak w [README.pl.md](README.pl.md). Po każdej zmianie: stan, kolor brzegu linia po linii, rejestry General Sound i obraz maszyny co klatkę, piksel w piksel.
- **Pomiary**: `TSHISTALL=plik` (czas każdej instrukcji w przebiegu, ze startem, przerwaniami i
  czekaniem), potem `python3 src/next/tools/prof.py build/test.sym plik 60`; średnia i maksimum pracy
  są w ostatnich liniach tscheck. `TSMSHOT=k` zapisuje każdą klatkę maszyny od klatki k (32
  sztuki: także drugą spóźnionej); `TSBORDER=1` włącza T; `TSSHOT=k` z `TSFULL=1` zapisuje
  klatki k.. z ramką (ostatni obraz przebiegu pokazuje na ramce tylko jeden kolor: zatrzymuje
  się na `apply_done`). `TSTIME=N` wypisuje pracę klatek N−2..N+2. `TSVOL=1`: sumy głośności
  POKEY na klatkę i najwyższy poziom karty (musi zostać najwyżej 255). `TSHISTMIN=n` z
  `TSHISTALL`: tylko klatki z co najmniej n taktami pracy (ciężkie; ich liczba wypisana).
  `TSHISTN=plik` (z `TSHISTALL`): ile razy wykonała się każda instrukcja. `TSPAGES=1`: zapisy
  do PAGE0–3 na klatkę i skąd. `TSTRACE=n`: takt i PC każdego rozkazu w klatkach n − 1 i n oraz transfery DMA w tym czasie (`D początek długość ctrl src dst len num`), końce klatki (`E`), do `TSTRACEOUT` (domyślnie /tmp/tstrace.txt): oś czasu klatki, DMA obok procesora.
