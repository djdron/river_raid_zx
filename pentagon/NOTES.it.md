# River Raid sul Pentagon 128 — note

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | Italiano | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Come è fatto il port per il Pentagon e cosa si è scoperto strada facendo, con i numeri. Il gioco
(la logica, il generatore del fiume, il posizionamento degli oggetti e le collisioni, il driver
audio) è codice comune a tutti i port, in `src/`: ciò che se ne è imparato è in
[next/NOTES.it.md](../next/NOTES.it.md) per il Next. Qui ciò che è proprio del Pentagon
(`src/pentagon/`). Le routine una per una: [CODE.it.md](CODE.it.md).

## La macchina come è usata
- **CPU**: Z80 a 3,5 MHz, 71 680 cicli per fotogramma (320 righe da 224). Il Pentagon non ha
  rallentamenti: ogni banco è veloce quanto gli altri. Niente istruzioni Z80N.
- **Memoria**: $4000-$7FFF sempre il banco 5 (lo schermo A, poi variabili, stack e la RAM
  dell'Atari a $6000), $8000-$BFFF sempre il banco 2 (il programma, la cartuccia a $A000); cambia
  solo $C000-$FFFF: banco 0 (il gioco), 3 (il codice delle righe del fiume e di colore), 7 (le
  immagini degli oggetti e le loro mappe), 6 (le immagini dei giocatori, i caratteri del
  pannello), 4 (i fotogrammi del carro, codice copiato all'avvio), 1 (le decorazioni). Un banco si
  accende scrivendo sul posto tutto il valore di $7FFD (`BANK n`: ROM 48K, schermo A, banco n):
  quale banco è acceso non è salvato da nessuna parte.
- **Schermo**: solo lo schermo A. Lo schermo B (banco 7) non è mai mostrato: nella sua memoria ci
  sono gli sprite.
- **Interrupt**: IM 2 (tabella a $5B00, JP a $5C5C). Sono spenti sempre, tranne l'`EI` / `HALT`
  con cui comincia il ciclo di ogni immagine; l'INT termina solo quell'HALT (`irq` è `RET`).

## Il ciclo (`main_frame`)
Un'immagine ogni 2 fotogrammi di gioco:

1. `EI`, `HALT`: l'INT con cui comincia il ciclo.
2. Il resto del fotogramma dell'immagine precedente (`gf_c`: `vbi`, `pn_frame` il pannello,
   `ay_frame` il suono).
3. L'inizio del fotogramma successivo (`gf_a`: `read_input`, `prepare`, `display`).
4. L'attesa (sotto), poi `pic_draw`: l'immagine del fotogramma precedente nello schermo A,
   interrupt spenti. Finisce dopo l'INT successivo, che non è accettato.
5. Il resto di questo fotogramma (`gf_b`: `main_loop`; `gf_c`).
6. Il fotogramma dell'immagine successiva (`gf_a`: il suo `display` riempie le voci degli
   sprite, `spr_on`; `gf_b`), poi `pic_start`: l'immagine è pronta.

Quando il lavoro non sta in 2 fotogrammi, l'HALT aspetta l'INT successivo: l'immagine ha preso 3
fotogrammi, e il gioco va altrettanto più lento.

## Disegnare dietro il raggio
Sul Pentagon in Xpeccy+ il raggio legge la riga r dello schermo a partire da 17 990 + 224 r cicli
dopo l'INT, per 128 cicli. Una riga si può scrivere quando il raggio l'ha già letta, e bisogna
finire prima che la legga un fotogramma dopo: ogni riga ha una finestra di un fotogramma. A
colori vengono prima le righe di colore (il loro codice, 18 righe da 30 attributi), poi il fiume
dall'alto in basso (~290 cicli per riga: più lento del raggio con i suoi 224, quindi non lo
raggiunge mai), poi gli sprite in ordine fisso, prima quelli in alto (proiettile, missile,
granata, gli slot degli oggetti dall'alto in basso, carro, aereo in basso): gli sprite sono
disegnati prima, più lontano dal raggio. `PNBEAM` scrive le scritture di ogni immagine per riga, e
`tools/beam.py` calcola quali momenti d'inizio vanno bene: con l'ordine del fiume e degli sprite
di ora, ogni immagine della modalità demo va bene per un inizio da ~20 500 a ~31 100 cicli dopo
l'INT, quelle del giocatore inventato dal ponte 80, indistruttibile, da ~21 500 a ~22 600.
L'inizio del pennello è stato verificato con la disposizione del fotogramma del Pentagon in
Xpeccy+ (448 × 320 punti: l'INT alla riga 287, punto 384; lo schermo dalla riga 48, punto 74:
17 989 cicli); `beam.py` conta dal gestore dell'INT (`INT_AT`), 20-23 cicli dopo, quindi le sue
finestre sono altrettanto più prudenti del necessario.

Sullo Spectrum niente dice che ora è, quindi l'attesa prima del disegno si calcola da ciò che è
venuto prima: `display` costa circa 9 500 + 1 750 cicli per sprite dell'immagine (i suoi sprite),
e l'attesa completa il resto fino a `PIC_AT` (24 000 cicli; un'immagine tutta nera 2 500 in più:
le sue righe sono più veloci del raggio, quindi decide l'ultima riga). Nel fotogramma di un reset
gli sprite non si contano: il suo display non fa il loro lavoro (le voci dei giocatori restano
com'erano). Un'immagine tutta nera non ha sprite, e dopo il ciclo la rende più lunga di un
fotogramma (`PIC_BLACK_PAD`), perché passi l'INT successivo come le altre: anche i cicli di un
reset durano 2 fotogrammi, non 1 (finché lo schermo è nero, il gioco non è più veloce).

Misurato, il lavoro prima dell'immagine è ~7 300 + 1 000-1 150 cicli per sprite, e con gli stessi
sprite varia di ±5 000: la formula è troppo lunga per pochi sprite (2 500-4 000 attesi per niente;
quelle immagini sono comunque veloci) e da 8 sprite non dà attesa. Un'immagine lenta comincia
tardi per il lavoro prima di lei (`gf_c`, `gf_a`: soprattutto `display`), non per l'attesa, che in
quasi tutte è la minima (842 cicli: contare gli sprite). L'attesa non può sapere quanto è durato
quel lavoro: alcune immagini cominciano troppo presto, le righe in alto scritte prima che il
pennello le legga (dal ponte 80 senza potersi schiantare 407 su 15 000, di ~470 cicli, al massimo
~2 400, 10 righe; sui ponti 1-10 133 su 4 500). La quarta colonna di `PNCYC` è l'attesa di ogni
ciclo.

## Il fiume
- **L'immagine di una riga** (`render_line`, in `push_line`): `rl_make` prende i numeri della riga
  (gli intervalli d'acqua e di riva, spans.asm, come TS-Conf), i suoi motivi secondo tonalità e
  posto (pochi punti per la riva, il bordo un punto sì e uno no, l'acqua vuota); una riga
  semplice (due o quattro rive, nessuna decorazione: `cq_make`) diventa subito codice dalle sue
  rive (`cq_body`: tratti di parole intere, il bordo di ogni riva un pezzo pronto, `cq_pieces`,
  `cq_road` secondo la tonalità della riva); altrimenti `rl_draw` ne disegna i 30 byte in
  `rl_buf` tratto per tratto (`rl_run`), sopra la riga della decorazione (`pn_deco`, `dk_put` dalle
  decorazioni spostate all'avvio nel banco 1).
- **Il suo codice** (`cl_line`): da destra a sinistra, una parola come quella in DE: `PUSH DE`;
  $FFFF (nero): `PUSH BC` (BC = $FFFF mentre si disegna un'immagine); $AAAA (riva chiara):
  `PUSH AF`; altrimenti `LD DE,nn` / `PUSH DE`. Poi `LD HL` con il codice della riga precedente
  (la riga successiva dello schermo) e `JP (IY)`. Al massimo 65 byte.
- **L'anello**: banco 3, $C000-$F4FF; il codice di ogni riga dopo il precedente (di nuovo
  dall'inizio dove la più lunga non ci starebbe), il suo posto in `ln_lo` / `ln_hi` secondo il
  numero di riga. Un'immagine ha bisogno delle 161 più nuove; una riga nuova prende il posto di
  una di ~256 righe prima.
- **Il colore** (a colori: `colour_on`, tasto C): un blocco di 8 righe ha una riga di attributi,
  calcolata alla sua riga di mezzo (`at_make`: celle di riva verdi, celle con acqua ciano, la
  strada bianca) e trasformata in codice come una riga (`at_build`: `PUSH BC` verde, `PUSH AF`
  ciano, `LD DE,nn` / `PUSH DE`), 32 posti a $F500 nel banco 3. Un'immagine li esegue per primi
  (`at_go`, `at_rows`: blocchi propri); le prime 16 righe del fiume sono nere.
- **Un'immagine** (`pic_draw`): banco 3 acceso; il suo primo salto si imposta quando cambia il
  tipo d'immagine (`at_kind`: a colori le righe di colore, altrimenti subito il fiume); BC $FFFF,
  AF $AAAA; le righe 0-159 tramite un blocco (`pp_rows`, fatti all'avvio: `LD SP` con la fine
  della riga nello schermo A, `LD IY` con il blocco successivo, `JP (HL)`), il codice della riga la
  scrive e salta indietro. Poi `spr_draw`.
- **Righe semplici** (`cq_make`, `cq_body`): due rive o quattro (un'isola), le parole della
  decorazione in un tratto di riva (`cq_deco`, `dk_putb`: il motivo della riva AND la sua
  maschera, OR il suo disegno, in `rl_buf`; `cq_bank` le mette come `LD DE,nn` / `PUSH DE`), o
  sopra la parola di un pezzo di riva (`dk_putbx`, `cq_bodyx`: quella parola sostituita in
  `cq_pieces` mentre si fa il codice della riga, `cq_fix` la rimette; le rive gemelle di un'isola,
  `cq_bankb`), e un'isola stretta le cui due rive stanno in una parola (`cq_bodyj`, `cq_join`: la
  parola da entrambe con `cr_masks`). La pagina dei pezzi secondo la fase della riga (`cq_hi4`, da
  `rl_cache`).
- **Costo**: in un'immagine lenta il codice delle righe ~39 100 cicli e i blocchi ~4 000; solo 15
  `PUSH` per riga sarebbero ~26 400. Una riga nuova ~3 300 cicli (una semplice ~5 500 con la parte
  del gioco); un'immagine ha al massimo 4 righe nuove. Una riga con decorazione ~2 500 in più
  (~3 600 con una larga, la montagna dell'isola): le sue parole passano da `rl_buf` (il banco
  delle decorazioni e quello dell'anello stanno entrambi a $C000), ogni parola nel codice
  `LD DE,nn` / `PUSH DE`, la riga di colore di nuovo.

## Sprite
- **Voci** (`sprites.asm`): una per slot d'oggetto (`ds_obj`, da `display`), una per giocatore
  (`spr_players`: aereo, il suo proiettile, carro, missile dell'elicottero, granata), riempite
  solo nel fotogramma di un'immagine (`spr_on`), nell'ordine del disegno: prima riga, numero di
  righe, byte, spostamento (0-7), larghezza e immagine.
- **Le loro immagini** (`shapes_make`, all'avvio): ogni riga 1,5 volte più larga e spostata a
  destra di 0-7 punti, un byte in più per riga. Singole: 12 punti, secondo la parità del primo
  clock (2, 1, 2, 1… o 1, 2, 1, 2…), 3 byte; doppie 4 byte; quadruple 7. Le righe degli oggetti per
  dimensione (sm_map1, sm_map2, sm_map4: riga r delle forme della cartuccia su j) nel banco 7: 168
  righe singole × 16 blocchi × 3 byte, 40 doppie × 8 × 4, 80 quadruple × 8 × 7. I fotogrammi dei
  giocatori senza righe vuote sopra e sotto (`pl_make`, `pl_trim`) nel banco 6: 207 righe × 16 ×
  3, il missile × 8 × 4. I fotogrammi del carro con maschera (i suoi punti e i vicini) nel banco 4
  (`tk_make`). La riga del proiettile in 16 modi in `bl_tab`, larga 2 punti con qualsiasi parità.
- **Per immagine**: il deposito di carburante e l'aereo del giocatore sempre con l'immagine dei
  clock pari (la più spessa), la mongolfiera con una mista (le funi sottili da entrambi i lati:
  `sp_seta`, `sp_setb`); le righe del ponte retinate con $77 / $DD (`bd_make`), più scure della
  strada.
- **Disegno** (`spr_draw`, a $A000, copiato dal banco 4 all'avvio): ogni voce l'indirizzo della
  sua riga nello schermo A tramite `sd_rlo` / `sd_rhi`, il suo banco acceso (un oggetto 7:
  l'immagine tramite la mappa e `sd_base`; un giocatore 6), poi secondo la larghezza: 3 o 4 byte
  per riga tramite `POP` e OR, 7 in OR, i jet 3 in XOR, il carro con la maschera (AND, poi OR), i
  3 byte del proiettile dai registri. Le righe alternano da sinistra a destra e ritorno (le righe
  dispari delle immagini salvate al contrario all'avvio, `zz_make`; la direzione della prima riga
  secondo un bit del suo indirizzo): nessun `DEC L` indietro all'inizio della riga.
- **Prima**: le singole si spostavano con i registri (~225 cicli per riga), doppie e quadruple con
  le tabelle delle collisioni; poi tutte le immagini sono diventate già spostate (~18 300 cicli in
  un'immagine lenta), `POP` e indirizzi delle righe da una tabella, nessun ordinamento (l'ordine è
  fisso), e le righe alternate: ora ~16 500 in un'immagine lenta (i ~13 200 contati prima erano il profilo che chiamava una parte
  di essi con le etichette dell'avvio: `tools/symmap.py` ora le lascia fuori).

## Il pannello
`pn_frame` (dopo ogni fotogramma del gioco): le posizioni che il gioco ha cambiato (`pf_dirty`),
e dopo un reset tutte, 10 per fotogramma; `char_put` mette un carattere largo 12 punti al suo
posto nello schermo A, 8 righe senza ciclo: uno pari da un byte (`pn_wfont`, allargato all'avvio
nel banco 6, `pn_widen`, ogni punto per 2, 1, 2, 1…), uno dispari da metà byte (`pn_wofont`: lo
stesso spostato di 4 punti all'avvio): ~1 000 cicli, prima ~1 900. `needle_put` mette la lancetta
del carburante con OR, tenendo i 20 byte sotto (`pn_under`); quando si sposta, `needle_off` li
rimette (prima si ridisegnavano i caratteri della scala: ~1 200 cicli in meno a spostamento,
~3 400 al bordo di un carattere). La lancetta si ridisegna solo quando si è spostata e dopo che
tutto il pannello è disegnato (tolta prima): i caratteri che cambiano (il punteggio, il ponte) non
sono mai sotto. Nelle righe 160-191; niente riga che scorre, niente logo.

## Il suono
Tutto sull'AY (`src/ay_one.asm`, `src/sound_ay_noise.asm`, comuni con il suono di TS-Conf e del
Next a 3,5 MHz; i toni puri tramite `src/ay_tones.asm`, come su tutte le macchine): il canale
POKEY 1 (segnale di partenza, eventi, avviso carburante basso, motore) su A, 3 (colpi, vita bonus)
su C, 2 (missile dell'elicottero, esplosioni) e 4 (granata del carro) su B, 2 prima di 4. Il
rumore del POKEY (il contatore a 17 bit: il rombo del motore, uno schianto, le esplosioni, lo
scoppio di una granata) è il rumore dell'AY (il più lento, periodo 31) attraverso un tono basso di
16 × (AUDF + 1): rumore solo finché il tono è alto, così rimbomba più o meno alla stessa altezza
dell'Atari. Il missile (il contatore a 4 bit del POKEY) è un tono di 27 × (AUDF + 1) con il
rumore: un ronzio. Dopo ogni fotogramma di gioco escono solo i registri cambiati (`ay_out`,
`ay_shown`).

## Avvio e disco
- **Il disco** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: carica il file successivo e lo avvia),
  `RIVERRAI.C` (il programma, il banco 0 e il codice del banco 4, compressi da `lz_pack.lua`), e con
  la tua ROM `RIVERRAI.D`. `.scl` o `.trd`.
- **Decompressione** (`unpack.asm`): RIVERRAI.C si carica sotto la fine del programma; il
  decompressore si copia a $6000 e decomprime prima il banco 0, poi il programma sopra il file.
- **La cartuccia** (`load_rom.asm`): tramite TR-DOS (#3D13): unità A, poi B, lettura del catalogo,
  RIVERRAI.D (in qualsiasi maiuscolo/minuscolo) a $A000. Un errore del disco (nessun disco, non
  formattato) torna senza la domanda del TR-DOS (la sua uscita al BASIC è intercettata). Senza il
  file un messaggio, poi di nuovo dopo un tasto. Il font del sistema che le serve si carica sopra
  tabelle che si riempiono solo quando il fiume scorre.
- **Il lavoro dell'avvio**: le immagini degli sprite, i caratteri del pannello, le decorazioni
  spostate, i fotogrammi del carro, le righe dispari delle immagini rovesciate, il ponte retinato;
  poi il codice del banco 4 va al suo posto (`at_install`: `spr_draw`, il codice del colore, il
  rumore dell'AY), e per ultimo `lt_install` copia il codice che all'avvio non serve
  (`render_late.asm`: il codice delle righe semplici, le decorazioni su una riga, `sd_base`,
  `pl_base`) sopra il codice proprio dell'avvio. Gli attributi dello schermo A sono neri fino alla
  prima immagine.
  La prima immagine imposta le righe del pannello (carta bianca); quelle del fiume le imposta
  `at_kind` dalla successiva (a colori le 16 righe sopra il fiume restano nere).

## Velocità
A colori, il giocatore inventato dal ponte 5, senza potersi schiantare, 15 000 fotogrammi: 29
immagini su 7 499 prendono 3 fotogrammi (26 in gioco); il loro lavoro (`PNOVER`, `tools/over.py`)
~145 400 cicli a immagine contro 143 360 in 2 fotogrammi.

| parte | cicli |
|---|---|
| il codice delle righe (il fiume) | 39 100 |
| `spr_draw` | 16 500 |
| `display` | 10 700 |
| fare le righe nuove (`cq_body`, `cq_bank`, `cq_make`, `cl_line`, `rl_make`, `dk_putb`, `draw_line`) | 16 000 |
| `dh_pf` (i giocatori contro il fiume) | 5 100 |
| i blocchi tra le righe | 4 000 |
| `move_objects` | 3 500 |
| `sp_set` | 3 200 |
| l'attesa prima dell'immagine | 2 200 |
| `at_build` | 1 900 |
| `ds_edge_test` | 1 600 |
| `dh_obj` | 1 400 |

Sui ponti 1-10 (il giocatore inventato, senza potersi schiantare, 9 000 fotogrammi) sono lente 7
immagini su 4 500 in gioco: una quando si colpisce un ponte (+300 cicli) e sei sopra l'isola con
la montagna del ponte 10 (da +600 a +5 600): le sue 4 righe nuove a immagine tutte con la
decorazione larga (ognuna ~3 600 in più), gli slot spostati per un oggetto nuovo
(`scroll_objects`, ~2 700).

`PNCYC` (fotogrammi, lavoro e attesa di ogni ciclo) e `tools/cycles.py` confrontano due build ciclo
per ciclo sulla stessa partita; così è stato misurato ogni cambiamento qui sotto.

Cosa l'ha reso più veloce dalla prima versione (le parti del codice comune in
[../CODE.it.md](../CODE.it.md)): il controllo del bordo di un oggetto tiene per slot l'acqua più
stretta sulle sue righe (`es_tab`: entrambi gli intervalli, la sua larghezza), anche mentre è
tagliato alla fine del fiume, e si fa solo dove il gioco lo legge (`moveObjects`: un fotogramma
ogni due dell'oggetto, sveglio; così anche il port C++), il carro sulla strada di riva tiene gli
intervalli di riva sulle sue righe e il suo risultato finché sta fermo (come la sua prima riga che
tocca, quindi anche tagliato alla fine del fiume), nessuna collisione con le esplosioni (il gioco
non reagisce a nessuna; così anche il port C++), le righe dell'aereo e del carro contro il fiume
in un ciclo breve proprio, missili e proiettili come un unico rettangolo, gli oggetti sopra tutti
e tre gli sprite saltano i loro test di collisione (`ds_lmin`), le righe degli sprite alternate
(sopra), le righe di colore prima delle righe del fiume; le righe delle decorazioni trovate
dall'ultima e messe nelle parole di una riga semplice (anche sopra la parola di un pezzo di riva),
le isole strette come righe semplici, i caratteri del pannello spostati in anticipo e la
lancetta tolta con i byte sotto.

## Provato e scartato
- **Due schermi** (disegnare in B mentre si mostra A, scambio all'INT): così era il port prima.
  Dal ponte 5: 23,1 immagini e 45,9 fotogrammi di gioco al secondo; uno schermo allora: 23,2 e 46,1.
- **Disegnare nell'INT** dopo un'attesa fissa di ~25 000 cicli: 21,8 e 43,4.
- **Fare il codice delle righe nuove durante l'attesa**: una riga prende 4 000-9 500 cicli, e
  niente dice quanto è passato, quindi ci stanno al massimo 2 righe, e ~10 000 si aspettano lo
  stesso.
- **Preparare spr_draw durante l'attesa** (indirizzo, immagine e banco di ogni sprite in una
  lista): 6 100 cicli per 3 100 di disegno in meno, e le immagini pesanti cominciavano troppo tardi.
- **Ordinare gli sprite per riga**: l'ordine fisso (prima quelli in alto) sta altrettanto bene nel
  raggio e non costa nulla.
- **Spalmare il lavoro sui fotogrammi successivi** (parte dell'immagine disegnata dopo): non serve;
  è il lavoro stesso che deve essere meno.
- **Riusare il codice di una riga già fatta prima**: righe vicine differiscono nel motivo della
  riva; uguali a 2-4 righe prima solo nel 13-20% dei casi.
- **`PUSH` srotolati dei tratti** (ingresso con un `JR` calcolato): la maggior parte dei tratti è
  di 1-3 parole, quindi è risultato più lento.
- **Tagliare le righe vuote degli sprite** per le collisioni, per fotogramma o secondo il
  fotogramma più grande: più lento che controllarle.
- **Acqua blu** (carta 1): i gradini degli attributi lungo la riva si notano troppo.
- **Una formula d'attesa più stretta**: le immagini lente hanno già l'attesa minima; renderebbe
  solo meno frequenti le partenze anticipate (sopra) e più veloci le immagini veloci.
- **Righe (parte di una) nell'attesa**: l'attesa in un'immagine lenta è in media ~3 500
  (840-1 360 nella maggior parte), una riga ~5 500.
- **Una decorazione pronta per ognuno dei 3 motivi della riva** (le sue parole o il suo codice):
  18 000 o 36 000 byte invece dei 12 000 di maschere e disegni di ora (nel banco 1 ne restano
  ~4 300 liberi).
- **La risposta di `cq_deco` tenuta per la riga successiva**: ~230 cicli a riga, e la sua chiave
  (le parole della decorazione e delle rive) uguale solo nel 44%: le rive dell'isola vanno di
  sbieco.
- **`ds_edge_test` che prova prima l'intervallo dove l'oggetto era l'ultima volta**, l'acqua più
  stretta di ogni intervallo calcolata solo quando serve: le righe dell'intervallo 1 restavano
  indietro, e il caso tagliato alla fine del fiume (che conta su di esse) si perdeva: più lento.
