# Kod źródłowy portu na ZX Spectrum Next w asemblerze, plik po pliku

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | Polski | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Dla programistów Z80: własny kod ZX Spectrum Next w `src/next/` (pamięć, klatka, start, Layer 2, sprite'y i Copper, przygotowanie panelu, AY i DAC, wczytanie kartridża) oraz liczby zmierzone na Next dla całości. Wspólny kod obu portów jest w [../CODE.pl.md](../CODE.pl.md), własny kod TS-Conf w [../tsconf/CODE.pl.md](../tsconf/CODE.pl.md). Własny sprzęt Next, tak jak używa go ten kod: instrukcje Z80N (`nextreg`, `mul`), sloty 8K, Layer 2 zapisany kolumnami, Copper, tilemap, sprite'y ze skalą, zxnDMA i DAC, trzy AY, 50 i 60 Hz.

## Liczby

Czasy to takty rdzenia Nexta przy 28 MHz na klatkę, uśrednione, z histogramu nxcheck
(`NXHISTALL=plik`, potem `python3 src/next/tools/prof.py build/test.sym plik 60`, podzielone przez
liczbę klatek), na wersji do sprawdzania (kod gry: pamięci ekranu nie ma w żadnej). Dwa
przebiegi:

- **A**: PAL, bot 1, 3 000 klatek od startu (zwykła wczesna gra): ~65 100 na klatkę średnio, ~159 200 najwyżej;
- **B**: `-stress` od mostu 80, PAL, 6 000 klatek (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: wszystkie sloty zajęte, pełna prędkość, ciągły ogień): ~97 200 średnio, ~158 800 najwyżej (NTSC ~93 900 / ~157 000; przy 14 MHz PAL ~79 800 / ~141 500 z ~283 500, NTSC ~77 100 / ~139 900 z ~240 000, żadna spóźniona).

Klatka ma ~567 000 taktów w PAL i ~481 000 w NTSC (połowę przy 14 MHz). Praca klatki to czas od początku `apply` (po `wait_frame`) do `frame_done`: wszystko oprócz czekania. `apply` (a z nim `panel_frame`) to ~13 900 z niej (`NXHISTAPPLY`), połowa to lista sprite'ów (315 bajtów); histogram niżej zaczyna się po nim. Czas procedury to tylko jej własne instrukcje: procedury, które wywołuje, liczą się pod własnymi nazwami.

Według części (A / B):

| część | A | B |
|---|---|---|
| wyświetlanie: rozmieszczanie obiektów i kolizje (`display_simple`, `display_objs`, `display_hits`) | 16 000 | 32 000 |
| dźwięk (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 21 000 | 31 500 |
| nowe wiersze rzeki (`river_gen`, `render_line`, `rl_row`) | 7 700 | 17 700 |
| sprite'y i lista Coppera (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| logika gry i reszta (`prepare`, `main_loop`, `move_objects`, `random_step`, drukowanie panelu, …) | 10 200 | 10 700 |

Najdroższe procedury (A / B):

| procedura | A | B | plik |
|---|---|---|---|
| `pk_noise` | 3 900 | 10 800 | sound_pulses |
| `rl_row` | 4 800 | 10 600 | render |
| `display` (własny kod) | 4 200 | 8 100 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_obj` | 3 200 | 7 200 | display_objs |
| `ds_edge_test` | 2 000 | 6 300 | display_simple |
| `dh_pf` | 2 300 | 4 900 | dh_pf |
| `move_objects` | 1 200 | 2 300 | game |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `scroll_objects` | 400 | 1 000 | river_gen |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `ay_out` | 1 200 | 1 200 | sound_ay_run |
| `pk_g4` | 0 | 1 200 (~11 000 w klatce, gdy brzmi rakieta) | sound_pulses |
| `render_line` (własny kod) | 700 | 1 600 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 600 | ay_tones |
| `deco_frame` | 400 | 400 | sprites |

Najcięższa klatka B (~165 000, przed ostatnimi zmianami wyświetlania i obiektów): dźwięk ~43 000 (szum i rakieta na DAC: `pk_noise` ~10 600, `pk_g4` ~11 400), nowe linie rzeki ~35 000 (`rl_cols` ~25 600), rozmieszczanie i testy krawędzi (`display`, `ds_obj`, `ds_edge_test`) ~36 000, kolizje (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~14 000. Tak było, gdy `rl_cols` wypełniała cały wiersz kolorem brzegu, a potem wodę na nim; teraz wiersz jest pisany jednym przejściem (`rl_row`), w B średnio ~10 600 (było ~28 000).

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
| 6 | $C000–$DFFF | 6: kod; $DE00–$DFFF miejsca wiersza według taktu (`rl_slo`, render.asm) | — |
| 7 | $E000–$FFFF | 1: zmienne, tablice (wśród nich przerwy brzegu `bg_*`), stos (od $0000 w dół, ponad $FF00) | — |

Strona 4 kończy się pod ~$9A2C (z $A000), strona 6 pod ~$DAF4 (z $DE00), strona 7 pod ~$6DF5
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
3. `wait_frame`: odpytuje aktywną linię obrazu (NR $1E/$1F) do `wait_line` (208 NTSC, 220 PAL), pod przewijanym napisem, gdzie na ekranie nic się nie zmienia.
4. `apply`: wszystko zbudowane zaczyna działać naraz (przewijanie i kolory Layer 2, atrybuty sprite'ów, kafelki panelu, lista Coppera).
5. `pokey_frame` (strona 13 pod $4000) zaraz po `apply` (jak na TS-Conf): próbki klatki teraz pokazanej do pierścienia DAC i jej tony na AY (przy 3,5 MHz zamiast tego cały dźwięk na pierwszym AY).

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

## render.asm: linia do Layer 2

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Najpierw `line_bank`. Takty koloru 20–179 (`WINDOW_FIRST`) wiersza do wiersza A w Layer 2, według jego liczb, jednym przejściem (`rl_row`): gdzie zaczyna się każdy kawałek, miejsce jego taktu staje się `ld a,r` jego koloru (B kolor brzegu: jego wpis, `rl_sub`, w migającym wierszu, `bg_s2` = 224, kolor krawędzi; C krawędzi, 2; D wody, 3; E brzegu po pierwszej przerwie, w małej wyspie krawędzi), adres z `rl_slo` według taktu (przed wierszem: jego początek; za nim: jego koniec); po przejściu miejsca znów są nop (ich adresy na stosie). Kawałki: brzeg do 4 taktów przed pierwszą przerwą wody, krawędź 4 takty, woda, krawędź 4 takty; z drugą przerwą to samo jeszcze raz, wyspa między nimi; brzeg do końca wiersza. Dekoracje to sprite'y (sprites.asm). W stronie 6. | 700 / 1 600 |
| `rl_row` | `render_line` | Cały wiersz, kolor A: na każdą stronę 8K w Layer 2 (`nextreg $52`, `ld h,$40`) 16 taktów, każdy z miejscem (`nop` albo `ld a,r`) i swoimi 2 kolumnami w dół (`ld (hl),a`, `inc h` dwa razy: Layer 2 jest zapisany kolumnami, bajt x·256 + y). 26 taktów procesora na takt. | 4 800 / 10 600 |
| `line_bank` | `render_line` | Jak w TS-Conf (tsconf/CODE.pl.md): `lineBankColour` portu C++, liczony tylko, gdy może się zmienić, przy moście (`road_row`, prowadzony przez `place_object`, `restore_checkpoint` i `scroll_objects`); nowy kolor ustawia `rl_sub`, jego wpis: 1, potem 4–10. W bank_colours.asm (strona 6). | 50 (za mostem: 30) |
| `bank_init` | `start` (strona 7, po `panel_init`) | Kolory brzegu, każdy raz: $D2, $D6, kolory 20 wierszy drogi (`bank_cols`, `bank_n`, najwyżej 8), wpisy 1, potem 4–10 w Layer 2 (`bank_set`). | raz |
| `bank_set` | `bank_init`, `apply` | Pozycje brzegu Layer 2: ich kolory (E = 1) albo czerń (E = 0, kolory wyłączone: `apply`, gdy zmienia się `show_bank`, `ap_bank_on`). | |

## display_objs.asm

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `ds_obj` | `display`, dla każdego obiektu z wierszami | Dwa sprite'y obiektu, zapisane w całości na miejscu jego slotu (`spr_obj` + 10 × slot): jego obraz z `obj_pic` (według rodzaju, typu i odbicia: strona + odbicie, rodzaj × 16 + typ; brak: `ob_miss`, wersje testowe, nierysowany), X = 2·(x − 52) z bankiem i bitem 8 X, skala (podwójna lub poczwórna szerokość), pierwsze 16 wierszy od jego pierwszego wiersza, następne 16 (wzór + 1), gdy typ jest wyższy niż 16 wierszy, inaczej ukryty (bajt 3 = $40); sprite, którego pierwszy wiersz jest pod rzeką, ukryty. Obiekt, którego pierwszy wiersz jest na linii 28 lub wyżej (nad górą rzeki), przesuwa się w górę o k = start − y wierszy, więc jego sprite'y to cały kształt, a okno sprite'ów go przycina. Na końcu strony 4. | 3 200 / 7 300 |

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
| `pf_colours` | `panel_frame` | PF0-PF2 panelu w tej klatce (`panel_colours`, src/panel_colours.asm): PF0 $1E, PF1 $8E (szary panelu $06 dla koloru gracza, gdy miga), PF2 $1E ($8E dla oznaczonego gracza 2), do palety tilemapy (offsety 0-2, piksel 1); potem znowu wybrana paleta Layer 2. | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | Paleta `pal_sel` (bit 0 kolory NTSC, bit 1 model atari800) z `pal_tables` (strona 16 na ten czas pod $4000) do `palette`; potem 128-255 sprite'ów, banki obiektów (`op_bankn`, `op_bankc`), sprite'y panelu, PF3 kafli i napis przewijany, szary w Copperze (`cp_built` 0) i `bank_set`. W bank_colours.asm. | raz |

Dane: `copper_start` (indeks 1 palety Layer 2, NOP tam, gdzie był NR $4A (kolor T), przewijanie Y i X tilemapy 0: jej linie to linie ekranu, w wierszach poza panelem nic nie ma), `copper_panel_ntsc`/`_pal` (w stronie 7, copper_panels.asm: `tv_setup` kopiuje jedną do `copper_panel` przez slot 2; ten sam układ, więc przesunięcia pasują do obu: linia 200: przewijanie Y tilemapy dla pierwszego wiersza panelu (`CP_PANEL_Y`, wstawiane przez `tv_setup`), kolory 0–10 Layer 2 czarne (`CP_COLOURS`: także pozycje brzegu, bo wiersze pod panelem pokazują stare linie rzeki) i okno sprite'ów od linii 215 w dół (`OBJ_LAST` + 1, poniżej wierszy każdego obiektu; wskazówka i logo niżej); 201: szary (`COPPER_GREY`, wstawiany przez `tv_setup`); przewijanie Y tilemapy na każdy wiersz panelu; linia 230 (240 PAL): kolory 0–10 z powrotem (`CP_RESTORE`: brzegu przez `build_copper`, krawędzi i wody przez `apply`, `CP_EDGE_BACK`); przewijanie Y i X przewijanego napisu (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); na `wait_line`: okno sprite'ów znów rzeki). `apply` wysyła bajty od krawędzi do przewijania X (`.cp_send`), gdy lista nie jest wysyłana cała.

## sound_ay.asm (strona 7), sound_ay_run.asm (strona 13): czyste tony na AY

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound włączony, AY mono, `ay_tables` (dla PAL i NTSC, w stronie 13), `ay_quiet`. | |
| `sound_init7` | `sound_init` | `ay_init`, tablice POKEY do strony 1, `snd_mod15/31`, DMA zaprogramowany (niewłączony). | |
| `poly_make` | `start` | 17-bitowy licznik POKEY w tikach do stron 14–15 (16K, pod $0000): z jego rekurencji q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), po 8 bitów z 3 bajtów przed nimi, wartości startowe $CF, $37, $33 (jak General Sound w TS-Conf); nie trzymany w .nex. | |
| `ay_frame` | `pokey_frame` | `src/ay_tones.asm` ([../CODE.pl.md](../CODE.pl.md)): kanał POKEY 1 to A drugiego AY, 2 A trzeciego, 3 B pierwszego, 4 C pierwszego; `ay_mask` mówi `pokey_frame`, by je pominął; wysyłane od razu (`ay_done`: `ay_out`). | 600 / 600 |
| `ay_out` | `ay_frame` | 15 rejestrów, których używają cztery kanały, z `ay_regs`: pierwszego AY 2–5, 7, 9, 10, drugiego i trzeciego 0, 1, 7, 8 (na końcu wybrany pierwszy). | 1 200 / 1 200 |
| `ay_quiet` | `pokey_frame` (dźwięk wyłączony), `ay_init` | `ay_regs` wyzerowane, miksery $3F, `ay_off` (wszystkie trzy układy cicho). | |
| `pn_frame`, `pn_leave` | `pokey_frame` przy 3,5 MHz (`cpu_down` 3) | Cały dźwięk na pierwszym AY, bez próbek: `src/ay_one.asm` i `src/sound_ay_noise.asm` w module `pn` (strona 13; [../CODE.pl.md](../CODE.pl.md)); przy wejściu pierścień cichy, `ay_off`, okres szumu 31, `pn.ay_resend`; przy wyjściu (`pn_leave`) `ay_off`. | |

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

## Co warto wiedzieć, zanim zmieni się kod

- **Slot 2** to okno robocze: procedura, której potrzebna jest tam strona, mapuje ją i nie przywraca; następny użytkownik mapuje swoją. **Slot 3** musi zostać stroną 12, gdy gra dźwięk.
- **Pomiary**: `NXHISTALL=plik` (wszystkie klatki) albo `NXHIST=plik` (jedna klatka) i `src/next/tools/prof.py`; `NXSLOW=T` wypisuje klatki ponad T taktów. `NXHISTAPPLY=plik` robi to samo dla `apply` (od końca `wait_frame`) i wypisuje jego średnią i maksimum; `src/next/tools/prof_local.py build/test.sym plik klatki [procedura…]` dzieli czas także według lokalnych etykiet (`ds_edge_test.row`, `panel_frame.mod`, …). Najcięższe klatki: `-stress` z `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 na klatkę, nie ma go w tabelach wyżej): lista sprite'ów ~6 600 (315
