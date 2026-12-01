# Kod źródłowy portu na ZX Spectrum Next w asemblerze, plik po pliku

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | Polski | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Dla programistów Z80, którzy chcą czytać kod albo go przyspieszyć. Dla każdego pliku: co w nim
jest, co robi każda procedura, kto i kiedy ją wywołuje, jak działa i ile kosztuje. Dlaczego
zrobiono to tak, opisują [next/NOTES.pl.md](next/NOTES.pl.md) i [HANDOFF.pl.md](HANDOFF.pl.md); obraz
prostymi słowami — [docs/HOW_IT_WORKS.pl.md](docs/HOW_IT_WORKS.pl.md).

To jest kod Next: jego własne pliki w `src/next/` i wspólny kod obu portów w `src/`. Port na TS-Conf ([tsconf/CODE.pl.md](tsconf/CODE.pl.md)) też używa wspólnej części: `play.asm`, `game.asm`, `river_gen.asm`, `spans.asm`, `display*.asm`, `dh_pf.asm`, `panel.asm`, `sound.asm`, `sound_pulses.asm`, `sound_handlers.asm` są opisane tu dla obu (to, co się różni, pod `ifdef NEXTBUILD` / `TSBUILD`, jest wymienione tam); reszta tutaj — obraz, sprite'y, Copper, panel, dźwięk przez DAC, start — należy do Next. Tabela różnic obu maszyn jest na początku tsconf/CODE.pl.md. Własny sprzęt Next, tak jak używa go ten kod: instrukcje Z80N (`nextreg`, `mul`), sloty 8K, Layer 2 zapisany kolumnami, Copper, tilemap, sprite'y ze skalą, zxnDMA i DAC, trzy AY, 50 i 60 Hz.

## Liczby

Czasy to takty rdzenia Nexta przy 28 MHz na klatkę, uśrednione, z histogramu nxcheck
(`NXHISTALL=plik`, potem `python3 src/next/tools/prof.py build/test.sym plik 60`, podzielone przez
liczbę klatek), na wersji do sprawdzania (kod gry: pamięci ekranu nie ma w żadnej). Dwa
przebiegi:

- **A**: PAL, bot 1, 3 000 klatek od startu (zwykła wczesna gra): ~69 900 na klatkę średnio, ~144 400 najwyżej;
- **B**: `-stress` od mostu 80, PAL, 6 000 klatek (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: wszystkie sloty zajęte, pełna prędkość, ciągły ogień): ~122 700 średnio, ~161 900 najwyżej (NTSC ~118 900 / ~153 700; przy 14 MHz PAL ~100 700 / ~134 300 z ~283 500, NTSC ~97 600 / ~129 300 z ~240 000, dwie klatki na początku spóźnione).

Klatka ma ~567 000 taktów w PAL i ~481 000 w NTSC (połowę przy 14 MHz). `apply` (a z nim
`panel_frame`) idzie po mierzonej pracy (pod przewijanym napisem) i nie ma go w tych liczbach:
~13 900 na klatkę (`NXHISTAPPLY`), połowa to lista sprite'ów (315 bajtów). Czas procedury to
tylko jej własne rozkazy: wywoływane procedury liczą się pod własnymi nazwami.

Według części (A / B):

| część | A | B |
|---|---|---|
| wyświetlanie: rozmieszczanie obiektów i kolizje (`display_simple`, `display_objs`, `display_hits`) | 16 900 | 34 700 |
| dźwięk (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 25 500 | 37 900 |
| nowe wiersze rzeki (`river_gen`, `render_line`, `rl_cols`, `rl_next`) | 15 300 | 35 300 |
| sprite'y i lista Coppera (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| logika gry i reszta (`prepare`, `main_loop`, `move_objects`, `random_step`, drukowanie panelu, …) | 11 000 | 12 300 |

Najdroższe procedury (A / B):

| procedura | A | B | plik |
|---|---|---|---|
| `rl_cols` | 11 300 | 26 000 | render |
| `pk_noise` | 4 600 | 13 000 | sound_pulses |
| `display` (własny kod) | 4 800 | 9 400 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_edge_test` | 2 400 | 7 800 | display_simple |
| `ds_obj` | 3 400 | 7 700 | display_objs |
| `dh_pf` | 2 300 | 5 000 | dh_pf |
| `move_objects` | 2 000 | 3 900 | game |
| `ay_out` | 3 400 | 3 400 | sound_ay_run |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `ay_frame` | 2 200 | 2 800 | sound_ay_run |
| `rl_next` | 1 000 | 2 300 | spans |
| `scroll_objects` | 600 | 1 400 | river_gen |
| `pk_g4` | 0 | 1 400 (~9 000 w klatce, gdy brzmi rakieta) | sound_pulses |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `render_line` (własny kod) | 500 | 1 100 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `deco_frame` | 400 | 400 | sprites |

Najcięższa klatka B (~161 900): dźwięk ~49 000 (szum i rakieta na DAC: `pk_noise` ~13 800, `pk_g4` ~8 100), nowe linie rzeki ~35 000 (`rl_cols` ~25 600), rozmieszczanie i testy krawędzi (`display`, `ds_obj`, `ds_edge_test`) ~36 000, kolizje (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~16 000. `rl_cols` to najdroższa procedura: wypełnia cały wiersz kolorem brzegu, a potem wodę na nim.

(`prof.py` bierze nazwę procedury z najbliższej globalnej etykiety poniżej adresu, więc etykieta
danych tuż przed kodem może zabrać jego czas; symbole strony 12 pod $6000-$7FFF oznaczają
`panel_init` w stronie 7 pod tymi samymi adresami, który działa raz przy starcie.)

## Pamięć podczas działania kodu

Sloty 8K ($0000, $2000, … $E000) i strony w nich:

| slot | adres | zwykle | kto przemapowuje |
|---|---|---|---|
| 0–1 | $0000–$3FFF | 30–31: RAM Atari pod adresami oryginału | `pokey_frame`: 14–15, 17-bitowy licznik POKEY (`poly_make`), gdy robi próbki |
| 2 | $4000–$5FFF | różnie: brak stałej strony | `render_line`: 18–27 (Layer 2, strona na 32 kolumny); `panel_frame`: 11 (mapa tilemapy); `panel_init`: 10, 11; `pokey_frame` i to, co wywołuje: 13 (`SOUND_PAGE`, kod dźwięku; także `sound_init`, dla `ay_quiet`) |
| 3 | $6000–$7FFF | 12: bufory (`sprite_list`: `spr_deco`, `spr_obj`, `spr_pl`; `copper_list`, `ov_exp2`/`ov_exp4` (punkty bajtu poszerzone, `dh_obj`), przerwy krawędzi `eg_*` (`ds_edge_test`), pierścień DAC pod $7C00); `dh_pf` pod $7A00 (`P12_CODE`, kopiowany przy starcie ze strony 7: brak miejsca w stronie 6) | tylko przy starcie: 7 (`panel_init`, `sound_init7`, `load_rom`). **Nigdy, gdy gra dźwięk**: DMA czyta pierścień przez ten slot |
| 4 | $8000–$9FFF | 4: kod | — |
| 5 | $A000–$BFFF | 5: kartridż, wczytany z River_Raid.rom | — |
| 6 | $C000–$DFFF | 6: kod | — |
| 7 | $E000–$FFFF | 1: zmienne, tablice (wśród nich przerwy brzegu `bg_*`), stos (od $0000 w dół, ponad $FF00) | — |

Strona 4 kończy się pod ~$9B79 (z $A000), strona 6 pod ~$D4C0 (z $E000), strona 7 pod ~$6DDC
(budowanie je wypisuje): zniknięcie rozkładu DLI, pamięci ekranu i pamięci podręcznej sprite'ów
zostawiło miejsce. Przenoszenie kodu między stronami to sposób, w jaki znajdowano miejsce
wcześniej (`display_objs.asm` stał w luce przed wyrównaniem palety w stronie 4, teraz na jej
końcu).

Przerwania są cały czas wyłączone (`di` przy starcie): klatkę odmierza odpytywanie linii rastra
(`wait_frame`), dźwięk DMA, kolory i wiersze panelu Copper.

## Klatka

`main_frame` (river_raid.asm), co klatkę:

1. Utrwala to, co pokazuje obraz tej klatki (`scroll`, kolory krawędzi i wody, gracz), `read_input`, CAPS + 1 (`restart` w drugim standardzie).
2. Zwykle: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Podczas resetu (`busy`, klatki, w których oryginał czyści pamięć: 13 NTSC, 8 PAL): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` w ostatniej) → `vbi`.
3. `pokey_frame`: próbki klatki do pierścienia DAC i tony AY.
4. `wait_frame`: odpytuje aktywną linię obrazu (NR $1E/$1F) do `wait_line` (208 NTSC, 220 PAL), pod przewijanym napisem, gdzie na ekranie nic się nie zmienia.
5. `apply`: wszystko zbudowane zaczyna działać naraz (przewijanie i kolory Layer 2, atrybuty sprite'ów, kafelki panelu, lista Coppera).

Z włączonym T (`tm_show`) każda z tych części najpierw ustawia kolor ramki (`TM_COLOUR`: wywołuje `tm_colour` tylko przy włączonym T; wyłączone kosztuje ~30 taktów na część): pomarańczowy `apply`, szary `prepare` (i `clear_layer2_page` podczas resetu), czerwony `display`, żółty `build_sprites`, niebieski `main_loop`, purpurowy `push_line` (nowa linia rzeki, wewnątrz `main_loop`), biały `vbi`, błękitny `pokey_frame`, czarny pozostały czas. `push_line` ustawia purpurowy i z powrotem niebieski.

Kolejność ma znaczenie: `display` używa stanu, który zostawił `main_loop` poprzedniej klatki
(tak jak DLI Atari pokazuje stan poprzedniej klatki), a `build_sprites` tego, co zostawił
`display`.

---

## river_raid.asm: klatka, start, pamięć

Plik główny: układ pamięci, `include`, składanie stron (`mmu`/`org`), zmienne strony 1 i bufory
strony 12, zaczepy wersji testowych.

| procedura | wywołanie | co i jak |
|---|---|---|
| `start` | przy ładowaniu | `load_rom` (nie w wersjach testowych), ziarno RANDOM z R, 28 MHz, mapowanie stron, `init_tables`, `init_video`, `panel_init` (strona 7 zmapowana), potem `restart`. |
| `restart` | `start`; CAPS + 1 | Maszyna „włączona” w standardzie `tv_pal`: `tv_setup`, Layer 2 wyczyszczony (wszystkie 10 stron naraz), `sound_init`, `start_attract`, przechodzi do `main_frame`. |
| `main_frame` | co klatkę | Zob. *Klatka*. ~340 własnych taktów. |
| `wait_frame` | `main_frame` | Aktywnie czeka na NR $1F wobec `wait_line`. Jego czas to bezczynność, nie praca. |
| `unpack` | loader NEX (bank 9 pod $C000) | Najpierw: strony 4–7, 12–13 pod $0000–$BFFF i rozpakowanie tam z `packed` (bity flag w B, długości kodem Eliasa, przesunięcia w jednym lub dwóch bajtach, do $C000), przerwania w tym czasie wyłączone; mapa loadera z powrotem (ROM, bank 5, strony 4, 5); `entry`. Potem `start` mapuje strony 0 i 1 pod $C000. ~322 000 instrukcji; `nxcheck -nex` uruchamia go na rdzeniu i porównuje strony. |
| `init_tables` | `start` | Raz: deskryptory kolizji (`dh_init`), poszerzone bajty (`ov_exp2`, `ov_exp4`), lista sprite'ów bez pokazanych (`obj_off`, `deco_clear`, gracze ukryci), pusta lista Coppera. |
| `tv_setup` | `restart` | Ustawienia standardu: NR $05 50/60 Hz, `wait_line`, mapa losowa, część panelu Coppera (`copper_panel_ntsc`/`_pal` skopiowane, szarość wpisana, `COPPER_GREY`), pierwsze przewinięcie Y tilemapy, okna przycinania (Layer 2 do ostatniej szarej linii panelu, sprite'y, tilemapa). |
| `init_video` | `start` | Czarna ramka, bez ULA, globalna przezroczystość $E3, Layer 2 320×256×8 w banku 9, kolejność warstw (tilemapa nad sprite'ami nad Layer 2), palety: 4 wpisy Layer 2, 128–255 sprite'ów = kolory Atari, NR $15 z przycinaniem sprite'ów w trybie nad ramką. |
| `test_ghost` | wersje testowe, po `display`, gdy `test_ghost_on` | NXGHOST z nxcheck: kolizje samolotu i paliwo ustawione tak, by nie mógł się rozbić. |

Poza tym: `palette`
(kolor Atari → kolor Next, 256 bajtów) i `random_columns`, zmienne `TEST` (`start_bridges_hi`,
`snd_passed`, `test_ghost_on`).

## play.asm: pętla główna (A197–A6EA)

Logika gry, którą oryginał wykonuje w pętli głównej, tak jak ma ją port C++. Stan żyje pod
adresami RAM oryginału.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `main_loop` | `main_frame` (nie podczas resetu) | A197–A6EA: czyta RANDOM (`random_read`), samolot (`fly_plane`) albo wybuch/powrót (`respawn_or_game_over`), `drive_tank`, `move_objects`, potem `main_loop_end`. Wraca wcześniej, gdy zaczyna się reset. | 620 / 620 |
| `main_loop_end` | `main_loop`, `finish_reset` | A5B7–A6EA: rakieta i pocisk czołgu (`move_missile`, `move_shell`), `scroll_river`, START/SELECT. | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD: prędkość dodawana dwa razy na klatkę do ułamka; każde przeniesienie to jeden `push_line` (nowa linia rzeki: droga część, zob. river_gen). | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4: paliwo, sterowanie (`steer`), prędkość (`change_speed`), strzał, pocisk (`move_bullet`), skutki kolizji: `explode` (obiekt zestrzelony lub staranowany: punkty), `crash`. | 290 / 480 |
| `steer`, `change_speed` | `fly_plane` | X samolotu z ułamkiem poniżej piksela; prędkość $40–$FE. | |
| `explode` | `fly_plane` | A4E0–A589: slot staje się wybuchem, punkty (BCD), premia za most. | |
| `crash` | `fly_plane`, `explode` | sub $B1C0: samolot się rozbija, z dźwiękiem zdarzenia; `section_checkpoint`. | |
| `move_bullet` | `fly_plane`, `crash` | BULLET_Y = A (oryginał rysuje też pocisk w wierszach pocisku 2; `dh_lists` bierze je z BULLET_Y). | |
| `new_game`, `reset` | START, koniec gry, nowe życie | sub $B0F1: rzeka i obiekty zresetowane (`restore_checkpoint`), bez liczb wierszy (`spans_clear`), `busy` = 13 lub 8 klatek. | |
| `clear_layer2_page` | `main_frame` podczas `busy`, `restart` | Dwie z 10 stron Layer 2 czyszczone na klatkę (`l2_clear` liczy); żadnej w pierwszej klatce resetu (`l2_wait`: jej obraz jest jeszcze pokazywany), a `apply` ukrywa tymczasem wiersze rzeki (`l2_hidden`). Średnio ~1 100 na klatkę w A, ale jedna strona to 8 KB zapisów w klatkach, w których działa. | 1 100 / 570 |
| `finish_reset`, `finish_respawn`, `respawn_or_game_over` | | Po resecie: dekoracje znikają z obrazem (`deco_clear`), rzeka idzie dalej od punktu kontrolnego, następny gracz albo koniec gry. | |
| `swap_players`, `update_high_score`, `set_up_game`, `select_game` | | Dwóch graczy, rekord z bajtami kontrolnymi, numer gry. | |
| `show_lives`, `show_score`, `show_bridges`, … | pętla, VBI | Znaki panelu w RAM Atari ($1000). | 620 / 720 |
| `print_bcd` | `show_*` | B086: bajty BCD jako cyfry, wiodące zera puste. | 1 200 / 1 400 |
| `read_input` | `main_frame` (nie w wersjach testowych) | Klawiatura (Q A O P, Space/M, Enter, G, H, CAPS + 1/2), Kempston 1 i 2 oraz pad Mega Drive do bajtów joysticka, przycisku i konsoli Atari. T (przy naciśnięciu) przełącza `tm_show`, wyłączone: kolor zastępczy czarny. | — |

## game.asm: części gry co klatkę i VBI

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `random_read` | `main_loop` (A205) | RANDOM POKEY: 17-bitowy licznik, jaki jest w punkcie odczytu. Testy liczą te odczyty. | |
| `random_step` | `vbi` | Licznik o klatkę dalej: stałe przekształcenie liniowe (17 kolumn w `random.inc`, NTSC lub PAL), po 4 bity: dla każdego z 4 półbajtów bitów 0–15 3-bajtowy wpis `rnd_tab` (strona 1, 256 bajtów wyrównane: 64 k + 4 v) dodany XOR, kolumna bitu 16 (`rnd_col16`), jeśli ustawiony. Było bit po bicie, ~2 300. | 560 / 560 |
| `rnd_tables` | koniec `tv_setup` | `rnd_tab` i `rnd_col16` z kolumn standardu (`rnd_cols`): każdy wpis to XOR kolumn swojej wartości. | |
| `bank_colour` | `vbi`, `start_attract` | sub $AFD0: odcień brzegu (przełącza się, gdy u góry wjeżdża most). | 200 / 200 |
| `start_attract` | `restart` | Stan trybu demonstracyjnego w jego pierwszej linii (gra 1, bez samolotu). | |
| `push_line` | `scroll_river`, `start_attract` | Nowy wiersz rzeki: `next_line` (river_gen) pisze liczby wiersza (`draw_line`), potem w `line_done` przewijanie przesuwa się o wiersz i `render_line` rysuje go w Layer 2. | |
| `prepare` | `main_frame` | AE99–AF38 na początku klatki: czołg i pocisk czołgu, które zeszły poniżej ekranu, kolor pocisku czołgu, życia, mosty i punkty na panelu. Oryginał kładzie też kształty do pamięci player-missile; tu sprite'y i kolizje biorą je z ROM-u. | ~2 000 (3 000 z kopiami) |
| `drive_tank` | `main_loop` | A21B: czołg na drodze jedzie, strzela przy brzegu rzeki. | |
| `move_objects` | `main_loop` | A26C–A2ED: obiekty w slotach animują się i poruszają (statki i helikoptery zawracają przy krawędzi: flaga krawędzi slotu z wyświetlania). | 2 000 / 3 700 |
| `move_missile`, `move_shell` | `main_loop_end` | Rakieta helikoptera, pocisk czołgu. | |
| `vbi` | `main_frame` | B2A5–B43E: `sound_driver`, licznik klatek, kolory następnej klatki (`bank_colour`), `scroller_step`, `random_step`. W PAL przy końcu gry widzi niektóre wartości sprzed sub $B21A (`vbi_before`). | 420 / 430 |
| `scroller_step` | `vbi`, `start_attract` | B44B: przewijany napis o takt koloru na klatkę w trybie demonstracyjnym, nieruchomy w grze. | |

## river_gen.asm: generator rzeki (A711–AE93)

Jeden wiersz rzeki naraz, tak jak generuje go oryginał: 24-bitowy LFSR, sekcje i bloki,
szerokości brzegu i wyspy, dekoracje (domy, góry), drogi i mosty, obiekty co 16 wierszy. Jego
wyjście to liczby wiersza (spans.asm: przerwy jego wody i brzegu) i, gdy zaczyna się dekoracja,
jej sprite'y (`deco_add`); nic nie jest rysowane do bufora wiersza.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `next_line` | `push_line` | Jedna linia: `count_lines`, `move_bank`, `change_island`, `scroll_objects`, `place_object`, potem `draw_line`. | 210 / 290 |
| `count_lines` | `next_line` | A711: liczy linie; na początkach bloków i sekcji przygotowuje to, co nadchodzi (`choose_section_width`, `start_decoration`, punkty kontrolne). | 160 / 210 |
| `move_bank` (+ `bank_hit_setup`, `bank_hits_left/right`) | `next_line` | A826: położenie brzegu dla tej linii, bez wjeżdżania w obiekt, który jeszcze się pojawia. | 350 / 570 |
| `change_island`, `choose_section_width` | | Wyspa ku docelowej szerokości. | |
| `draw_line` | `next_line` | AA8C–AB75 jak `drawLine` portu C++: bez bajtów, tylko gdzie idą części. x to pozycja generatora (BANK, + ISLAND_WIDTH bez wyspy; WATER_WIDTH; początek wyspy x + WW / 2, jej koniec x + 2·IW z przeniesieniem, potem prawy brzeg x + WW / 2); krawędź każdego brzegu 4 takty od x + 28 (lewy: koniec brzegu, potem woda od x + 32) lub x + 32 (prawy: koniec wody, potem brzeg od x + 36), takty = 32 + piksel; do liczb wiersza pod `span_top` − 1: przerwy wody (`eg_*`) i brzegu (`bg_*`). Wyspa węższa niż 6 to woda; węższa niż 8 ma jedną przerwę brzegu (`bg_s2` początek prawego brzegu, `bg_e3` = $FF); migający wiersz nie ma brzegu (`bg_e1` = 32, `bg_s2` = 224). Wiersz dekoracji na brzegu lub szerokiej wyspie: `dl_deco` (lewy brzeg i wyspa od DECO_OFFSET, prawy brzeg od 49 − przesunięcie − szerokość). | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A: następny wiersz dekoracji (adres jej bitmapy przesuwa się dalej); jej pierwszy wiersz (`deco_new`, ustawia `start_decoration`) stawia jej sprite'y (`deco_add`, w bajcie D). | |
| `scroll_objects` | `next_line` | AB76: wszystko o linię w dół; gdy najniższy slot opuszcza ekran, sloty się przesuwają. | 560 / 820 |
| `place_object`, `choose_enemy`, `position_object`, `place_tank` | `next_line` | Co 16 linii nowy obiekt w następnym wolnym slocie; na początku bloku może czołg na drodze. | |
| `step_lfsr` | wiele miejsc | sub $B183: 24-bitowy LFSR. | 140 / 200 |
| `section_checkpoint`, `restore_checkpoint`, `start_game` | | Punkt restartu; nowa gra od mostu 1 (albo `start_bridges_hi` w wersjach testowych). | |

Koszt generatora jest na każdą nową linię: prędkość jest dodawana dwa razy na klatkę do ułamka,
a każde przeniesienie to linia, więc 0–2 linie na klatkę, tym więcej, im szybciej leci samolot.

## render.asm: linia do Layer 2

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Najpierw `line_bank`. Takty koloru 20–179 (`WINDOW_FIRST`) wiersza do wiersza A w Layer 2, według jego liczb: cały wiersz kolorem brzegu (jego wpis, `rl_sub`; w migającym wierszu, `bg_s2` = 224, kolorem krawędzi), na nim przerwy wody (`.gap`, kolor 3), krawędzie (`.edges`: po 4 takty po obu stronach każdej przerwy, kolor 2), środek małej wyspy (jedna przerwa brzegu: kolor 2). Każde przez `rl_cols` (kolor A od taktu B do taktu C w wierszu L). Dekoracje to sprite'y (sprites.asm). W stronie 6. | 500 / 1 100 |
| `rl_cols` | `render_line` | Kolor A na takty od B do C − 1 wiersza L: 2 kolumny na takt, w dół kolumn (Layer 2 jest zapisany kolumnami, bajt x·256 + y, 32 kolumny na stronę 8K; `inc h` następna kolumna), strona po stronie w slocie 2 (`rl_next`). | 11 300 / 26 000 |
| `line_bank` | `render_line` | Jak w TS-Conf (tsconf/CODE.pl.md): `lineBankColour` portu C++, liczony tylko, gdy może się zmienić, przy moście (`road_row`, prowadzony przez `place_object`, `restore_checkpoint` i `scroll_objects`); nowy kolor ustawia `rl_sub`, jego wpis: 1, potem 4–10. W bank_colours.asm (strona 6). | 50 (za mostem: 30) |
| `bank_init` | `start` (strona 7, po `panel_init`) | Kolory brzegu, każdy raz: $D2, $D6, kolory 20 wierszy drogi (`bank_cols`, `bank_n`, najwyżej 8), wpisy 1, potem 4–10 w Layer 2 (`bank_set`). | raz |
| `bank_set` | `bank_init`, `apply` | Pozycje brzegu Layer 2: ich kolory (E = 1) albo czerń (E = 0, kolory wyłączone: `apply`, gdy zmienia się `show_bank`, `ap_bank_on`). | |

## spans.asm: liczby każdej linii rzeki dla kolizji z playfieldem

Każdy wiersz rzeki to kilka liczb pod jego indeksem w pierścieniu 256 (wiersz rzeki k od góry
pod `span_top` + k): przerwy jego wody `eg_e1`–`eg_s2` i `eg_e3`–`eg_s4` (strona 12; druga z
wyspą, inaczej $FF $FF: pusta przerwa, jak i brakująca druga przerwa brzegu) i przerwy brzegu
`bg_e1`–`bg_s2`, `bg_e3`–`bg_s4` (strona 1: między pasami zieleni; migający wiersz, którego
brzeg ma kolor krawędzi, nie ma ich). Takty 32–224. `draw_line` pisze je wprost z generatora
(wyżej); czytają je kolizje, a `render_line` rysuje według nich wiersz. Krawędź leży w przerwie
brzegu poza wodą, brzeg poza przerwami brzegu. Prostokąt w przerwie niczego na wierszu nie
dotyka.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`, `new_game` | Na żadnym wierszu nic: pierwsza przerwa każdego rodzaju to cały wiersz (strona naraz; drugiej wtedy się nie ogląda). | |
| `rl_next` | `rl_cols` | Następna strona Layer 2 do slotu 2 (tutaj: strona 4 jest pełna). | 1 000 / 2 300 |


## display_simple.asm: rozmieszczone obiekty, ich kolizje

Jak `displayGeometry` portu C++ (jego jedyne wyświetlanie, na gałęzi `oop`): bez DLI. Każdy
obiekt stoi na y swojego slotu, przycięty do rzeki, a jego kolizje to zwykła geometria. Co
zostawia: dwa sprite'y każdego obiektu na miejscu jego slotu (`ds_obj`), wyniki kolizji w HIT i
flagi krawędzi slotów.

`display` (~4 800 / 9 400 własnych):

1. `dh_lists` (deskryptory pozostałych sprite'ów), `dh_sprites` (HIT = $FF, potem pozostałe sprite'y z brzegiem i ze sobą).
2. `.slot`, dla każdego slotu od FIRST_SLOT: IY na rodzaju slotu (strona 5: typ, X, rozmiar pod IY + 11, + 22, + 33, czytane tam, bez kopii), Y i flagi zachowane (C, D; `ds_flags`); początek = max(y, $5D); pierwszy wiersz = y + height[type] − początek (≥ $80: zniknął w górę, następny); X = początek + 3 (ponad 255: koniec); wierszy = min(wiersz + 1, 256 − X); `ds_rowp` bajt pierwszego wiersza; `ds_obj` (jego sprite'y). Pierwsze wiersze kształtu i kolorów wylicza się na miejscu (DE, BC dla `ds_obj`). Tablice ROM (wysokość, kształt, kolory) czytane są dodawaniem 8-bitowym (`ROM_SHAPES` i `ROM_COLOURS` zaczynają się od początku strony). Pusty slot (rodzaje 0 i 1: pusty kształt ROM) jest pomijany w całości: żadnych sprite'ów, żadnych testów.
3. Krawędź (P3PF) dla rodzajów 8–$0D (IY + 0: helikoptery, balony, statki zawracają przy niej): `ds_edge_test`, potem flagi slotu (bit 0).
4. Wobec pocisku, pocisku czołgu (nie most) i samolotu: `dh_obj`; dotknięcie zapisuje slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), więc zostaje ostatni w dół ekranu.
5. `.end`: `test_ghost` (buildy testowe).

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, na każdy obiekt rodzajów 8–$0D | A = $02, jeśli rozpiętość wiersza (od pierwszego punktu do ostatniego) trafia na krawędź w swojej linii (`rowTouches` portu C++). Prostokąt obiektu (X do X + 8, 16 lub 32 taktów; nic za taktem 255) w każdym wierszu przeciw przerwom wody linii (`eg_*`, indeks linii rośnie o jeden); w przerwie — następny wiersz. Inaczej pierwszy i ostatni punkt wiersza (`edge_lo`/`edge_hi` według rozmiaru, plus X) przeciw liczbom linii (`ln_edge`), bez porównania punkt po punkcie. | 2 400 / 7 800 |

## display_objs.asm

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `ds_obj` | `display`, dla każdego obiektu z wierszami | Dwa sprite'y obiektu, zapisane w całości na miejscu jego slotu (`spr_obj` + 10 × slot): jego obraz z `obj_pic` (według rodzaju, typu i odbicia: strona + odbicie, rodzaj × 16 + typ; brak: `ob_miss`, wersje testowe, nierysowany), X = 2·(x − 52) z bankiem i bitem 8 X, skala (podwójna lub poczwórna szerokość), pierwsze 16 wierszy od jego pierwszego wiersza, następne 16 (wzór + 1), gdy typ jest wyższy niż 16 wierszy, inaczej ukryty (bajt 3 = $40); sprite, którego pierwszy wiersz jest pod rzeką, ukryty. Obiekt, którego pierwszy wiersz jest na linii 28 lub wyżej (nad górą rzeki), przesuwa się w górę o k = start − y wierszy, więc jego sprite'y to cały kształt, a okno sprite'ów go przycina. Na końcu strony 4. | 3 400 / 7 700 |

## display_hits.asm: kolizje jako geometria

Bez rejestrów kolizji i bez odczytów: kolizja się liczy, jeśli zdarza się gdziekolwiek na
wierszach sprite'ów. Pięć innych sprite'ów opisują 10-bajtowe deskryptory w `dh_desc`
(to, co stałe, kopiowane z `dh_template` raz na starcie, `dh_init`; resztę co klatkę wypełnia `dh_lists`): baza wierszy (młodsza), maska (już obrócona na miejsca punktów), koniec wierszy (linia po ostatnim; ponad 255 255), x,
rozmiar, numer sprite'a, pierwsza linia, wiersze, szerokość w taktach, baza (starsza)
(`DH_SIZE` = 10; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Wiersz na linii L
to bajt pod bazą + L: kształt klatki z ROM (baza = jego adres − pierwsza linia, `dh_shape`,
`dh_base`); wiersze rakiety i pocisku to `dh_ones` (wszystkie ustawione) pod ich maskami, obróconymi na miejsca punktów już w szablonie ($03 o 6: $C0; bit 5 pocisku o 2: $80), więc żaden wiersz nie jest obracany. Po resecie (`pm_empty`, do następnego `prepare`) brak wierszy. Pusta klatka (pusty kształt ROM pod $B900: samolot w demo, brak czołgu) nie ma wierszy (`dh_shape`) i niczego nie dotyka: `dh_pf` i `dh_pair` od razu wracają.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `dh_lists` | początek `display` | Wiersze, pozycje i bazy deskryptorów; potem koniec każdego (pole 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF, potem HIT 0 tam, gdzie: czołg trafia na krawędź (P1PF), samolot na brzeg (P2PF), rakieta i pocisk na brzeg lub krawędź (M0PF, M2PF): `dh_pf`; samolot i pocisk czołgu (P2PL bit 0), rakieta i samolot (M0PL): `dh_pair`. | |
| `dh_pf` | `dh_sprites` | W stronie 12 (`dh_pf.asm`, jak w TS-Conf). Pusty sprite (bez wierszy): nic. Najpierw prostokąt przeciw przerwom na wszystkich liniach sprite'a naraz (`DH_GAP`; A: bit 0 wody `eg_*`, bit 1 brzegu `bg_*`): w środku na każdej — nic; inaczej linia po linii: bajt wiersza pod maską (brak — następna linia), takt jego pierwszego punktu i za ostatnim z gotowych tablic (B: `edge_lo`, lub `edge2_lo` dla podwojonych punktów rakiety; plus X, 8 bitów, bez przycinania do playfieldu) do testu, na który wskazuje DE: `.tedge` (czołg: nie w wodzie i na przerwie brzegu), `.tbank` (samolot: nie w przerwie brzegu), `.tunder` (rakieta, pocisk: nie w wodzie); `rowTouches` portu C++. NZ przy pierwszym dotknięciu. | 2 300 / 5 000 |
| `dh_pair` | `dh_sprites` | NZ: wiersze dwóch sprite'ów się spotykają: `hit_setup` na ich prostokątach (IX: dowolny rozmiar, rakieta podwójna; IY: pojedynczy), potem w każdej wspólnej linii ich bity (`dh_bits`) do `hit_test`. | |
| `dh_bits`, `dh_end` | `dh_pf`, `dh_pair`, `dh_obj` | Bity sprite'a IX na linii A: bajt wiersza pod maską, już przy najstarszym bicie (Z: brak); linia po jego ostatnim wierszu (`dh_lists` wpisuje ją raz na klatkę do pola 2). | 400 / 500 |
| `dh_obj` | `display`, na każdy obiekt (pocisk, pocisk czołgu, samolot) | NZ: sprite IX dotyka wierszy bieżącego obiektu (`ds_rowp`, od linii X = `ds_counter`, `ds_rows` ich, przy X i rozmiarze slotu: IY + 22, + 33). Najpierw wspólne linie (`ds_l1`, `ds_l2` z `display`, koniec sprite'a: większość obiektów nie ma żadnej), potem `hit_setup` na prostokącie obiektu (8, 16 lub 32 takty) i sprite'a; w każdej linii bajt wiersza obiektu (zero — następna) i bity sprite'a do `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: prostokąty (A od B, szeroki na C, rozmiar A; B od D, szeroki na E) nie spotykają się; inaczej `hit_test` ustawiony dla nich: bajt B przesunięty w prawo o D = (X B − X A) & 7 (strony `HT_LO` + D i `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), bajty K i K + 1 A (K = ta różnica >> 3: sam bajt, strony `ov_exp2` lub `ov_exp4`, za nimi `HT_ZERO`). Bez przycinania do playfieldu: sprite'y z niego nie wychodzą (samolot-duch trzymany w taktach 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: bajt L A i bajt C B się spotykają: cztery odczyty z tablic i AND, nic się nie liczy (~100 taktów). | |
| `hit_init` | `tv_setup` | Tablice w pamięci Atari, której nic innego nie używa: zera w $0A00, bajt taki, jaki jest, w $1800, przesunięty w prawo o D w $1100 + D × 256 i to, co zostawia następnemu bajtowi, w $1800 + D × 256 (D 1–7); `start_attract` ich nie rusza. | raz |

## display.asm

`RIVER_FIRST` i `display_simple.asm`. Starego modelu taktów DLI (Beam portu C++) już nie ma:
wzorcem dla testów jest port C++.


## sprites.asm: sprite'y, Copper, `apply`, panel

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | Nie podczas resetu (sprite'y takie, jak zostawiła je poprzednia klatka). `deco_frame`; gracze ukryci, potem samolot, jego pocisk, czołg, rakieta helikoptera, granat (w kolejności, w jakiej rysuje je `drawRiver`, ostatni na wierzchu): każdy to wzór jego klatki zrobiony przy starcie (`pl_plane`, `pl_tank`, `pl_shell`, `pl_bullet`, `pl_missile`) na jego pozycji we własnym wpisie (`spr_pl` + 5 k), `pl_sprite`; `build_copper`. | 900 / 1 000 |
| `pl_sprite` | `build_sprites` | Wzór A ($FF: brak) na linii D (brak pod rzeką), pozycja E, przesunięcie palety C: 5 bajtów atrybutów pod HL (X = 2·(x − 52), 9 bitów; Y; przesunięcie; wzór; 4 bity, połowa wzoru). | ~100 na sprite |
| `obj_off` | `display` (na jego początku), `init_tables` | Sprite'y obiektów żaden nie pokazany (bajt 3 = $40 w każdym z 2 × 11; `ds_obj` stawia narysowane). | 900 / 900 |
| `deco_add` | `dl_deco` (pierwszy wiersz dekoracji) | 6 sprite'ów następnej dekoracji, po kolei (`deco_next`, `DECO_MAX` = 6): jej górny wiersz w Layer 2 (scroll + RIVER_TOP − wiersze, `deco_row`), kotwica (X = 8 × jej bajt − 40, 9 bitów; bank palety `DECO_BANK` 7; jej pierwszy wzór; kotwica złożonego, podwójna szerokość) i 5 względem niej (32 punkty w prawo, 16 wierszy w dół: przesunięcia X, Y; ich wzory z `deco_pic` według szerokości, brak: ukryty); potem `deco_frame` dla jej Y. HL i BC zachowane. | |
| `deco_frame` | `build_sprites`, `deco_add` | Dla każdej pokazanej dekoracji (`DECO_Y`, rozwinięte): Y kotwicy = jej górny wiersz − `show_scroll`; za końcem rzeki (Y ≥ 200) kotwica ukryta (z nią wszystkie sześć); jej drugi wiersz pod rzeką ukryty (wiersze sprite'a nie sięgają za `OBJ_LAST`, gdzie okno sprite'ów staje się oknem panelu). | 400 / 400 |
| `deco_clear` | `init_tables`, `finish_reset` | Bez dekoracji: wszystkie 36 sprite'ów ukryte, `deco_next` 0. | |
| `build_copper` | `build_sprites` | Tylko gdy zmienił się standard (`cp_built` 0, `tv_setup`) albo kolory się wyłączyły lub włączyły (`colour_bank` 0 lub nie, wobec `cp_bank_on`): pozycje brzegu przywracane po szarości panelu (`CP_RESTORE`: ich kolory, czerń gdy kolory są wyłączone), potem `copper_start` i część panelu (`copper_panel`) do listy, końcowy WAIT. `cp_full` = 1. W bank_colours.asm. | 100 / 100 |
| `apply` | po `wait_frame` | Przewijanie Layer 2 (NR $17), lista sprite'ów od sprite'a 0 w całości (port $57: 315 bajtów, dwa OTIR), kolory krawędzi i wody dekoracji (bank 7 palety sprite'ów: czarne, gdy wiersze rzeki są ukryte), kolory granatu, czołgu i samolotu (paleta sprite'ów), kolory 0, 2, 3 Layer 2, jego okno obcinania (gdy Layer 2 jest czyszczony po resecie, od jego drugiej klatki: tylko wiersze panelu, `l2_hidden`; `l2_clip_y2` ostatni wiersz okna z `tv_setup`), `panel_frame`, Copper: zatrzymany, cała lista wysłana, jeśli `cp_full`, inaczej tylko bajt przewijania X przewijanego napisu, uruchomiony od nowa (tryb %11). Ekran gaśnie po długiej bezczynności (IDLE_TIME). Nie ma go w liczbach wyżej. | — |
| `panel_frame` | `apply` | Panel: tylko pozycje, które wymienił `panel_put` (`pf_dirty`; wszystkie po kopii `start_attract` i `tv_setup`), każda z `.cells` (komórka jego lewej połowy; pierwszy znak wiersza tylko prawa połowa), 2 komórki kafelka 2·kod + połowa, a bity koloru jako przesunięcie palety. Przewijany napis (połowa h w 8h − X0, X0 = 16·TEXT_LO + 38 − 2·FINE_SCROLL): pierścień w wierszu mapy 26 (połowa h w kolumnie h mod 40; zapisywane tylko połowy nowe od ostatniej klatki, `.ring_write`; wszystkie 40 po skoku), przewinięcie X równe X0 mod 320 (9 bitów: `CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); okno przycinania tilemapy krótsze z prawej o S = X0 & 7 punktów (kolumna, która się zawija); sprite 70 (wzór 20, przesunięcie palety 6) przy X 320 − S z połową h0 + 40 (jego 64 bajty zapisywane, gdy się zmienia: `.spr_pattern`). Sprite'y wskazówki i logo. | ~1 700 napis, ~200 panel, ~1 400 wskazówka i logo |

Dane: `copper_start` (indeks 1 palety Layer 2, NOP tam, gdzie był NR $4A (kolor T), przewijanie Y i X tilemapy 0: jej linie to linie ekranu, w wierszach poza panelem nic nie ma), `copper_panel_ntsc`/`_pal` (w stronie 7, copper_panels.asm: `tv_setup` kopiuje jedną do `copper_panel` przez slot 2; ten sam układ, więc przesunięcia pasują do obu: linia 200: przewijanie Y tilemapy dla pierwszego wiersza panelu (`CP_PANEL_Y`, wstawiane przez `tv_setup`), kolory 0–10 Layer 2 czarne (`CP_COLOURS`: także pozycje brzegu, bo wiersze pod panelem pokazują stare linie rzeki) i okno sprite'ów od linii 215 w dół (`OBJ_LAST` + 1, poniżej wierszy każdego obiektu; wskazówka i logo niżej); 201: szary (`COPPER_GREY`, wstawiany przez `tv_setup`); przewijanie Y tilemapy na każdy wiersz panelu; linia 230 (240 PAL): kolory 0–10 z powrotem (`CP_RESTORE`: brzegu przez `build_copper`, krawędzi i wody przez `apply`, `CP_EDGE_BACK`); przewijanie Y i X przewijanego napisu (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); na `wait_line`: okno sprite'ów znów rzeki). `apply` wysyła bajty od krawędzi do przewijania X (`.cp_send`), gdy lista nie jest wysyłana cała.

## panel.asm (strona 6): znaki panelu

| procedura | wywołanie | co i jak |
|---|---|---|
| `panel_put`, `panel_put_de` | ci, którzy piszą do panelu | Znak do panelu pod HL (DE): nic, jeśli już tam jest; inaczej zapisany, a jego pozycja dopisana do `pf_dirty` (60 lub więcej: wszystkie). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, koniec gry | B bajtów BCD pod HL jako cyfry pod DE, '0' = C, wiodące zera puste; nic w trybie demonstracyjnym. Dla każdego miejsca (punkty, rekord lub punkty drugiego gracza, mosty, mosty drugiego) pamięta podstawę cyfr i wypisane bajty (`pb_cache`) i od razu wraca, gdy są takie same. |
| `show_lives` | `prepare` i inne | Symbole żyć; nic, gdy ich liczba jest tą wypisaną ostatnio (`sl_last`). |
| `pb_forget` | `start_attract` | Ostatnio wypisane liczby zapomniane (wszystko wypisywane znowu). |

Miejsca, które się nakładają, zapominają nawzajem swoje: życia i mosty drugiego gracza, tekst
końca gry w miejscu żyć.

## sound.asm: sterownik dźwięku i próbki POKEY

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: sterownik oryginału: kanał 1 pisk startu, dźwięki zdarzeń, pisk niskiego paliwa albo silnik; 2 wybuch albo rakieta; 3 strzał albo dodatkowe życie; 4 pocisk czołgu. Zapisuje AUDF/AUDC POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | DAC włączone (NR $08), pierścień i kanały wyciszone, `sound_init7` (strona 7: AY, tablice POKEY, DMA zaprogramowany), potem DMA włączony ($87), gdy strona 12 jest z powrotem zmapowana. | |
| `pokey_frame` | `main_frame` | `ay_frame` (czyste tony na AY; jeśli wszystkie cztery tam są — pierścień raz wyciszony, `snd_idle`, i koniec), potem ile próbek: linie do `wait_line` (NR $1E/$1F), gdzie jest DMA (jego adres odczytany), do `SND_LEAD` (760) do przodu, co najmniej `SND_MIN_LEAD` (200), najwyżej `SND_CAP` (700). Potem: `snd_fill` (odcinek na 0), każdy kanał nie na AY: głośność × wzmocnienie klatki (`snd_gain_set`: 8 albo 7–4, gdy głośności dają razem ponad 31, `mul d,e`) jako stały poziom (tylko głośność albo AUDF ≤ 4: połowa) albo `pk_channel` (jego przełączenia jako + i − do pierścienia), potem `snd_sum` (suma bieżąca robi poziomy). Strony 14–15 pod $0000 na ten czas (17-bitowy licznik). | 2 400 / 2 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 na stopień głośności albo najwięcej, przy czym poziomy nie przekraczają 255, gdy głośności kanałów na DAC dają razem ponad 31 (7 do 36, 6 do 42, 5 do 51, inaczej 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE bajtów A od HL w pierścieniu (dwa odcinki na zawinięciu), każdy przez PUSH od swojego końca w dół (SP zachowany). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | Suma bieżąca po DE próbkach: `add a,(hl) / ld (hl),a / inc l`, rozwinięta 8 razy, wejście we właściwym miejscu dla reszty (samomodyfikujący się `jp`), strona po stronie w pierścieniu. ~8 400 taktów na ~270 próbek: ok. 31 na próbkę. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM dla wysokości szumu (nie `random_read`, które liczą testy). | |

Pierścień: 1024 bajty pod $7C00 (strona 12), wyrównane do 1K, wysyłane do portu $DF przez
zxnDMA w trybie burst z dzielnikiem 55 (15 909 Hz), restartowane na końcu. Poziomy 0–240.

## sound_pulses.asm, sound_handlers.asm: przełączenia jednego kanału

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, dla każdego kanału z AUDF ≥ 5 | Przygotowanie: częściowe wartości głośności (× 0–3 z 4, dla przełączenia wewnątrz próbki), kroki okresu dla 4- i 5-bitowego licznika (`snd_mod15/31`), okres jako próbki i takty × 64 wpisane w pętle; pierwszy impuls (`CH_D`, `CH_F`); K = impulsów w tej klatce (12-bitowe dzielenie, rozwinięte: tyknięcia są poniżej 4 × SND_CAP < 4096); potem pętla dla jego rodzaju. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Ton: wyjście przełącza się przy każdym impulsie. | |
| `pk_noise` | `pk_channel` | Szum: następny bit 17-bitowego licznika przy każdym impulsie (bity po kolei, zmapowane pod $0000); jego przełączenia na początku próbki (+ lub − głośność, bez części na dwie próbki). | 4 600 / 12 900 |
| `pk_g4` | `pk_channel` | 4-bitowy licznik przepuszczany przez 5-bitowy (AUDC 010: rakieta helikoptera): oba liczniki jako jedna liczba m (`g4_crt`: m = b + 31 ((e − b) mod 15)), impuls m + s, `g4_tab` na każde m ($FF nieprzepuszczony, inaczej bit); liczniki odtwarzane z m na końcu. Przełączenia na początku próbki. | 0 / 1 400 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Pozostałe rodzaje przez procedury obsługi. | |
| `pk_on`, `pk_off`, `pk_part*` | pętle | Przełączenie tonu lub reszty przy impulsie: próbka dostaje zmianę pomniejszoną o część przed przełączeniem, następna próbka tę część (bez buczenia od całych próbek; szum i rakieta przełączają się zamiast tego na początku próbki). | |
| `pk_done` | pętle | Reszta tyknięć klatki do `CH_D`, `CH_F`, wyjście zachowane. | |

## sound_ay.asm (strona 7), sound_ay_run.asm (strona 13): czyste tony na AY

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound włączony, pierwszy AY mono, tylko tony, cisza. | |
| `sound_init7` | `sound_init` | `ay_init`, tablice POKEY do strony 1, `snd_mod15/31`, DMA zaprogramowany (niewłączony). | |
| `poly_make` | `start` | 17-bitowy licznik POKEY w tikach do stron 14–15 (16K, pod $0000): z jego rekurencji q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), po 8 bitów z 3 bajtów przed nimi, wartości startowe $CF, $37, $33 (jak General Sound w TS-Conf); nie trzymany w .nex. | |
| `ay_frame` | `pokey_frame` | Dla każdego kanału POKEY z czystym tonem (AUDC 101x lub 111x, nie tylko głośność, głośność ≠ 0): własny kanał AY (`ay_slot`: 1 A drugiego AY, 2 A trzeciego, 3 B pierwszego, 4 C pierwszego), okres N = (AUDF + 1) × 3,454 (PAL) / 3,422 (NTSC) przez `mul d,e`, głośność przez `ay_vol`, bit tonu miksera; `ay_mask` mówi `pokey_frame`, by je pominął. Rejestry tej klatki do `ay_q` (3 klatki × 33: 0–10 trzech układów, po kolei według `ay_qi`), na zewnątrz te sprzed 2 klatek. | 2 200 / 2 800 |
| `ay_out` | `ay_frame`, `ay_init`, `ay_quiet` | Rejestry 0–10 trzech AY z HL (pierwszy zostaje wybrany, B = $FF). | 3 400 / 3 400 |
| `ay_quiet` | `pokey_frame` (dźwięk wyłączony), `ay_init` | Wszystko wyciszone (głośności 0, miksery $3F). | |

`sound_ay_run.asm` jest w stronie 13 ($4000), nie 7, żeby `pokey_frame` nigdy nie mapował strony 7 na
pierścień (zob. NOTES: trzaski).

## panel_init.asm (strona 7, przy starcie)

| procedura | wywołanie | co i jak |
|---|---|---|
| `panel_init` | `start` (strona 7 pod $6000) | Zestawy znaków Atari budowane tam, gdzie buduje je gra (czcionka systemu z `font.inc`, symbole kartridża), każdy znak jako dwa kafelki (kafelki 0–127 panelu, 128–255 napisu) w stronach 10–11, paleta i rejestry tilemapy (NR $6B/$6C/$6E/$6F, przycinanie), wzory sprite'ów wskazówki i logo, `edge_lo`/`edge_hi` (pierwszy i ostatni ustawiony punkt każdego bajtu, dla testu krawędzi); `edge2_lo`/`edge2_hi`: to samo, podwojone (punkty sprite'a rozmiaru 1, dla `dh_pf`). |
| `pl_pics` | `panel_init`, przed `obj_pics` (strona 7) | 10 klatek samolotu (14 wierszy), 8 czołgu (11 wierszy) i 7 pocisku czołgu (16 wierszy) z ich tablic wskaźników w ROM, tak jak `prepare` kopiuje je do pamięci player-missile: po 4-bitowym wzorze (punkt: 2 piksele wartości 1), wspólny dla klatek z jednym adresem, żaden dla całkiem pustej ($FF); pocisk (8 wierszy po punkcie) i rakieta helikoptera (jeden wiersz 4 punktów). Wzory od 0 (20 sztuk). |
| `obj_pics` | `panel_init` (strona 7) | Obrazy obiektów: dla typów 7–15 rodzaje, które mogą mieć (własny, rodzaje `ROM_NEXT_KIND` poniżej $0C, wybuchu od 2 i 3), każdy też odbity, height + 1 wierszy; 58 obrazów jako 4-bitowe wzory od 24 (wzór na 16 wierszy), wartość punktu to miejsce koloru jego wiersza w banku palety 14 (typy 12, 15) lub 15 (pozostałe); `obj_lookup` (`obj_head`/`obj_e`) trzyma każdy obraz raz; `obj_pic` (2 strony: prosto, odbite; rodzaj × 16 + typ) to wzór z bankiem w bicie 7, dla `ds_obj`. |
| `deco_pics` | `panel_init`, po `obj_pics` | Obrazy dekoracji dla każdej szerokości (3, 4, 5, 6, 8, 10 bajtów): jej bitmapa jako do 3 × 2 sprite'ów (16 punktów = 4 bajty w prawo, w podwójnej szerokości; 16 wierszy w dół), pierwszy wiersz bitmapy najniższy; wartość punktu: brzeg przezroczysty (0), czarny 1, krawędź 2, woda 3 (bank palety 7; 1 czarny tutaj, 2 i 3 przez `apply`); 18 wzorów po wzorach obiektów, `deco_pic` (6 × szerokość + 3 × wiersz + kolumna, $FF brak). |

## load_rom.asm (strona 7)

| procedura | wywołanie | co i jak |
|---|---|---|
| `load_rom` | `start` (nie w wersjach testowych) | Otwiera River_Raid.rom w folderze programu przez esxDOS (F_OPEN, F_READ, F_CLOSE; po krótkiej nazwie, gdzie długich nazw nie widać) i czyta jego 8192 bajty pod $A000 (strona 5). Bez niego: `lr_msg` (komunikat na środku ekranu ULA, czcionką i kolorami Atari) do naciśnięcia klawisza, potem ponownie. Pod NextZXOS karty są najpierw montowane od nowa (IDE_MOUNT przez M_P3DOS, jak REMOUNT: to, co wcześniej przeczytał z karty, nie jest trzymane), z powrotem w dysku i folderze programu (M_GETSETDRV, F_GETCWD, F_CHDIR). Sprawdzone tylko na prawdziwym Next. |

## Pliki dołączane

- `vars.inc`: adresy zmiennych gry w RAM Atari (nazwy oryginału).
- `palette.inc`: paleta Atari jako kolory Next (robi ją `tools/mkpalette`).
- `random.inc`: kolumny kroku RANDOM (`tools/mkrandom`).
- `font.inc`: czcionka systemu (`tools/mkfont`, z AltirraOS, z jej informacją).
- `poly.inc`: 4- i 5-bitowe ciągi POKEY (`tools/mkpoly`); 17-bitowy robi program przy starcie (`poly_make`).

## Co warto wiedzieć, zanim zmieni się kod

- **Kod samomodyfikujący się** jest częsty w gorących pętlach: wpisywane wartości natychmiastowe i cele skoków (`.bx1/.be1/.bx2/.be2/.ex1/.ex2/.s1/.s2` w `ds_edge_test`; `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test` w `dh_pf`; `.jp` w `snd_sum`; `.pf/.pq` w `pk_*`). Wariant trzeba sprawdzać bajt po bajcie (pozostawione `add a,a` raz podwoiło dźwięk).
- **Rozwinięte punkty wejścia**: `snd_sum` skacze w środek bloku `rept` dla reszty.
- **Slot 2** to okno robocze: procedura, której potrzebna jest tam strona, mapuje ją i nie przywraca; następny użytkownik mapuje swoją. **Slot 3** musi zostać stroną 12, gdy gra dźwięk.
- **Tablice są wyrównane do strony**, żeby odczytem było `ld h,high table / ld l,index`: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, paleta.
- **Sprawdzenia**: po każdej zmianie `nxcheck` co klatkę porównuje z portem C++ stan, każdy
  wiersz rzeki w Layer 2 z brzegami wiersza portu, kolor brzegu w wierszach, listę i pamięć
  Coppera i cały obraz każdej klatki. Pełny zestaw trwa ~25 minut na 2 rdzeniach
  (HANDOFF.pl.md, *Metoda*). Nieudane asemblowanie zostawia stare strony: najpierw spójrz na
  wyjście budowania.
- **Pomiary**: `NXHISTALL=plik` (wszystkie klatki) albo `NXHIST=plik` (jedna klatka) i `src/next/tools/prof.py`; `NXSLOW=T` wypisuje klatki ponad T taktów. `NXHISTAPPLY=plik` robi to samo dla `apply` (od końca `wait_frame`) i wypisuje jego średnią i maksimum; `src/next/tools/prof_local.py build/test.sym plik klatki [procedura…]` dzieli czas także według lokalnych etykiet (`ds_edge_test.row`, `panel_frame.mod`, …). Najcięższe klatki: `-stress` z `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 na klatkę, nie ma go w tabelach wyżej): lista sprite'ów ~6 600 (315
  bajtów: wszystkie 63 sprite'y co klatkę), przewijany napis ~1 700, wskazówka i logo ~1 400,
  panel ~200 (tylko to, co się zmieniło), lista Coppera ~1 400.
- **Przepisanie** najszybciej potwierdza wersja testowa, która co klatkę wykonuje nowy sposób obok starego i liczy, gdzie się różnią (tak zrobiono dla wierszy kolizji, rozmieszczania, kursorów), a potem usuwa się stary.
