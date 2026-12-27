# Il sorgente assembly del port per il Pentagon, file per file

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | Italiano | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Per i programmatori Z80 che vogliono leggere il codice del port per il Pentagon o renderlo più
veloce. Il gioco stesso (la logica, il generatore del fiume, il posizionamento degli oggetti e le
collisioni, il driver audio, il suono sull'AY) è il codice che tutti i port condividono in `src/`;
[../CODE.it.md](../CODE.it.md) descrive quelle routine, e questo documento dice solo ciò che qui è
diverso. Ciò che è proprio del Pentagon, in `src/pentagon/` (l'immagine dietro il raggio, il
codice delle righe del fiume, il colore, gli sprite, il pannello, l'avvio da un disco TR-DOS), è
descritto qui routine per routine, con il suo costo. La panoramica è in [README.it.md](README.it.md),
il perché in [NOTES.it.md](NOTES.it.md).

Due build condividono questi file (`cfg.inc` sceglie i moduli): la build 128K (uno schermo, dietro
il fascio) e la build turbo (`BUILD_TURBO`: due schermi, 7/14 MHz; *I file propri della build
turbo*, sotto).

## Il Pentagon accanto al Next e a TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 a 3,5 MHz, 71 680 cicli per fotogramma, senza rallentamenti; lo ZX Spectrum 128K: 70 908, rallentato (contention) |
| Il fotogramma | un fotogramma di gioco per fotogramma, l'immagine attiva subito (`apply`) | 2 fotogrammi di gioco per immagine (3 finché 2 non bastano): HALT, lavoro, l'immagine dietro il raggio con gli interrupt spenti (`main_frame`) |
| Memoria | finestre da 8K o 16K ovunque | $4000 banco 5 e $8000 banco 2 fissi; cambia solo $C000 (`BANK n`: il valore di $7FFD scritto sul posto) |
| Il fiume | uno strato di colore scorrevole in hardware, una riga nuova scritta nella sua riga | lo schermo dello Spectrum: ogni riga trasformata una volta in codice che ne scrive i 30 byte (banco 6); un'immagine ne esegue 160 |
| Il colore della riva per riga | una voce di tavolozza per colore | attributi, una riga ogni 8 righe, trasformata in codice come le righe (a colori; C: bianco e nero) |
| Sprite | sprite hardware | messi sul fiume in OR / XOR / maschera, le loro immagini allargate e spostate all'avvio (banchi 7, 3, 4) |
| Il pannello | tilemap / strato di tile 1, scritta scorrevole, logo | 3 righe di caratteri nelle righe dello schermo 160-191, scritte quando cambiano; senza scritta scorrevole e logo |
| Suono | POKEY emulato (DAC, General Sound, Covox), i toni sull'AY | tutto su un AY: i toni, i rumori attraverso un tono basso (`src/ay_one.asm`, `src/sound_ay_noise.asm`) |
| Cartuccia | esxDOS / scheda SD | TR-DOS: RIVERRAI.D nell'unità A o B; il nastro: il blocco seguente (`load_tap.asm`) |
| Strumenti | `nxcheck`, `tscheck` | `pncheck` (il core Pentagon di Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/cycles.py`, `tools/beam.py`; `PNMACHINE=ZX128`, `-tap`: sul 128K di Xpeccy+; `P1024`, `SCORPTP`, `ATMTP`: le macchine turbo |

## I numeri

Cicli a 3,5 MHz; un'immagine ha 2 fotogrammi, 143 360 cicli. `the work` di `pncheck` sono i cicli
di un fotogramma fuori da HALT, a colori: ~51 000 in modalità demo, ~56 100 per il giocatore
inventato dal ponte 1, senza potersi schiantare, ~61 000 dal ponte 80 e con `-stress` dal ponte 80.
Le immagini lente (3 fotogrammi) di 24 percorsi del giocatore inventato dal ponte 1 fino al ~20,
senza potersi schiantare (`PNOVER=file`, poi `tools/over.py file build/test.sym`): ~145 600 cicli
a immagine; accanto l'immagine media.

| procedura | lenta | media | file |
|---|---|---|---|
| il codice delle righe (le righe del fiume) | 38 700 | 37 000 | (banco 6) |
| `spr_draw` | 17 500 | 13 400 | spr_draw |
| `display` | 11 300 | 7 900 | display_simple (comune) |
| `dh_pf` | 5 200 | 4 400 | dh_pf (comune) |
| blocchi tra le righe (`pp_rows`) | 4 000 | 4 000 | (banco 5) |
| `cq_body` | 3 500 | 500 | render_late |
| `sp_set` | 3 400 | 2 400 | sprites |
| `move_objects` | 3 400 | 2 800 | game (comune) |
| `cq_bank` | 3 100 | 700 | render_late |
| `dh_obj` | 2 400 | 700 | display_hits (comune) |
| `ds_obj` | 2 200 | 1 500 | sprites |
| `dh_lists` | 2 100 | 2 100 | display_hits (comune) |
| `draw_line` | 2 100 | 1 100 | river_gen (comune) |
| `rl_make` | 1 900 | 900 | render |
| `at_build` | 1 700 | 600 | colour_a |
| `cq_make` | 1 700 | 800 | render_late |
| `ds_edge_test` | 1 700 | 500 | display_simple (comune) |
| `sound_driver` | 1 500 | 1 500 | sound (comune) |
| `scroll_objects` | 1 500 | 900 | game (comune) |
| `dk_find` | 1 200 | 200 | render |
| `cl_line` | 1 200 | 700 | render |
| `dk_putb` | 1 000 | 100 | render |

(`over.py` chiama una routine con l'etichetta globale più vicina sotto l'indirizzo; il codice nel
banco 6 è «the lines' code», quello nei blocchi «(pic_draw blocks)». Il codice tardivo sta dove
stava quello dell'avvio: `symmap.py` lì lascia fuori le etichette dell'avvio (tranne quelle di
render_late.asm) e chiama dati le zone delle immagini. Il lavoro dell'avvio conta nella prima
immagine: lasciatela fuori.) `PNCYC=file` scrive i fotogrammi, il lavoro e l'attesa di ogni
ciclo, e `tools/cycles.py old new` confronta due build ciclo per ciclo sulla stessa partita: i
cicli lenti, il loro lavoro, quanto ha risparmiato ogni cambiamento.

`PNOVLO`/`PNOVHI` aggiungono immagini a PNOVER, `PNPHASE=1` divide i suoi cicli per parti del giro
(display, logica e resto di ogni fotogramma, l'immagine); `tools/routes.sh` conta le immagini
lente sui semi 1-27 del giocatore inventato: un percorso mostra solo le sue.

## La memoria mentre il codice gira (la build 128K)

| indirizzo | banco | cosa |
|---|---|---|
| $4000-$5AFF | 5 | lo schermo A |
| $5B00-$5C5B | 5 | libero (la tabella IM 2 è a $9C00); il JP dell'INT a $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`, `rl_mask` (sulla pagina di `rl_buf`), `rl_buf`, variabili, `ay_regs`, `ay_fpal`, `pl_trim`, `spr_tab` (a $5E00), `bl_tab` |
| $5F00-$5FFF | 5 | lo stack |
| $6000-$7FFF | 5 | la RAM dell'Atari (il suo $0000-$1FFF); nei suoi buchi `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), le variabili del codice comune (`vars_shared.asm`, $0400-$04BF), `ov_exp4` ($0600), tabelle delle collisioni (HT, $0A00, $1000-$1FFF), `PP_BUILD` ($0B00-$0FFF) |
| $8000-$92F7 | 2 | il programma: fotogramma, immagine, righe, variabili; `ov_exp2` ($8C00), `cq_pieces` ($8F00) |
| $92F8-$9ADA | 2 | codice tardivo (`render_late.asm`, copiato dal banco 4 alla fine dell'avvio) |
| $92F8-$9CE1 | 2 | codice e tabelle dell'avvio (finché il codice tardivo non ci va sopra) |
| $9C00-$9D00 | 2 | la tabella IM 2 (257 byte di $5C), messa dopo l'avvio (`int_init`) |
| $9E00-$9FFF | 2 | `sd_rlo`, `sd_rhi`: il primo byte di ogni riga dello schermo |
| $A000-$A333 | 2 | `spr_draw`, poi il codice del colore (`colour_a.asm`) e `at_rows` ($A45E) fino a $A4FF |
| $A500-$A7FF | 2 | `sx_dot` (il punto di un clock), `ay_noise` ($A600), `dk_tab` ($A700) |
| $A800-$B3FF | 2 | `cq_road`: i pezzi di riva secondo la tonalità della riva (prima tabelle dell'avvio) |
| $B400-$B48C | 2 | le variabili del colore e il loro stack, `ay_shown` |
| $B48D-$BFFF | 2 | i dati della cartuccia |
| $C000-$FFCA | 0 | prima le tabelle delle righe, niente del banco perso per allinearle (`eg_*` con il font del sistema sotto all'avvio, `bg_*`, `edge_*` con `load_rom` sotto, `rnd_tab`, `pd_*` con `pn_font` sotto all'avvio), il gioco da $D000, le variabili, `int_init` ($FBDF), `collide` ($FDAC), `ds_obj` ($FF18) |
| $C000-$FEFF | 6 | il codice delle righe del fiume (l'anello, fino a $EFFF), `pp_rows` ($F000), il codice delle righe di colore (`AT_SLOTS`, $F500) |
| $C000-$FBFF | 7 | `sm_map1/2/4`, le immagini degli oggetti `o1`, `o2`, `o4` |
| $C000-$EEEF | 3 | `pn_wfont` (caratteri allargati del pannello), immagini dei giocatori `pl`, `pl_missile`, `pn_wofont` (caratteri spostati di 4 punti) |
| $C000-$E6FF, $F000-$FF41 | 4 | fotogrammi del carro armato con maschera; codice distribuito all'avvio (`colour.asm` e le immagini di `spr_draw`, del codice del colore, di `ay_noise`, del codice tardivo) |
| $C000-$F91B | 1 | decorazioni spostate, posate su 5 motivi della riva (`dk_gen`) |

## La memoria mentre il codice gira (la build turbo)

| indirizzo | banco | cosa |
|---|---|---|
| $4000-$5AFF | 5 | lo schermo A |
| $5B00-$5C00 | 5 | la tabella IM 2 (niente neve sulle macchine turbo); il JP dell'INT a $5C5C |
| $5C01-$5FFF | 5 | le variabili e lo stack, come nella build 128K |
| $6000-$7FFF | 5 | la RAM dell'Atari, i suoi buchi come nella build 128K; `pp_rows` costruite ed eseguite a $6B00 (il suo $0B00-$0FFF) |
| $8000-$89CD | 2 | il programma: `char_put` ($83C3), `pic_flip` ($835A), `pd_rows` ($8444), `pd_end`; `ov_exp2` ($8500); `pn_bits`, `sd_sp` e le tabelle di `spr_draw7` ($87C4); `sx_dot` ($8800), `ay_noise` ($8900) |
| $89CE-$8A76 | 2 | il codice tardivo |
| $8A77-$B3FF | 2 | il codice delle righe del fiume (l'anello, `ln_ring`, 10 633 byte); prima lì il codice e le tabelle dell'avvio ($89CE-$9344) |
| $B400-$B48C | 2 | le variabili del colore (`AT_V`) |
| $B48D-$BFFF | 2 | i dati della cartuccia |
| $C000-$FFC0 | 0 | il gioco, come nella build 128K: `gf_mid` ($FAFD), `int_init` ($FBA3), `collide` ($FD71), `ds_obj` ($FEDD), `sp_tank` ($FF90) |
| $C000-$DAFF | 7 | lo schermo B |
| $DB00-$EB17 | 7 | `sm_map1/2/4` (la v di ogni riga), le immagini non spostate: `u1` ($DE00), `u2`, `u4`, `ppl`, `pmis`, i fotogrammi del carro armato (`TK_AT`, $E638: 6 byte per riga, entrambe le parità) |
| $EB18-$FF79 | 7 | `spr_draw7` (`spr_plain.asm`), il codice del colore (`AT_CODE` $F3A9, `at_rows`, `at_rows_b`), `pic_draw7` ($F60C, `pp_end`), `pn_copy` ($F6AF), `AT_SLOTS` ($F75A, 32 × 65) |
| $C000-$DDFF, $F000- | 4 | il costruttore delle righe (`lm_*.asm`, `late_*.asm`: `cl_line` $C61A, `cq_pieces` $CE00, `cq_road` $D100, `dk_tab` $DD00); il codice del colore e dell'avvio (`at_make` $F000) |
| $C000- | 3 | `pn_wfont`, `pn_wofont`, il codice del pannello (`panel_put.asm`: `pc_char` $C800) |
| $C000-$F91B | 1 | le decorazioni, come nella build 128K |

Nella build turbo (due schermi) il ciclo comincia con l'immagine: all'INT (`main_frame`: `EI`,
`HALT`, `pic_flip`) l'immagine del ciclo prima nello schermo non mostrato (`pic_draw7`, banco 7, gli
interrupt spenti), a meno che quella prima attenda ancora d'essere mostrata (`pic_show`: quella di
un ciclo in ritardo); poi `EI` (gli INT contati da lì), `gf_c`, il lavoro del frame (`gf_pre`),
`gf_mid`: un INT già arrivato rende il ciclo in ritardo (nessuna attesa: il ciclo seguente subito,
nessuna sua immagine, quella in ritardo mostrata al suo INT); altrimenti `DI`, il controllo degli
INT, `EI`, `HALT`, `pic_flip` (prima i caratteri cambiati del pannello copiati in B: `pn_copy`). I
cicli da 1 in ritardo non portano cicli da 2: `GF_LATE` (3) di fila misurano di nuovo la velocità
(`gf_speed`). Un ciclo da 2 finito prima del suo primo INT lo attende. Il conteggio fino all'INT e
il suo controllo della velocità sono solo delle build a uno schermo.

## Il ciclo

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: il ciclo comincia a un INT (`irq` lo conta in `ints`, gli interrupt restano
   spenti); `ints` di nuovo 0.
2. `gf_c` del fotogramma dell'ultima immagine (dopo il primo ciclo, `gf_due`): `vbi`,
   `pn_frame`, `ay_frame`, `step_done` (lì i controlli confrontano il gioco).
3. `gf_a` del fotogramma seguente (`read_input`, `prepare`), poi `collide`: solo la parte di
   gioco della visualizzazione, nessuna immagine di questo fotogramma.
4. Un'immagine pronta (`pic_phase`): contati gli sprite accesi, l'attesa, `pic_draw`.
   L'attesa: (24 000 − 8 440 − 1 100 × gli sprite) cicli, 2 500 in più per un'immagine tutta
   nera, nessuna a 0 o meno; 26 cicli a passo. Nel fotogramma di un reset (`gf_busy`) gli
   sprite non si contano.
5. `gf_b` (`main_loop`, o durante un reset `clear_layer2_page` e `finish_reset`) e `gf_c`.
6. In un ciclo di 3 fotogrammi (`gf_three`) `gf_extra`: un fotogramma senza immagine (`gf_a`,
   `collide`, gli interrupt accesi, `gf_b`, `gf_c`; `gf_fit` gli INT contati alla sua fine).
7. Il fotogramma dell'immagine seguente: `gf_a`, `display` (la parte di gioco e le voci degli
   sprite in un solo ciclo), `display_done` (la riga in alto `rd_top`, le voci dei giocatori),
   gli interrupt accesi, `gf_b`; `pic_start`; `gf_mode` (gli interrupt spenti) fissa i
   fotogrammi del ciclo seguente.

`gf_mode`: se gli INT contati mostrano che un ciclo di 2 ha passato il suo secondo INT, i
`GF_THREE` (16) cicli seguenti sono di 3; il conto riparte finché il fotogramma di mezzo di 3
finisce dopo il loro secondo INT (`gf_fit`); un ciclo di 3 finito prima del suo secondo INT lo
aspetta (`EI`, `HALT`): il gioco mai più veloce di quello dell'Atari. Gli INT si contano solo
dalla logica del secondo fotogramma: un'immagine può finire prima del primo INT, che non deve
contare.

Oltre i 3,5 MHz (`gf_fast`: il conteggio di `int_init` da un INT al successivo 5 900 o più, 1: 7
MHz, su un Pentagon 7 964, su un 128K 7 878; 13 900 o più, 2: 14 MHz, 15 928 e 15 756) cicli da
1 fotogramma (`gf_one`): `gf_pre` calcola tutto il fotogramma con gli interrupt accesi (`gf_a`,
`display`, `display_done`, `gf_b`, `pic_start`), poi l'attesa (`PIC1_AT` o `PIC4_AT`, meno
`PIC1_SPRITE` o `PIC4_SPRITE` per sprite: il lavoro del fotogramma cresce con loro) e l'immagine
di quel fotogramma; `gf_mid` conta fino al prossimo INT (35 cicli per passo): un INT prima
dell'immagine, o 2 200 passi e più a 7 MHz, 4 400 a 14 (quell'INT il secondo), rendono il ciclo
in ritardo. A 7 MHz seguono `GF_TWO` cicli da 2 (la loro immagine dopo il primo fotogramma,
`PIC2_AT`; gli interrupt accesi tranne nell'immagine; in ritardo con un INT prima dell'immagine
o due dopo), e 4 400 passi o più (più lungo del suo fotogramma) vogliono dire che il turbo è
salito; a 14 MHz solo cicli da 1. Dopo `GF_LATE` cicli in ritardo di fila (da 2, a 14 MHz da 1),
e una volta in ogni reset (`gf_calq`: i suoi fotogrammi da 3 a 1), `gf_speed` misura di nuovo la
velocità: da un INT al successivo (~2 000 passi a 3,5 MHz, ~4 000 a 7, ~8 000 a 14; i limiti 3
000 e 7 000), poi il ciclo parte da quell'INT. Oltre i 3,5 MHz il primo INT è ancora attivo
quando il conteggio comincia (il suo impulso più lungo del gestore): sotto i 256 passi non viene
preso per il successivo. `pn_waits` imposta le attese (`pic_at`, `pic_atb`, `pic_spr`) e il
riempimento dell'immagine nera (`pd_pad`: nessuno se più veloce) per macchina, velocità e ciclo.
A 7 MHz l'attesa è anche più corta di `PIC1_LINE` per ogni nuova riga del fiume del fotogramma
(`gf_pre`: il byte basso di `scroll` prima del fotogramma e dopo); un fotogramma come quello del
128K a 7 MHz, quello dello Scorpion ZS 256 Turbo+, ha le sue (`PIC1_128`, `PIC1_128_SPRITE`,
`PIC1_128_LINE`). I cicli da 1 e da 2 in ritardo e le misure della velocità si contano sempre
(`gf_n1`, `gf_n2`, `gf_ns`, ricominciando da capo), da leggere con un debugger (banco 0,
`$3ACB`-`$3ACD`); `pncheck` li stampa.

Dove i cicli da 1 sono in ritardo di continuo (lo Scorpion ZS 256 Turbo+ dell'utente a 7 MHz: 41 in circa uno schermo e mezzo), un'immagine alternata a ogni fotogramma e a fotogrammi alterni scatta più che a 3,5 MHz. Perciò i cicli da 2 dopo uno in ritardo raddoppiano ogni volta (fino a `GF_BACK`, 64) finché dall'ultima serie sono arrivati in tempo meno di `GF_OK` (32) cicli da 1, poi di nuovo `GF_TWO`. Pentagon 1024 a 7 MHz, il giocatore simulato dal ponte 50: prima 97 in ritardo, 196 cambi di ciclo, 48,4 immagini al secondo; ora 30, 88, 45,3. Lo Scorpion con il lavoro più pesante di 6 000 cicli, `-stress` dal ponte 50: prima 248, 498, 45,8; ora 38, 133, 34,5.

## I file condivisi (`src/`)

Uguali per tutte le macchine, tranne i punti sotto `PNBUILD`:

- `river_gen.asm`: `dl_deco` chiama `pn_deco` (la riga della decorazione nell'immagine della riga).
- `spans.asm`: `spans_clear` chiama `img_clear` (il codice di tutte le righe nero).
- `play.asm`: `read_input` come TS-Conf (senza CAPS + 1, CAPS + 2, il secondo Kempston, il pad
  Mega Drive), e C: colore o bianco e nero (`colour_on`); il suo CAPS + 3 qui non fa nulla.
- `game.asm`: `tm_colour` scrive il bordo (porta $FE).
- `vars.inc`: la RAM dell'Atari a $6000 (`ATARI_BASE`), `TEXT_LO` spostato lì, `SLOT_Y` e
  `SLOT_FLAGS` secondo `SLOT_KIND` (IY + d in `display`).
- `ay_one.asm`, `sound_ay_noise.asm`: il suono del Pentagon, comune con quello di TS-Conf e del
  Next a 3,5 MHz.
- `vars_shared.asm`: le variabili del codice comune, qui nella pagina 4 della RAM dell'Atari
  ($6400-$64BF: il gioco non la tocca), azzerate all'avvio; lì il banco non si cambia, perciò
  `render_line` legge `span_top` e `road_row` con qualsiasi banco. `pokey_audf`, `pokey_audc`
  accanto (su Next e TS-Conf devono stare prima di `snd_ch`).
- `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm` (in `unpack.asm`), `lr_msg.asm` (in
  `load_rom.asm`), `dh_tables.asm`: come sulle altre macchine ([../CODE.it.md](../CODE.it.md)).

## river_raid.asm: l'avvio, il ciclo, l'INT

| routine | da | cosa e come |
|---|---|---|
| `start` | RIVERRAI.C, dopo `unpack` | `load_rom` (build per disco), DI, gli attributi dello schermo A neri, il bordo nero all'INT, stack, IM 2; `init_tables`, `screens_init`, `shapes_make`, `bd_make`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `dk_gen`, `cq_roads`, `tk_make`, `zz_make`, `rl_cache`, `ay_tables`, `ay_off`, `at_install`, `ay_resend`, `at_init_slots`, `at_make_rows`, `at_clear`, il seme di RANDOM, poi `lt_install`. |
| `lt_install` | fine di `start` | Il codice tardivo (`render_late.asm`, tenuto nel banco 4) sopra il codice proprio dell'avvio, poi `restart`. `int_init` (banco 0): la tabella IM 2, I; la macchina dal suo fotogramma (`PIC_AT_128`; la velocità: `pn_speed`). |
| `restart` | `lt_install`, reset | `tv_setup`, `img_clear`, variabili, `start_attract`; prosegue in `main_frame`. |
| `main_frame` | — | Il ciclo sopra. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Un fotogramma del gioco in tre parti (il `main_frame` del Next e di TS-Conf senza le loro immagini): il suo inizio (`read_input`, `prepare`; la visualizzazione dopo la chiama `main_frame`: `collide` o `display`), il ciclo principale, il resto. `gf_busy`: la strada del reset per il fotogramma, scelta in `gf_a` e tenuta per `gf_b`. |
| `gf_extra` | `main_frame` | Il fotogramma di mezzo di un ciclo di 3, senza immagine: `gf_a`, `collide`, `EI`, `gf_b`, `gf_c`; `gf_fit` = `ints`. |
| `gf_mode` | `main_frame` | Alla fine del ciclo, gli interrupt spenti: i fotogrammi del ciclo seguente (`gf_three`; se più veloce `gf_one`, `gf_two`), sopra. |
| `gf_pre`, `gf_mid` | `main_frame` | Prima dell'immagine, dopo: sopra (un ciclo da 2 o 3: `gf_a`, `collide`; `gf_b`, `gf_c`, `gf_extra`). |
| `pn_speed`, `pn_waits` | `int_init`, `gf_speed`; `gf_mid`, `gf_mode` | La velocità, se più veloce il ciclo da 1 o 2; le attese secondo loro (`pn_tab`). |
| `gf_speed`, `gf_calq` | `gf_mid`, `gf_mode` | La velocità misurata di nuovo; se è il momento (in un reset). |
| `irq` | INT | `ints` + 1, AF conservato, `RET` (`irq_copy`, lo stesso: per i controlli); gli interrupt restano spenti. |
| `clear_layer2_page` | `gf_b` durante `busy` | I due fotogrammi d'immagine nera di TS-Conf, contati (`l2_clear`, `l2_wait`): `pic_start` li disegna neri. |
| `BANK n`, `BANK_BC n`, `B4_CALL l` (macro) | ovunque | Banco n a $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC conserva BC); B4_CALL: banco 4, chiamata, di nuovo banco 0. |

## render.asm: le righe del fiume, l'immagine, il pannello

| routine | da | cosa e come | cicli |
|---|---|---|---|
| `display_done` | `main_frame` | Nel fotogramma dell'immagine: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Il codice di ogni riga `black_code`, l'anello dall'inizio. | |
| `render_line` | `push_line` | `rl_make` (banco 0: i numeri della riga, come farla); alla riga di mezzo di un blocco `at_make` (banco 4); banco 6: `cl_line`, poi `at_build` quando i colori del blocco sono nuovi; di nuovo banco 0. | |
| `rl_make` | `render_line` | Gli 8 numeri della riga (varchi d'acqua e di riva: `eg_*`, `bg_*` secondo `span_top`) in `rl_n`; i suoi motivi (`rl_banks`: della riva secondo tinta e posto, dei bordi secondo il bit 0 del posto; acqua vuota). Nessuna decorazione sul fiume: `rl_lines`. Altrimenti (`dk_find`) una riga semplice la cui decorazione sta sulle sue rive (`cq_make`, `cq_deco`; le parole `dk_putb`, sopra la parola di un pezzo di riva `dk_putbx`), o `rl_draw` in `rl_buf` e sopra la sua fila (`dk_put`). | 1 900 |
| `rl_lines` | `rl_make` | Una riga senza decorazione: `cq_make` (semplice), altrimenti `rr_make` (i suoi tratti). | |
| `rr_make`, `rr_add` | `rl_lines` | I tratti della riga (riva, bordo, acqua) in ordine: il motivo di ciascuno (`rr_pat`) e il punto dove finisce (`rr_end`). | |
| `cr_body`, `cw_emit` | `cl_line` | Il codice di una riga secondo i suoi tratti, da destra: parole intere un `LD DE,nn` (se DE non ha già lo stesso) e un `PUSH DE` ciascuna (`PUSH BC` $FFFF); una parola con fini di tratti: i motivi inseriti secondo `cr_masks`. | |
| `rl_banks`, `rl_cache` | `rl_make` | Il motivo della riva secondo la luminosità del colore della riga (come nell'Atari: i verdi, la strada del ponte: `rd_pats`, più scuro, più punti), il suo `PUSH` (`PUSH BC` $FFFF; per l'acqua `PUSH AF`, 0) e i pezzi delle sue rive (`cq_pieces`, 4 serie `cq_road`); ricalcolati solo quando il colore cambia. | |
| `rl_draw` | `rl_make` | I 30 byte della riga in un solo passaggio da sinistra: riva, bordo di 4 clock da entrambi i lati di ogni intervallo d'acqua, acqua, ogni tratto fino alla sua fine (`rl_run`). | |
| `rl_run` | `rl_draw` | Un tratto di un motivo dalla fine del precedente al clock A (`rl_dots`: il suo punto): il primo byte sotto una maschera (`rl_mask`, `rl_mask2`), i byte interi in mezzo con un salto in un riempimento srotolato, i punti dell'ultimo tenuti per il tratto successivo. | |
| `dk_find`, `dk_put` | `rl_make` | La fila di una decorazione sulla riga: i suoi blocchi nel banco 1 (`dk_tab`: secondo larghezza e posto del primo punto, uno spostamento dispari come il pari successivo, 2 punti più a sinistra); l'ultima è ricordata (`dkc_*`): la fila della riga successiva è il blocco successivo se il posto è quello atteso (`dkc_next`; byte e larghezza in un confronto a 16 bit), altrimenti la sua fila secondo (posto dei suoi byte − posto del primo) / W; le sue parole sul fiume (`cq_w0`, `cq_w1`, `dk_n`) e il salto nell'LDI (`dk_jp`). Poi (`dk_put`) sulle parole di `rl_buf`: ognuna OR la sua immagine, AND la sua fila $FF (maschera OR immagine). | 1 200 |
| `dk_putb` | `rl_make` | Le parole di una decorazione su una riga semplice (da `cq_w0` a `cq_w1`) in `rl_buf`: la sua fila posata sul motivo della riva (`rl_bank`: $FF, $DD, $77, $AA), copiata con LDI (`dk_jp`, a gruppi di 10; il banco 1 resta, il banco 6 lo mette `render_line`); un altro motivo (quello della riga che lampeggia, $55): esso OR l'immagine, AND la fila $FF. | 1 000 |
| `dk_putbx` | `rl_make` | `dk_putb`, poi allo stesso modo la parola del pezzo di riva sotto (`cq_ovw`) in `cq_ovm`, quella parola tolta dal tratto di riva (`cq_w0` o `cq_w1` spostato). | |
| `cl_line` | `render_line` | Il codice della riga nel posto successivo dell'anello (dall'inizio se il più lungo non ci sta), il suo posto in `ln_lo` / `ln_hi` per numero. Lo fanno `cq_body` (una riga semplice), `cr_body` (per tratti) o le parole di `rl_buf` (una decorazione sopra): da destra a sinistra, la parola in DE: `PUSH DE`; $FFFF: `PUSH BC`; 0 (acqua): `PUSH AF`; altrimenti `LD DE,nn` / `PUSH DE`; poi `LD HL` con il codice della riga precedente, `JP (IY)`. | 1 200 |
| `sp_tank`, `sp_tk` | `spr_players`, `sp_set` | La voce del carro: il suo fotogramma con maschera (banco 4), disegnato attraverso di essa (SE_W 5). | |
| `row_addr` | `pp_make` | Il primo byte del fiume della riga B nello schermo A. | |
| `pic_start` | `main_frame` | Tutto nero (`pc_black`: i due fotogrammi di un reset) o no, a colori o no (`pc_colour`); `pc_code` il codice della riga in alto (`ln_lo` a `rd_top` o `black_code`); `PIC_READY`. | |
| `pic_draw` | `main_frame` | Banco 6; `at_pic`; il suo primo salto (`pd_go`, lo imposta `at_kind`): a colori `at_go` (le righe di colore, poi `pd_rows`), altrimenti `pd_rows`: HL il codice della riga in alto, BC $FFFF, AF 0 (`pd_af` con POP), `JP pp_rows`; a `pp_end` lo stack torna, `spr_draw` (non sopra un'immagine tutta nera), banco 0. La prima immagine imposta gli attributi dello schermo A (`screen_attrs`). Dopo un'immagine tutta nera un ciclo fino alla fine del fotogramma (`PIC_BLACK_PAD`), perché anch'essa passi l'INT successivo. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: una riga nera. | |
| `char_put` | `pn_char` | Il carattere della posizione A del pannello, glifo L (`panel_put.asm`, il suo codice incluso qui; nella build turbo nel banco 3, `pc_char`, questo il suo ingresso): i 12 punti delle sue righe al suo byte nello schermo A, 8 righe senza ciclo, ognuna la successiva con `INC D`, la fine della riga di caratteri in un punto noto (`PN_CROSS`; i posti delle righe costanti `PN_AT0`-`PN_AT2`, `PN_ATN`) (`CP_EVEN`: un byte e la metà sinistra del successivo da `pn_wfont`; `CP_ODD`: la metà destra di un byte e il successivo da `pn_wofont`, i glifi spostati di 4 punti all'avvio; banco 3 inserito). La build turbo segna la posizione in `pn_bits` (`PN_MARK`). | ~820 |
| `needle_put` | `pn_frame` | La lancetta del carburante (3 punti, 10 righe) al ciclo A con OR, tenendo i 20 byte sotto (`pn_under`, da `pn_uaddr`). | |
| `needle_off` | `pn_frame` | Togliere la lancetta: i byte su cui stava, rimessi. | |
| `screen_attrs` | `pic_draw` | Gli attributi di B righe da HL: le colonne del fiume e del pannello carta bianca, inchiostro nero, il resto nero (la prima immagine: le righe del pannello; quelle del fiume, `at_kind`). | |

I posti delle immagini degli sprite (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`, `SPR_BANK`,
`PL_BANK`, `TK_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pn_wofont`, `pl`, `pl_missile`) sono anche qui.

## render_late.asm: codice che all'avvio non serve

Assemblato per $93F8 (dopo il codice fisso), tenuto nell'immagine del banco 4, copiato sopra il
codice dell'avvio da `lt_install`.

| routine | da | cosa e come |
|---|---|---|
| `cq_make` | `rl_lines`, `rl_make` | Una riga semplice (come la riga dell'originale, $AA8C: tratti di byte interi, pezzi di bordo da una tabella secondo il loro posto nel byte): i primi punti delle sue rive (`cq_x`), 2 o 4 (`cq_k`), i pezzi dei motivi (`cq_hi4`); `cq_on` 0 se non è semplice (lampeggiante, un'isoletta, un bordo alla fine del fiume, due rive in una parola). `cq_on`: 0 non semplice (due bordi in una parola, tranne un'isola stretta), 1 semplice, 2 una decorazione sopra la parola di un pezzo di riva (`cq_deco`), 3 un'isola stretta (le sue due rive in una parola). |
| `cq_body` | `cl_line` | Il codice di una riga semplice da destra: il tratto di parole intere di ogni riva (`CQ_RUN`: `LD DE,nn` e un `PUSH DE` ciascuna), il suo pezzo (1 o 2 parole `cq_pieces`), la riva fino all'inizio della riga (`cq_bank`). |
| `cq_bank` | `cq_body` | Un tratto di riva di parole intere, le parole di una decorazione in esso da `rl_buf` (da `cq_w0` a `cq_w1`, ognuna `LD DE,nn` / `PUSH DE`), le parole del tratto ai due lati sul posto (`CQ_RUN`, senza chiamata). |
| `cq_bodyx`, `cq_fix` | `cl_line` (`cq_on` 2) | `cq_body` con la parola del pezzo di riva sotto la decorazione sostituita in `cq_pieces` (`cq_ovp`, `cq_ovm`), rimessa dopo (`cq_fix`, dalla fine di `cq_body` modificata); le rive gemelle di un'isola: `cq_bankb`. |
| `cq_bankb` | il tratto di mezzo di `cq_body` (`cq_ova`) | Il pezzo sostituito per una coppia di rive dell'isola, rimesso per l'altra, poi `cq_bank`. |
| `cq_bodyj`, `cq_join` | `cl_line` (`cq_on` 3) | Un'isola stretta: la riva 3, la parola delle rive 2 e 1 da `cq_join` (`cr_masks`: i punti d'acqua tra loro), la parola sinistra della riva 1 se c'è, la riva 0, la riva fino all'inizio della riga. |
| `pn_deco` | `dl_deco` | La riga della decorazione sulla riga in costruzione (il suo byte, la larghezza, la bitmap) per `rl_make` (registri tramite EXX). |
| `cq_deco` | `rl_make` | Se le parole della decorazione stanno sulle rive di una riga semplice (allora le inserisce `cq_bank`). La sua ultima o prima parola quella di un pezzo di riva (`.ovr`, `.ovl`: `cq_on` 2, la parola del pezzo in `cq_ovw`, il suo posto in `cq_ovp`), altrimenti non semplice. |
| `sd_base` | `spr_draw` | Il blocco delle immagini di un oggetto secondo dimensione, parità e spostamento (64 parole, in una pagina). |
| `pl_base` | `sp_set` | Il blocco dei fotogrammi di un giocatore secondo parità e spostamento (16 parole). |

## colour.asm (banco 4), colour_a.asm (a $A334): il colore

| routine | da | cosa e come |
|---|---|---|
| `at_make` | `render_line` (la riga di mezzo di un blocco) | La riga d'attributi del blocco (`at_buf`): celle di riva `AT_LAND` (verde), con acqua `AT_MIXED`, tutta acqua `AT_WATER` (ciano), la strada `AT_ROAD` (bianco); srotolato. |
| `at_build` | `render_line` | La riga del blocco k in codice (`AT_SLOTS + 80 k`, banco 6) come una riga del fiume: `PUSH BC` verde, `PUSH AF` ciano, `LD DE,nn` / `PUSH DE`, poi `LD HL` con il blocco successivo, `JP (IY)`. |
| `at_pic` | `pic_draw` | Il tipo d'immagine (nera, bianco e nero, a colori: `at_state`) è cambiato: `at_kind`; a colori il codice del primo blocco (`at_first`, secondo `rd_top`). |
| `at_kind` | `at_pic` | Gli attributi del fiume una volta (0 o carta bianca) e il primo salto di `pic_draw` (`pd_go`: `at_go` a colori, altrimenti `pd_rows`). |
| `at_go` | `pic_draw` | BC verde, AF ciano, `JP at_rows`: 18 blocchi (`LD SP`, `LD IY`, `JP (HL)`, fatti da `at_make_rows`), l'ultimo salta a `pd_rows`. |
| `at_install` | `start` | Il codice del colore a `AT_CODE`, `spr_draw` a $A000, `ay_noise` a $A600; il periodo del rumore 31; `sd_rlo`, `sd_rhi`. |
| `pp_make` | `start` | `pp_rows`: le righe 0-159, 8 byte ciascuna: `LD SP` con la fine della riga nello schermo A, `LD IY` con il blocco successivo (l'ultimo `pp_end`), `JP (HL)`. |
| `cq_roads` | `start` | `cq_road`: `cq_pieces` con le 4 tonalità di riva più chiare. |
| `at_init_slots`, `at_make_rows`, `at_clear` | `start` | Il codice dei blocchi nero, `at_rows`, ancora niente fatto. |

## render_init.asm: il lavoro dell'avvio

| routine | da | cosa e come |
|---|---|---|
| `screens_init` | `start` | La bitmap dello schermo A cancellata (gli attributi neri fino alla prima immagine). |
| `shapes_make` | `start` | Banco 7. Tabelle: `S1_EVEN`, `S1_ODD` (gli 8 punti di un byte come 12, secondo la parità del primo clock), `D3` (ogni punto triplo). Le righe degli oggetti sono segnate in `sm_map1/2/4` secondo il tipo (i loro tipi, nei due versi, e le esplosioni); `.map` dà a ogni riga segnata il suo j e la fa: `.s1` (entrambe le parità, 8 spostamenti: `o1 + 3 j` in 16 blocchi da `O1_N` × 3; mista per la mongolfiera, `.mix`), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`), ciascuna con `.moved` (i byte, poi 7 volte un punto più a destra); `.words` gli scostamenti delle mappe (3 j, 4 j, 7 j). Banco 3: `pl_make`, il missile (`pl_missile`, 8 × 4 byte), la riga del proiettile (`bl_tab`, `.bl8`; su un clock dispari il suo punto e il successivo). |
| `stretch` | `shapes_make` | Gli 8 punti di un byte, ciascuno largo come in una lista, in 24 bit. |
| `pl_make` | `shapes_make` | I 10 fotogrammi dell'aereo, 8 del carro e 7 della granata (puntatori alle forme della cartuccia): le righe di ogni fotogramma dalla prima non vuota all'ultima, spostate, in `pl` (`.single`); in `pl_trim` il k della prima, le righe vuote in alto, il numero di righe. |
| `bd_make` | `start` | Le righe del ponte (del tipo 14, `o4`, ogni spostamento) in AND con $77 e $DD a turno, il motivo spostato con l'immagine (spostamento s: ruotato di s punti), come l'`u4` del 48K e della build turbo (spostati mentre si disegnano): uguale nelle tre build. |
| `rl_masks` | `start` | `rl_dots` (il punto di un clock), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | I 64 caratteri del pannello (`pn_font`) larghi 12 punti in `pn_wfont` (banco 3). |
| `dk_gen` | `start` | Le file spostate delle decorazioni nel banco 1 (`dk_tab`: secondo larghezza e posto del primo punto): per ogni larghezza e 4 spostamenti (primo punto a 0, 4, 8, 12 nella parola) si calcolano maschera e immagine di ogni fila, poi la si conserva come 5 file di parole, ognuna sul suo motivo (`dg_pats`: $FF, 0, i motivi della riva $DD, $77, $AA; il motivo AND la maschera, OR l'immagine): 14 620 byte. |
| `tk_make` | `start` | I fotogrammi del carro dalle righe di `pl` con una maschera (i suoi punti e quelli accanto, una riga in più sopra e sotto), spostati, nel banco 4: 4 byte per riga (`TK_ROW` 8, `TK_N` 77 righe), il primo il byte alla sua sinistra (solo la maschera: il punto a sinistra di un punto nel bit 7, come nel 48K e nella build turbo). |
| `zz_make` | `start`, dopo `tk_make` | Le righe dispari delle immagini al contrario (`o1`, `o2`, `pl`, `pl_missile`: secondo l'indirizzo della riga), perché `spr_draw` disegni le righe alternate. |

## spr_draw.asm: gli sprite sopra l'immagine

`spr_draw` (l'immagine nel banco 4, messa a $A000 da `at_install`) percorre `spr_tab` nel suo
ordine, sulle voci accese: il primo byte della sua riga tramite `sd_rlo` / `sd_rhi`; l'immagine di
un oggetto (banco 7: lo scostamento secondo la mappa + `sd_base` secondo dimensione, parità e
spostamento); di un giocatore (banco 3, o 4 per il carro). Poi secondo la larghezza (`SE_W` in
IYH): `.w3` (3 byte per riga tramite `POP`, OR), `.w4` (4 tramite `POP`), `.x3` (3 in XOR: i jet),
`.m3` (il carro: maschera e immagine tramite `POP DE`, AND, poi OR), `.w7` (7, OR), `.b1` (il
proiettile: i suoi 3 byte dalla voce, ogni riga). `.x3`, `.w3`, `.w4` disegnano le righe alternate
da sinistra a destra e ritorno (`.a3f`, `.b3r`, `.a3r`, `.b3f`; `.a4f`, `.a4r`: la direzione della
prima riga secondo il bit 0 dell'indirizzo dell'immagine, il bit 2 per 4 byte); `SD_CNT` le righe
fino alla fine di una cella di carattere, `SD_NX` la cella successiva (come dal primo byte della
riga: K di `SD_ROW`, `SD_NX`), `SD_ROW` una riga più in basso. Gli interrupt sono spenti: `POP`
legge l'immagine (`sd_sp` lo stack).

## sprites.asm: le voci degli sprite

Una voce (8 byte, `SE_*`): la sua prima riga sul fiume ($FF: spenta), il numero di righe, byte,
spostamento (0-7), per il proiettile il suo, larghezza (3, 4, 7; 1: singolo in XOR; 2: il
proiettile; 5: con maschera), immagine (di un oggetto la sua riga e dimensione; di un giocatore un
indirizzo). `SPR_N` = 16 nell'ordine del disegno: proiettile, missile, granata, 11 slot, carro,
aereo.

| routine | da | cosa e come |
|---|---|---|
| `obj_off` | `display` | Le voci degli slot spente (srotolato). |
| `ds_obj` | `display`, per oggetto (`render_late.asm`) | La sua voce in un passaggio, i valori nei registri: le righe sul fiume (il byte basso di `ds_rowp`: la riga della sua immagine), la mappa per dimensione (0, 1, 2; + 4 quella del ciclo dispari: di uno singolo secondo la parità di X, del deposito mai, del pallone sempre), la larghezza (3, 4, 7; 1 il jet per XOR), il punto di X (`sx_dot`). |
| `spr_players` | `display_done` | Le voci dei giocatori: l'aereo (fotogramma secondo `pl_trim`, `sp_seta`), il proiettile (8 righe; la sua riga da `bl_tab`), il carro (`sp_tank`), il missile dell'elicottero, la granata. |
| `sp_set` | `ds_obj`, `spr_players` | Il punto sullo schermo (`sx_dot` tramite DE: il suo byte e lo spostamento), la parità di un singolo (+4); righe sopra il fiume scartate, sotto non ce n'è nessuna; l'immagine di un giocatore `pl_base` + 3 k; del missile `pl_missile + 4 s`; del carro `sp_tk`. |
| `sp_seta` | `spr_players` | `sp_set` sempre con l'immagine dei cicli pari (la più spessa). |

## panel_pn.asm: il pannello, le decorazioni

| routine | da | cosa e come |
|---|---|---|
| `pn_init` | `start` | Il set di caratteri del pannello, come il gioco lo costruisce a $0800 (il font del sistema e i caratteri della cartuccia), in `pn_font`; disegnare tutto. |
| `pn_frame` | `gf_c` | `panel_colours` (src/panel_colours.asm), `pn_reblink`; le posizioni cambiate (`pf_dirty`), o tutte 10 a fotogramma (`pn_rest`; prima tolta la lancetta); la lancetta dov'è ora il carburante (spostata: `needle_off`, `needle_put`). |
| `pn_char` | `pn_frame` | Il codice del carattere di una posizione a `char_put` (nel 128K, `PN_GLYPH_BANK0`: il glifo qui, 0 per il colore che si spegne; negli altri in `char_put`). |
| `pn_reblink` | `pn_frame` | `panel_reblink.asm` (nel 128K nel codice tardivo, nella build turbo nel banco 3 tramite `panel_put.asm`, nel 48K lì anche): il colore che si spegne è cambiato (`pn_blink`): tolta la lancetta, i caratteri di quel colore ridisegnati (spenti: non visibili). |
| `pd_init` | `start` | Per ogni byte di 4 clock di una decorazione: le maschere dei suoi 6 punti, nera, di riva e di bordo (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: `src/ay_tones.asm` e `src/ay_one.asm` (un AY: POKEY 1 su A, 3 su C, 2 e 4 su B,
  2 prima di 4; `ay_out` solo i registri cambiati, `ay_shown`; `ay_resend` tutti); `ay_noise`
  (`src/sound_ay_noise.asm`) nell'immagine del banco 4, a $A600.
- `load_rom.asm`: la cartuccia tramite TR-DOS (#3D13): unità A, poi B; il catalogo letto al posto
  della RAM dell'Atari, RIVERRAI.D (in qualsiasi maiuscolo/minuscolo) trovato e letto a $A000; un
  errore del disco torna tramite `lr_derr` (l'uscita del TR-DOS al BASIC intercettata: `lr_hook`);
  senza il file `lr_msg` e un tasto.
- `load_tap.asm` (`-DTAPE`, la build del nastro): la cartuccia dal nastro con LD-BYTES della ROM:
  il blocco seguente lungo 8192 byte (un header prima saltato). Intanto il messaggio sul blu (`lr_msg`, senza attendere un tasto: `LR_NO_KEYS`), il bordo blu tra le strisce; caricato, subito nero.
- `unpack.asm`: il decompressore di RIVERRAI.C (copiato a $6000) e i flussi compressi da
  `lz_pack.lua` nella compilazione: banco 0, il programma, il codice del banco 4.

## I file propri della build turbo

| file | cosa |
|---|---|
| `cfg.inc` | I moduli della build: `PN_ONE_SCREEN` / `PN_TWO_SCREENS`, `PN_RING_C000` / `PN_RING_8000`, `PN_SPR_MOVED` / `PN_SPR_PLAIN`, `PN_DECO_MOVED`, `PN_COLOUR`; `BUILD_TURBO` sceglie quelli della build turbo. |
| `pic_two.asm` (banco 7) | `pic_draw7`: l'immagine nello schermo non mostrato (B mentre è mostrato A, altrimenti A): `pt_hi` e `spr_draw7.scr` secondo lo schermo, il salto di `at_go` a `at_rows` o `at_rows_b` (i 18 blocchi delle righe del colore, una serie per schermo), `at_pic`, le righe (`pd_rows`), gli interrupt spenti per tutto il tempo; a `pp_end` `spr_draw7`, `pic_show`. `pic_flip` (all'INT: `pn_copy`, lo schermo mostrato con `pn_7ffd`). `pn_copy`, `pn_char2`, `pn_cp2`: il posto della lancetta in B allora (`pn_bwas`) e adesso, le posizioni segnate, ognuna da A a B in due cicli semplici attorno alla fine della riga di caratteri. |
| `render.asm` (`PN_RING_8000`) | `pd_rows` (la pagina $8000): il banco 5 a $C000 per le righe dello schermo A, il banco 7 tenuto per quelle di B; `pd_end` (quello dell'ultimo blocco: il suo stack la guardia `pd_af`, banco 7, `pp_end`). |
| `spr_plain.asm` (banco 7, `SPR_DRAW_AT`) | `spr_draw7`: le voci di `spr_tab`, le immagini non spostate, gli interrupt disattivati (`.ei`: rimessi com'erano), SP salvato in `sd_sp`. `.scr`: il primo byte della riga nello schermo disegnato; `.fits`: il codice secondo larghezza e spostamento, B e C le righe fino alla fine del carattere e dopo, SP l'immagine. Singoli e jet `SP_ROW2` (`POP DE`, spostati in E, D, A: a destra di n < 5, a sinistra di 8 − n), doppi `SP_ROW3` (`POP DE`, `DEC SP`, `POP AF`; AF' una parte del terzo), quadrupli `.w6` (3 `POP BC`, ogni byte attraverso `HT` con `SP_QB`), le righe con `INC H`, `DJNZ`, `.nx` (il carattere successivo, indietro attraverso `.nxj`), `.nxe` rimette lo stack. Il carro armato `.tk`: le sue righe con `POP` (maschera m0-m2, immagine p0-p2), a destra (`.tkr`) o a sinistra (`.tkl`) con le catene di passi `.tsrm`, `.tsrp`, `.tslm`, `.tslp` (7 byte a passo, una pagina, entrate dal loro byte basso), le loro fini (`.tsrmj` …) verso le scritture secondo il suo posto (`.tktab`: tutto sullo schermo; oltre il bordo sinistro i byte 1-3; oltre il destro 1-3 byte dalla colonna 31 all'indietro); `.tkd` la riga successiva. `.redge` un oggetto oltre il bordo destro, `.rbe` quello del proiettile. ~26 300 cicli per immagine (il giocatore a piena velocità dal ponte 50). |
| `spr_plain_init.asm` | Le immagini rese larghe 1,5 volte all'avvio, non spostate: `shapes_make`, `pl_make` (in `u1`, `u2`, `u4`, `ppl`, `pmis`), `tk_make` (6 byte per riga: la sua maschera e la sua immagine, entrambe le parità, un punto a destra), la v delle mappe. |
| `sp_tank.asm` (banco 0) | `sp_tank`: la voce del carro armato (il suo fotogramma nel banco 7). |
| `panel_put.asm` | `char_put` (`pc_char`), `needle_put` (`pc_needle`), `needle_off` (`pc_noff`): entrambe le build; nella build turbo nel banco 3 con i suoi glifi, le posizioni segnate in `pn_bits`, la lancetta in `pn_any`. |
| `lm_rl.asm`, `lm_drot.asm`, `lm_runs.asm`, `lm_draw.asm`, `lm_emit.asm`, `lm_tables.asm`, `late_cq.asm`, `late_deco.asm`, `late_emit.asm` | Il costruttore delle righe diviso per parti, ognuna inclusa dove stava nella build 128K (quella build identica byte per byte); la build turbo le assembla nel banco 4 a $C000 (`lm_image`), `render_line` il suo ingresso. |

## I file propri della build 48K (`BUILD_48K`, in lavorazione)

| file | cosa |
|---|---|
| `render48.asm` | L'immagine del 48K: un anello del codice delle linee. `render_line` (`rq_make`: colore e decorazione della linea più nuova in `rq_new`; la linea di 16 più vecchia (`rl_line`) dalla sua voce di `rq`: i suoi 30 byte in `rl_buf`, la sua decorazione con `pd_put`, poi `cl_gen`: il suo codice da destra, 15 `PUSH` e `JP (IY)`: $0000 con `PUSH AF`, $FFFF con `PUSH BC`, la prima altra parola una volta in DE e `PUSH DE`, il resto tramite HL con `LD HL,nn` o `LD H,n` / `LD L,n` dove è cambiato un byte; la parola in B, C, le parole di DE e HL nei suoi stessi `CP`, i `JR` verso i loro caricamenti cambiati una volta caricati), `cl_make` (il codice al posto successivo dell'anello, i pezzi di `rv_regs` in unità di 32 byte, tramite `cl_tmp` dove al pezzo manca `CL_MAX`), `cl_drop` (le linee più vecchie il cui codice è stato sovrascritto: `cl_black`; `CL_AGE` le tiene sotto 256), `pic_draw` (nera, o `rv_draw`; gli attributi del fiume dalla riga `RV_TOP`), `rv_draw` (gli sprite in `CO_LST` nell'ordine del 128K: quello di `spr_tab`, proiettile, missile, granata e carro per le loro chiavi, l'aereo per ultimo; `co_sort`: loro in `co_sq` per le coppie delle loro prime righe; poi `co_run` in main48.asm: le righe del fiume due alla volta da una pari (`rv_rows.two`), poi `co_mrow`: gli sprite accesi (`co_tab`, per i loro posti, $FF dopo) ognuno le sue due righe (`co_resume`), quelli che partono lì (`co_nk`, `co_nkp`) fra loro (`co_start`, su uno stack libero di `CO_STK`); le righe senza sprite in un colpo), `rv_rows` (righe da `rv_r1` ad A, il suo ciclo negli altri registri: HL' la fine della riga nello schermo (`rv_ix`), DE' la sua linea in `ln_lo` (`rv_ln`), B' le righe rimaste; in ognuna il codice della linea con `JP (IX)`, SP da HL', ritorno con `JP (IY)`; AF' tiene $0000), `sx_get`, `river_attrs`, `screen_attrs`. L'INT (`int48.asm`) rimette solo i 2 byte dello schermo sotto SP; lì anche `co_yield`, `co_resume`, `co_done` (BC, HL, IX, IY di uno sprite sul suo stack); `ih_ahead`: un frame che m48 ha eseguito prima del suo INT (quell'INT non ne esegue nessuno). |
| `spr_plain.asm` (`PN_48K`) | `spr_one`: una voce disegnata (SP salvato, `.drawn`); `.ei` un NOP; le immagini dei giocatori distinte dalle mappe degli oggetti a $80 (stanno nella pagina $8000). |
| `spr_plain_init.asm`, `sprites.asm`, `ds_obj.asm` (`PN_48K`) | `pl_make`: le righe pari dell'aereo e quelle della granata in `ppl`, quelle del carro nello schermo (`PL_TMP`) per `tk_make`; `sp_set`, `sp_seta`, `ds_obj` con `sx_get`. |
| `unpack.asm` (`PN_48K`) | A $6000: il flusso del banco 0, `load_rom`, il flusso del programma, `start`. |

Memoria (la build 48K): $4000 lo schermo; $5B00 8 caselle (all'avvio `ay_fntsc`, non usata);
$5C00 le variabili (`ay_fpal` $5C8F), `spr_tab` $5E00, il codice del rumore dell'AY `ay_noise`
$5EC0, i 128 byte dello stack sotto $6000; $6000 la RAM dell'Atari (una casella a $60E0, `ln_lo`,
`ln_hi` $6100, `rl_dots` $6300, le variabili di `rq` $64C8, una casella a $64E0, una a $6560,
`rq` $6580, i glifi del pannello `pn_wfont` $6B00, `pn_gmap` $6F00, 6 caselle a $6F40, 5 a $7040
dopo i caratteri del pannello, le tabelle delle collisioni $7100); $8000 il programma
(`render_line` $8291, `rv_draw` $87AC, `spr_draw7` $8F70) fino a $97B2, 2 caselle, `sm_map1`
$9800, `INT_TABLE` $9B00, `u1` $9C01, `ppl` $A0F9, `TK_AT` $A273, 115 caselle da $A620 (lì il
codice dell'avvio finché non ha girato) a $B47F; $B48D i dati della cartuccia; $C000 il gioco
(banco 0: `ay_frame` $F780, `gf_mid` $FA22, `collide` $FCBD), 8 caselle da $FF00. 147 caselle in
tutto, 146 necessarie.

## Gli strumenti (`src/pentagon/tools/`)

- `pncheck.cpp`: esegue la build di test (`-DTEST`) sul Pentagon di Xpeccy+ accanto al port in
  C++: lo stato del gioco, il generatore del fiume e il pannello dopo ogni fotogramma; il codice di
  ogni riga del fiume è decodificato e confrontato con la riga da cui è fatto, le righe di ogni
  immagine con le loro righe; l'anello non occupa mai una riga che serve ancora a un'immagine. Le
  sue opzioni sono nell'intestazione del file.
- `mktrd.py`: il disco (TRD o SCL) con RIVERRAI.B, RIVERRAS (il test di velocità), RIVERRAI.C (la
  build 128K), RIVERRAT (la build turbo) e, con la ROM, RIVERRAI.D.
- `mktap.py`: il nastro con il caricatore BASIC, "Speed", la build 128K, la build turbo e, con una
  ROM, la cartuccia; `rom2tap.py`, `rom2trd.py`: la tua ROM aggiunta a un nastro, a un disco.
- `pndetect.py`: il test di velocità (un frame contato a $8000, 35 cicli per conteggio; 3 000 o più:
  7 MHz e oltre), per il disco e il nastro.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` per routine (`symmap.py`: indirizzo e
  banco a $C000 nel nome di una routine).
- `cycles.py`: due file `PNCYC` a confronto: fotogrammi e lavoro dei cicli, quelli lenti.
- `beam.py`: le immagini di `PNBEAM` rispetto al raggio: la finestra di ciascuna e il suo inizio.
  (contato dal gestore dell'INT, 20-23 cicli dopo l'INT; i 17 989 del pennello sono la disposizione
  del Pentagon in Xpeccy+). `PNMACHINE=ZX128`: i 14 365 del 128K e 228 a riga. `PNTURBO=2`: nei cicli del processore, il doppio di quelli del raggio.
- `routes.sh`: le immagini lente sui semi 1-27 del giocatore inventato dal ponte 1 (FRAMES
  fotogrammi di gioco: 8 600 arrivano più o meno al ponte 10, 18 500 più o meno al 20), per seme, il
  loro numero, la somma e la peggiore: il guadagno di una modifica si misura su tutti, non su un
  percorso.
- `pncheck` con la build turbo: PNMACHINE=P1024, SCORPTP, ATMTP (PNATMWAIT); le scritture degli
  sprite verificate nei loro posti, il pannello di B uguale a quello di A quando B è mostrato;
  PNFRAMES (PNCOUNT), PNHEAVY con PNFRAMEPROF (PNFRAMEFROM), PNLONG, PNSHOT/PNSHOTN, PNSHOTHASH (PNHASH31).
- Le opzioni di misura di `pncheck`: PNOVLO/PNOVHI (più immagini in PNOVER), PNPHASE (i suoi cicli
  per parti del giro), PNSPRB, PNSND, PNSKIP (una riga per immagine: quanto darebbe al massimo
  saltare del lavoro: byte degli sprite sopra quelli vuoti, AY con POKEY invariato, parole già
  sullo schermo).
