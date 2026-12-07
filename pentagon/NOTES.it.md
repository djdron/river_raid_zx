# River Raid sul Pentagon 128 — note

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | Italiano | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Come è fatto il port per il Pentagon e cosa si è scoperto strada facendo, con i numeri. Il gioco
(la logica, il generatore del fiume, il posizionamento degli oggetti e le collisioni, il driver
audio) è il codice che tutti i port condividono in `src/`: ciò che si è imparato su di esso è in
[next/NOTES.it.md](../next/NOTES.it.md) del Next. Qui: ciò che è proprio del Pentagon
(`src/pentagon/`). Le routine una per una sono in [CODE.it.md](CODE.it.md).

## La macchina come è usata
- **Processore**: uno Z80 a 3,5 MHz, 71 680 tick per fotogramma (320 righe da 224). Nessuna
  contesa sul Pentagon: ogni banco è veloce come gli altri. Nessuna istruzione Z80N.
- **Memoria**: $4000-$7FFF è sempre il banco 5 (lo schermo A, poi le variabili, lo stack e la RAM
  dell'Atari a $6000), $8000-$BFFF sempre il banco 2 (il programma, la cartuccia a $A000); cambia
  solo $C000-$FFFF: banco 0 (il gioco), 3 (il codice delle righe del fiume), 7 (le immagini degli
  oggetti e le loro mappe), 6 (le immagini dei giocatori, i caratteri del pannello). Un banco si
  inserisce scrivendo sul posto l'intero valore di $7FFD (`BANK n`: la ROM 48K, lo schermo A, il
  banco n): niente ricorda quale banco è inserito.
- **Lo schermo**: solo lo schermo A. Lo schermo B (banco 7) non è mai mostrato: la sua memoria
  contiene sprite.
- **Interrupt**: IM 2 (la tabella a $5B00, un JP a $5C5C). Sono spenti tutto il tempo tranne
  all'`EI` / `HALT` da cui parte il ciclo di ogni immagine; l'INT termina solo quell'HALT (`irq` è
  un `RET`).

## Il ciclo (`main_frame`)
Un'immagine ogni 2 fotogrammi del gioco:

1. `EI`, `HALT`: l'INT da cui parte il ciclo.
2. Il resto del fotogramma dell'immagine precedente (`gf_c`: `vbi`, `pn_frame` il pannello,
   `ay_frame` i toni).
3. L'inizio del fotogramma successivo (`gf_a`: `read_input`, `prepare`, `display`).
4. `pic_sort` (gli sprite per righe), un'attesa (sotto), poi `pic_draw`: l'immagine del fotogramma
   prima, nello schermo A, con gli interrupt spenti. Finisce dopo l'INT successivo, che non viene
   accettato.
5. Il resto di quel fotogramma (`gf_b`: `main_loop`; `gf_c`).
6. Il fotogramma dell'immagine successiva (`gf_a`: il suo `display` imposta le voci degli sprite,
   `spr_on`; `gf_b`), poi `pic_start`: l'immagine è pronta.

Quando il lavoro supera 2 fotogrammi, l'HALT aspetta l'INT dopo: l'immagine ha preso 3 fotogrammi
e il gioco va tanto più piano.

## Disegnare dietro il raggio
Sul Pentagon di Xpeccy+ il raggio legge la riga di schermo r da 17 990 + 224 r tick dopo l'INT,
per 128 tick. Una riga si può scrivere quando il raggio l'ha letta, e va finita prima che la
rilegga un fotogramma dopo: ogni riga ha una finestra di un fotogramma. Il fiume è disegnato
dall'alto in basso (~290 tick per riga: più lento dei 224 del raggio, quindi non lo raggiunge
mai), poi gli sprite, ordinati per prima riga (senza ordine uno sprite in alto disegnato per
ultimo può mancare la scadenza della sua riga). `PNBEAM` registra le scritture di ogni immagine
per riga e `tools/beam.py` calcola quali istanti di partenza vanno bene: ogni immagine delle prove
va bene con una partenza da ~21 100 a ~37 600 tick dopo l'INT.

Su uno Spectrum nulla dice l'ora, quindi l'attesa prima di disegnare è calcolata da ciò che è
venuto prima: `display` costa circa 9 500 + 1 750 tick per sprite dell'immagine (i suoi
sprite), e l'attesa completa il resto fino a `PIC_AT` (24 000 tick; un'immagine tutta nera 2
500 in più: le sue righe sono più veloci del fascio, quindi decide l'ultima riga). In un
fotogramma di riavvio gli sprite non sono contati: la sua visualizzazione non fa il loro lavoro
(le voci dei giocatori restano com'erano). Un'immagine tutta nera non ha sprite, e dopo di essa
un ciclo la rende più lunga di un fotogramma (`PIC_BLACK_PAD`), così supera l'INT successivo
come le altre: anche i cicli di un riavvio durano 2 fotogrammi, non 1 (il gioco non accelera
mentre lo schermo è nero). Fuori dalla sua finestra: 0 su 1 499 immagini nel modo attract, 0 su
7 499 dal ponte 5 e su 14 999 dal ponte 80 senza schianti, 1 su 7 499 dal ponte 80 con schianti
frequenti (un fotogramma pesante: la sua immagine 141 tick in ritardo). Nelle immagini lente
l'attesa è in media ~2 200 tick; in quelle pesanti nessuna.

## Il fiume
- **L'immagine di una riga** (`render_line`, a `push_line`): `rl_make` prende i numeri della riga
  (i suoi varchi d'acqua e di riva, spans.asm, come su TS-Conf) e i suoi motivi secondo il suo
  posto (`drot`: la riva, il bordo, l'acqua); `rl_draw` ne disegna i 30 byte in `rl_buf` in una
  passata da sinistra, tratto per tratto (`rl_run`: i byte interi di un tratto e le sue estremità
  con maschera); la riga di una decorazione va sopra (`pn_deco`, `rd_c0`-`rd_c3`).
- **Il suo codice** (`cl_line`): da destra, una parola come quella in DE: `PUSH DE`; $FFFF (nero):
  `PUSH BC` (BC vale $FFFF mentre si disegna l'immagine); altrimenti `LD DE,nn` / `PUSH DE`. Poi
  `LD HL` con il codice della riga prima (la riga di schermo successiva) e `JP (IY)`. Al massimo
  65 byte.
- **L'anello**: banco 3, $C000-$FEFF (16 128 byte); il codice di ogni riga dopo quello prima (di
  nuovo dall'inizio dove il più lungo non ci starebbe), il suo posto in `ln_lo` / `ln_hi` secondo
  il suo numero. Un'immagine ha bisogno delle 161 più recenti; una riga nuova prende il posto di
  una di ~256 prima.
- **L'immagine** (`pic_draw`): banco 3 inserito, BC $FFFF; la riga in alto nera; le righe 1-159 un
  blocco ciascuna (`pp_rows`, fatti all'avvio: `LD SP` con la fine della riga nello schermo A,
  `LD IY` con il blocco seguente, `JP (HL)`), il codice della riga la spinge e torna indietro.
  Poi `spr_draw`.
- **Costo**: in un'immagine lenta il codice delle righe ~38 600 tick e i blocchi ~4 500; i soli
  15 `PUSH` per riga sarebbero ~26 400. `PUSH BC` per il nero ha portato giù il codice delle righe
  da ~40 200.

## Sprite
- **Voci** (`sprites.asm`): una per slot di oggetto (`ds_obj`, da `display`), una per giocatore
  (`spr_players`: l'aereo, il suo proiettile, il carro armato, il missile dell'elicottero, il
  proiettile del carro), impostate solo nel fotogramma dell'immagine (`spr_on`): la prima riga, le
  righe, il byte, lo spostamento (0-7), la larghezza e l'immagine.
- **Le loro immagini** (`shapes_make`, all'avvio): ogni riga 1,5 volte più larga e spostata a
  destra di 0-7 punti, un byte in più per riga. Dimensione singola: 12 punti, secondo la parità
  del primo clock (2, 1, 2, 1… o 1, 2, 1, 2…), 3 byte; doppia 4 byte; quadrupla 7. Le righe degli
  oggetti per dimensione (sm_map1, sm_map2, sm_map4: riga r delle forme della cartuccia → j) nel
  banco 7: 168 righe singole × 16 blocchi × 3 byte, 40 doppie × 8 × 4, 80 quadruple × 8 × 7. I
  fotogrammi dei giocatori senza le righe vuote sopra e sotto (`pl_make`, `pl_trim`) nel banco 6:
  207 righe × 16 × 3, il missile × 8 × 4. L'unica riga del proiettile in 16 modi in `bl_tab`.
- **Disegno** (`spr_draw`, banco 2 a $9E00): sprite per sprite secondo le righe (`sd_order`): il
  suo banco inserito (di un oggetto il 7: la sua immagine secondo la sua mappa, `.place`; di un
  giocatore il 6), poi 3, 4 o 7 byte per riga in OR, o 3 in XOR; i 3 byte del proiettile dai
  registri. ~155 tick per riga singola.
- **Prima**: i singoli erano spostati con i registri (~225 tick per riga), i doppi e i quadrupli
  con le tabelle delle collisioni (HT); con due schermi nel banco 7 restavano solo 52 byte per le
  immagini. Uno schermo ha liberato il banco 7, e spostare prima tutte le immagini ha portato
  spr_draw da ~21 400 a ~18 300 tick in un'immagine lenta.

## Il pannello
`pn_frame` (dopo ogni fotogramma del gioco): le posizioni cambiate dal gioco (`pf_dirty`), e dopo
un reset tutte, 10 per fotogramma; `char_put` mette un carattere largo 12 punti (il suo glifo
allargato all'avvio nel banco 6, `pn_widen`) al suo posto nello schermo A, uno dispari dalla metà
di un byte; `needle_put` la lancetta del carburante. Nelle righe 160-191; niente scritta
scorrevole, niente logo.

## Suono
I toni puri sull'AY (`sound_ay.asm`, il codice condiviso con il Next e TS-Conf in
`src/ay_tones.asm`): il canale 1 di POKEY (il bip dell'avvio, gli eventi, il bip del carburante
basso, il motore) su A, il 3 (lo sparo, una vita bonus) su C, il 2 (il missile dell'elicottero) e
il 4 (il proiettile del carro) su B. Dopo ogni fotogramma del gioco, subito fuori. Niente rumore:
le esplosioni, il fruscio del fiume.

## L'avvio e il disco
- **Il disco** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: carica il file seguente e lo avvia),
  `RIVERRAI.C` (il programma e il banco 0 compressi da `lz_pack.lua`: ~12 000 byte), e con la tua
  ROM `RIVERRAI.D`. `.scl` o `.trd`.
- **Decompressione** (`unpack.asm`): RIVERRAI.C è caricato 4K prima della fine del programma; il
  decompressore si copia a $6000 e decomprime prima il banco 0, poi il programma sopra il file.
- **La cartuccia** (`load_rom.asm`): tramite TR-DOS (#3D13): unità A, poi B, il catalogo letto,
  RIVERRAI.D (in qualunque maiuscolo/minuscolo) a $A000. Un errore di disco (nessun disco, non
  formattato) torna senza la domanda di TR-DOS (la sua via verso il BASIC intercettata). Senza: un
  messaggio, poi di nuovo dopo un tasto.
- **Lo schermo**: gli attributi dello schermo A neri dall'avvio fino alla prima immagine
  (`pic_draw`); nel frattempo si fanno le immagini degli sprite.

## Velocità
Tick delle immagini lente (che prendono 3 fotogrammi), il giocatore inventato dal ponte 5, che non
può schiantarsi (`PNOVER`, `tools/over.py`): ~151 700 per immagine contro 143 360 in 2 fotogrammi.

| parte | tick |
|---|---|
| il codice delle righe (il fiume) | 38 100 |
| `spr_draw` | 18 000 |
| `dh_pf` (i giocatori contro il fiume) | 9 500 |
| `display` | 9 900 |
| `cl_line` + `rl_run` + `rl_make` + `rl_draw` (righe nuove) | 17 700 |
| `ds_edge_test` | 5 800 |
| i blocchi tra le righe | 4 500 |
| `sp_set` | 4 300 |
| `pic_sort` | 2 700 |
| l'attesa prima dell'immagine | 2 200 |

## Provato e scartato
- **Due schermi** (disegnato in B mentre è mostrato A, scambiati a un INT): ciò che il port aveva
  prima. Dal ponte 5: 23,1 immagini e 45,9 fotogrammi di gioco al secondo; uno schermo con tutto
  quanto sopra: 23,2 e 46,1.
- **Disegnare nell'INT** dopo un'attesa fissa di ~25 000 tick: 21,8 e 43,4.
- **Fare il codice delle righe nuove nell'attesa**: una riga prende 4 000-9 500 tick, e niente
  dice quanti ne sono passati, quindi ci stanno al massimo 2 righe e ~10 000 restano di attesa.
- **La preparazione di spr_draw nell'attesa** (indirizzo, immagine e banco di ogni sprite in una
  lista): 6 100 tick per 3 100 in meno di disegno, e le immagini pesanti partivano troppo tardi:
  1 617 su 14 999 fuori dalla finestra.
- **Ordinare gli sprite dall'ultima voce**: più caro (4 000 contro 2 600): gli slot sono per lo più
  già in ordine dalla prima.
