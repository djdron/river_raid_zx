# Il sorgente assembly del port per TS-Conf, file per file

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | Italiano | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Per programmatori Z80 che vogliono leggere il codice del port per TS-Conf o renderlo più veloce. Il gioco stesso (la logica, il generatore del fiume, il posizionamento degli oggetti e le collisioni, il driver audio) è il codice che i due port condividono in `src/`; [../CODE.it.md](../CODE.it.md) descrive quelle routine, e questo documento dice solo cosa differisce qui. Ciò che è proprio di TS-Conf, in `src/tsconf/` (l'immagine, il colore della riva per riga, gli sprite, il pannello, il suono su una General Sound o un Covox, l'avvio da una scheda SD), è descritto qui routine per routine, con quanto costa. La panoramica è in [README.it.md](README.it.md).

## Le due macchine a confronto

Lo stesso gioco, due modi di mostrarlo. Cosa differisce, e dove si vede nel codice:

| | ZX Spectrum Next | TS-Conf (ZX Evolution) |
|---|---|---|
| Processore | Z80N a 28 MHz (3,5 / 7 / 14 / 28), interrupt spenti: il fotogramma interrogando la riga raster | Z80 a 14 MHz (3,5 / 7 / 14), cache accesa; l'interrupt del fotogramma, IM 2, spostato giù per il fotogramma da un evento all'altro |
| Istruzioni Z80N | `nextreg`, `mul`, `outinb`… | nessuna: un registro è `ld bc,porta / out (c),a`; `mul` non serve |
| Memoria | slot da 8K (MMU, NR $50–$57) | finestre da 16K (PAGE0–PAGE3); la finestra 0 è RAM scrivibile (MEMCONFIG), quindi la RAM dell'Atari sta a $0000 |
| Il fiume | Layer 2, 320×256, 8 bit, per colonne: una riga sono 320 scritture giù per le colonne, 10 pagine a turno | 16 colori, 320×240, una riga dell'immagine di 256 byte (2 punti per byte): una riga sono 160 byte lungo la riga, una pagina, riempiti per lo più dal DMA |
| Scorrimento | NR $17, un anello di 256 righe | GYOFFS, un anello di 512 righe (`scroll` 9 bit) |
| Il colore della riva per riga | le voci 1 e 4–10 del Layer 2, impostate una volta; i punti della riva di una riga con la voce del suo colore (`line_bank`) | le voci 1 e 9–15 di una palette (PALSEL 0, CRAM), impostate una volta; i punti della riva di una riga con la voce del suo colore (`line_bank`) |
| Sprite | 128 pattern di 16×16, 4 o 8 bit, scala ×2 ×4; un oggetto è uno sprite ogni 16 righe, una decorazione 6 sprite; i posti della lista fissi | una sola memoria di immagini 512×512 a 4 bit (SGPAGE), qualsiasi dimensione fino a 64×64, niente scala: ogni immagine tenuta larga 16, 32 e 64 punti; un oggetto è uno sprite, una decorazione due; le voci dello SFILE fisse |
| Colori | NR $41 ecc., 9 bit | la CRAM attraverso la finestra FM a $E000 (`CRAM_SHADOW`): i colori e la lista degli sprite (SFILE) a $E200 sono semplici scritture in memoria |
| Il pannello e la scritta scorrevole | la tilemap sopra tutto, il suo scorrimento Y e X dal Copper; la scritta scorrevole un anello di tile + uno sprite alla giuntura | il livello di tile 1: i caratteri come tile disegnati una volta (un carattere due tile), il gioco scrive solo la mappa; la sua Y non cambia mai (T1YOFFS 6), la sua X quella del pannello, dalla riga della scritta quella della scritta (T1XOFFS dall'interrupt del fotogramma); la scritta un anello di 32 caratteri sui 512 punti della mappa; il livello di tile 0 il grigio sotto i caratteri e il nero sopra e sotto il fiume |
| Suono | i rumori del POKEY in un anello, lo zxnDMA al DAC (`pokey_frame` sulla CPU principale subito dopo `apply`, ~22 000–34 000 dei suoi cicli a 28 MHz a fotogramma); toni puri su 3 AY | toni puri su 2 AY (lo stesso codice, `src/ay_tones.asm`); il resto sullo Z80 di una General Sound (`src/tsconf/gs/`): la CPU principale manda 8 byte a fotogramma (~5 000 con il driver e gli AY). Senza scheda, sul Covox: la CPU principale esegue `pokey_frame` in un anello, l'INT di riga lo manda alla porta $FB (~48 000 cicli a fotogramma l'INT; l'anello lo riempie il DMA). |
| La cartuccia | esxDOS: River_Raid.rom dalla cartella del programma | codice proprio per SD e FAT16/FAT32: la scheda viene perlustrata (Wild Commander non dà una cartella) |
| TV | 50 o 60 Hz (CAPS + 1) | solo 50 Hz: il fotogramma della scheda |
| Pulire l'immagine | PUSH, due pagine del Layer 2 a fotogramma | il riempimento del DMA, metà immagine a fotogramma |
| Strumenti | `nxcheck` (core del Next), `NXHISTALL` + `tools/prof.py` | `tscheck` (core TSConf), `TSHISTALL` + `src/next/tools/prof.py` |

## I numeri

I tempi sono tick del core TSConf a 14 MHz (il clock della CPU), un fotogramma ne ha ~286 800.
Dall'istogramma di tscheck (`TSHISTALL=file`, poi `python3 src/next/tools/prof.py build/test.sym file
60`, diviso per i fotogrammi), sulla build della verifica (`-DTEST`: il codice del gioco; la
memoria dello schermo non c'è in nessuna delle due). Con un General Sound, così i rumori non
costano nulla alla CPU principale. Due esecuzioni:

- **A**: bot 1, 3 000 fotogrammi dall'inizio: il lavoro ~35 900 a fotogramma in media, ~54 500
  al massimo;
- **B**: `-stress` dal ponte 80, 6 000 fotogrammi (`TSBRIDGE=80 TSGHOST=1 NXGAME=1 … -bot 1
  -stress`: tutti gli slot occupati, piena velocità, fuoco continuo): ~58 800 in media, ~77 900
  al massimo.

Il lavoro va dall'inizio di `apply` (dopo `wait_frame`) a `frame_done`: tutto tranne l'attesa dell'INT del fotogramma. Le parti sotto vengono dall'istogramma, che conta ogni istruzione: anche `apply` e gli INT.

Per parti (A / B):

| parte | A | B |
|---|---|---|
| il display: posizionamento degli oggetti e collisioni, gli sprite degli oggetti (`display`, `ds_*`, `dh_*`, `hit_*`, `obj_off`) | 15 000 | 29 400 |
| nuove righe del fiume (`river_gen`, `render_line`, `line_done`, `push_line`) | 4 200 | 9 800 |
| gli altri sprite (`build_sprites`, `pl_*`, `deco_*`, `sfile_put`) | 2 600 | 3 400 |
| `apply`, il pannello e gli interrupt (`apply`, `panel_frame`, `panel_draw`, `irq`, la stampa del pannello) | 5 100 | 5 200 |
| suono (`sound_driver`, `snd_*`, `gs_*`, `ay_*`) | 4 900 | 5 200 |
| la logica del gioco e il resto (`move_objects`, `main_loop`, `random_step`, `vbi`, …) | 5 600 | 7 200 |

Le routine più costose (A / B):

| routine | A | B | file |
|---|---|---|---|
| `display` (codice proprio) | 4 400 | 8 600 | display_simple |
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
| `apply` (codice proprio) | 1 000 | 1 000 | river_raid |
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

A 7 MHz (`TSSPEED=1`, ~143 400 tick a fotogramma) il lavoro è le stesse istruzioni: `-stress`
dal ponte 80 ~47 600 in media, ~66 400 al massimo, nessuno in ritardo; a 3,5 MHz (`TSSPEED=0`,
~71 700 a fotogramma) bot 1 ~28 000 / ~43 100 e `-stress` dall'inizio ~27 200 / ~42 500,
nessuno di 3 000 in ritardo; `-stress` dal ponte 80 ~47 200 / ~65 800 su 6 000 fotogrammi,
anche lì nessuno in ritardo.

(`prof.py` prende il nome di una routine dall'etichetta globale più vicina sotto l'indirizzo. Gli
indirizzi sotto $4000 sono il lavoro dell'avvio in INIT_PAGE: lasciarli fuori.)

## La memoria mentre il codice gira

Finestre da 16K e le pagine al loro interno (le pagine da 16K della scheda):

| finestra | indirizzo | normalmente | rimappata da |
|---|---|---|---|
| 0 | $0000–$3FFF | 1 (`ATARI_PAGE`): la RAM dell'Atari agli indirizzi dell'originale | all'avvio: 3 (`INIT_PAGE`: lì girano `sprite_pics.asm`, `gs_load.asm`, `load_rom.asm`) |
| 1 | $4000–$7FFF | 5 (`WORK_PAGE`): $4000 libero (`SPANS`: il buffer dei settori di load_rom all'avvio), buffer da $6000 (`ov_exp2/4`, `eg_*`, `bg_*`, `edge_lo/hi`, `edge2_*`, `rnd_tab`), il font dell'OS a $7D00 | `render_line`: una pagina dell'immagine del fiume (32–47); `panel_draw`: la mappa dei tile (7); all'avvio anche i tile (8) e le immagini degli sprite (24–31); sempre rimessa a 5 |
| 2 | $8000–$BFFF | 2 (`CODE_PAGE`): codice fino a ~$9C35, la cartuccia a $A000 | — |
| 3 | $C000–$FFFF | 6 (`HIGH_PAGE`): codice fino a ~$DFF5, poi a $E000 la finestra FM (`CRAM_SHADOW`: CRAM $E000–$E1FF, lo SFILE $E200–$E3FF; le scritture vanno anche nella RAM sotto), tabelle e variabili fino a ~$F59A, poi `spans.asm` (sotto $E000 non c'è più posto per il codice), lo stack, i vettori IM 2 a $FE00 | — |

Le immagini: il fiume dalla pagina 32 (`VID_PAGE`, 16 pagine: 512 righe di 512 byte, di ognuna
320 punti visibili), la mappa dei tile (entrambi i livelli) nella pagina 7, i punti dei tile
(quelli del livello 0 e i caratteri del pannello) dalla pagina 8, i 512×512 punti degli sprite
nelle pagine 24–31 (`SGPAGE`), i quozienti di `pk_channel` sul Covox nelle pagine 48–79 (`DIV_PAGE`). Il codice di INIT_PAGE finisce a ~$0D68, i buffer della pagina
di lavoro a $7600. La finestra FM è accesa per sempre: nient'altro può usare $E000–$E3FF, e
$E400–$E4FF sono i suoi registri (`palette_lo` è lì, solo letta).

## Il fotogramma

`main_frame` (river_raid.asm), a ogni fotogramma:

1. Un'istantanea di ciò che mostra l'immagine di questo fotogramma (`scroll`, i colori del bordo e dell'acqua, il giocatore), `read_input`.
2. Normalmente: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Durante un reset (`busy`): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` nell'ultimo) → `vbi`.
3. `wait_frame`: HALT finché non è arrivato l'interrupt del fotogramma (`frame_flag`), a `FRAME_LINE`, sotto il pannello.
4. `apply`: tutto ciò che è stato costruito diventa attivo (lo scorrimento, il suono, i colori,
   lo SFILE e l'evento dell'interrupt per il fotogramma che viene).
5. `panel_draw`: i caratteri del pannello che sono cambiati e quelli nuovi della scritta
   scorrevole, nella mappa del livello di tile 1, subito dopo `apply`: la mappa è quella mostrata e
   l'INT del fotogramma arriva proprio sopra il pannello, quindi vanno scritti prima che ci arrivi
   il pennello elettronico (a 3,5 MHz i campioni del Covox, fatti prima, lo lasciavano passare).
6. `snd_frame`: il suono del fotogramma ora mostrato, come il `pokey_frame` del Next subito dopo il suo `apply`: i toni degli AY mandati fuori subito; sul Covox anche i suoi campioni (`cvx_frame`); una scheda fa i suoi quando `apply` le manda i registri.

Mentre l'immagine viene disegnata l'interrupt arriva due volte, agli eventi della lista che
`apply` ha armato (`ev_panel`): EV_T1X alla riga della scritta (la X del livello di tile 1,
T1XOFFS), poi quello del fotogramma (EV_END) sotto il pannello. Ognuno arriva al bordo destro
della riga prima (HSINT = 208), e T1XOFFS è preso dalla riga dopo la successiva, così la
scritta è al suo posto a ogni velocità della CPU e ovunque sia il lavoro. Il pannello non ha
bisogno di altri interrupt: la Y del livello di tile 1 non cambia mai e la sua X dalla cima del
fotogramma è quella del pannello (`river_regs`). Nemmeno i colori della riva: i punti di ogni
riga sono nella voce del loro colore dell'unica palette.

### Suono e INT nel fotogramma

L'ordine comune del fotogramma è in «L'ordine nel fotogramma» in [../CODE.it.md](../CODE.it.md). Il proprio di TS-Conf:

- Per tutto il tempo, sopra il codice del fotogramma, arriva l'INT agli eventi: la scritta scorrevole (EV_T1X), poi quello del fotogramma (EV_END) sotto il pannello. Sul Covox anche `line_int`: ~320 volte a fotogramma suona il campione successivo dall'anello (spento a 3,5 MHz).
- `apply`, subito dopo `wait_frame`: `river_regs` (scorrimento e colori del fotogramma), `panel_frame` (numeri del pannello, scritta scorrevole), `sfile_put` (gli sprite nello SFILE via DMA); con il General Sound anche `snd_out` (i registri della scheda).
- `panel_draw`: i caratteri cambiati nella mappa mostrata, prima che ci arrivi il raggio.
- `snd_frame`. Sul General Sound solo i toni AY. Sul Covox `cvx_frame` → `pokey_frame`: i canali POKEY (`pk_channel`, poi `pk_noise` o `pk_g4`) mettono i salti nell'anello; il DMA azzera un pezzo dell'anello mentre si calcolano i toni AY (`ay_frame`); `snd_sum` trasforma i salti in livelli.

---

## I file comuni (`src/`)

Il codice del gioco, un solo file per le due macchine; ciò che differisce è sotto `ifdef NEXTBUILD` (il Next) o `ifndef NEXTBUILD`:

- `river_gen.asm`, `panel.asm`, `display.asm`, `display_simple.asm`, `display_hits.asm`, `dh_pf.asm`, `spans.asm`, `vars.inc`, `font.inc`, `random.inc`, `poly.inc`: uguali per entrambe.
- `game.asm`: `tm_colour` qui scrive BORDER (una voce di CRAM: `TM_*` sono le voci libere del gruppo 11 da 2, i loro colori li imposta `tm_cram`), e `TM_COLOUR` lo chiama solo mentre T è acceso; `push_line` muove `scroll` in un anello di 512 righe (9 bit) e disegna nella riga dell'immagine `scroll + RIVER_TOP`.
- `play.asm`: `clear_layer2_page` ogni macchina ha il suo (qui in river_raid.asm, il DMA); `read_input` qui senza CAPS + 1 (niente 60 Hz), CAPS + 2 (suono spento), il secondo Kempston e il pad Mega Drive; il suo CAPS + 3 passa a turno tre velocità (14, 7, 3,5 MHz), anche sul Covox (`cpu_spd`: a 3,5 `cvx_frame` non fa campioni, tutto il suono sul primo AY).
- `sound.asm`: qui solo `sound_driver` e `sound_random`; il `pokey_frame` del Next e il DMA sono sotto `ifdef NEXTBUILD`.
- `sound_pulses.asm`, `sound_handlers.asm`, `pokey_ring.asm`: i campioni di POKEY su un altro processore: il programma della General Sound (`src/tsconf/gs/gs_pokey.asm`, `-DGSBUILD`) e il suono sul Covox (`sound_covox.asm`) includono entrambi `pokey_ring.asm`; niente `mul` (somme), e il puntatore del contatore a 17 bit ricomincia a $C0 sulla scheda (i suoi 16K a $C000), a $0000 altrove.
- `display_objs.asm`, `render.asm`, `sprites.asm`, `load_rom.asm`, `unpack.asm`, `river_raid.asm`: ogni macchina ha i suoi (qui in `src/tsconf/`, sotto), con i nomi del Next dove fanno lo stesso lavoro; `ds_obj` scrive l'unica voce SFILE del suo slot (`spr_obj`) da `obj_pic` (quello del Next i due sprite dello slot).
- `vars_shared.asm`, `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm`, `lr_msg.asm`, `dh_tables.asm`, `game_frame.asm`, `pics.asm`, `vars_pics.asm`, `pl_sprites.asm`, `line_bank.asm`, `char_sets.asm`, `ds_obj.inc`, `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc`: ciò che Next e TS-Conf (in parte anche il Pentagon) facevano allo stesso modo, un file per cosa, qui in una pagina qualsiasi con posto ([../CODE.it.md](../CODE.it.md), *Il codice macchina che i port condividono*).

Le routine comuni sono descritte in [../CODE.it.md](../CODE.it.md); i loro costi qui sono nella tabella sopra.

## river_raid.asm: il fotogramma, l'avvio, l'interrupt, i colori

Il file principale: le porte della scheda, la memoria, le pagine, gli `include`, il fotogramma,
l'interrupt, `apply`, le palette del fiume, variabili e buffer.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `start` | al caricamento | 14 MHz e la cache (SYSCONFIG $06), finestra 0 RAM (MEMCONFIG $0E), le pagine, `screen_black`, `load_rom` (build SPG), `init_tables`, `init_video`, le immagini degli sprite (`obj_pics`, `pl_pics`, `panel_pics`, `deco_pics`), `gs_load`, poi la RAM dell'Atari nella finestra 0, `panel_init`, `ay_off`, `ay_tables`, il seme di RANDOM, IM 2 (vettori a $FE00), `restart`. | una volta |
| `restart` | `start` | `tv_setup`, l'immagine cancellata (entrambe le metà col DMA, attese), l'interrupt del fotogramma a `FRAME_LINE`, `deco_clear`, `start_attract`, il pannello disegnato tutto, cade in `main_frame`. | una volta |
| `main_frame` | ogni fotogramma | Vedi *Il fotogramma*. | 630 / 630 |
| `wait_frame` | `main_frame` | HALT fino al prossimo INT del fotogramma (`frame_flag` prima azzerato: uno arrivato durante il lavoro è troppo tardi per `apply`; uno appena prima dell'HALT lo rimanda al test, `irq.frame`): inattività, non lavoro. | — |
| `irq` | l'interrupt | L'evento a `ev_ptr`: EV_T1X T1XOFFS (la X della scritta); quello del fotogramma (EV_END) `frame_flag`. All'evento del fotogramma rimette anche i registri e gli eventi di apply (`river_regs`, `ap_pal`, `ev_go` da `ap_list`): un fotogramma in ritardo mostra di nuovo l'ultimo. Il record di ogni evento contiene la riga VSINT del successivo. EV_T1X scrive prima la sua porta (agganciata per la riga dopo la successiva: a 3,5 MHz giusto in tempo), poi VSINT, EI prima dei pop. A 3,5 MHz (una riga 224 tick) niente si perde né arriva tardi. Due a fotogramma. | 800 / 800 |
| `vsint_set` | `irq`, `apply`, `restart` | VSINT = HL (9 bit). | 140 / 140 |
| `apply` | dopo `wait_frame` | GYOFFS = `show_scroll` e la X del livello di tile 1 quella del pannello (`river_regs`); `snd_out` (il fotogramma della scheda); `panel_frame` (la X della scritta in `ev_panel`); i colori del colpo e dell'aereo in CRAM; `sfile_put`; PALSEL `PAL_RIVER` con il bordo e l'acqua di questo fotogramma nelle sue voci 2 e 3 (e quelle delle decorazioni, `DECO_PAL`), oppure `PAL_BLACK` mentre l'immagine viene cancellata dopo un reset (dal suo secondo fotogramma) o i colori sono spenti (`show_bank` 0); l'interrupt armato al primo evento di `ev_panel` (DI attorno). | 1 000 / 1 000 |
| `sfile_put` | `apply` | Le voci dello SFILE sono sempre le stesse (`spr_list`, vedi *sprites.asm*); il DMA le copia tutte (DMACTRL $85, da RAM allo SFILE, una raffica; la CPU lo programma soltanto). Mentre il DMA è occupato (la cancellazione di un reset) la CPU le copia attraverso la finestra FM a $E200. | 300 / 300 |
| `clear_layer2_page` | `main_frame` durante `busy`, `restart` | Metà dell'immagine del fiume (256 righe × 160 byte, 4 pagine) a fotogramma con il riempimento del DMA (DMACTRL $14, 80 parole × 256 righe da `dma_zero`); niente nel primo fotogramma del reset (`l2_wait`); niente mentre il DMA è occupato. Il processore lo programma soltanto (~150 cicli). | |
| `dma_wait` | `restart`, `init_video` | Finché il DMA non è libero (DMACTRL bit 7). | |
| `init_tables` | `start` | Come quelle del Next (`ov_exp2/4`, `edge_lo/hi`, `edge2_*`, `dh_init`). | una volta |
| `init_video` | `start` | La modalità del fiume (VPAGE 32, VCONFIG $81, PALSEL 0); la mappa dei tile (pagina 7: le righe del livello 0 0–23 tile 1 nero, 184 tile 3 una linea nera sopra il grigio, 185–223 tile 2 grigio, 224–239 nero, le righe del fiume nessuno) e i punti dei suoi tile (pagina 8); T1YOFFS 6, T1XOFFS quello del pannello; i 128K degli sprite cancellati dal DMA; TSCONFIG $E0 (livelli di tile 0 e 1 e gli sprite accesi); la finestra FM accesa per sempre, CRAM e SFILE azzerati; `bank_init`; il colore del carro; HSINT, solo l'interrupt del fotogramma (INTMASK 1). | una volta |
| `screen_black` | per prima in `start` | TSCONFIG 0, BORDER 0, tutto il 1K di CRAM e SFILE azzerato attraverso la finestra FM: nero, qualunque modalità abbia lasciato Wild Commander (il suo schermo ZX nella pagina 5 è dove vanno i buffer dell'avvio). | una volta |
| `tv_setup` | `restart` | Solo PAL: `init_line_tables`, le colonne PAL di RANDOM, `rnd_tables`. | |
| `test_ghost` | build di prova | TSGHOST di tscheck, come sul Next. | |


## render.asm: una riga nell'immagine

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Prima `line_bank`. I clock di colore 20–179 della riga nella riga dell'immagine HL (0–511): pagina `VID_PAGE` + riga / 64 nella finestra 1, la riga a $4000 + (riga & 63) × 256. Dai numeri della riga (`eg_*`, `bg_*` a `span_top`, come li ha scritti `draw_line`, copiati in `rl_n`): tutta la riga col valore della riva (la voce del suo colore; su una riga che lampeggia quella del bordo), poi sopra i varchi dell'acqua, entrambi col riempimento del DMA (DMACTRL $04 da `rl_word`, a parole: un byte in più per lato finisce sotto un bordo); poi con la CPU i bordi (4 punti per lato di ogni varco d'acqua) e l'interno di un'isola piccola. Le decorazioni sono sprite. Se il DMA è occupato (la cancellazione di un reset, lo SFILE) prima aspetta. Alla fine rimette WORK_PAGE. | 1 600 / 3 800 |
| `line_bank` | `render_line` | Il `lineBankColour` del port C++, calcolato solo quando può cambiare: oltre la strada di un ponte (`road_row` $7F) niente; sulla prima riga dopo (`road_row` $7E) il nuovo verde (`bank_colour`) una volta; su una riga della strada il suo colore dalla tabella a $B4E5; prima della strada (`road_row` negativo) `bank_colour`. Un colore diverso da quello della riga prima (`rl_colour`): la sua voce (1 o 9–15, dal suo posto in `bank_cols`) in entrambi i nibble in `rl_sub`. `road_row` è messo a $FF quando il ponte è piazzato (`place_object`) o rimesso (`restore_checkpoint`: $4A + altezza − $5E) e spostato di una riga in `scroll_objects` fino all'altezza del ponte. | 50 / 90 |
| `bank_init` | `init_video` | I colori della riva, ciascuno una volta: $D2, $D6, poi quelli delle 20 righe della strada (`bank_cols`, `bank_n`, al massimo 8); le loro voci CRAM nel gruppo 0: 1, poi 9–15 (`cram_set`). | una volta |

## sprites.asm: gli sprite del fiume

Gli sprite del TS-Conf non hanno scala, quindi ogni immagine è tenuta larga 16, 32 e 64 punti
(un pixel Atari sono 2 punti; un player 8 pixel a dimensione ×1, ×2, ×4). Un oggetto è un unico
sprite fino a 24 righe (il Next ne fa due per slot). Palette: oggetti 14 e 15 (`OBJ_PAL_A`,
`OBJ_PAL_B`, i colori delle righe ai posti 1–15), colpo e missile 8, carro 9, aereo e
proiettile 10, decorazioni 13 (`DECO_PAL`: 1 nero, 2 il bordo, 3 l'acqua). Le voci dello SFILE
(6 byte ciascuna: Y con YS e ACT, X con XS e i bit di specchiatura, il tile e la palette) sono
sempre le stesse, in `spr_list`: le decorazioni (`spr_deco`, due ciascuna, `DECO_MAX` 6), gli
oggetti per slot (`spr_obj`, scritte da `ds_obj`), l'aereo, il suo proiettile, il carro, il
missile dell'elicottero e il colpo (`spr_pl`), una voce finale, poi la lancetta e il logo del
pannello (`spr_s1`); una nascosta ha ACT spento. `apply` le copia tutte.
10. Le voci (6 byte ciascuna, il formato dello SFILE: Y con YS e ACT, X con XS e i bit di
specchiatura, il tile e la palette) vanno in `spr_list`; le copia `apply`.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | `deco_frame`; le voci dei player spente, poi l'aereo, il suo proiettile, il carro, il missile dell'elicottero, il colpo (l'ordine in cui li disegna `drawRiver`) tramite `pl_pattern` + `pl_sprite`. Durante un reset niente: le voci restano com'erano. | 900 / 1 000 |
| `obj_off` | `display` (al suo inizio) | ACT delle voci degli oggetti spento (`ds_obj` accende quelle disegnate). | 400 / 400 |
| `deco_add` | `dl_deco` (la prima riga di una decorazione) | Le due voci seguenti (quelle della più vecchia, quando tutte e 6 sono occupate) diventano quelle della nuova decorazione: le sue immagini da `deco_pic` per la larghezza (64 punti, poi il resto; la seconda spenta se non c'è), X dal suo byte, Y il posto della sua riga più alta sopra la riga, meno lo scorrimento che l'ultimo fotogramma ha mostrato. | ~20 |
| `deco_frame` | `build_sprites` | La Y di ogni decorazione avanti delle righe di cui il fiume si è mosso dall'ultimo fotogramma (`deco_scroll`, 9 bit: sopra il fiume stanno sotto il livello di tile 0), entrambe le voci; la più vecchia tolta quando è tutta sotto il fiume (Y da 184). | 600 / 800 |
| `deco_clear` | `restart`, la fine di un reset | Nessuna decorazione (sparite con l'immagine). | |
| `pl_pattern`, `pl_sprite` | `build_sprites` | L'immagine del fotogramma dalla sua tabella ($FF: nessuna); uno sprite largo 16 punti alla riga D (nessuno sotto il fiume), posizione E, palette C. | ~100 per sprite |
| `cram_set` | l'avvio, `init_video` | Voce CRAM A × 16 + B = colore Atari E (`palette_lo`). | |

## sprite_pics.asm (INIT_PAGE, all'avvio): le immagini degli sprite

Nella memoria delle immagini di 512×512 punti (SGPAGE, 4 bit per punto, una riga 256 byte)
attraverso la finestra 1; i tile di un'immagine sono 8×8, numerati (riga / 8) × 64 + x / 8.

| routine | chiamata | cosa e come |
|---|---|---|
| `gfx_alloc` | `pic_set`, `pl_pics`, `panel_pics`, `deco_pics` | Un posto per un'immagine larga BC punti, alta A righe (un multiplo di 8): lungo le righe finché ci sta, poi le righe seguenti (`gfx_cx`, `gfx_cy`, `gfx_rh`). |
| `gfx_tile` | | Il numero di tile di un punto. |
| `gfx_row` | | La riga C di un'immagine: i punti del byte D (bit 7 per primo) nel colore E nelle tre larghezze (2, 4, 8 punti per bit), o solo la prima (B 1). |
| `obj_pics` | `start` | Come `obj_pics` del Next: per i tipi 7–15 i tipi che possono avere (il proprio, quello di `ROM_NEXT_KIND` sotto $0C, quello dell'esplosione), ciascuno anche specchiato, altezza + 1 righe come le disegna la DLI; ogni immagine una volta alle tre larghezze; il valore di un punto il posto del colore della sua riga nella palette 14 o 15 (creato quando nuovo: `cram_set`); `obj_pic` (per tipo + 16 specchiato e tipo d'oggetto: l'immagine, bit 7 la palette) per `ds_obj`. |
| `obj_lookup` | `obj_pics` | Un'immagine già fatta, dal byte di forma della sua riga più alta ($B900 + E) e dal byte di colore ($B700 + D): `obj_head` (per il byte di forma) poi la sua catena in `obj_e`. |
| `pic_set` | `obj_pics` | I tre tile dell'immagine `op_p` (a gfx_x, + 16, + 48) e il suo YS. |
| `pl_pics` | `start` | I 10 fotogrammi dell'aereo, gli 8 del carro, i 7 del colpo (dalle loro tabelle di puntatori nella ROM, come `prepare` li copia), il proiettile e il missile dell'elicottero: larghi 16 punti, colore 1; un'immagine per indirizzo, $FF per un fotogramma vuoto. |
| `panel_pics` | `start` | La lancetta (missile 1: 2 cicli di colore, 10 righe) e il logo: player 3 a 64 punti (dati $FC), player 2 (dati $FF) un ciclo più a sinistra a ogni riga (7 righe in 32 punti). |
| `deco_pics` | `start` | Le immagini delle decorazioni, una volta per ogni larghezza disegnata (3, 4, 5, 6, 8, 10 byte): le loro righe dalle bitmap della ROM, al massimo 64 punti per immagine (10 byte: 64 + 16); un punto della riva nessuno (sotto il colore della riva), dello sfondo 1 (nero), del bordo 2, dell'acqua 3 (`DECO_PAL`); `deco_pic` per la larghezza. |

## panel_ts.asm: il pannello e la scritta scorrevole

I caratteri sono il livello di tile 1: ogni carattere 8×8 due tile (un pixel Atari sono 2
punti), disegnati una volta all'avvio; il gioco scrive solo la mappa, come nella modalità a
caratteri dell'Atari: il codice di un carattere, i suoi bit di colore (7–6) la palette dei tile
(gruppi CRAM 4–7: PF0–PF3 del pannello, la scritta nel gruppo 4). La sua Y non cambia mai
(T1YOFFS 6): la seconda e la terza riga del pannello sono sulla griglia dei tile, per la prima
riga (4 punti più in basso nei suoi tile) e per la scritta (1 più in basso) i tile sono
disegnati altrettanto più in basso, due righe della mappa ciascuna. La sua X dalla cima del
fotogramma è quella del pannello (8), dalla riga della scritta quella della scritta (EV_T1X).
Sotto il livello di tile 0: il grigio sulle righe 185–223, nero sulle altre, che lì nasconde
anche gli sprite del fiume (S0); la lancetta e il logo sono sprite sopra (S1). La scritta
scorrevole è un anello di 32 caratteri sui 512 punti della mappa.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `panel_init` | `start` | I due set di caratteri dell'Atari nella sua RAM dove il gioco li costruisce (A0FB–A143: quello della scritta a $0600, quello del pannello a $0800); i colori (CRAM: i gruppi 4–7 dei caratteri, quello della lancetta, le righe del logo da $B48D, il nero e il grigio dei tile); i tile dei caratteri (`pt_set`: quelli del pannello sulla griglia e 4 punti più in basso, quelli della scritta 1 più in basso); tutto segnato da scrivere al primo fotogramma. | una volta |
| `panel_frame` | `apply` | La X della scritta (`pf_gx` = 16 TEXT_LO + 38 − 2 FINE_SCROLL, 9 bit) per l'evento EV_T1X dell'interrupt; la lancetta (missile 1 a carburante / 8 + $5C) e i due sprite del logo in `spr_s1` (`.spr`). | 1 600 / 1 600 |
| `pf_colours` | `panel_frame` | I colori del pannello in questo fotogramma (`panel_colours`, src/panel_colours.asm): gruppi CRAM 4-6, colore 1: PF0 $1E, PF1 $8E (il grigio del pannello $06 per quello del giocatore mentre lampeggia), PF2 $1E ($8E per il giocatore 2 segnato). | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | pal_switch.asm, nel posto libero della pagina di lavoro prima del font: la palette `pal_sel` da `pal_tables` (la pagina dell'avvio) in `palette_lo` con il DMA (da RAM a RAM, un burst di 256 parole), poi le voci CRAM impostate da essa all'avvio (`.list`: del pannello, del carro; le righe del logo, gli oggetti per `op_bankc`, la riva per `bank_cols`). | una volta |
| `panel_draw` | dopo `apply` | Nella mappa (pagina 7 nella finestra 1): i caratteri che `panel_put` ha elencato (`pf_dirty`, tutti e 60 dopo una copia) tramite `panel_frame.char` (due voci per carattere, due file di esse per la prima riga); la scritta: quando TEXT_LO è avanzato di uno, il suo carattere 24 avanti; quando è saltato, tutti e 25 (`panel_frame.text`: il carattere t nella colonna t mod 32 dell'anello). | 200 / 200 |
| `pt_set` | `panel_init` | 128 tile (i 64 caratteri di un set, ciascuno nella metà sinistra e destra) nella pagina dei tile da una riga di tile, le righe del glifo spostate di C (nessuna fuori da 0–7), i suoi punti accesi nel colore B. | una volta |

## sound.asm, sound_gs.asm, gs_load.asm e src/tsconf/gs/: il suono su una General Sound

Il `pokey_frame` del Next (i suoi campioni, gli impulsi, il contatore a 17 bit) gira sullo Z80
proprio della scheda a 12 MHz; il processore principale invia i registri di POKEY una volta per
fotogramma. I toni puri li suonano gli AY (`sound_ay.asm`), con la scheda o senza.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | Il driver dell'originale (come sul Next). | 840 / 1 000 |
| `snd_frame` | `main_frame`, dopo `apply` e `panel_draw` | `ay_frame` (i toni degli AY; una scheda fa i suoi campioni da sé); sul Covox (`cv_on`) `cvx_frame`. | |
| `snd_out` | `apply` | Con la scheda `gs_send`; altrimenti niente. | |
| `ay_frame` | `snd_frame`, `cvx_frame` | `src/ay_tones.asm` ([../CODE.it.md](../CODE.it.md)): il canale 1 di POKEY l'A del secondo chip, 2 il suo B, 3 il B del primo, 4 il suo C; mandati fuori subito (`ay_done`: `ay_out`). | 600 / 800 |
| `ay_out` | `ay_frame` | `sound_ay.asm`: i 14 registri che usano i quattro canali, da `ay_regs`: del secondo chip 0–3, 7–9, del primo 2–5, 7, 9, 10 (il primo lasciato selezionato). | 1 300 / 1 300 |
| `gs_send` | `snd_out` | Il comando `GS_FRAME` ($A5) alla porta $BB, poi AUDF1–4 e AUDC1–4 a $B3, ciascuno quando la scheda ha letto il precedente (`gs_wait_c`: bit 0 di $BB azzerato; `gs_wait_d`: bit 7). Un timeout (~0,2 s): la scheda viene lasciata (`gs_on` 0), da lì niente suono. Gran parte del suo tempo è attesa della scheda. | 2 400 / 2 400 |
| `gs_load` | `start` (INIT_PAGE) | Comando $F0 (lo stato del firmware): nessuna risposta, nessuna scheda; `GS_READY` ($5A) il programma c'è da un'esecuzione precedente, si prosegue con quello. Altrimenti attraverso il firmware: #12 pagina 2 a $8000, #18 l'indirizzo, #19/#1B i byte del programma (`gs_prog`: `build/gs_pokey.bin` con incbin), #13 un salto a `GS_ORG` ($8400), poi si aspetta `GS_READY` (il programma prima fa le sue tabelle). `gs_on` = 1. | una volta |

Il programma della scheda, `src/tsconf/gs/gs_pokey.asm` (compilato a parte in `build/gs_pokey.bin`; la sua parte di POKEY è `src/pokey_ring.asm`, che sul Covox esegue anche la CPU principale):

| routine | cosa e come |
|---|---|
| `gs_start` | IM 2 (tutti i vettori a `INT_AT` $4141, il gestore copiato lì), le variabili azzerate, $6000–$63FF ogni byte il proprio valore (una lettura a $6000 + 256 (n − 1) + v aggancia v nel DAC n), tutti e quattro i volumi a 63; `poly_make`, `tables_make`, l'anello silenzioso, `GS_READY` in uscita. |
| `main` | Aspetta un comando: $F4 (`GS_RESET`) DI, IM 1, JP 0 (di nuovo il firmware); $F0 (`GS_STATE`) `GS_READY` in risposta; qualsiasi altro gli 8 byte di dati in `pokey_audf`/`pokey_audc`, poi `pokey_frame`. |
| `gs_int` | L'INT della scheda, 37 500 al secondo: un DDA (`DDA_STEP` 108 su 256) prende un campione dall'anello 15 820 volte al secondo e lo mette in tutti e quattro i DAC (`ld a,(hl)` da $6000, $6100, $6200, $6300 + livello): 1 e 2 a sinistra, 3 e 4 a destra, ogni lato la somma dei suoi due. Come il `line_int` del Covox: la frazione del DDA (`.f`) e il posto nell'anello (`.p`, `SND_RP` = `gs_int.p` + 1) sono gli operandi delle sue LD, solo AF e HL; una volta ogni 256 campioni (`.page`) la pagina dopo dell'anello e il permesso (`LEASE_PAGES` oltre gli ultimi registri, poi il suo `jr` spento: silenzio). |
| `poly_make` | I bit del contatore a 17 bit di POKEY in $C000–$FFFF (16K), dalla ricorrenza q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) e dai suoi valori iniziali; il Next li fa allo stesso modo (`poly_make`). |
| `tables_make` | `snd_tables`, `snd_mod15/31`, `g4_tab` (come il `sound_init7` del Next). |
| `pokey_frame`, `snd_fill`, `snd_sum` | Quelli del Next, senza l'AY e lo zxnDMA, a 4 per passo di volume invece di 8 (fino a 60 × 4 = 240: a 8 quattro canali superavano 255 quando le esplosioni si sommavano, un sibilo), i due DAC per lato lo rendono altrettanto forte; i toni puri sempre lasciati fuori (li suonano gli AY dello ZX). Inoltre: i campioni avanti al posto dell'INT (`SND_RP`) fino a `SND_LEAD` (640, 2 fotogrammi), al massimo `SND_CAP`. Con `SND_SKIP` (il Covox: 480) un fotogramma che ne vuole di più (uno in ritardo) ne fa `SND_FRAME` (320), prima l'ultimo livello; con `SND_DMA` (il Covox) i riempimenti sono lo `snd_dma_fill` di chi include (`fill_ring`), senza aspettarlo: intanto gira `SND_WHILE` (i toni degli AY), poi `dma_wait`; i campioni in numero pari a fotogramma; sulla scheda entrambi 0. |
| `src/sound_pulses.asm`, `src/sound_handlers.asm` | Quelli del Next, tramite `pokey_ring.asm`: il puntatore del contatore a 17 bit qui ricomincia a $C0 (i suoi 16K a $C000, `GSBUILD`), e niente `mul`. |

La sua memoria: $4000 i vettori, $4141 il gestore, da $4200 le variabili, `snd_tables` a $4300,
`snd_mod15/31` a $4400/$4500, `g4_tab` che finisce a $4800, lo stack sotto $6000; pagina 2 a
$8000: l'anello $8000–$83FF, il programma da $8400; $C000 i bit del contatore a 17 bit.

## sound_covox.asm: il suono sul Covox, senza scheda

Il lavoro della General Sound fatto dalla CPU principale quando l'avvio non trova la scheda: `pokey_frame` (`src/pokey_ring.asm`) una volta per fotogramma in un anello, suonato dall'INT di riga.

| routine | chiamata | cosa e come |
|---|---|---|
| `covox_init` | `start`, se `gs_load` non ha trovato la scheda | Pagina 4 a $0000: `poly_make` (i 16K del contatore a 17 bit), `tables_make` (`snd_tables`, `snd_mod15/31`, `g4_tab` nella pagina 5); l'anello ($F800–$FBFF) e i canali muti; `snd_w` e il posto dell'INT all'inizio dell'anello; `cv_on` 1. |
| `div_make` | `covox_init` | I quozienti D / P di `pk_channel` per ogni dividendo 0–1919 (al massimo 4 × `SND_SKIP` campioni, meno il tick del primo impulso, 0–255) e periodo 6–255 (AUDF 5–254): pagina 48 + P / 8 (`DIV_PAGE`) dalla finestra 1, $4000 + (P & 7) × $800 + D il byte basso del quoziente (il suo bit 8: il byte alto di D non sotto P, calcolato alla lettura). Scritti con PUSH dall'alto in basso, gli INT spenti: la serie di P byte di ogni quoziente, due per PUSH (~0,34 s a 14 MHz). | |
| `line_int` | l'INT di riga (vettore $FD), ogni riga | Il campione dell'anello alla porta $FB (`ld a,(nn)`: il suo operando è `SND_RP`); un DDA (`DDA_STEP` 253 su 256) fa avanzare il posto col suo riporto (`adc a,0`, senza salto): il byte basso dell'operando, quello alto una volta su 256, nell'anello da 1K con `and $FB`. ~145 tick, 320 per fotogramma. |
| `cvx_frame` | `snd_frame` (con `cv_on`) | A 3,5 MHz (`cpu_spd` 0) `ay_frame35`, la prima volta l'INT di riga spento (INTMASK 1, `cv_live` 0); tornando da lì prima `ay_leave35`, `cvx_start`. Altrimenti la pagina 4 a $0000, `pokey_frame` (i campioni da `snd_w`, fino a `SND_LEAD` (640) avanti all'INT; i toni lasciati fuori), la pagina dell'Atari di nuovo. |
| `ay_frame35`, `ay_leave35` | `cvx_frame` | A 3,5 MHz il suono del Pentagon sul primo AY (`src/ay_one.asm`, `src/sound_ay_noise.asm` nel modulo `pn`: [../CODE.it.md](../CODE.it.md)): all'entrata `ay_off`, il periodo del rumore 31, `pn.ay_resend`; poi `pn.ay_frame`. All'uscita `ay_off`. |
| `cvx_start` | `restart`, `cvx_frame` | Subito dopo un INT del fotogramma: l'anello, `snd_w`, `SND_RP` e il DDA dall'inizio, `cv_live` 1, INTMASK 3 (anche l'INT di riga): i campioni stanno rispetto ai fotogrammi allo stesso modo, quanto che duri l'avvio. | |
| `snd_dma_fill` | `pokey_frame` (il suo `fill_ring`, `SND_DMA`) | DE byte di A da HL (pari) nell'anello col fill del DMA (modo $04, la sua parola `cv_word`): in un burst, due oltre la fine dell'anello (al massimo 256 parole: `SND_SKIP` tiene un fotogramma sotto); aspetta il DMA prima, non dopo: `pokey_frame` intanto fa i toni degli AY (`SND_WHILE`) e poi aspetta. Il tratto di ogni fotogramma azzerato: ~17 000 tick per fotogramma in meno del ciclo di `snd_fill` (~49 per byte). |

`restart` imposta INTMASK 1 (l'INT del fotogramma); con `cv_on`, dopo l'INT del fotogramma seguente (`wait_frame`), `cvx_start`; la tabella dei vettori ha sempre `line_int` a $FD. Il CAPS + 3 di `read_input` passa per 14, 7 e 3,5 MHz anche sul Covox: a 3,5 l'INT di riga da solo prenderebbe ~60% del fotogramma, quindi lì `cvx_frame` lo spegne e suona invece tutto il suono sul primo AY. Memoria: pagina 4 il contatore a 17 bit (a $0000 solo durante `pokey_frame`), pagina 5 le tabelle (`g4_tab` che finisce a $6200, `snd_tables`, `snd_mod15/31` dopo `rnd_tab`), pagina 6 l'anello a $F800 con lo stack sopra (almeno 400 byte, verificati con un assert). Verificato dalla passata di `make check` senza scheda (`TSGS=0`).

## load_rom.asm (INIT_PAGE, build SPG): la cartuccia dalla scheda SD

Wild Commander avvia il .spg senza cartella e senza DOS, quindi il programma legge la scheda da sé
attraverso lo Z-controller (porta $77 bit 1 il suo /CS, porta $57 un byte in ciascun senso). Il
buffer del settore è SPANS (libero dopo l'avvio).

| routine | cosa e come |
|---|---|
| `load_rom` | `sd_init`, la prima partizione del MBR (o la scheda stessa senza tabella delle partizioni: `lr_bpb`), i valori del volume FAT, `lr_search` dalla radice; i cluster del file letti a $A000 (8192 byte). Senza, `lr_fail`: `lr_msg` (un messaggio su uno schermo ZX nella pagina 5, con il font e i colori dell'Atari) fino a un tasto, poi di nuovo `load_rom`. |
| `sd_init`, `sd_cmd`, `sd_read` | Modalità SPI (CMD0, CMD8, CMD55 + ACMD41, CMD58: indirizzi a blocchi SDHC, altrimenti CMD16 512 e indirizzi a byte, `lr_hc`), un settore di 512 byte. |
| `lr_bpb` | Un settore di avvio: FAT16 o FAT32, settori per cluster, gli indirizzi di FAT, radice e dati. |
| `lr_search`, `lr_get`, `lr_advance`, `lr_rewind` | Le voci di una cartella in fila (la radice fissa di FAT16 o una catena di cluster); prima i file, poi le cartelle, in profondità, fino a 8 livelli (`lr_save`/`lr_restore` mettono da parte il percorso). |
| `lr_lfn`, `lr_name`, `lr_upper` | Il nome lungo dalle sue voci LFN (13 caratteri ciascuna), confrontato con RIVER_RAID.ROM in qualunque maiuscolo/minuscolo; altrimenti il nome corto RIVER_~1.ROM. |
| `lr_next`, `lr_clus_lba` | La catena di cluster dalla FAT (16 o 32 bit); il primo settore di un cluster. |

## Include e strumenti

- `palette_ts.inc`: colore Atari → parola CRAM (5 bit per componente, livelli 0–24), i colori PAL del port in C++ (`make palette`: `tools/mkpalette_ts`).
- `src/vars.inc`, `src/font.inc`, `src/random.inc`: comuni.
- `src/poly.inc`: le sequenze a 4 e 5 bit di POKEY (`src/next/tools/mkpoly`).
- `src/tsconf/tools/mkspg.py`: il file SPG 1.0 da due blocchi: la pagina 3 (`spg_page3.bin`, il codice della INIT_PAGE) e la pagina 4 (`spg_page4.bin` senza gli zeri finali: `unpack.asm` e $7C00–$FFFF delle pagine 5, 2, 6 impacchettate da `lz_pack.lua`, quello del Next); l'intestazione mappa la pagina 4 a $C000 e parte da `unpack`, che mappa la pagina 4 anche a $0000, spacchetta nelle finestre 1–3 e salta a `start`.
- `src/tsconf/tools/tscheck.cpp`: il core TSConf di Xpeccy+ (e la sua General Sound) accanto al port in C++, a ogni fotogramma. `TSGS=0`: niente scheda, i campioni del Covox dall'anello nella memoria principale.

## Cose da sapere prima di modificare il codice

- **Il codice comune**: una modifica al gioco (logica, generatore, visualizzazione, collisioni) va prima nel port in C++, poi in `src/`, e si verificano entrambi i port; ciò che serve solo a TS-Conf va lì sotto `ifndef NEXTBUILD` oppure in `src/tsconf/`. Una modifica a come TS-Conf lo mostra resta qui.
- **La finestra 1** è WORK_PAGE tranne mentre `render_line`, `panel_draw` o l'avvio vi mappano un'altra pagina; ciascuno rimette WORK_PAGE (lì stanno i buffer).
- **La finestra FM** a $E000 è sempre accesa: le scritture su $E000–$E3FF vanno nella CRAM e nello SFILE (e nella RAM sotto, ed è così che `apply` le rilegge); non metterci mai altro.
- **La lista dell'interrupt** è una (`ev_panel`): `apply` vi scrive la X della scritta che scorre e la imposta sotto DI; i suoi interrupt arrivano dopo, nel fotogramma mostrato.
- **I registri presi a fine riga** (GYOFFS, T1XOFFS): impostarli nell'interrupt della riga
  prima; l'interrupt arriva a HSINT 208 (il bordo destro), così c'è tempo a 3,5–14 MHz.
- **Il DMA** è condiviso dalla cancellazione dell'immagine (`clear_layer2_page`), dalla copia
  dello SFILE (`sfile_put`, con la CPU mentre il DMA è occupato) e dai riempimenti di una riga
  nuova (`render_line`, che lo aspetta).
- **Le verifiche**: `make check` (3 000 fotogrammi; `FRAMES=`), e con un bot, `-stress`, TSBRIDGE, TSSPEED=1 (7 MHz) o 0 (3,5: anche `cpu_spd`), TSGS=neo o 0, come in [README.it.md](README.it.md). Dopo ogni modifica: lo stato, il colore della riva per riga, i registri della General Sound e l'immagine della macchina di ogni fotogramma, pixel per pixel.
- **Misurare**: `TSHISTALL=file` (il tempo di ogni istruzione nell'esecuzione, avvio, interrupt
  e attesa inclusi), poi `python3 src/next/tools/prof.py build/test.sym file 60`; la media e il
  massimo del lavoro sono nelle ultime righe di tscheck. `TSMSHOT=k` scrive ogni fotogramma
  della macchina dal fotogramma k (32: anche il secondo di uno in ritardo); `TSBORDER=1`
  accende T; `TSSHOT=k` con `TSFULL=1` scrive i fotogrammi k.. col bordo (l'ultima immagine
  dell'esecuzione mostra un solo colore sul bordo: si ferma a `apply_done`). `TSTIME=N` stampa
  il lavoro dei fotogrammi N−2..N+2. `TSVOL=1`: le somme dei volumi di POKEY a fotogramma e il
  livello più alto della scheda (deve restare al massimo 255). `TSHISTMIN=n` con `TSHISTALL`:
  solo i fotogrammi con n tick di lavoro o più (i pesanti; il loro numero stampato).
  `TSHISTN=file` (con `TSHISTALL`): quante volte è stata eseguita ogni istruzione. `TSPAGES=1`:
  le scritture su PAGE0–3 a fotogramma e da dove. `TSTRACE=n`: il tick e il PC di ogni istruzione nei fotogrammi n − 1 e n e i trasferimenti del DMA intanto (`D inizio durata ctrl src dst len num`), le fini del fotogramma (`E`), in `TSTRACEOUT` (di default /tmp/tstrace.txt): la linea del tempo di un fotogramma, il DMA accanto alla CPU.
