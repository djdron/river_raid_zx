# Il sorgente assembly del port per il Pentagon, file per file

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | Italiano | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Per i programmatori Z80 che vogliono leggere il codice del port per il Pentagon o renderlo più
veloce. Il gioco stesso (la logica, il generatore del fiume, il posizionamento degli oggetti e le
collisioni, il driver audio) è il codice che tutti i port condividono in `src/`;
[../CODE.it.md](../CODE.it.md) descrive quelle routine, e questo documento dice solo ciò che qui è
diverso. Ciò che è proprio del Pentagon, in `src/pentagon/` (l'immagine dietro il raggio, il
codice delle righe del fiume, gli sprite, il pannello, i toni dell'AY, l'avvio da un disco TR-DOS),
è descritto qui routine per routine, con il suo costo. La panoramica è in [README.it.md](README.it.md),
il perché in [NOTES.it.md](NOTES.it.md).

## Il Pentagon accanto al Next e a TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 a 3,5 MHz, 71 680 tick per fotogramma, nessuna contesa |
| Il fotogramma | un fotogramma di gioco per fotogramma, l'immagine attiva tutta insieme (`apply`) | 2 fotogrammi di gioco per immagine: HALT, il lavoro, l'immagine dietro il raggio con gli interrupt spenti (`main_frame`) |
| Memoria | finestre da 8K o 16K ovunque | $4000 banco 5 e $8000 banco 2 fissi; cambia solo $C000 (`BANK n`: il valore di $7FFD scritto sul posto) |
| Il fiume | strato a colori scorso dall'hardware, una riga nuova scritta nella sua riga | lo schermo dello Spectrum, in bianco e nero: ogni riga trasformata una volta in codice che ne spinge i 30 byte (banco 3); un'immagine ne esegue 160 |
| Il colore della riva per riga | una voce di palette per colore | nessuno: nero, il bordo un punto sì e uno no, l'acqua bianca |
| Sprite | sprite hardware | messi sopra il fiume in OR / XOR, le loro immagini allargate e spostate all'avvio (banchi 7, 6) |
| Il pannello | la tilemap / lo strato di tile 1, la scritta scorrevole, il logo | le 3 righe di caratteri nelle righe di schermo 160-191, scritte quando cambiano; niente scritta scorrevole, niente logo |
| Suono | POKEY emulato (DAC, General Sound, Covox), i toni sull'AY o sugli AY | solo i toni puri sull'AY |
| La cartuccia | esxDOS / la scheda SD | TR-DOS: RIVERRAI.D nell'unità A o B |
| Strumenti | `nxcheck`, `tscheck` | `pncheck` (il core Pentagon di Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/beam.py` |

## I numeri

Tick a 3,5 MHz; un'immagine ha 2 fotogrammi, 143 360 tick. `the work` di `pncheck` sono i tick non
in HALT per fotogramma: ~56 900 nella modalità attract, ~58 600 per il giocatore inventato dal
ponte 80, ~59 400 a `-stress` dal ponte 80. Le immagini lente (che prendono 3 fotogrammi) del
giocatore inventato dal ponte 5, che non può schiantarsi (`PNOVER=file`, poi `tools/over.py file
build/test.sym`): ~151 700 tick per immagine.

| routine | tick | file |
|---|---|---|
| il codice delle righe (le righe del fiume) | 38 100 | (banco 3) |
| `spr_draw` | 18 000 | render_init |
| `dh_pf` | 9 500 | dh_pf (condiviso) |
| `display` | 9 900 | display_simple (condiviso) |
| `cl_line` | 6 900 | render |
| `rl_run` | 6 800 | render |
| `ds_edge_test` | 5 800 | display_simple (condiviso) |
| i blocchi tra le righe (`pp_rows`) | 4 500 | (banco 5) |
| `sp_set` | 4 300 | sprites |
| `move_objects` | 3 000 | game (condiviso) |
| `pic_sort` | 2 700 | render |
| `rl_make` | 2 400 | render |
| `dh_lists` | 2 200 | display_hits (condiviso) |
| l'attesa prima dell'immagine (`main_frame`) | 2 200 | river_raid |
| `ds_obj` | 1 800 | sprites |
| `rl_draw` | 1 600 | render |
| `sound_driver` | 1 500 | sound (condiviso) |
| `ay_out` | 1 200 | sound_ay |

(`over.py` dà a una routine il nome dell'etichetta globale più vicina sotto l'indirizzo; il codice
nel banco 3 è «the lines' code», quello nei blocchi «(pic_draw blocks)». Il lavoro dell'avvio
conta nella prima immagine: va escluso.)

## La memoria mentre il codice gira

| indirizzo | banco | cosa |
|---|---|---|
| $4000-$5AFF | 5 | lo schermo A |
| $5B00-$5C00 | 5 | la tabella IM 2 (257 byte di $5C), il JP dell'INT a $5C5C |
| $5C01-$5EEF | 5 | `rl_mask2`, `rl_mask` (nella pagina di `rl_buf`), `rl_buf`, le variabili, `ay_fpal`, `pl_trim`, `spr_tab` (a $5E00), `bl_tab`, `sd_order`, `sd_rows` |
| $5F00-$5FFF | 5 | lo stack |
| $6000-$7FFF | 5 | la RAM dell'Atari (il suo $0000-$1FFF); nei suoi buchi `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), `ov_exp4` ($0600), le tabelle delle collisioni (HT, $0A00, $1000-$1FFF), `pp_rows` ($0B00-$0FFF) |
| $8000-$8A2B | 2 | il programma: il fotogramma, l'immagine, le variabili; `ov_exp2` a $8800 |
| $8A2C-$9DFF | 2 | il codice e le tabelle dell'avvio (`S1_ODD`, `D3`, `S1_EVEN`): liberi una volta eseguiti |
| $9E00-$9FF1 | 2 | `spr_draw`, copiato lì all'avvio |
| $A000-$BFFF | 2 | la cartuccia; i suoi dati usati da $B48D |
| $C000-$FFFF | 0 | il gioco (fino a $ECF6), le tabelle delle righe (`eg_*`, `bg_*`, `edge_*`, ...), le variabili, `pn_font` (solo per l'avvio) |
| $C000-$FEFF | 3 | il codice delle righe del fiume (l'anello) |
| $C000-$F8FF | 7 | `sm_map1/2/4`, le immagini degli oggetti `o1`, `o2`, `o4` |
| $C000-$EAEF | 6 | `pn_wfont` (i caratteri del pannello allargati), le immagini dei giocatori `pl`, `pl_missile` |

I banchi 1 e 4 sono liberi, così come $F900-$FFFF del banco 7 e $EAF0-$FFFF del banco 6.

## Il ciclo

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: il ciclo parte da un INT; l'INT termina solo l'HALT (`irq`: `RET`, gli interrupt
   restano spenti).
2. `gf_c` del fotogramma dell'immagine precedente (dopo il primo ciclo, `gf_due`): `vbi`,
   `pn_frame`, `ay_frame`, `step_done` (lì le verifiche confrontano il gioco).
3. `gf_a` del fotogramma successivo (`spr_on` 0): `read_input`, `prepare`, `display`,
   `display_done`.
4. Un'immagine pronta (`pic_phase`): `pic_sort`, l'attesa, `pic_draw`. L'attesa: (24 000 − 9 500 −
   1 750 × gli sprite) tick, 2 500 in più per un'immagine tutta nera, mai sotto 0; 26 tick a passo. In un fotogramma di riavvio (`gf_busy`) gli sprite non sono contati.
5. `gf_b` (`main_loop`, o durante un reset `clear_layer2_page` e `finish_reset`) e `gf_c`.
6. Il fotogramma dell'immagine successiva (`spr_on` 1): `gf_a` (il suo `display` imposta le voci
   degli sprite, `display_done` la riga in alto `rd_top` e le voci dei giocatori), `gf_b`;
   `pic_start`.

## I file condivisi (`src/`)

Uguali per tutte le macchine tranne dove lo dice `PNBUILD`:

- `river_gen.asm`: `dl_deco` chiama `pn_deco` (la riga di una decorazione nell'immagine della riga).
- `spans.asm`: `spans_clear` chiama `img_clear` (il codice di ogni riga nero).
- `play.asm`: `read_input` come quello di TS-Conf (niente CAPS + 1, CAPS + 2, secondo Kempston, pad
  Mega Drive); il suo CAPS + 3 qui non fa nulla.
- `game.asm`: `tm_colour` scrive il bordo (porta $FE).
- `vars.inc`: la RAM dell'Atari a $6000 (`ATARI_BASE`), `TEXT_LO` spostato più su al suo interno.

## river_raid.asm: l'avvio, il ciclo, l'INT

| routine | chiamata | cosa e come |
|---|---|---|
| `start` | RIVERRAI.C, dopo `unpack` | `load_rom` (le build su disco), DI, gli attributi dello schermo A neri, il bordo nero a un INT, lo stack, IM 2; `init_tables`, `screens_init`, `shapes_make`, `spr_install`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `ay_tables`, `ay_off`, il seme di RANDOM, poi `restart`. |
| `restart` | `start`, un reset | `tv_setup`, `img_clear`, le variabili, `start_attract`; cade in `main_frame`. |
| `main_frame` | — | Il ciclo sopra. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Un fotogramma di gioco in tre parti (il `main_frame` del Next e di TS-Conf senza le loro immagini): l'inizio fino al display, il ciclo principale, il resto. `gf_busy`: la via di reset del fotogramma, scelta in `gf_a` e tenuta per `gf_b`. |
| `irq` | l'INT | `RET` (`irq_copy`, lo stesso: per le verifiche). |
| `clear_layer2_page` | `gf_b` durante `busy` | I due fotogrammi di un'immagine nera di TS-Conf, contati alla rovescia (`l2_clear`, `l2_wait`): `pic_start` li disegna neri. |
| `BANK n`, `BANK_BC n` (macro) | ovunque | Il banco n a $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC conserva BC). |

## render.asm: le righe del fiume, l'immagine, il pannello

| routine | chiamata | cosa e come | tick |
|---|---|---|---|
| `display_done` | `gf_a` | Nel fotogramma dell'immagine: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Il codice di ogni riga `black_code`, l'anello dal suo inizio. | |
| `render_line` | `push_line` | `rl_make` (banco 0 inserito: i numeri della riga), poi il banco 3 per `cl_line`, di nuovo il banco 0. | |
| `rl_make` | `render_line` | Gli 8 numeri della riga (i varchi d'acqua e di riva: `eg_*`, `bg_*` a `span_top`) in `rl_n`; i suoi motivi secondo gli ultimi 2 bit del suo posto (`drot`: riva, bordo, acqua); `rl_draw` in `rl_buf`; la riga di una decorazione (`pd_on`: l'ha impostata `pn_deco`) sopra tramite `rd_c0`-`rd_c3` (le loro costanti impostate per la riga: cosa cambiano riva, bordo, nero nel motivo dell'acqua). | 1 200 per riga |
| `rl_draw` | `rl_make` | I 30 byte della riga in una passata da sinistra: la riva, i 4 clock di bordo ai due lati di ogni varco d'acqua, l'acqua, ogni tratto fino alla sua fine (`rl_run`). | |
| `rl_run` | `rl_draw` | Un tratto di un motivo dalla fine del precedente al clock A (`rl_dots`: il suo punto): il primo byte con maschera (`rl_mask`, `rl_mask2`), i byte interi in mezzo con un salto in un riempimento srotolato (`.fill`, 2 byte di codice per byte), i punti dell'ultimo tenuti per il tratto seguente. | |
| `cl_line` | `render_line` | Il codice della riga nel prossimo posto dell'anello (dall'inizio, dove il più lungo non ci starebbe), il suo posto in `ln_lo` / `ln_hi` secondo il numero. Da destra: la parola in DE: `PUSH DE`; $FFFF: `PUSH BC`; altrimenti `LD DE,nn` / `PUSH DE`; poi `LD HL` con il codice della riga prima, `JP (IY)`. | 3 500 per riga |
| `row_addr` | il pannello, `pp_make` | Il primo byte del fiume della riga B nello schermo A. | |
| `pic_start` | `main_frame` | Tutta nera (`pc_black`: i due fotogrammi del reset, i colori spenti) o no; `pc_code` il codice della riga della seconda riga di schermo (`ln_lo` a `rd_top + 1`, o `black_code`); `PIC_READY`. | |
| `pic_sort` | `main_frame`, prima dell'attesa | Le voci degli sprite accese, per prima riga (inserimento, stabile), in `sd_order`, poi $FF; le loro righe in `sd_rows` (32 più avanti), quante a `sd_order + 31` (per l'attesa). | 2 700 |
| `pic_draw` | `main_frame` | Banco 3; la riga in alto nera; BC $FFFF; lo stack tenuto; `JP pp_rows` (il blocco della riga 1); a `pp_end` lo stack indietro, `spr_draw`, banco 0. La prima immagine imposta gli attributi dello schermo A (`screen_attrs`). Nessuno sprite sopra un'immagine tutta nera; dopo di essa un ciclo fino a oltre un fotogramma (`PIC_BLACK_PAD`), così supera anch'essa l'INT successivo. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: una riga nera. | |
| `char_put` | `pn_char` | Il carattere della posizione A del pannello, glifo L: i 12 punti delle sue righe (`pn_wfont`, banco 6 inserito) al suo byte nello schermo A (uno dispari dalla metà di un byte), 8 righe. | |
| `needle_put` | `pn_frame` | La lancetta del carburante (3 punti, 10 righe) al clock A in OR. | |
| `screen_attrs` | `pic_draw` | Gli attributi: le colonne del fiume e del pannello carta bianca, inchiostro nero, il resto nero. | |

Qui ci sono anche i posti delle immagini degli sprite (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`,
`PL_N`, `SPR_BANK`, `PL_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pl`, `pl_missile`) e
quello di `sd_list`.

## render_init.asm: il lavoro dell'avvio, e spr_draw

| routine | chiamata | cosa e come |
|---|---|---|
| `screens_init` | `start` | La bitmap dello schermo A azzerata (i suoi attributi neri fino alla prima immagine). |
| `shapes_make` | `start` | Banco 7 inserito. Le tabelle: `S1_EVEN`, `S1_ODD` (gli 8 punti di un byte come 12, secondo la parità del primo clock), `D3` (ogni punto 3). Le righe degli oggetti segnate in `sm_map1/2/4` per tipo (i loro tipi, in entrambi i versi, e quelli delle esplosioni); `.map` dà a ogni riga segnata il suo j e la fa: `.s1` (`.single`: entrambe le parità, 8 spostamenti: `o1 + 3 j` in 16 blocchi da `O1_N` × 3), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`: i due byte di `ov_exp2`, D3 di ciascuno), ciascuna tramite `.moved` (i byte, poi 7 volte un punto più a destra). Banco 6 inserito: `pl_make`, il missile (`pl_missile`, 8 × 4 byte), la riga del proiettile (`bl_tab`, `.bl8`). |
| `stretch` | `shapes_make` | Gli 8 punti di un byte, ciascuno largo quanto dice una lista, in 24 bit. |
| `pl_make` | `shapes_make` | I 10 fotogrammi dell'aereo, gli 8 del carro e i 7 del proiettile del carro (i puntatori di forma della cartuccia): le righe di ogni fotogramma dalla prima non vuota all'ultima spostate in `pl` (una dopo l'altra, k da 0, `.single`); in `pl_trim` il k della prima, le righe vuote sopra, le righe. |
| `pp_make` | `start` | `pp_rows`: le righe 1-159, 8 byte ciascuna: `LD SP` con la fine della riga nello schermo A, `LD IY` con il blocco seguente (dell'ultimo `pp_end`), `JP (HL)`. |
| `rl_masks` | `start` | `rl_dots` (il punto di un clock), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | I 64 caratteri del pannello (`pn_font`) larghi 12 punti in `pn_wfont` (banco 6). |
| `spr_install` | `start` | `spr_draw` a $9E00 (dopo le tabelle dell'avvio). |
| `spr_draw` | `pic_draw` | Per ogni voce in `sd_order`: l'indirizzo della sua riga nello schermo A calcolato sul posto; i suoi campi (`spr_tab`, una pagina); l'immagine di un oggetto: banco 7, `.place` (il j della sua mappa, poi `o1 + 3 j` per parità e spostamento, `o2 + 4 j`, `o4 + 7 j` per spostamento: le tabelle `.t1`, `.t2`, `.t4`); quella di un giocatore: banco 6, l'immagine dalla sua voce. Poi secondo la larghezza: `.w3` (3 byte in OR), `.x3` (3 in XOR), `.w4`, `.w7`, `.b1` (il proiettile: i suoi 3 byte dalla voce, a ogni riga); una riga più giù (`SD_ROW`). |

## sprites.asm: le voci degli sprite

Una voce (8 byte, `SE_*`): la sua prima riga sul fiume ($FF: spenta), le righe, il byte, lo
spostamento (0-7), quello del proiettile, la larghezza (3, 4, 7; 1: singolo in XOR; 2: il
proiettile), l'immagine (di un oggetto: la sua riga e dimensione; di un giocatore: l'indirizzo nel
banco 6). `SPR_N` = 16: 11 slot, 5 giocatori.

| routine | chiamata | cosa e come |
|---|---|---|
| `obj_off` | `display` | Nel fotogramma dell'immagine: le voci degli slot spente. |
| `ds_obj` | `display`, per oggetto | La sua voce: la riga (`ds_rowp`), la mappa della sua dimensione (0, 1, 2), la larghezza (3, 4, 7), `sp_set`; quella di un jet in XOR (`sp_xor`). |
| `spr_players` | `display_done` | Le voci dei giocatori: l'aereo (il suo fotogramma secondo `pl_trim`), il proiettile (8 righe; la sua riga da `bl_tab` nella voce), il carro (XOR), il missile dell'elicottero, il proiettile del carro. |
| `sp_set` | `ds_obj`, `spr_players` | Il punto dello schermo (quello del fiume: 8 + k + (k + 1) / 2, k = X − 48), il suo byte e spostamento; la parità di un singolo (+4); le righe sopra il fiume tolte, nessuna oltre; l'immagine di un giocatore: `pl + (8 p + s) PL_N 3 + 3 k`; quella del missile `pl_missile + 4 s`. |

## panel_pn.asm: il pannello, le decorazioni

| routine | chiamata | cosa e come |
|---|---|---|
| `pn_init` | `start` | Il set di caratteri del pannello come il gioco lo costruisce a $0800 (il font dell'OS e i simboli della cartuccia) in `pn_font`; tutto il pannello da disegnare. |
| `pn_frame` | `gf_c` | Le posizioni cambiate (`pf_dirty`), o tutte 10 per fotogramma (`pn_rest`); la lancetta dov'è ora il carburante. |
| `pn_char` | `pn_frame` | Il codice del carattere di una posizione al suo glifo, `char_put`. |
| `pn_deco` | `dl_deco` | La riga di una decorazione sulla riga in costruzione (il suo byte, la larghezza, la bitmap) per `rl_make`. |
| `pd_init` | `start` | Per byte dei 4 clock di una decorazione: le maschere del nero, della riva e del bordo dei suoi 6 punti (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: i registri dell'AY per `ay_tones.asm` (un chip: l'1 di POKEY su A, il 3 su C, il 2
  e il 4 su B, il 2 prima del 4); `ay_out` (i 10 registri usati), `ay_off`; `ay_fpal`, la tabella
  dei toni.
- `load_rom.asm`: la cartuccia tramite TR-DOS (#3D13): unità A, poi B; il catalogo letto al posto
  della RAM dell'Atari, RIVERRAI.D (qualunque maiuscolo/minuscolo) trovato e letto a $A000; un
  errore di disco torna tramite `lr_derr` (la via di TR-DOS al BASIC intercettata: `lr_hook`);
  senza, `lr_msg` e un tasto.
- `unpack.asm`: il decompressore di RIVERRAI.C (copiato a $6000) e i flussi compressi da
  `lz_pack.lua` durante l'assemblaggio: il banco 0, poi il programma.

## Gli strumenti (`src/pentagon/tools/`)

- `pncheck.cpp`: esegue la build di test (`-DTEST`) sul core Pentagon di Xpeccy+ accanto al port
  in C++: lo stato del gioco, il generatore del fiume e il pannello dopo ogni fotogramma; il codice
  di ogni riga del fiume decodificato e confrontato con la riga da cui è fatto, le righe di ogni
  immagine con le loro righe; l'anello non prende mai una riga che un'immagine usa ancora. Le sue
  opzioni sono nell'intestazione del file.
- `mktrd.py`: il disco (TRD o SCL) con RIVERRAI.B, RIVERRAI.C e, con una ROM, RIVERRAI.D.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` per routine (`symmap.py`: l'indirizzo e il
  banco a $C000 al nome di una routine).
- `beam.py`: le immagini di `PNBEAM` rispetto al raggio: la finestra di ciascuna e la sua partenza.
