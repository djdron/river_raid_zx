# Wspólny kod źródłowy w asemblerze, plik po pliku

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | Polski | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Dla programistów Z80, którzy chcą czytać kod albo go przyspieszać: wspólny kod wszystkich portów w `src/` (logika gry, generator rzeki, rozmieszczanie obiektów i kolizje, znaki panelu, sterownik dźwięku i próbki POKEY). Dla każdego pliku: co w nim jest, zadanie każdej procedury, kto i kiedy ją wywołuje, jak działa i ile kosztuje (takty Next, A / B jak w [next/CODE.pl.md](next/CODE.pl.md)). To, czym maszyny się różnią, jest pod `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`; własne pliki każdej maszyny są opisane w [next/CODE.pl.md](next/CODE.pl.md), [tsconf/CODE.pl.md](tsconf/CODE.pl.md) i [pentagon/CODE.pl.md](pentagon/CODE.pl.md). Dlaczego wszystko jest tak zrobione — w [next/NOTES.pl.md](next/NOTES.pl.md) i [HANDOFF.pl.md](HANDOFF.pl.md); obraz prostymi słowami — w [docs/HOW_IT_WORKS.pl.md](docs/HOW_IT_WORKS.pl.md).

## Kolejność w klatce

Co po czym liczy się w klatce. Ta część jest wspólna dla wszystkich portów (`main_frame` w river_raid.asm każdego portu; reset ma własną krótką ścieżkę, opisaną tam):

1. Migawka dla obrazu, `read_input`, `prepare` (czołg i pocisk pod ekranem, życia, mosty, punkty).
2. `display`: `dh_lists`, `obj_off`, `dh_sprites` (`dh_pf`: samolot, pociski, rakieta i czołg z brzegiem; `dh_pair`: sprite'y między sobą). Potem dla każdego slotu obiektu: `ds_obj` (jego sprite, każdy port ma swój), `ds_edge_test` (dotyk brzegu, do zawracania), `dh_obj` (trafienia pocisku, granatu i samolotu). W klatce bez obrazu Pentagon wykonuje `collide`: to samo bez `obj_off` i `ds_obj`.
3. `build_sprites`: samolot, kule, rakieta, dekoracje brzegu.
4. `main_loop`: `random_read`, `drive_tank`, `move_objects` (krok, animacja i zawracanie wg flagi dotknięcia z p.2), potem `fly_plane` (`crash` lub `explode` wg kolizji z p.2, `steer`, `change_speed`, strzał) albo wybuch i nowe życie. Potem `main_loop_end`: `move_missile`, `move_shell`, `scroll_river`. Na każdą nową linię rzeki `push_line`: `next_line` (`count_lines`, `change_island`, `move_bank`, `start_decoration`, `draw_line` z `place_object`, `scroll_objects`), potem `render_line` rysuje linię w obrazie.
5. `vbi`: `sound_driver` (rejestry POKEY na następną klatkę), `bank_colour`, `scroller_step`, `random_step`, licznik klatek.
6. `wait_frame`, potem część własna portu (niżej) i znów p.1.

Kolizje z p.2 liczone są na obrazie już pokazanym, a p.4 czyta je w tej samej klatce. Tak było i na Atari: sprzęt łapał kolizje, rysując klatkę, a gra czytała je potem.

Własne w portach:

- **Next** („Klatka” w [next/CODE.pl.md](next/CODE.pl.md)): `wait_frame` odpytuje linię promienia (208 NTSC, 220 PAL); `apply` włącza wszystko naraz (przewijanie i kolory Layer 2, atrybuty sprite'ów, kafelki panelu, listę Coppera); `pokey_frame` kładzie próbki klatki do pierścienia DAC, a tony na AY.
- **TS-Conf** („Klatka” w [tsconf/CODE.pl.md](tsconf/CODE.pl.md)): `wait_frame` czeka przez HALT na klatkowy INT pod panelem; potem `apply`, `panel_draw`, `snd_frame`. Z General Sound `apply` wysyła karcie rejestry, a `snd_frame` gra tylko tony AY. Z Covoksem próbki robi sam `snd_frame`, a INT linii podaje je ~320 razy na klatkę.
- **Pentagon** („Cykl” w [pentagon/CODE.pl.md](pentagon/CODE.pl.md)): obraz co 2 klatki albo co 3, dopóki 2 się nie mieszczą (`gf_extra`, `gf_mode`). `main_frame` robi HALT, kończy ostatnią klatkę (`gf_c`: `vbi`, panel, dźwięk AY), zaczyna następną (`gf_a`: `read_input`, `prepare`; `collide`, sama część gry wyświetlania), rysuje poprzedni obraz za promieniem z wyłączonymi przerwaniami (`pic_draw`), potem resztę tej klatki i całą następną (`gf_b`, `gf_c`; `gf_a`, `display` z wpisami sprite'ów, `gf_b`).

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
| `read_input` | `main_frame` (nie w wersjach testowych) | Klawiatura (Q A O P, Space/M, Enter, G, H, CAPS + 1/2; na Next i TS-Conf C i V, paleta: `pal_toggle`), Kempston 1 i 2 i pad Mega Drive w bajty joysticka, przycisku i konsoli Atari. T (przy naciśnięciu) przełącza `tm_show`, wyłączone: kolor zapasowy czarny. Na TS-Conf i Pentagonie: bez CAPS + 1/2, jeden Kempston dla obu graczy, bez pada Mega Drive. CAPS + 3 szybkość procesora po kolei: Nexta 28, 14, 7, 3,5 MHz (`cpu_down`), TS-Conf 14, 7, 3,5 (`cpu_spd`). C na Pentagonie: kolor albo czarno-biało (`colour_on`). | — |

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
| `move_objects` | `main_loop` | A26C–A2ED: obiekty w slotach animują się i poruszają (statki i helikoptery zawracają przy krawędzi: flaga krawędzi slotu z wyświetlania). | 1 200 / 2 300 |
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


## display_simple.asm: rozmieszczone obiekty, ich kolizje

Jak `collide` portu C++ (jego jedyne wyświetlanie, na gałęzi `main`): bez DLI. Każdy
obiekt stoi na y swojego slotu, przycięty do rzeki, a jego kolizje to zwykła geometria. Co
zostawia: dwa sprite'y każdego obiektu na miejscu jego slotu (`ds_obj`), wyniki kolizji w HIT i
flagi krawędzi slotów.

`display` (~4 500 / 8 700 własnych), jedna pętla asemblowana dwa razy (`DS_LOOP`): `display` i `collide` Pentagona (jego klatka bez obrazu: ta sama pętla bez wywołań sprite'ów, `obj_off` i `ds_obj`; w porcie C++ to `collide`, linie jego obiektów rysuje potem `drawRiver`):

1. `dh_lists` (deskryptory pozostałych sprite'ów), `dh_sprites` (HIT = $FF, potem pozostałe sprite'y z brzegiem i ze sobą).
2. `.slot`, dla każdego slotu od FIRST_SLOT: IY na rodzaju slotu (strona 5: typ, X, rozmiar pod IY + 11, + 22, + 33, czytane tam, bez kopii; jego młodszy bajt to numer slotu, `SLOT_KIND` od początku strony), Y, flagi i rodzaj zachowane (C, D, E; `ds_flags`); początek = max(y, $5D); pierwsza linia = y + height[typ] − początek (≥ $80: wyszedł w górę, następny); X = początek + 3 (ponad 255: koniec); linii = min(row + 1, 256 − X); `ds_rowp` bajt pierwszej linii; `ds_obj` (jego sprite'y). Pierwsza linia kształtu liczona na miejscu (`ds_rowp`; linia kolorów niepotrzebna: obrazki sprite'ów je niosą). Tablice ROM-u (wysokość, kształt) czytane przez 8-bitowe sumy (`ROM_SHAPES` od początku strony). Pusty slot (rodzaje 0 i 1: pusty kształt ROM-u) pomijany w całości: bez sprite'ów, bez testów. Kopia numeru slotu nie jest trzymana: `ds_obj` i `ds_edge_test` czytają IYL.
3. Krawędź (P3PF) dla rodzajów 8–$0D (IY + 0: helikoptery, balony, statki zawracają przy niej): `ds_edge_test`, potem flagi slotu (bit 0). Tylko tam, gdzie czyta ją `move_objects` w tej klatce (co drugą klatkę obiektu: bit 0 (slot ^ FRAME_COUNT ^ SLOT_PARITY) wyzerowany; obudzony, albo co 16 klatek, gdy może zostać obudzony), i w każdej klatce, póki obiekt jest ucięty końcem rzeki (`ds_cut`: ostatni narysowany; potem czytany jest bit zostawiony przez jego ostatnią narysowaną klatkę); inaczej bit zostaje (jak w porcie C++). Część tego testu zależna od klatki (FRAME_COUNT ^ SLOT_PARITY, młodsze 4 bity FRAME_COUNT) liczy się raz na wywołanie i wstawia w kod (`.parity`, `.woken`).
4. Wobec pocisku, pocisku czołgu (nie most) i samolotu: `dh_obj`; dotknięcie zapisuje slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), więc zostaje ostatni w dół ekranu. Obiekt, którego ostatnia linia jest nad pierwszymi liniami wszystkich trzech (liczone raz na wywołanie po `dh_sprites` i wstawiane w kod, `.lmin`), nie spotyka żadnego: żadnego testu. Wybuch (rodzaje 2–6, rodzaj sprawdzany przed każdym `dh_obj`) nie jest testowany: gra nie reaguje na żaden, a w oryginale wybuch nad wrogiem przepuszczał przez niego samolot (jak w porcie C++).
5. `.end`: `test_ghost` (buildy testowe).

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, na każdy obiekt rodzajów 8–$0D | A = $02, jeśli odcinek linii (od jej pierwszego punktu do ostatniego) dotyka krawędzi na swojej linii rzeki (`rowTouches` portu w C++). Obiekt jedzie z rzeką, więc jego linie się nie zmieniają: na każdy slot `es_tab` (8 bajtów, przesuwane ze slotami przez `scroll_objects`, czyszczone przez `place_object` i przy restarcie) trzyma wpis jego ostatniej linii, najwęższą wodę przerwy 1 na jego liniach (największy początek, najmniejszy koniec) i, szukaną tylko gdy prostokąt nie jest w niej, przerwy 2, każdą z liczbą jego linii w niej (dodawane tylko nowe, wchodzące u góry), oraz jego szerokość (ustawianą przez `place_object` według rozmiaru). Prostokąt (X do X + szerokość; ponad taktem 255 żaden) w którejś z nich: brak krawędzi na każdej linii, od razu. Inaczej linia po linii wobec przerw wody linii (`eg_*`, indeks linii rośnie o jeden); w jednej z nich następna linia; po linii w drugiej przerwie następne linie próbują jej najpierw (`.row2`). Inaczej pierwszy i ostatni punkt linii (bajt linii: `ds_rowp` minus minione linie) (`edge_lo`/`edge_hi` według rozmiaru, plus X) wobec liczb linii (`ln_edge`), bez punkt po punkcie. Ucięty końcem rzeki (jego pierwsza linia pierwszą linią wpisu, wierszy nie więcej) bierze wpis jak jest: jego linie są wśród linii wpisu, ich najwęższa woda nie szersza (wpis przerwy 2 tylko jeśli ma wszystkie, inaczej od nowa z widocznych linii). | 2 000 / 6 300 |

## display_hits.asm: kolizje jako geometria

Bez rejestrów kolizji i bez odczytów: kolizja się liczy, jeśli zdarza się gdziekolwiek na
wierszach sprite'ów. Pięć innych sprite'ów opisują 9-bajtowe deskryptory w `dh_desc` (to, co stałe, kopiowane z `dh_template` raz przy starcie, `dh_init`; resztę co klatkę wypełnia `dh_lists`): baza linii (młodszy, starszy bajt), koniec linii (linia po ostatniej; ponad 255 255), x, rozmiar, numer sprite'a, pierwsza linia, linie, szerokość w taktach (`DH_SIZE` = 9; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Wiersz na linii L
to bajt pod bazą + L: kształt klatki z ROM (baza = jego adres − pierwsza linia, `dh_shape`,
`dh_base`); wiersze rakiety i pocisku to od razu ich punkty (`dh_mrow` $C0, `dh_brow` $80: maski pamięci player-missile Atari, które rozdzielały rakiety w jednym bajcie, są niepotrzebne), więc żadna linia nie jest maskowana ani obracana. Po resecie (`pm_empty`, do następnego `prepare`) brak wierszy. Pusta klatka (pusty kształt ROM pod $B900: samolot w demo, brak czołgu) nie ma wierszy (`dh_shape`) i niczego nie dotyka: `dh_pf` i `dh_pair` od razu wracają.

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `dh_lists` | początek `display` | Wiersze, pozycje i bazy deskryptorów; potem koniec każdego (pole 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF (słowami), potem HIT 0 tam, gdzie: czołg dotyka krawędzi (P1PF; tylko czołg na przybrzeżnej drodze, bit 7 `TANK_FIRES`: ten na moście nigdy go nie czyta), samolot brzegu (P2PF), rakieta i pocisk brzegu lub krawędzi (M0PF, M2PF): `dh_pf`; samolot i pocisk czołgu (P2PL bit 0), rakieta i samolot (M0PL): `dh_pair`. | |
| `tk_edge` | `dh_sprites` | Dotknięcie krawędzi przez czołg trzymane, póki stoi: wg jego X (`tk_result`: dla każdego rodzaju jego pierwszy dotykający wiersz + 1 albo $FE żaden), na tych samych liniach rzeki (jedzie z nią), ten sam obraz. Ucięty końcem rzeki (widać jego górne wiersze, reszta na żadnej linii: tam bez dotknięć) dotyka, jeśli ten wiersz widać; ucięty początkiem nie trzymany. Inaczej `dh_pf` (dotykający wiersz z jego B'). | |
| `dh_pf` | `dh_sprites`, `tk_edge` | Na Nexcie w stronie 12 (`dh_pf.asm`). Pusty sprite (brak linii): nic. A: 1 czołg (krawędź: na przerwie brzegu i nie w wodzie), 2 samolot (brzeg: nie w przerwie brzegu), 3 rakieta lub pocisk (oba: nie w wodzie; B tablica ich punktów). Linie rakiety i pocisku są wszystkie takie same: punkty ich linii jako prostokąt wobec wody na każdej linii (`DH_GAP1`), i to jest odpowiedź. Samolotu i czołgu: najpierw prostokąt wobec przerw na wszystkich liniach sprite'a naraz (przerwy brzegu czołgu trzymane, póki jedzie z rzeką, `tk_cache`; brzeg najpierw, bo czołg jest zwykle na nim), wewnątrz na każdej: nic; inaczej linia po linii od linii, gdzie z nich wyszedł, własną krótką pętlą każdego (`.lp`, `.lt`: linie w HL', B', wpis linii w B, X w C): pierwszy punkt linii i za ostatnim (`edge_lo`, `edge_hi`, plus X, 8 bitów, nieprzycięte do pola) wobec przerw linii; `rowTouches` portu w C++. NZ przy pierwszym dotknięciu. | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ: linie dwóch sprite'ów się spotykają: `hit_setup` na ich prostokątach (IX: dowolny rozmiar, rakieta podwójna; IY: pojedynczy), potem na liniach, które mają oba, ich bity do `hit_test`: IX i IY wskazują na obie linie (IX, IY zużyte). | |
| `dh_bits`, `dh_end` | `dh_obj`, `dh_lists` | Bity sprite'a IX na linii A: bajt linii, już przy górnym bicie (Z: brak); linia po jego ostatniej (`dh_lists` kładzie ją w pole 2 raz na klatkę). | 70 / 60 |
| `dh_obj` | `display`, na każdy obiekt (pocisk, pocisk czołgu, samolot) | NZ: sprite IX dotyka wierszy bieżącego obiektu (`ds_rowp`, od linii X = `ds_counter`, `ds_rows` ich, przy X i rozmiarze slotu: IY + 22, + 33). Najpierw wspólne linie (`ds_l1`, `ds_l2` z `display`, koniec sprite'a: większość obiektów nie ma żadnej), potem `hit_setup` na prostokącie obiektu (8, 16 lub 32 takty) i sprite'a; w każdej linii bajt wiersza obiektu (zero — następna) i bity sprite'a do `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: prostokąty (A od B, szeroki na C, rozmiar A; B od D, szeroki na E) nie spotykają się; inaczej `hit_test` ustawiony dla nich: bajt B przesunięty w prawo o D = (X B − X A) & 7 (strony `HT_LO` + D i `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), bajty K i K + 1 A (K = ta różnica >> 3: sam bajt, strony `ov_exp2` lub `ov_exp4`, za nimi `HT_ZERO`). Bez przycinania do playfieldu: sprite'y z niego nie wychodzą (samolot-duch trzymany w taktach 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: bajt L A i bajt C B się spotykają: cztery odczyty z tablic i AND, nic się nie liczy (~100 taktów). | |
| `hit_init` | `tv_setup` | Tablice w pamięci Atari, której nic innego nie używa: zera w $0A00, bajt taki, jaki jest, w $1800, przesunięty w prawo o D w $1100 + D × 256 i to, co zostawia następnemu bajtowi, w $1800 + D × 256 (D 1–7); `start_attract` ich nie rusza. | raz |

## display.asm

`RIVER_FIRST` i `display_simple.asm`. Starego modelu taktów DLI (Beam portu C++) już nie ma:
wzorcem dla testów jest port C++.


## panel.asm (strona 6): znaki panelu

| procedura | wywołanie | co i jak |
|---|---|---|
| `panel_put`, `panel_put_de` | ci, którzy piszą do panelu | Znak do panelu pod HL (DE): nic, jeśli już tam jest; inaczej zapisany, a jego pozycja dopisana do `pf_dirty` (60 lub więcej: wszystkie). |
| `panel_colours` (`panel_colours.asm`) | kod panelu każdego portu | Kolory panelu w tej klatce (DLI B67F-B6AA): E kolor gracza (0 PF0; 1 PF1, gracz 2 po utracie samolotu w grze: wtedy PF2 $8E), D kolor gasnący (E, gdy samolot czeka albo rzeka się zapełnia, nie w trybie demonstracji, w klatkach, w których bity 5-4 $18 są zerowe; inaczej $FF). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, koniec gry | B bajtów BCD pod HL jako cyfry pod DE, '0' = C, wiodące zera puste; nic w trybie demonstracyjnym. Dla każdego miejsca (punkty, rekord lub punkty drugiego gracza, mosty, mosty drugiego) pamięta podstawę cyfr i wypisane bajty (`pb_cache`) i od razu wraca, gdy są takie same. |
| `show_lives` | `prepare` i inne | Symbole żyć; nic, gdy ich liczba jest tą wypisaną ostatnio (`sl_last`). |
| `pb_forget` | `start_attract` | Ostatnio wypisane liczby zapomniane (wszystko wypisywane znowu). |

Miejsca, które się nakładają, zapominają nawzajem swoje: życia i mosty drugiego gracza, tekst
końca gry w miejscu żyć.

## sound.asm: sterownik dźwięku i próbki POKEY

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: sterownik oryginału: kanał 1 pisk startu, dźwięki zdarzeń, pisk niskiego paliwa albo silnik; 2 wybuch albo rakieta; 3 strzał albo dodatkowe życie; 4 pocisk czołgu. Zapisuje AUDF/AUDC POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | DAC włączone (NR $08), pierścień i kanały cicho, `sound_init7` (strona 7: AY, tablice POKEY, DMA zaprogramowany), potem, gdy strona 12 wróci, DMA włączony ($87) na linii klatki (`wait_frame`): jego próbki stoją względem klatek tak samo, jakkolwiek długo trwał start. | |
| `pokey_frame` | `main_frame`, zaraz po `apply` | Próbki klatki pokazywanej teraz (jak w TS-Conf). Przy 3,5 MHz (`cpu_down` 3) żadnych: `pn_frame`, cały dźwięk na pierwszym AY (`ay_one.asm`; pierścień raz wyciszony, AY wyciszane przy wejściu i wyjściu: `pn_leave`). Inaczej `ay_frame` (czyste tony na AY, wypisane od razu; jeśli tam są wszystkie cztery: pierścień raz wyciszony, `snd_idle`, i koniec), potem ile: gdzie jest DMA (jego adres odczytany), do `SND_LEAD` (640, 2 klatki) naprzód, najwyżej `SND_CAP` (700); jeśli DMA je wyprzedził, od miejsca, gdzie jest. Potem: `snd_fill` (odcinek na 0), każdy kanał nie na AY: głośność × wzmocnienie klatki (`snd_gain_set`: 8, albo 7–4, gdy głośności razem przekraczają 31, `mul d,e`) jako stały poziom (tylko głośność, albo AUDF ≤ 4: połowa) albo `pk_channel` (jego przełączenia jako + i − w pierścień), potem `snd_sum` (bieżąca suma daje poziomy). Strony 14–15 pod $0000 w tym czasie (17-bitowy licznik). | 1 400 / 1 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 na stopień głośności albo najwięcej, przy czym poziomy nie przekraczają 255, gdy głośności kanałów na DAC dają razem ponad 31 (7 do 36, 6 do 42, 5 do 51, inaczej 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE bajtów A od HL w pierścieniu (dwa odcinki na zawinięciu), każdy przez PUSH od swojego końca w dół (SP zachowany). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | Suma bieżąca po DE próbkach: `add a,(hl) / ld (hl),a / inc l`, rozwinięta 8 razy, wejście we właściwym miejscu dla reszty (samomodyfikujący się `jp`), strona po stronie w pierścieniu. ~8 400 taktów na ~270 próbek: ok. 31 na próbkę. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM dla wysokości szumu (nie `random_read`, które liczą testy). | |

Pierścień: 1024 bajty pod $7C00 (strona 12), wyrównane do 1K, wysyłane do portu $DF przez
zxnDMA w trybie burst z dzielnikiem 55 (15 909 Hz), restartowane na końcu. Poziomy 0–240.

## sound_pulses.asm, sound_handlers.asm: przełączenia jednego kanału

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, dla każdego kanału z AUDF ≥ 5 | Przygotowanie: częściowe wartości głośności (× 0–3 z 4, dla przełączenia wewnątrz próbki), kroki okresu dla 4- i 5-bitowego licznika (`snd_mod15/31`), okres jako próbki i takty × 64 wpisane w pętle; pierwszy impuls (`CH_D`, `CH_F`); K = impulsów w tej klatce (12-bitowe dzielenie, rozwinięte: tyknięcia są poniżej 4 × SND_CAP < 4096; na Covox TS-Conf zamiast niego tablica, `DIV_TABLE`); potem pętla dla jego rodzaju. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Ton: wyjście przełącza się przy każdym impulsie. | |
| `pk_noise` | `pk_channel` | Szum: bity 17-bitowego licznika po kolei (pod $0000), przełączenia bajtu naraz: jego bity xor bity przed nimi (pierwszy względem wyjścia), po jednym z C (rejestry alternatywne tylko po następny bajt) na impuls, ustawiony bit nad nimi bierze następny bajt; D to, co doda następne przełączenie (C wyłączony, −C włączony). Przełączenia na początku próbki (bez części na dwie próbki). | 3 900 / 10 800 |
| `pk_g4` | `pk_channel` | 4-bitowy licznik przepuszczany przez 5-bitowy (AUDC 010: rakieta helikoptera): oba liczniki jako jedna liczba m (`g4_crt`: m = b + 31 ((e − b) mod 15)), impuls m + s, `g4_tab` dla m ($FF nieprzepuszczony, inaczej bit); pętla dla wyjścia wyłączonego (przełącza je 1) i dla włączonego (0), przy przełączeniu dalej w drugiej; na końcu liczniki z powrotem z m. Przełączenia na początku próbki. | 0 / 1 200 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Pozostałe rodzaje przez procedury obsługi. | |
| `pk_on`, `pk_off`, `pk_part*` | pętle | Przełączenie tonu lub reszty przy impulsie: próbka dostaje zmianę pomniejszoną o część przed przełączeniem, następna próbka tę część (bez buczenia od całych próbek; szum i rakieta przełączają się zamiast tego na początku próbki). | |
| `pk_done` | pętle | Reszta tyknięć klatki do `CH_D`, `CH_F`, wyjście zachowane. | |

## ay_tones.asm: czyste tony na AY (wszystkie porty)

| procedura | wywołanie | co i jak | A / B |
|---|---|---|---|
| `ay_tables` | start | Ułamek N według AUDF do `ay_fpal`, `ay_fntsc` portu (po 256 bajtów): round((AUDF + 1) × f / 256), f 116 PAL, 108 NTSC; N = 3 (AUDF + 1) + on (= (AUDF + 1) × 3,454 / 3,422). | raz |
| `ay_frame` (makro `AY_FRAME KEEP`) | `pokey_frame` (Next), `snd_frame` (TS-Conf), `gf_c` (Pentagon) | Każdy port robi je po miejscach swoich kanałów (KEEP 1: jeden układ, kanały POKEY 2 i 4 na jednym kanale AY, 2 pierwszy). Miksery $3F (każdy z `AY_X1`–`AY_X4` raz), potem każdy kanał POKEY grający czysty ton (bity 7-4 AUDC 1010 lub 1110), rozwinięte (`ay_c1`–`ay_c4`, makro `AY_CH`): okres jego kanału AY z tablicy, głośność przez `ay_vol`, bit tonu miksera, jego bit w `ay_mask` (DAC lub karta go pomija); inaczej głośność 0. Potem `ay_done`: `ay_out` portu, tylko rejestry, których używają cztery kanały (15 na Nexcie, 14 na TS-Conf, 10 na jednym AY). | 600 / 600 |
| `ay_off` | dźwięk wyłączony, start | Wszystkie układy (od $FF w dół do `AY_LAST`) cicho: miksery $3F, głośności 0. | |
| `ay_vol` | `ay_frame` | Liniowa głośność POKEY na najbliższą AY (tablica YM Next; od 8, zwykłej w grze, maksimum). | |

Każdy port mówi, który kanał AY ma każdy kanał POKEY i gdzie są jego rejestry w `ay_regs` (`AY_Pn`, `AY_Vn`, `AY_Xn`, `AY_Bn`): `src/next/sound_ay_run.asm`, `src/tsconf/sound_ay.asm`, a dla jednego AY `src/ay_one.asm`.

## ay_one.asm, sound_ay_noise.asm: cały dźwięk na jednym AY

Dźwięk Pentagona, a także TS-Conf (na Covoxie) i Nexta przy 3,5 MHz, gdzie nie ma czasu na
próbki (tam w module `pn`, obok własnego kodu AY portu; jego pierwszy układ).

| procedura | wołana | co i jak |
|---|---|---|
| `ay_frame` | jak wyżej | `AY_FRAME 1`: POKEY 1 na A, 3 na C, 2 i 4 na B (2 pierwszy); potem `ay_noise`. |
| `ay_noise` | `ay_done` | Szum POKEY (bity 7-4 AUDC 1000: jego 17-bitowy licznik) jako szum AY (okres 31) przez niski ton 16 × (AUDF + 1), oba włączone w mikserze (szum tylko póki ton jest wysoki): 1 na A (silnik, katastrofa), 2 na B (wybuch), inaczej 4-bitowy licznik 2 (0100: rakieta) jako ton 27 × (AUDF + 1) z szumem, inaczej 4 (rozerwanie pocisku), gdy 2 nie jest tam tonem. Potem `ay_out`. |
| `ay_out` | `ay_noise` | 10 używanych rejestrów, każdy tylko gdy nie jest taki jak na układzie (`ay_shown`). |
| `ay_resend` | start, wejście w 3,5 MHz | Nic nie pokazane: każdy rejestr wypisany. |

## Kod maszynowy wspólny dla portów

To, co porty robiły każdy u siebie, ale tak samo, jest teraz w jednym pliku; każdy port dołącza
go do tej strony, gdzie jest miejsce (wspólny kod może stać na dowolnej stronie); to, co port robi
po swojemu, daje procedurą o tej samej nazwie (hookiem), a nie przez `ifdef`:

| plik | porty | co |
|---|---|---|
| `vars_shared.asm` | wszystkie | zmienne wspólnego kodu jednym blokiem (w Pentagonie na 4. stronie RAM-u Atari, $6400: gra jej nie dotyka, a bank nie jest tam przełączany) |
| `macros.inc`, `tables.inc` | wszystkie | drobne powtórzenia jako makra: `TM_COLOUR`, `RL_N` (8 liczb linii), `RND_START`, `RESTART_CLEAR`, `L2_WAIT`, `SHOW_FRAME`, `PF_DIRTY`, `TEXT_X0`, `PN_ENTER`, `AY_FIRST`, `BULLET_DE`, części tworzenia próbek `SND_AHEAD`, `SND_N`, `SND_SUM`, `SND_W_NEXT`, `SND_CHANNELS` (poziom Next według `NEXTBUILD`); tabele w grupach na stronę (`OV_TABLES`, `EG_TABLES`, `BG_TABLES`, `EDGE_TABLES`, `SND_TABLES`), każdą port stawia tam, gdzie jest miejsce |
| `checks.asm` | wszystkie | co ustawiają i czytają testy (`rnd_init` … `test_ghost`) |
| `lz_unpack.asm` | wszystkie | `lz_stream`: strumień `lz_pack.lua` z HL do DE, do BC |
| `lr_msg.asm` | wszystkie | komunikat bez kartridża (`lr_lines`; `lr_msg` każdego portu przygotowuje swój ekran i wpada w niego) |
| `dh_tables.asm` | wszystkie | tabele kolizji (`ov_exp2`, `ov_exp4`, `edge_lo`/`edge_hi`, `edge2_*`) |
| `game_frame.asm` | Next, TS-Conf | klatka gry (`gf_a`, `gf_b`, `gf_c` w Pentagonie to jej części) |
| `pics.asm`, `vars_pics.asm` | Next, TS-Conf | obrazy obiektów i graczy z kształtów ROM-u (`obj_pics`, `op_index`, `pl_frames`, `obj_lookup`, `op_row`, `dp_widths`; od portu `op_start`, `op_draw`, `op_pal`, `pl_write`, `dp_one`) |
| `pl_sprites.asm` | Next, TS-Conf | sprite'y graczy w kolejności `drawRiver` (`pl_sprites`, `pl_pattern`; od portu `pl_sprite`) |
| `line_bank.asm` | Next, TS-Conf | kolor brzegu według linii (`line_bank`, `bank_init`; od portu `bank_new`, `bank_done`) |
| `char_sets.asm`, `ds_obj.inc` | Next, TS-Conf | kopia zestawów znaków przy starcie; linia i obraz `ds_obj` (`DS_LINE`, `DS_PIC`) |
| `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc` | Next, TS-Conf, program General Sound | licznik i tabele POKEY (`poly_make`, `tables_make`, `snd_tables_init`), suma poziomów, pola kanału (`CH_*`) |

Zanim przesuniesz tabelę, sprawdź, jak jest czytana: część kodu bierze tylko jej stronę
(`ld h,high cr_masks / ld l,d` w `cr_body` wymaga, by zaczynała się od początku strony) albo liczy
na dwie tabele pod rząd (`sound_init` w Next czyści `pokey_audf`, `pokey_audc` i `snd_ch` razem);
oba przypadki sprawdza teraz assert.

## Pliki dołączane

- `vars.inc`: adresy zmiennych gry w RAM Atari (nazwy oryginału).
- `palette.inc`: paleta Atari jako kolory Next (robi ją `src/next/tools/mkpalette`).
- `random.inc`: kolumny kroku RANDOM (`src/next/tools/mkrandom`).
- `font.inc`: czcionka systemu (`src/next/tools/mkfont`, z AltirraOS, z jej informacją).
- `poly.inc`: 4- i 5-bitowe ciągi POKEY (`src/next/tools/mkpoly`); 17-bitowy robi program przy starcie (`poly_make`).

## Co warto wiedzieć, zanim zmieni się kod

- **Kod samomodyfikujący się** jest częsty w gorących pętlach: wpisywane wartości natychmiastowe i cele skoków (`.ex1/.ex2` w `ds_edge_test`; `.q/.bx0/.bx1/.tb3` w `dh_pf`; `.jp` w `snd_sum`; `.pf/.pq` w `pk_*`). Wariant trzeba sprawdzać bajt po bajcie (pozostawione `add a,a` raz podwoiło dźwięk).
- **Rozwinięte punkty wejścia**: `snd_sum` skacze w środek bloku `rept` dla reszty.
- **Tablice są wyrównane do strony**, żeby odczytem było `ld h,high table / ld l,index`: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, paleta.
- **Sprawdzenia**: po każdej zmianie `nxcheck` co klatkę porównuje z portem C++ stan, każdy
- **Przepisanie** najszybciej potwierdza wersja testowa, która co klatkę wykonuje nowy sposób obok starego i liczy, gdzie się różnią (tak zrobiono dla wierszy kolizji, rozmieszczania, kursorów), a potem usuwa się stary.
