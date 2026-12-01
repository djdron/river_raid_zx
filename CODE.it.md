# Il sorgente assembly del port per ZX Spectrum Next, file per file

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | Italiano | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Per i programmatori Z80 che vogliono leggere il codice o renderlo più veloce. Per ogni file: cosa
contiene, cosa fa ogni routine, chi la chiama e quando, come funziona e quanto costa. Il perché
delle scelte è in [next/NOTES.it.md](next/NOTES.it.md) e [HANDOFF.it.md](HANDOFF.it.md); il quadro a
parole semplici in [docs/HOW_IT_WORKS.it.md](docs/HOW_IT_WORKS.it.md).

Questo è il codice del Next: i suoi file in `src/next/` e il codice che i due port condividono in `src/`. Anche il port per TS-Conf ([tsconf/CODE.it.md](tsconf/CODE.it.md)) usa la parte comune: `play.asm`, `game.asm`, `river_gen.asm`, `spans.asm`, `display*.asm`, `dh_pf.asm`, `panel.asm`, `sound.asm`, `sound_pulses.asm`, `sound_handlers.asm` sono descritti qui per entrambi (ciò che differisce, sotto `ifdef NEXTBUILD` / `TSBUILD`, è elencato là); il resto qui, l'immagine, gli sprite, il Copper, il pannello, il suono sul DAC, l'avvio, è proprio del Next. Una tabella di come differiscono le due macchine è all'inizio di tsconf/CODE.it.md. L'hardware proprio del Next come lo usa questo codice: istruzioni Z80N (`nextreg`, `mul`), slot da 8K, Layer 2 memorizzato per colonne, il Copper, la tilemap, sprite con scala, lo zxnDMA e il DAC, tre AY, 50 e 60 Hz.

## I numeri

I tempi sono tick del core del Next a 28 MHz per fotogramma, in media, dall'istogramma di
nxcheck (`NXHISTALL=file`, poi `python3 src/next/tools/prof.py build/test.sym file 60`, diviso per i
fotogrammi), sulla build del controllo (il codice del gioco: la memoria video non c'è in
nessuna delle due). Due corse:

- **A**: PAL, bot 1, 3 000 fotogrammi dall'inizio (la solita partita iniziale): ~69 900 a fotogramma in media, ~144 400 al massimo;
- **B**: `-stress` dal ponte 80, PAL, 6 000 fotogrammi (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: tutti gli slot occupati, velocità piena, fuoco continuo): ~122 700 in media, ~161 900 al massimo (NTSC ~118 900 / ~153 700; a 14 MHz PAL ~100 700 / ~134 300 su ~283 500, NTSC ~97 600 / ~129 300 su ~240 000, due fotogrammi in ritardo all'inizio).

Un fotogramma ha ~567 000 tick in PAL e ~481 000 in NTSC (la metà a 14 MHz). `apply` (e quindi
`panel_frame`) gira dopo il lavoro misurato (sotto la riga scorrevole) e non è in questi
numeri: ~13 900 a fotogramma (`NXHISTAPPLY`), metà la lista degli sprite (315 byte). Il tempo
di una routine è solo quello delle sue istruzioni: le routine che chiama sono contate sotto i
loro nomi.

Per parti (A / B):

| parte | A | B |
|---|---|---|
| la visualizzazione: piazzamento degli oggetti e collisioni (`display_simple`, `display_objs`, `display_hits`) | 16 900 | 34 700 |
| suono (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 25 500 | 37 900 |
| nuove righe del fiume (`river_gen`, `render_line`, `rl_cols`, `rl_next`) | 15 300 | 35 300 |
| sprite e lista del Copper (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| la logica di gioco e il resto (`prepare`, `main_loop`, `move_objects`, `random_step`, la stampa del pannello, …) | 11 000 | 12 300 |

Le routine più costose (A / B):

| routine | A | B | file |
|---|---|---|---|
| `rl_cols` | 11 300 | 26 000 | render |
| `pk_noise` | 4 600 | 13 000 | sound_pulses |
| `display` (codice proprio) | 4 800 | 9 400 | display_simple |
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
| `pk_g4` | 0 | 1 400 (~9 000 in un fotogramma quando suona il missile) | sound_pulses |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `render_line` (codice proprio) | 500 | 1 100 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `deco_frame` | 400 | 400 | sprites |

Il fotogramma più pesante di B (~161 900): il suono ~49 000 (il rumore e il missile sul DAC: `pk_noise` ~13 800, `pk_g4` ~8 100), le nuove righe del fiume ~35 000 (`rl_cols` ~25 600), il posizionamento e i test del bordo (`display`, `ds_obj`, `ds_edge_test`) ~36 000, le collisioni (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~16 000. `rl_cols` è la routine più cara: riempie tutta la riga col colore della riva e poi l'acqua sopra.

(`prof.py` prende il nome di una routine dall'etichetta globale più vicina sotto l'indirizzo,
quindi un'etichetta di dati subito prima del codice può prenderne il tempo; i simboli della
pagina 12 a $6000-$7FFF stanno per `panel_init` nella pagina 7 agli stessi indirizzi, che gira
una volta all'avvio.)

## La memoria mentre il codice gira

Slot da 8K ($0000, $2000, … $E000) e le pagine al loro interno:

| slot | indirizzo | normalmente | rimappato da |
|---|---|---|---|
| 0–1 | $0000–$3FFF | 30–31: la RAM dell'Atari agli indirizzi dell'originale | `pokey_frame`: 14–15, il contatore a 17 bit di POKEY (`poly_make`), mentre fa i campioni |
| 2 | $4000–$5FFF | varia: nessuna pagina fissa | `render_line`: 18–27 (Layer 2, una pagina ogni 32 colonne); `panel_frame`: 11 (la mappa della tilemap); `panel_init`: 10, 11; `pokey_frame` e ciò che chiama: 13 (`SOUND_PAGE`, il codice del suono; anche `sound_init`, per `ay_quiet`) |
| 3 | $6000–$7FFF | 12: buffer (`sprite_list`: `spr_deco`, `spr_obj`, `spr_pl`; `copper_list`, `ov_exp2`/`ov_exp4` (i punti di un byte allargati, `dh_obj`), i vuoti del bordo `eg_*` (`ds_edge_test`), l'anello del DAC a $7C00); `dh_pf` a $7A00 (`P12_CODE`, copiato dalla pagina 7 all'avvio: niente spazio nella pagina 6) | solo all'avvio: 7 (`panel_init`, `sound_init7`, `load_rom`). **Mai mentre suona il suono**: il DMA legge l'anello attraverso questo slot |
| 4 | $8000–$9FFF | 4: codice | — |
| 5 | $A000–$BFFF | 5: la cartuccia, letta da River_Raid.rom | — |
| 6 | $C000–$DFFF | 6: codice | — |
| 7 | $E000–$FFFF | 1: variabili, tabelle (tra cui i varchi della riva `bg_*`), lo stack (da $0000 in giù fin sopra $FF00) | — |

La pagina 4 finisce a ~$9B79 (di $A000), la pagina 6 a ~$D4C0 (di $E000), la pagina 7 a ~$6DDC
(la build li stampa): l'orario del DLI, la memoria video e la cache degli sprite andati via
hanno lasciato spazio. Spostare codice tra le pagine è come si trovava spazio prima
(`display_objs.asm` stava nel vuoto prima dell'allineamento della palette nella pagina 4, ora
alla sua fine).

Gli interrupt sono spenti tutto il tempo (`di` all'avvio): il fotogramma è cadenzato
interrogando la riga del raster (`wait_frame`), il suono dal DMA, i colori e le righe del
pannello dal Copper.

## Il fotogramma

`main_frame` (river_raid.asm), a ogni fotogramma:

1. Un'istantanea di ciò che mostra l'immagine di questo fotogramma (`scroll`, i colori del bordo e dell'acqua, il giocatore), `read_input`, CAPS + 1 (`restart` nell'altro standard).
2. Normalmente: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Durante un reset (`busy`, i fotogrammi in cui l'originale pulisce la memoria: 13 NTSC, 8 PAL): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` nell'ultimo) → `vbi`.
3. `pokey_frame`: i campioni del fotogramma nell'anello del DAC e i toni dell'AY.
4. `wait_frame`: interroga la riga video attiva (NR $1E/$1F) fino a `wait_line` (208 NTSC, 220 PAL), sotto la scritta scorrevole, dove sullo schermo non cambia nulla.
5. `apply`: tutto ciò che è stato costruito diventa attivo insieme (scorrimento e colori del Layer 2, gli attributi degli sprite, i tile del pannello, la lista del Copper).

Con T acceso (`tm_show`), ognuna di queste parti imposta prima il colore del bordo (`TM_COLOUR`: chiama `tm_colour` solo con T acceso; spento costa ~30 cicli per parte): arancione `apply`, grigio `prepare` (e `clear_layer2_page` durante un reset), rosso `display`, giallo `build_sprites`, blu `main_loop`, magenta `push_line` (una nuova riga del fiume, dentro `main_loop`), bianco `vbi`, ciano `pokey_frame`, nero il tempo che resta. `push_line` imposta magenta e poi di nuovo blu.

L'ordine conta: `display` usa lo stato che ha lasciato il `main_loop` del fotogramma precedente
(come il DLI dell'Atari mostra lo stato del fotogramma precedente), e `build_sprites` usa ciò che
ha lasciato `display`.

---

## river_raid.asm: il fotogramma, l'avvio, la memoria

Il file principale: disposizione della memoria, `include`, assemblaggio delle pagine
(`mmu`/`org`), variabili della pagina 1 e buffer della pagina 12, agganci per le build di prova.

| routine | chiamata | cosa e come |
|---|---|---|
| `start` | al caricamento | `load_rom` (non nelle build di prova), RANDOM inizializzato da R, 28 MHz, mappa le pagine, `init_tables`, `init_video`, `panel_init` (pagina 7 mappata), poi `restart`. |
| `restart` | `start`; CAPS + 1 | La macchina "accesa" nello standard di `tv_pal`: `tv_setup`, Layer 2 pulito (tutte le 10 pagine insieme), `sound_init`, `start_attract`, cade in `main_frame`. |
| `main_frame` | ogni fotogramma | Vedi *Il fotogramma*. ~340 cicli propri. |
| `wait_frame` | `main_frame` | Attende attivamente su NR $1F rispetto a `wait_line`. Il suo tempo è inattività, non lavoro. |
| `unpack` | il loader NEX (banco 9 a $C000) | Per primo: le pagine 4–7, 12–13 mappate a $0000–$BFFF e spacchettate lì da `packed` (bit di flag in B, lunghezze in codice di Elias, offset di uno o due byte, fino a $C000), interrupt spenti nel frattempo; la mappa del loader rimessa (ROM, banco 5, pagine 4, 5); `entry`. Poi `start` mappa le pagine 0 e 1 a $C000. ~322 000 istruzioni; `nxcheck -nex` lo esegue sul core e confronta le pagine. |
| `init_tables` | `start` | Una volta: i descrittori delle collisioni (`dh_init`), i byte allargati (`ov_exp2`, `ov_exp4`), la lista degli sprite senza nulla mostrato (`obj_off`, `deco_clear`, i giocatori nascosti), una lista del Copper vuota. |
| `tv_setup` | `restart` | Le impostazioni dello standard: NR $05 50/60 Hz, `wait_line`, la mappa casuale, la parte del pannello del Copper (`copper_panel_ntsc`/`_pal` copiate, il grigio inserito, `COPPER_GREY`), il primo scorrimento Y della tilemap, finestre di clip (Layer 2 fino all'ultima riga grigia del pannello, sprite, tilemap). |
| `init_video` | `start` | Bordo nero, niente ULA, trasparenza globale $E3, Layer 2 320×256×8 nel banco 9, ordine dei livelli (tilemap sopra gli sprite sopra il Layer 2), le palette: le 4 voci del Layer 2, le 128–255 degli sprite = i colori dell'Atari, NR $15 con il clip degli sprite in modalità sopra il bordo. |
| `test_ghost` | build di prova, dopo `display` quando `test_ghost_on` | NXGHOST di nxcheck: le collisioni dell'aereo e il carburante impostati in modo che non possa schiantarsi. |

Inoltre: la
`palette` (colore Atari → colore Next, 256 byte) e `random_columns`, le variabili `TEST`
(`start_bridges_hi`, `snd_passed`, `test_ghost_on`).

## play.asm: il ciclo principale (A197–A6EA)

La logica del gioco che l'originale esegue nel suo ciclo principale, come la ha il port in C++.
Lo stato sta agli indirizzi della RAM dell'originale.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `main_loop` | `main_frame` (non durante un reset) | A197–A6EA: legge RANDOM (`random_read`), l'aereo (`fly_plane`) o l'esplosione/ritorno (`respawn_or_game_over`), `drive_tank`, `move_objects`, poi `main_loop_end`. Torna prima quando inizia un reset. | 620 / 620 |
| `main_loop_end` | `main_loop`, `finish_reset` | A5B7–A6EA: il missile e il colpo del carro (`move_missile`, `move_shell`), `scroll_river`, START/SELECT. | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD: la velocità aggiunta due volte a fotogramma a una frazione; ogni riporto è un `push_line` (una nuova riga del fiume: la parte costosa, vedi river_gen). | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4: carburante, sterzata (`steer`), velocità (`change_speed`), sparo, il proiettile (`move_bullet`), gli esiti delle collisioni: `explode` (un oggetto colpito o speronato: punti), `crash`. | 290 / 480 |
| `steer`, `change_speed` | `fly_plane` | La X dell'aereo con una frazione sotto il pixel; la velocità $40–$FE. | |
| `explode` | `fly_plane` | A4E0–A589: lo slot diventa un'esplosione, i punti (BCD), il bonus di un ponte. | |
| `crash` | `fly_plane`, `explode` | sub $B1C0: l'aereo si schianta, con un suono d'evento; `section_checkpoint`. | |
| `move_bullet` | `fly_plane`, `crash` | BULLET_Y = A (l'originale disegna anche il proiettile nelle righe del missile 2; `dh_lists` le prende da BULLET_Y). | |
| `new_game`, `reset` | START, game over, nuova vita | sub $B0F1: il fiume e gli oggetti azzerati (`restore_checkpoint`), nessun numero di riga (`spans_clear`), `busy` = 13 o 8 fotogrammi. | |
| `clear_layer2_page` | `main_frame` durante `busy`, `restart` | Due delle 10 pagine del Layer 2 pulite a fotogramma (`l2_clear` conta); nessuna nel primo fotogramma del reset (`l2_wait`: la sua immagine è ancora mostrata), e intanto `apply` nasconde le righe del fiume (`l2_hidden`). ~1 100 a fotogramma in media su A, ma una pagina sono 8 KB di scritture nei fotogrammi in cui gira. | 1 100 / 570 |
| `finish_reset`, `finish_respawn`, `respawn_or_game_over` | | Dopo il reset: le decorazioni via con l'immagine (`deco_clear`), il fiume riprende dal checkpoint, il giocatore successivo o il game over. | |
| `swap_players`, `update_high_score`, `set_up_game`, `select_game` | | Due giocatori, record con i suoi byte di controllo, il numero di partita. | |
| `show_lives`, `show_score`, `show_bridges`, … | il ciclo, il VBI | I caratteri del pannello nella RAM dell'Atari ($1000). | 620 / 720 |
| `print_bcd` | le `show_*` | B086: byte BCD come cifre, zeri iniziali vuoti. | 1 200 / 1 400 |
| `read_input` | `main_frame` (non nelle build di prova) | La tastiera (Q A O P, Spazio/M, Invio, G, H, CAPS + 1/2), Kempston 1 e 2 e il pad Mega Drive nei byte di joystick, grilletto e console dell'Atari. T (alla pressione) commuta `tm_show`, spento: il colore di fallback nero. | — |

## game.asm: parti del gioco per fotogramma e il VBI

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `random_read` | `main_loop` (A205) | Il RANDOM di POKEY: il contatore a 17 bit com'è al punto di lettura. Le verifiche contano queste letture. | |
| `random_step` | `vbi` | Il contatore avanti di un fotogramma: una mappa lineare fissa (17 colonne in `random.inc`, NTSC o PAL), 4 bit alla volta: per ognuno dei 4 nibble dei bit 0–15 una voce da 3 byte di `rnd_tab` (pagina 1, 256 byte allineati: 64 k + 4 v) in XOR, la colonna del bit 16 (`rnd_col16`) se impostato. Era bit per bit, ~2 300. | 560 / 560 |
| `rnd_tables` | fine di `tv_setup` | `rnd_tab` e `rnd_col16` dalle colonne dello standard (`rnd_cols`): ogni voce lo XOR delle colonne del suo valore. | |
| `bank_colour` | `vbi`, `start_attract` | sub $AFD0: la tonalità della riva (cambia mentre in alto entra un ponte). | 200 / 200 |
| `start_attract` | `restart` | Lo stato della modalità attract alla sua prima riga (partita 1, niente aereo). | |
| `push_line` | `scroll_river`, `start_attract` | Una nuova riga del fiume: `next_line` (river_gen) scrive i numeri della riga (`draw_line`), poi a `line_done` lo scorrimento avanza di una riga e `render_line` la disegna in Layer 2. | |
| `prepare` | `main_frame` | AE99–AF38 all'inizio del fotogramma: il carro e il colpo usciti in basso dallo schermo, il colore del colpo, vite, ponti e punti del pannello. L'originale mette anche le forme nella memoria player-missile; qui gli sprite e le collisioni le prendono dalla ROM. | ~2 000 (3 000 con le copie) |
| `drive_tank` | `main_loop` | A21B: il carro sulla strada avanza, spara sul bordo del fiume. | |
| `move_objects` | `main_loop` | A26C–A2ED: gli oggetti negli slot si animano e si muovono (navi ed elicotteri girano al bordo: il flag del bordo dello slot dal display). | 2 000 / 3 700 |
| `move_missile`, `move_shell` | `main_loop_end` | Il missile dell'elicottero, il colpo del carro. | |
| `vbi` | `main_frame` | B2A5–B43E: `sound_driver`, il contatore dei fotogrammi, i colori del fotogramma successivo (`bank_colour`), `scroller_step`, `random_step`. In PAL a fine partita vede alcuni valori di prima di sub $B21A (`vbi_before`). | 420 / 430 |
| `scroller_step` | `vbi`, `start_attract` | B44B: la scritta scorrevole di un ciclo di colore a fotogramma in modalità attract, ferma in gioco. | |

## river_gen.asm: il generatore del fiume (A711–AE93)

Una riga del fiume alla volta, come la genera l'originale: il LFSR a 24 bit, sezioni e blocchi,
larghezze della riva e dell'isola, decorazioni (case, montagne), strade e ponti, gli oggetti
ogni 16 righe. La sua uscita sono i numeri della riga (spans.asm: i vuoti della sua acqua e
della sua riva) e, quando comincia una decorazione, i suoi sprite (`deco_add`); niente si
disegna in un buffer di riga.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `next_line` | `push_line` | Una riga: `count_lines`, `move_bank`, `change_island`, `scroll_objects`, `place_object`, poi `draw_line`. | 210 / 290 |
| `count_lines` | `next_line` | A711: conta le righe; all'inizio di blocchi e sezioni prepara ciò che viene (`choose_section_width`, `start_decoration`, checkpoint). | 160 / 210 |
| `move_bank` (+ `bank_hit_setup`, `bank_hits_left/right`) | `next_line` | A826: la posizione della riva per questa riga, senza finire contro l'oggetto che sta ancora entrando. | 350 / 570 |
| `change_island`, `choose_section_width` | | L'isola verso la larghezza voluta. | |
| `draw_line` | `next_line` | AA8C–AB75 come `drawLine` del port C++: nessun byte, solo dove vanno le parti. x la posizione del generatore (BANK, + ISLAND_WIDTH senza isola; WATER_WIDTH; l'inizio di un'isola x + WW / 2, la sua fine x + 2·IW con il riporto, poi la riva destra x + WW / 2); il bordo di ogni riva 4 clock da x + 28 (una sinistra: la fine della riva, poi l'acqua da x + 32) o x + 32 (una destra: la fine dell'acqua, poi la riva da x + 36), clock = 32 + il pixel; nei numeri della riga a `span_top` − 1: i vuoti dell'acqua (`eg_*`) e della riva (`bg_*`). Un'isola più stretta di 6 è acqua; una più stretta di 8 ha un solo vuoto della riva (`bg_s2` l'inizio della riva destra, `bg_e3` = $FF); una riga lampeggiante nessuna riva (`bg_e1` = 32, `bg_s2` = 224). La riga della decorazione su una riva o un'isola larga: `dl_deco` (riva sinistra e isola da DECO_OFFSET, la riva destra da 49 − offset − larghezza). | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A: la riga successiva della decorazione (l'indirizzo della sua bitmap avanza); la sua prima riga (`deco_new`, impostato da `start_decoration`) mette i suoi sprite (`deco_add`, al byte D). | |
| `scroll_objects` | `next_line` | AB76: tutto una riga più giù; quando lo slot più basso lascia lo schermo, gli slot scorrono. | 560 / 820 |
| `place_object`, `choose_enemy`, `position_object`, `place_tank` | `next_line` | Ogni 16 righe un nuovo oggetto nel prossimo slot libero; all'inizio di un blocco forse un carro su una strada. | |
| `step_lfsr` | molti | sub $B183: il LFSR a 24 bit. | 140 / 200 |
| `section_checkpoint`, `restore_checkpoint`, `start_game` | | Il punto di ripartenza; una nuova partita dal ponte 1 (o `start_bridges_hi` nelle build di prova). | |

Il costo del generatore è per ogni nuova riga: la velocità si aggiunge due volte a fotogramma a
una frazione e ogni riporto è una riga, quindi 0–2 righe a fotogramma, di più quanto più veloce
vola l'aereo.

## render.asm: una riga nel Layer 2

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Prima `line_bank`. I color clock 20–179 (`WINDOW_FIRST`) della riga nella riga A di Layer 2, dai suoi numeri: tutta la riga nel colore della riva (la sua voce, `rl_sub`; in una riga lampeggiante, `bg_s2` = 224, in quello del bordo), sopra i vuoti dell'acqua (`.gap`, colore 3), i bordi (`.edges`: 4 clock da entrambi i lati di ogni vuoto, colore 2), l'interno di un'isola piccola (un solo vuoto della riva: colore 2). Ognuno con `rl_cols` (colore A dal clock B al clock C sulla riga L). Le decorazioni sono sprite (sprites.asm). Nella pagina 6. | 500 / 1 100 |
| `rl_cols` | `render_line` | Colore A sui clock da B a C − 1 della riga L: 2 colonne per clock, scritte giù per le colonne (Layer 2 è memorizzato per colonne, byte x·256 + y, 32 colonne una pagina da 8K; `inc h` la colonna successiva), pagina per pagina nello slot 2 (`rl_next`). | 11 300 / 26 000 |
| `line_bank` | `render_line` | Come quello di TS-Conf (tsconf/CODE.it.md): `lineBankColour` del port C++, calcolato solo quando può cambiare, presso un ponte (`road_row`, tenuto da `place_object`, `restore_checkpoint` e `scroll_objects`); un nuovo colore imposta `rl_sub`, la sua voce: 1, poi 4–10. In bank_colours.asm (pagina 6). | 50 (dopo un ponte: 30) |
| `bank_init` | `start` (pagina 7, dopo `panel_init`) | I colori della riva, ciascuno una volta: $D2, $D6, quelli delle 20 righe della strada (`bank_cols`, `bank_n`, al massimo 8), le voci 1, poi 4–10 di Layer 2 (`bank_set`). | una volta |
| `bank_set` | `bank_init`, `apply` | Le voci della riva del Layer 2: i loro colori (E = 1) o nero (E = 0, i colori spenti: `apply`, quando cambia `show_bank`, `ap_bank_on`). | |

## spans.asm: i numeri di ogni riga del fiume per le collisioni col playfield

Ogni riga del fiume è qualche numero al suo indice in un anello di 256 (la riga del fiume k
dall'alto a `span_top` + k): i vuoti della sua acqua `eg_e1`–`eg_s2` e `eg_e3`–`eg_s4` (pagina
12; il secondo con un'isola, altrimenti $FF $FF: un vuoto senza nulla, come anche un secondo
vuoto della riva mancante) e i vuoti della sua riva `bg_e1`–`bg_s2`, `bg_e3`–`bg_s4` (pagina 1:
tra le strisce di verde; una riga lampeggiante, la cui riva ha il colore del bordo, non ne ha).
Clock 32–224. `draw_line` li scrive direttamente dal generatore (sopra); le collisioni li
leggono, e `render_line` disegna la riga da essi. Il bordo sta in un vuoto della riva fuori
dall'acqua, la riva fuori dai vuoti della riva. Un rettangolo dentro un vuoto non tocca niente
sulla riga.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`, `new_game` | Niente su nessuna riga: il primo vuoto di ogni tipo tutta la riga (una pagina alla volta; il secondo allora non si guarda mai). | |
| `rl_next` | `rl_cols` | La pagina successiva di Layer 2 nello slot 2 (qui: la pagina 4 è piena). | 1 000 / 2 300 |


## display_simple.asm: gli oggetti piazzati, le loro collisioni

Come `displayGeometry` del port C++ (la sua unica visualizzazione, sul ramo `oop`): niente DLI.
Ogni oggetto sta alla y del suo slot, tagliato al fiume, e le sue collisioni sono semplice
geometria. Ciò che lascia: i due sprite di ogni oggetto al posto del suo slot (`ds_obj`), i
risultati delle collisioni in HIT e i flag del bordo degli slot.

`display` (~4 800 / 9 400 propri):

1. `dh_lists` (i descrittori degli altri sprite), `dh_sprites` (HIT = $FF, poi gli altri sprite con la riva e tra loro).
2. `.slot`, per ogni slot da FIRST_SLOT: IY sul tipo d'aspetto dello slot (pagina 5: tipo, X, dimensione a IY + 11, + 22, + 33, letti lì, nessuna copia), Y e i flag tenuti (C, D; `ds_flags`); l'inizio = max(y, $5D); la prima riga = y + height[type] − inizio (≥ $80: sparita in alto, il successivo); X = inizio + 3 (oltre 255: la fine); righe = min(riga + 1, 256 − X); `ds_rowp` il byte della prima riga; `ds_obj` (i suoi sprite). Le prime righe di forma e colori si calcolano sul posto (DE, BC per `ds_obj`). Le tabelle della ROM (altezza, forma, colori) si leggono con somme a 8 bit (`ROM_SHAPES` e `ROM_COLOURS` iniziano a inizio pagina). Uno slot vuoto (tipi 0 e 1: la forma vuota della ROM) è saltato del tutto: niente sprite, niente test.
3. Il bordo (P3PF) per i tipi 8–$0D (IY + 0: elicotteri, mongolfiere, navi ci girano): `ds_edge_test`, poi i flag dello slot (bit 0).
4. Contro il proiettile, il colpo del carro (non un ponte) e l'aereo: `dh_obj`; un contatto memorizza lo slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), quindi resta l'ultimo scendendo lungo lo schermo.
5. `.end`: `test_ghost` (build di test).

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, per ogni oggetto dei tipi 8–$0D | A = $02 se l'estensione di una riga (dal primo punto all'ultimo) tocca il bordo sulla sua riga del fiume (l'`rowTouches` del port in C++). Il riquadro dell'oggetto (da X a X + 8, 16 o 32 cicli; niente oltre il ciclo 255) per riga contro i varchi d'acqua della riga (`eg_*`, l'indice della riga avanza di uno); dentro uno, la riga successiva. Altrimenti il primo e l'ultimo punto della riga (`edge_lo`/`edge_hi` secondo la dimensione, più X) contro i numeri della riga (`ln_edge`), niente punto per punto. | 2 400 / 7 800 |

## display_objs.asm

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `ds_obj` | `display`, per oggetto con righe | I due sprite dell'oggetto, scritti interi al posto del suo slot (`spr_obj` + 10 × slot): la sua immagine da `obj_pic` (per tipo di oggetto, tipo e specchiatura: pagina + specchiato, tipo di oggetto × 16 + tipo; nessuna: `ob_miss`, build di prova, non disegnato), X = 2·(x − 52) con il banco e il bit 8 di X, la scala (larghezza doppia o quadrupla), le prime 16 righe dalla sua prima riga, le 16 seguenti (pattern + 1) quando il tipo è più alto di 16 righe, altrimenti nascosto (byte 3 = $40); uno sprite la cui prima riga è sotto il fiume nascosto. Un oggetto la cui prima riga è alla riga 28 o sopra (sopra la cima del fiume) è spostato in su di k = start − y righe, così i suoi sprite sono tutta la sua forma e la finestra di clip degli sprite la taglia. Alla fine della pagina 4. | 3 400 / 7 700 |

## display_hits.asm: le collisioni come geometria

Nessun registro di collisione e nessuna lettura: una collisione conta se avviene in qualunque
punto delle righe degli sprite. Cinque altri sprite sono descritti da descrittori da 10 byte in
`dh_desc` (ciò che resta uguale copiato da `dh_template` una volta all'avvio, `dh_init`; il resto lo compila `dh_lists` a ogni fotogramma): la base delle righe (bassa), maschera (già girata ai posti dei punti), la fine delle righe (la riga dopo l'ultima; oltre 255, 255), x, dimensione, numero di sprite, prima riga, righe, larghezza in cicli, la
base (alta) (`DH_SIZE` = 10; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Una
riga sulla riga L è il byte a base + L: la forma del fotogramma dalla ROM (base = il suo indirizzo
− la prima riga, `dh_shape`, `dh_base`); le righe del missile e del proiettile sono `dh_ones`
(tutti a uno) sotto le loro maschere, girate ai posti dei punti già nel modello ($03 di 6: $C0; il bit 5 del proiettile di 2: $80), così nessuna riga viene girata. Dopo un reset (`pm_empty`, fino al
prossimo `prepare`) nessuna riga. Un fotogramma vuoto (la forma vuota della ROM a $B900: l'aereo nella demo, nessun carro) non ha righe (`dh_shape`) e non tocca niente: `dh_pf` e `dh_pair` tornano subito.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `dh_lists` | inizio di `display` | Righe, posizioni e basi dei descrittori; poi la fine di ciascuno (campo 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF, poi HIT 0 dove: il carro incontra il bordo (P1PF), l'aereo la riva (P2PF), il missile e il proiettile la riva o il bordo (M0PF, M2PF): `dh_pf`; l'aereo e il colpo del carro (P2PL bit 0), il missile e l'aereo (M0PL): `dh_pair`. | |
| `dh_pf` | `dh_sprites` | Nella pagina 12 (`dh_pf.asm`, come quello del TS-Conf). Uno sprite vuoto (nessuna riga): niente. Prima il riquadro contro i varchi su tutte le righe dello sprite insieme (`DH_GAP`; A: bit 0 quelli dell'acqua `eg_*`, bit 1 quelli della riva `bg_*`): dentro su tutte, niente; altrimenti riga per riga: il byte della riga sotto la maschera (nessuno: la riga dopo), il ciclo del suo primo punto e oltre l'ultimo dalle tabelle pronte (B: `edge_lo`, o `edge2_lo` per i punti raddoppiati del missile; più X, 8 bit, non tagliati al playfield) nel test a cui punta DE: `.tedge` (il carro: non dentro l'acqua e su un varco della riva), `.tbank` (l'aereo: non dentro un varco della riva), `.tunder` (il missile, il proiettile: non dentro l'acqua); il `rowTouches` del port C++. NZ al primo contatto. | 2 300 / 5 000 |
| `dh_pair` | `dh_sprites` | NZ: le righe di due sprite si incontrano: `hit_setup` sui loro riquadri (IX: qualsiasi dimensione, il missile doppio; IY: singolo), poi per ogni riga comune i loro bit (`dh_bits`) in `hit_test`. | |
| `dh_bits`, `dh_end` | `dh_pf`, `dh_pair`, `dh_obj` | I bit dello sprite IX sulla riga A: il byte della riga sotto la maschera, già in alto (Z: nessuno); la riga dopo la sua ultima (`dh_lists` la mette nel campo 2 una volta per fotogramma). | 400 / 500 |
| `dh_obj` | `display`, per oggetto (proiettile, colpo del carro, aereo) | NZ: lo sprite IX tocca le righe dell'oggetto corrente (`ds_rowp`, dalla riga di X = `ds_counter`, `ds_rows` righe, a X e dimensione dello slot: IY + 22, + 33). Prima le righe comuni (`ds_l1`, `ds_l2` da `display`, la fine dello sprite: la maggior parte degli oggetti non ne ha), poi `hit_setup` sul riquadro dell'oggetto (8, 16 o 32 cicli) e su quello dello sprite; per riga il byte della riga dell'oggetto (zero: la successiva) e i bit dello sprite in `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: i riquadri (A da B, largo C, dimensione A; B da D, largo E) non si incontrano; altrimenti `hit_test` preparato per loro: il byte di B scorso a destra di D = (X di B − X di A) & 7 (pagine `HT_LO` + D e `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), i byte K e K + 1 di A (K = quella differenza >> 3: il byte stesso, le pagine di `ov_exp2` o `ov_exp4`, oltre `HT_ZERO`). Nessun taglio al playfield: gli sprite ci restano (l'aereo fantasma è tenuto nei cicli 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: il byte L di A e il byte C di B si incontrano: quattro letture da tabella e AND, niente calcolato (~100 cicli). | |
| `hit_init` | `tv_setup` | Le tabelle nella RAM dell'Atari che nessun altro usa: zeri a $0A00, un byte così com'è a $1800, scorso a destra di D a $1100 + D × 256 e ciò che lascia al byte successivo a $1800 + D × 256 (D 1–7); `start_attract` le lascia. | una volta |

## display.asm

`RIVER_FIRST` e `display_simple.asm`. Il vecchio modello a cicli del DLI (il Beam del port in
C++) non c'è più: il riferimento dei controlli è il port in C++.


## sprites.asm: sprite, il Copper, `apply`, il pannello

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | Non durante un reset (gli sprite come li ha lasciati l'ultimo fotogramma). `deco_frame`; i giocatori nascosti, poi l'aereo, il suo proiettile, il carro, il missile dell'elicottero, la granata (nell'ordine in cui li disegna `drawRiver`, l'ultimo sopra): ciascuno il pattern del suo fotogramma fatto all'avvio (`pl_plane`, `pl_tank`, `pl_shell`, `pl_bullet`, `pl_missile`) alla sua posizione nella sua voce (`spr_pl` + 5 k), `pl_sprite`; `build_copper`. | 900 / 1 000 |
| `pl_sprite` | `build_sprites` | Pattern A ($FF: nessuno) alla riga D (nessuno sotto il fiume), posizione E, offset della palette C: i 5 byte degli attributi a HL (X = 2·(x − 52), 9 bit; Y; l'offset; il pattern; 4 bit, il mezzo pattern). | ~100 a sprite |
| `obj_off` | `display` (al suo inizio), `init_tables` | Gli sprite degli oggetti nessuno mostrato (byte 3 = $40 in ciascuno dei 2 × 11; `ds_obj` mette quelli disegnati). | 900 / 900 |
| `deco_add` | `dl_deco` (la prima riga di una decorazione) | I 6 sprite della decorazione successiva, a turno (`deco_next`, `DECO_MAX` = 6): la sua riga più alta in Layer 2 (scroll + RIVER_TOP − righe, `deco_row`), l'ancora (X = 8 × il suo byte − 40, 9 bit; banco di palette `DECO_BANK` 7; il suo primo pattern; ancora di un composito, larghezza doppia) e 5 relativi a essa (32 punti a destra, 16 righe giù: offset X, Y; i loro pattern da `deco_pic` per la larghezza, nessuno: nascosto); poi `deco_frame` per la sua Y. HL e BC conservati. | |
| `deco_frame` | `build_sprites`, `deco_add` | Per ogni decorazione mostrata (`DECO_Y`, srotolato): la Y dell'ancora = la sua riga più alta − `show_scroll`; oltre la fine del fiume (Y ≥ 200) l'ancora nascosta (tutti e sei con essa); la sua seconda riga sotto il fiume nascosta (nessuna riga di uno sprite arriva oltre `OBJ_LAST`, dove la finestra di clip degli sprite diventa quella del pannello). | 400 / 400 |
| `deco_clear` | `init_tables`, `finish_reset` | Nessuna decorazione: tutti i 36 sprite nascosti, `deco_next` 0. | |
| `build_copper` | `build_sprites` | Solo quando è cambiato lo standard (`cp_built` 0, `tv_setup`) o i colori si sono spenti o accesi (`colour_bank` 0 o no, contro `cp_bank_on`): le voci della riva rimesse dopo il grigio del pannello (`CP_RESTORE`: i loro colori, nero mentre i colori sono spenti), poi `copper_start` e la parte del pannello (`copper_panel`) nella lista, il WAIT finale. `cp_full` = 1. In bank_colours.asm. | 100 / 100 |
| `apply` | dopo `wait_frame` | Lo scorrimento di Layer 2 (NR $17), la lista degli sprite dallo sprite 0 intera (porta $57: 315 byte, due OTIR), i colori del bordo e dell'acqua delle decorazioni (banco 7 della palette degli sprite: neri mentre le righe del fiume sono nascoste), i colori della granata, del carro e dell'aereo (palette degli sprite), i colori 0, 2, 3 di Layer 2, la sua finestra di clip (mentre Layer 2 è pulito dopo un reset, dal suo secondo fotogramma: solo le righe del pannello, `l2_hidden`; `l2_clip_y2` l'ultima riga della finestra da `tv_setup`), `panel_frame`, il Copper: fermato, l'intera lista inviata se `cp_full`, altrimenti solo il byte dello scorrimento X della riga scorrevole, riavviato (modalità %11). Lo schermo spento dopo una lunga inattività (IDLE_TIME). Non nei numeri sopra. | — |
| `panel_frame` | `apply` | Il pannello: solo le posizioni che `panel_put` ha elencato (`pf_dirty`; tutte dopo la copia di `start_attract` e `tv_setup`), ciascuna da `.cells` (la cella della sua metà sinistra; il primo carattere della riga solo la sua metà destra), 2 celle del tile 2·codice + metà e i bit del colore come offset di palette. La scritta scorrevole (metà h a 8h − X0, X0 = 16·TEXT_LO + 38 − 2·FINE_SCROLL): un anello nella riga di mappa 26 (metà h nella colonna h mod 40; scritte solo le metà nuove dall'ultimo fotogramma, `.ring_write`; tutte e 40 dopo un salto), lo scorrimento X X0 mod 320 (9 bit: `CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); la finestra di clip della tilemap più corta di S = X0 & 7 punti a destra (la colonna che si riavvolge); lo sprite 70 (pattern 20, offset di palette 6) a X 320 − S con la metà h0 + 40 (i suoi 64 byte scritti quando cambia: `.spr_pattern`). Gli sprite della lancetta e del logo. | ~1 700 la scritta scorrevole, ~200 il pannello, ~1 400 lancetta e logo |

Dati: `copper_start` (indice 1 della palette del Layer 2, un NOP dove c'era NR $4A (il colore di T), scroll Y e X della tilemap 0: le sue righe quelle dello schermo, niente nelle righe fuori dal pannello), `copper_panel_ntsc`/`_pal` (nella pagina 7, copper_panels.asm: `tv_setup` ne copia una in `copper_panel` attraverso lo slot 2; la stessa disposizione, quindi gli scostamenti valgono per entrambe: riga 200: lo scroll Y della tilemap per la prima riga del pannello (`CP_PANEL_Y`, messo da `tv_setup`), i colori 0–10 del Layer 2 neri (`CP_COLOURS`: anche le voci della riva, perché le righe sotto il pannello mostrano vecchie righe del fiume) e la finestra degli sprite dalla riga 215 in giù (`OBJ_LAST` + 1, sotto le righe di ogni oggetto; ago e logo più in basso); 201: grigio (`COPPER_GREY`, messo da `tv_setup`); lo scroll Y della tilemap per ogni riga del pannello; riga 230 (240 PAL): i colori 0–10 rimessi (`CP_RESTORE`: quelli della riva da `build_copper`, quelli di bordo e acqua da `apply`, `CP_EDGE_BACK`); scroll Y e X della scritta scorrevole (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); a `wait_line`: la finestra degli sprite di nuovo quella del fiume). `apply` manda i byte dal bordo allo scroll X (`.cp_send`) quando la lista non è mandata intera.

## panel.asm (pagina 6): i caratteri del pannello

| routine | chiamata | cosa e come |
|---|---|---|
| `panel_put`, `panel_put_de` | chi scrive nel pannello | Un carattere nel pannello a HL (DE): nulla se è già lì; altrimenti scritto e la sua posizione elencata in `pf_dirty` (60 o più: tutte). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, la fine partita | B byte BCD a HL come cifre a DE, '0' = C, zeri iniziali vuoti; nulla in modalità attract. Per ogni posto (punteggio, record o punteggio dell'altro, ponti, ponti dell'altro) tiene la base delle cifre e i byte stampati (`pb_cache`) e torna subito quando sono gli stessi. |
| `show_lives` | `prepare` e altri | I simboli delle vite; nulla quando il loro numero è quello stampato per ultimo (`sl_last`). |
| `pb_forget` | `start_attract` | I numeri stampati per ultimi dimenticati (tutti ristampati). |

I posti che si sovrappongono dimenticano quelli degli altri: le vite e i ponti dell'altro
giocatore, il testo di fine partita al posto delle vite.

## sound.asm: il driver del suono e i campioni di POKEY

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: il driver dell'originale: canale 1 il bip di partenza, suoni d'evento, il bip di carburante basso o il motore; 2 un'esplosione o il missile; 3 lo sparo o una vita bonus; 4 il colpo del carro. Scrive AUDF/AUDC di POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | I DAC accesi (NR $08), l'anello e i canali silenziosi, `sound_init7` (pagina 7: l'AY, le tabelle di POKEY, il DMA programmato), poi il DMA abilitato ($87) una volta che la pagina 12 è rimappata. | |
| `pokey_frame` | `main_frame` | `ay_frame` (i toni puri all'AY; tutti e quattro lì: l'anello reso silenzioso una volta, `snd_idle`, e fatto), poi quanti campioni: le righe rimaste prima di `wait_line` (NR $1E/$1F), dove si trova il DMA (il suo indirizzo riletto), fino a `SND_LEAD` (760) avanti, almeno `SND_MIN_LEAD` (200), al massimo `SND_CAP` (700). Poi: `snd_fill` (il tratto a 0), ogni canale non sull'AY: volume × il guadagno del fotogramma (`snd_gain_set`: 8, o 7–4 quando i volumi sommano più di 31, `mul d,e`) come livello costante (solo volume, o AUDF ≤ 4: metà) o `pk_channel` (le sue commutazioni come + e − nell'anello), poi `snd_sum` (la somma progressiva fa i livelli). Pagine 14–15 a $0000 nel frattempo (il contatore a 17 bit). | 2 400 / 2 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 per passo di volume, o il massimo che tiene i livelli a 255 o meno quando i volumi dei canali sul DAC sommano più di 31 (7 fino a 36, 6 fino a 42, 5 fino a 51, altrimenti 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE byte di A da HL nell'anello (due tratti al riavvolgimento), ciascuno con PUSH dalla sua fine in giù (SP salvato). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | La somma progressiva su DE campioni: `add a,(hl) / ld (hl),a / inc l`, srotolata 8 volte, con ingresso al punto giusto per il resto (`jp` automodificato), pagina per pagina nell'anello. ~8 400 cicli per ~270 campioni: circa 31 per campione. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM per l'altezza di un rumore (non `random_read`, che le verifiche contano). | |

L'anello: 1024 byte a $7C00 (pagina 12), allineati a 1K, inviati alla porta $DF dallo zxnDMA in
modalità burst con prescaler 55 (15 909 Hz), riavviato alla fine. Livelli 0–240.

## sound_pulses.asm, sound_handlers.asm: le commutazioni di un canale

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, per canale con AUDF ≥ 5 | Prepara: i valori parziali del volume (× 0–3 su 4, per una commutazione dentro un campione), i passi del periodo per i contatori a 4 e 5 bit (`snd_mod15/31`), il periodo come campioni e cicli × 64 inseriti nei cicli; il primo impulso (`CH_D`, `CH_F`); K = impulsi in questo fotogramma (una divisione a 12 bit, srotolata: i tick sono sotto 4 × SND_CAP < 4096); poi il ciclo per il suo tipo. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Un tono: l'uscita commuta a ogni impulso. | |
| `pk_noise` | `pk_channel` | Rumore: il bit successivo del contatore a 17 bit a ogni impulso (i bit in fila, mappati a $0000); le sue commutazioni all'inizio del campione (+ o − il volume, nessuna parte su due campioni). | 4 600 / 12 900 |
| `pk_g4` | `pk_channel` | Il contatore a 4 bit fatto passare da quello a 5 bit (AUDC 010: il missile dell'elicottero): entrambi i contatori come un solo numero m (`g4_crt`: m = b + 31 ((e − b) mod 15)), un impulso m + s, `g4_tab` per ogni m ($FF non passa, altrimenti il bit); i contatori ricavati da m alla fine. Commutazioni all'inizio del campione. | 0 / 1 400 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Gli altri tipi tramite gestori. | |
| `pk_on`, `pk_off`, `pk_part*` | i cicli | La commutazione di un tono o del resto a un impulso: il campione riceve il cambio meno la parte prima della commutazione, il campione successivo quella parte (nessun ronzio da campioni interi; il rumore e il missile commutano invece all'inizio del campione). | |
| `pk_done` | i cicli | Il resto dei tick del fotogramma in `CH_D`, `CH_F`, l'uscita conservata. | |

## sound_ay.asm (pagina 7), sound_ay_run.asm (pagina 13): i toni puri sull'AY

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound acceso, il primo AY mono, solo toni, silenzioso. | |
| `sound_init7` | `sound_init` | `ay_init`, le tabelle di POKEY nella pagina 1, `snd_mod15/31`, il DMA programmato (non abilitato). | |
| `poly_make` | `start` | Il contatore a 17 bit di POKEY ai tick nelle pagine 14–15 (16K, a $0000): dalla sua ricorrenza q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 bit alla volta dai 3 byte prima, valori iniziali $CF, $37, $33 (come la General Sound del TS-Conf); non tenuto nel .nex. | |
| `ay_frame` | `pokey_frame` | Per ogni canale di POKEY con un tono puro (AUDC 101x o 111x, non solo volume, volume ≠ 0): il proprio canale AY (`ay_slot`: 1 la A del secondo AY, 2 la A del terzo, 3 la B del primo, 4 la C del primo), il periodo N = (AUDF + 1) × 3,454 (PAL) / 3,422 (NTSC) tramite `mul d,e`, il volume tramite `ay_vol`, il bit del tono del mixer; `ay_mask` dice a `pokey_frame` di saltarli. I registri di questo fotogramma in `ay_q` (3 fotogrammi × 33: gli 0–10 dei tre chip, a turno tramite `ay_qi`), in uscita quelli di 2 fotogrammi prima. | 2 200 / 2 800 |
| `ay_out` | `ay_frame`, `ay_init`, `ay_quiet` | I registri 0–10 dei tre AY da HL (il primo resta selezionato, B = $FF). | 3 400 / 3 400 |
| `ay_quiet` | `pokey_frame` (suono spento), `ay_init` | Tutto silenzioso (volumi 0, mixer $3F). | |

`sound_ay_run.asm` è nella pagina 13 ($4000), non 7, così che `pokey_frame` non mappi mai la pagina 7
sopra l'anello (vedi NOTES: lo scricchiolio).

## panel_init.asm (pagina 7, all'avvio)

| routine | chiamata | cosa e come |
|---|---|---|
| `panel_init` | `start` (pagina 7 a $6000) | I set di caratteri dell'Atari costruiti dove li costruisce il gioco (font del sistema da `font.inc`, i simboli della cartuccia), ogni carattere come due tile (tile 0–127 quelli del pannello, 128–255 quelli della scritta scorrevole) nelle pagine 10–11, la palette e i registri della tilemap (NR $6B/$6C/$6E/$6F, clip), i pattern degli sprite della lancetta e del logo, `edge_lo`/`edge_hi` (il primo e l'ultimo punto acceso di ogni byte, per la verifica del bordo); `edge2_lo`/`edge2_hi`: lo stesso, raddoppiato (i punti di uno sprite di dimensione 1, per `dh_pf`). |
| `pl_pics` | `panel_init`, prima di `obj_pics` (pagina 7) | I 10 fotogrammi dell'aereo (14 righe), gli 8 del carro (11 righe) e i 7 del colpo (16 righe) dalle loro tabelle di puntatori nella ROM, come `prepare` li copia nella memoria player-missile: un pattern a 4 bit ciascuno (un punto: 2 pixel di valore 1), condiviso da fotogrammi con un unico indirizzo, nessuno per uno tutto vuoto ($FF); il proiettile (8 righe di un punto) e il missile dell'elicottero (una riga di 4 punti). Pattern da 0 (20 in tutto). |
| `obj_pics` | `panel_init` (pagina 7) | Le immagini degli oggetti: per i tipi 7–15 i tipi di oggetto che possono avere (il proprio, quelli di `ROM_NEXT_KIND` sotto $0C, quelli dell'esplosione da 2 e 3), ognuno anche specchiato, height + 1 righe; 58 immagini come pattern a 4 bit da 24 (un pattern ogni 16 righe), il valore di un punto il posto del colore della sua riga nel banco di palette 14 (tipi 12, 15) o 15 (gli altri); `obj_lookup` (`obj_head`/`obj_e`) tiene ogni immagine una volta; `obj_pic` (2 pagine: diritto, specchiato; tipo di oggetto × 16 + tipo) il pattern con il suo banco nel bit 7, per `ds_obj`. |
| `deco_pics` | `panel_init`, dopo `obj_pics` | Le immagini delle decorazioni per ogni larghezza (3, 4, 5, 6, 8, 10 byte): la sua bitmap come fino a 3 × 2 sprite (16 punti = 4 byte a destra, a larghezza doppia; 16 righe giù), la prima riga della bitmap la più bassa; il valore di un punto: la riva trasparente (0), nero 1, il bordo 2, l'acqua 3 (banco di palette 7; 1 nero qui, 2 e 3 da `apply`); 18 pattern dopo quelli degli oggetti, `deco_pic` (6 × larghezza + 3 × riga + colonna, $FF nessuno). |

## load_rom.asm (pagina 7)

| routine | chiamata | cosa e come |
|---|---|---|
| `load_rom` | `start` (non nelle build di prova) | Apre River_Raid.rom nella cartella del programma tramite esxDOS (F_OPEN, F_READ, F_CLOSE; con il nome corto dove i nomi lunghi non si vedono) e legge i suoi 8192 byte a $A000 (pagina 5). Senza: `lr_msg` (un messaggio al centro dello schermo ULA, con il font e i colori dell'Atari) fino a un tasto, poi di nuovo. Sotto NextZXOS le schede vengono prima rimontate (IDE_MOUNT tramite M_P3DOS, come REMOUNT: ciò che aveva letto prima dalla scheda non viene tenuto), tornando all'unità e alla cartella del programma (M_GETSETDRV, F_GETCWD, F_CHDIR). Verificato solo su un Next reale. |

## Include

- `vars.inc`: gli indirizzi RAM dell'Atari delle variabili del gioco (i nomi dell'originale).
- `palette.inc`: la palette dell'Atari come colori del Next (fatta da `tools/mkpalette`).
- `random.inc`: le colonne del passo di RANDOM (`tools/mkrandom`).
- `font.inc`: il font del sistema (`tools/mkfont`, quello di AltirraOS, con la sua nota).
- `poly.inc`: le sequenze a 4 e 5 bit di POKEY (`tools/mkpoly`); quella a 17 bit la fa il programma all'avvio (`poly_make`).

## Cose da sapere prima di modificare il codice

- **Il codice automodificante** è comune nei cicli caldi: valori immediati e destinazioni di salto inseriti (`.bx1/.be1/.bx2/.be2/.ex1/.ex2/.s1/.s2` di `ds_edge_test`; `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test` di `dh_pf`; `.jp` di `snd_sum`; `.pf/.pq` dei `pk_*`). Una variante va verificata byte per byte (un `add a,a` rimasto ha una volta raddoppiato il suono).
- **Punti d'ingresso srotolati**: `snd_sum` salta nel mezzo di un blocco `rept` per il resto.
- **Lo slot 2** è una finestra di lavoro: una routine che vi serve una pagina la mappa e non la ripristina; il prossimo utente mappa la sua. **Lo slot 3** deve restare la pagina 12 mentre suona il suono.
- **Le tabelle sono allineate alla pagina** così che `ld h,high table / ld l,index` sia la ricerca: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, la palette.
- **I controlli**: dopo ogni modifica, `nxcheck` confronta a ogni fotogramma con il port C++ lo
  stato, ogni riga del fiume in Layer 2 con le rive della riga del port, il colore della riva
  per riga, la lista e la memoria del Copper e l'intera immagine di ogni fotogramma. La serie
  completa richiede ~25 minuti su 2 core (HANDOFF.it.md, *Metodo*). Un assemblaggio fallito
  lascia le pagine vecchie: guardate prima l'output della build.
- **Misurare**: `NXHISTALL=file` (tutti i fotogrammi) o `NXHIST=file` (un fotogramma) e `src/next/tools/prof.py`; `NXSLOW=T` elenca i fotogrammi oltre T cicli. `NXHISTAPPLY=file` fa lo stesso per `apply` (dalla fine di `wait_frame`) e ne stampa media e massimo; `src/next/tools/prof_local.py build/test.sym file fotogrammi [routine…]` divide il tempo anche per etichette locali (`ds_edge_test.row`, `panel_frame.mod`, …). I fotogrammi più pesanti: `-stress` con `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 a fotogramma, non nelle tabelle sopra): la lista degli sprite ~6 600 (315
  byte: tutti i 63 sprite a ogni fotogramma), la riga scorrevole ~1 700, l'ago e il logo
  ~1 400, il pannello ~200 (solo ciò che è cambiato), la lista del Copper ~1 400.
- **Una riscrittura** si verifica più in fretta con una build di prova che a ogni fotogramma esegue il nuovo modo accanto al vecchio e conta dove differiscono (fatto per le righe delle collisioni, il posizionamento, i cursori), poi si elimina il vecchio.
