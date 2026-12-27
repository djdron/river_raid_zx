# Il sorgente assembly del port per ZX Spectrum Next, file per file

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | Italiano | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Per programmatori Z80: il codice proprio dello ZX Spectrum Next in `src/next/` (la memoria, il fotogramma, l'avvio, il Layer 2, gli sprite e il Copper, la preparazione del pannello, l'AY e il DAC, il caricamento della cartuccia), e i numeri misurati sul Next per tutto. Il codice che i due port condividono è in [../CODE.it.md](../CODE.it.md), quello proprio di TS-Conf in [../tsconf/CODE.it.md](../tsconf/CODE.it.md). L'hardware proprio del Next come lo usa questo codice: istruzioni Z80N (`nextreg`, `mul`), slot da 8K, Layer 2 memorizzato per colonne, il Copper, la tilemap, sprite con scala, lo zxnDMA e il DAC, tre AY, 50 e 60 Hz.

## I numeri

I tempi sono tick del core del Next a 28 MHz per fotogramma, in media, dall'istogramma di
nxcheck (`NXHISTALL=file`, poi `python3 src/next/tools/prof.py build/test.sym file 60`, diviso per i
fotogrammi), sulla build del controllo (il codice del gioco: la memoria video non c'è in
nessuna delle due). Due corse:

- **A**: PAL, bot 1, 3 000 fotogrammi dall'inizio (la solita partita iniziale): ~65 100 a fotogramma in media, ~159 200 al massimo;
- **B**: `-stress` dal ponte 80, PAL, 6 000 fotogrammi (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: tutti gli slot occupati, velocità piena, fuoco continuo): ~97 200 in media, ~158 800 al massimo (NTSC ~93 900 / ~157 000; a 14 MHz PAL ~79 800 / ~141 500 su ~283 500, NTSC ~77 100 / ~139 900 su ~240 000, nessuno in ritardo).

Un fotogramma ha ~567 000 tick in PAL e ~481 000 in NTSC (la metà a 14 MHz). Il lavoro di un fotogramma va dall'inizio di `apply` (dopo `wait_frame`) a `frame_done`: tutto tranne l'attesa. `apply` (e quindi `panel_frame`) ne è ~13 900 (`NXHISTAPPLY`), metà la lista degli sprite (315 byte); l'istogramma sotto comincia dopo di esso. Il tempo di una routine sono solo le sue istruzioni: le routine che chiama sono contate sotto i loro nomi.

Per parti (A / B):

| parte | A | B |
|---|---|---|
| la visualizzazione: piazzamento degli oggetti e collisioni (`display_simple`, `display_objs`, `display_hits`) | 16 000 | 32 000 |
| suono (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 21 000 | 31 500 |
| nuove righe del fiume (`river_gen`, `render_line`, `rl_row`) | 7 700 | 17 700 |
| sprite e lista del Copper (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| la logica di gioco e il resto (`prepare`, `main_loop`, `move_objects`, `random_step`, la stampa del pannello, …) | 10 200 | 10 700 |

Le routine più costose (A / B):

| routine | A | B | file |
|---|---|---|---|
| `pk_noise` | 3 900 | 10 800 | sound_pulses |
| `rl_row` | 4 800 | 10 600 | render |
| `display` (codice proprio) | 4 200 | 8 100 | display_simple |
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
| `pk_g4` | 0 | 1 200 (~11 000 in un fotogramma quando suona il missile) | sound_pulses |
| `render_line` (codice proprio) | 700 | 1 600 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 600 | ay_tones |
| `deco_frame` | 400 | 400 | sprites |

Il fotogramma più pesante di B (~165 000, prima delle ultime modifiche a display e oggetti): il suono ~43 000 (il rumore e il missile sul DAC: `pk_noise` ~10 600, `pk_g4` ~11 400), le nuove righe del fiume ~35 000 (`rl_cols` ~25 600), il posizionamento e i test del bordo (`display`, `ds_obj`, `ds_edge_test`) ~36 000, le collisioni (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~14 000. Questo quando `rl_cols` riempiva tutta la riga col colore della riva e poi l'acqua sopra; ora la riga è scritta in una sola passata (`rl_row`), in B ~10 600 in media (erano ~28 000).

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
| 6 | $C000–$DFFF | 6: codice; $DE00–$DFFF i posti della riga per clock (`rl_slo`, render.asm) | — |
| 7 | $E000–$FFFF | 1: variabili, tabelle (tra cui i varchi della riva `bg_*`), lo stack (da $0000 in giù fin sopra $FF00) | — |

La pagina 4 finisce a ~$9A2C (di $A000), la pagina 6 a ~$DAF4 (di $DE00), la pagina 7 a ~$6DF5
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
3. `wait_frame`: interroga la riga video attiva (NR $1E/$1F) fino a `wait_line` (208 NTSC, 220 PAL), sotto la scritta scorrevole, dove sullo schermo non cambia nulla.
4. `apply`: tutto ciò che è stato costruito diventa attivo insieme (scorrimento e colori del Layer 2, gli attributi degli sprite, i tile del pannello, la lista del Copper).
5. `pokey_frame` (pagina 13 a $4000), subito dopo `apply` (come su TS-Conf): i campioni del fotogramma ora mostrato nell'anello del DAC e i suoi toni all'AY (a 3,5 MHz invece tutto il suono sul primo AY).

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

## render.asm: una riga nel Layer 2

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Prima `line_bank`. I color clock 20–179 (`WINDOW_FIRST`) della riga nella riga A di Layer 2, dai suoi numeri, in una sola passata (`rl_row`): dove comincia ogni tratto, il posto del suo clock diventa `ld a,r` del suo colore (B quello della riva: la sua voce, `rl_sub`, in una riga lampeggiante, `bg_s2` = 224, quello del bordo; C quello del bordo, 2; D quello dell'acqua, 3; E quello della riva dopo il primo vuoto, in un'isola piccola quello del bordo), l'indirizzo da `rl_slo` per clock (prima della riga: il suo inizio; dopo: la sua fine); dopo la passata i posti tornano nop (i loro indirizzi sullo stack). I tratti: la riva fino a 4 clock prima del primo vuoto dell'acqua, il bordo 4 clock, l'acqua, il bordo 4 clock; con un secondo vuoto lo stesso ancora, l'isola in mezzo; la riva fino alla fine della riga. Le decorazioni sono sprite (sprites.asm). Nella pagina 6. | 700 / 1 600 |
| `rl_row` | `render_line` | Tutta la riga, colore A: per ogni pagina da 8K di Layer 2 (`nextreg $52`, `ld h,$40`) 16 clock, ognuno con un posto (`nop` o `ld a,r`) e le sue 2 colonne in giù (`ld (hl),a`, `inc h` due volte: Layer 2 è memorizzato per colonne, byte x·256 + y). 26 cicli del processore per clock. | 4 800 / 10 600 |
| `line_bank` | `render_line` | Come quello di TS-Conf (tsconf/CODE.it.md): `lineBankColour` del port C++, calcolato solo quando può cambiare, presso un ponte (`road_row`, tenuto da `place_object`, `restore_checkpoint` e `scroll_objects`); un nuovo colore imposta `rl_sub`, la sua voce: 1, poi 4–10. In bank_colours.asm (pagina 6). | 50 (dopo un ponte: 30) |
| `bank_init` | `start` (pagina 7, dopo `panel_init`) | I colori della riva, ciascuno una volta: $D2, $D6, quelli delle 20 righe della strada (`bank_cols`, `bank_n`, al massimo 8), le voci 1, poi 4–10 di Layer 2 (`bank_set`). | una volta |
| `bank_set` | `bank_init`, `apply` | Le voci della riva del Layer 2: i loro colori (E = 1) o nero (E = 0, i colori spenti: `apply`, quando cambia `show_bank`, `ap_bank_on`). | |

## display_objs.asm

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `ds_obj` | `display`, per oggetto con righe | I due sprite dell'oggetto, scritti interi al posto del suo slot (`spr_obj` + 10 × slot): la sua immagine da `obj_pic` (per tipo di oggetto, tipo e specchiatura: pagina + specchiato, tipo di oggetto × 16 + tipo; nessuna: `ob_miss`, build di prova, non disegnato), X = 2·(x − 52) con il banco e il bit 8 di X, la scala (larghezza doppia o quadrupla), le prime 16 righe dalla sua prima riga, le 16 seguenti (pattern + 1) quando il tipo è più alto di 16 righe, altrimenti nascosto (byte 3 = $40); uno sprite la cui prima riga è sotto il fiume nascosto. Un oggetto la cui prima riga è alla riga 28 o sopra (sopra la cima del fiume) è spostato in su di k = start − y righe, così i suoi sprite sono tutta la sua forma e la finestra di clip degli sprite la taglia. Alla fine della pagina 4. | 3 200 / 7 300 |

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
| `pf_colours` | `panel_frame` | PF0-PF2 del pannello in questo fotogramma (`panel_colours`, src/panel_colours.asm): PF0 $1E, PF1 $8E (il grigio del pannello $06 per quello del giocatore mentre lampeggia), PF2 $1E ($8E per il giocatore 2 segnato), nella palette della tilemap (offset 0-2, pixel 1); poi di nuovo scelta la palette del Layer 2. | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | La palette `pal_sel` (bit 0 colori NTSC, bit 1 modello atari800) da `pal_tables` (la pagina 16 nel frattempo a $4000) in `palette`; poi i 128-255 degli sprite, i banchi degli oggetti (`op_bankn`, `op_bankc`), gli sprite del pannello, PF3 delle tile e la scritta scorrevole, il grigio del Copper (`cp_built` 0) e `bank_set`. In bank_colours.asm. | una volta |

Dati: `copper_start` (indice 1 della palette del Layer 2, un NOP dove c'era NR $4A (il colore di T), scroll Y e X della tilemap 0: le sue righe quelle dello schermo, niente nelle righe fuori dal pannello), `copper_panel_ntsc`/`_pal` (nella pagina 7, copper_panels.asm: `tv_setup` ne copia una in `copper_panel` attraverso lo slot 2; la stessa disposizione, quindi gli scostamenti valgono per entrambe: riga 200: lo scroll Y della tilemap per la prima riga del pannello (`CP_PANEL_Y`, messo da `tv_setup`), i colori 0–10 del Layer 2 neri (`CP_COLOURS`: anche le voci della riva, perché le righe sotto il pannello mostrano vecchie righe del fiume) e la finestra degli sprite dalla riga 215 in giù (`OBJ_LAST` + 1, sotto le righe di ogni oggetto; ago e logo più in basso); 201: grigio (`COPPER_GREY`, messo da `tv_setup`); lo scroll Y della tilemap per ogni riga del pannello; riga 230 (240 PAL): i colori 0–10 rimessi (`CP_RESTORE`: quelli della riva da `build_copper`, quelli di bordo e acqua da `apply`, `CP_EDGE_BACK`); scroll Y e X della scritta scorrevole (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); a `wait_line`: la finestra degli sprite di nuovo quella del fiume). `apply` manda i byte dal bordo allo scroll X (`.cp_send`) quando la lista non è mandata intera.

## sound_ay.asm (pagina 7), sound_ay_run.asm (pagina 13): i toni puri sull'AY

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound acceso, gli AY mono, `ay_tables` (per PAL e NTSC, nella pagina 13), `ay_quiet`. | |
| `sound_init7` | `sound_init` | `ay_init`, le tabelle di POKEY nella pagina 1, `snd_mod15/31`, il DMA programmato (non abilitato). | |
| `poly_make` | `start` | Il contatore a 17 bit di POKEY ai tick nelle pagine 14–15 (16K, a $0000): dalla sua ricorrenza q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 bit alla volta dai 3 byte prima, valori iniziali $CF, $37, $33 (come la General Sound del TS-Conf); non tenuto nel .nex. | |
| `ay_frame` | `pokey_frame` | `src/ay_tones.asm` ([../CODE.it.md](../CODE.it.md)): il canale 1 di POKEY l'A del secondo AY, 2 l'A del terzo, 3 il B del primo, 4 il C del primo; `ay_mask` dice a `pokey_frame` di saltarli; mandati fuori subito (`ay_done`: `ay_out`). | 600 / 600 |
| `ay_out` | `ay_frame` | I 15 registri che usano i quattro canali, da `ay_regs`: del primo AY 2–5, 7, 9, 10, del secondo e del terzo 0, 1, 7, 8 (il primo lasciato selezionato). | 1 200 / 1 200 |
| `ay_quiet` | `pokey_frame` (suono spento), `ay_init` | `ay_regs` azzerati, i mixer $3F, `ay_off` (tutti e tre i chip zitti). | |
| `pn_frame`, `pn_leave` | `pokey_frame` a 3,5 MHz (`cpu_down` 3) | Tutto il suono sul primo AY, niente campioni: `src/ay_one.asm` e `src/sound_ay_noise.asm` nel modulo `pn` (pagina 13; [../CODE.it.md](../CODE.it.md)); all'entrata l'anello muto, `ay_off`, il periodo del rumore 31, `pn.ay_resend`; all'uscita (`pn_leave`) `ay_off`. | |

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

## Cose da sapere prima di modificare il codice

- **Lo slot 2** è una finestra di lavoro: una routine che vi serve una pagina la mappa e non la ripristina; il prossimo utente mappa la sua. **Lo slot 3** deve restare la pagina 12 mentre suona il suono.
- **Misurare**: `NXHISTALL=file` (tutti i fotogrammi) o `NXHIST=file` (un fotogramma) e `src/next/tools/prof.py`; `NXSLOW=T` elenca i fotogrammi oltre T cicli. `NXHISTAPPLY=file` fa lo stesso per `apply` (dalla fine di `wait_frame`) e ne stampa media e massimo; `src/next/tools/prof_local.py build/test.sym file fotogrammi [routine…]` divide il tempo anche per etichette locali (`ds_edge_test.row`, `panel_frame.mod`, …). I fotogrammi più pesanti: `-stress` con `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 a fotogramma, non nelle tabelle sopra): la lista degli sprite ~6 600 (315
