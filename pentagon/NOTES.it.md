# River Raid sul Pentagon 128 — note

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | Italiano | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Come è fatto il port per il Pentagon e cosa si è scoperto strada facendo, con i numeri. Il gioco
(la logica, il generatore del fiume, il posizionamento degli oggetti e le collisioni, il driver
audio) è codice comune a tutti i port, in `src/`: ciò che se ne è imparato è in
[next/NOTES.it.md](../next/NOTES.it.md) per il Next. Qui ciò che è proprio del Pentagon
(`src/pentagon/`). Le routine una per una: [CODE.it.md](CODE.it.md).

## La macchina come è usata
- **CPU**: Z80 a 3,5 MHz, 71 680 cicli per fotogramma (320 righe da 224). Il Pentagon non ha
  rallentamenti: ogni banco è veloce quanto gli altri. Niente istruzioni Z80N. Lo ZX Spectrum 128K
  (+2) esegue lo stesso programma: 70 908 cicli a fotogramma (311 righe da 228), i banchi 1, 3, 5,
  7 e $4000-$7FFF rallentati mentre il raggio disegna lo schermo (contention).
- **Memoria**: $4000-$7FFF sempre il banco 5 (lo schermo A, poi variabili, stack e la RAM
  dell'Atari a $6000), $8000-$BFFF sempre il banco 2 (il programma, la cartuccia a $A000); cambia
  solo $C000-$FFFF: banco 0 (il gioco), 6 (il codice delle righe del fiume e di colore), 7 (le
  immagini degli oggetti e le loro mappe), 3 (le immagini dei giocatori, i caratteri del
  pannello), 4 (i fotogrammi del carro, codice copiato all'avvio), 1 (le decorazioni). Un banco si
  accende scrivendo sul posto tutto il valore di $7FFD (`BANK n`: ROM 48K, schermo A, banco n):
  quale banco è acceso non è salvato da nessuna parte.
- **Schermo**: la build 128K solo lo schermo A: lo schermo B (banco 7) non è mai mostrato, nella
  sua memoria ci sono gli sprite. La build turbo entrambi (*La build turbo*, sotto).
- **Interrupt**: IM 2 (tabella a $9C00, quella della build turbo a $5B00; un JP a $5C5C). Spenti tranne all'`EI` / `HALT` che
  comincia ogni ciclo e dalla logica del secondo fotogramma alla fine del ciclo, dove `irq` li
  conta (`ints`, per `gf_mode`). La tabella (257 byte di $5C) è messa dopo l'avvio, sopra il suo
  codice (`int_init`); fino ad allora I resta come l'ha lasciato il BASIC (gli interrupt sono
  spenti): un I di $40-$7F fa la neve della ULA sul 128K.

## Il ciclo (`main_frame`)
Un'immagine ogni 2 fotogrammi del gioco, o ogni 3 finché 2 non bastano:

1. `EI`, `HALT`: l'INT che comincia il ciclo.
2. Il resto del fotogramma dell'ultima immagine (`gf_c`: `vbi`, `pn_frame` il pannello,
   `ay_frame` il suono).
3. L'inizio del fotogramma seguente (`gf_a`: `read_input`, `prepare`) e solo le sue collisioni
   (`collide`: nessuna immagine di quel fotogramma).
4. Un'attesa (sotto), poi `pic_draw`: l'immagine del fotogramma prima, nello schermo A, gli
   interrupt spenti. Finisce dopo l'INT seguente, che non è preso.
5. Il resto di quel fotogramma (`gf_b`: `main_loop`; `gf_c`).
6. In un ciclo di 3 (`gf_three`): un altro fotogramma senza immagine (`gf_extra`).
7. Il fotogramma dell'immagine seguente (`gf_a`; `display`: le collisioni e le voci degli
   sprite in un solo ciclo; `display_done`; `gf_b`), poi `pic_start`: l'immagine è pronta.

Dalla logica del secondo fotogramma gli interrupt sono accesi e contati (`irq`, `ints`). Quando
un ciclo di 2 ha passato il suo secondo INT (lavoro per più di 2 fotogrammi: volo veloce sui
ponti lontani, 4 righe nuove a ciclo da ~5 300 cicli l'una), i cicli seguenti sono di 3
fotogrammi (`gf_mode`, `GF_THREE`): il gioco tiene la velocità dell'Atari, le immagini sono 16,7
al secondo invece di 25 finché è pesante. Restano di 3 finché il fotogramma di mezzo finisce
dopo il secondo INT, poi altri 16 cicli; un ciclo di 3 finito prima del suo secondo INT lo
aspetta. Prima un ciclo che non ci stava prendeva 3 fotogrammi per 2 del gioco: il gioco più
lento (27 percorsi dal ponte 50: 48,6 dei suoi fotogrammi al secondo, ora 49,8; immagini 24,3
al secondo, ora 23,0).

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

Su uno Spectrum niente dice l'ora, quindi l'attesa prima di disegnare si calcola da ciò che è
venuto prima: (`PIC_AT` 24 000 − `PIC_BASE` 8 440 − `PIC_SPRITE` 1 100 per sprite dell'immagine)
cicli, 26 a passo, nessuna a 0 o meno (un conto di esattamente 0 una volta ne faceva 65 536 passi,
~24 fotogrammi); un'immagine tutta nera 2 500 in più (le sue righe sono più veloci del raggio,
decide l'ultima). Nel fotogramma di un reset gli sprite non si contano. Il lavoro prima
dell'immagine varia con gli stessi sprite, quindi la formula è un compromesso: in un'immagine
cominciata troppo presto le righe in alto sono scritte prima che il raggio le abbia lette (una
cucitura: la cima del fiume un fotogramma prima), o la riga di uno sprite è letta con il fiume
nuovo e lo sprite non ancora disegnato (in quel fotogramma lo sprite manca: gli oggetti
sfarfallano); una cominciata tardi allunga il ciclo. Solo il lavoro dopo l'inizio dell'immagine
accorcia il ciclo; quello risparmiato prima va nell'attesa. 27 percorsi dal ponte 50: 423 immagini
con una cucitura, 292 con uno sprite mancante su ~110 000; sui ponti 1-10 nessuna. Lo misurano
`PNBEAM` e `tools/beam.py`, la quarta colonna di `PNCYC` è l'attesa di ogni ciclo. Un'immagine
tutta nera non ha sprite, e dopo un ciclo la rende più lunga di un fotogramma (`PIC_BLACK_PAD`),
così passa l'INT seguente come le altre (il gioco non più veloce mentre lo schermo è nero). Sul
128K il raggio arriva ~3 600 cicli prima e una riga dura 228 cicli, quindi lì `PIC_AT` è 19 000
(`PIC_AT_128`): all'avvio `int_init` conta da un INT al successivo (18 cicli a conteggio: un
Pentagon ~3 982, un 128K ~3 939) e sotto 3 960 imposta l'attesa del 128K.

Misurato, il lavoro prima dell'immagine è ~7 300 + 1 000-1 150 cicli per sprite, e con gli stessi
sprite varia di ±5 000: la formula è troppo lunga per pochi sprite (2 500-4 000 attesi per niente;
quelle immagini sono comunque veloci) e da 8 sprite non dà attesa. Un'immagine lenta comincia
tardi per il lavoro prima di lei (`gf_c`, `gf_a`: soprattutto `display`), non per l'attesa, che in
quasi tutte è la minima (842 cicli: contare gli sprite). L'attesa non può sapere quanto è durato
quel lavoro: alcune immagini cominciano troppo presto, le righe in alto scritte prima che il
pennello le legga (dal ponte 80 senza potersi schiantare 407 su 15 000, di ~470 cicli, al massimo
~2 400, 10 righe; sui ponti 1-10 133 su 4 500). La quarta colonna di `PNCYC` è l'attesa di ogni
ciclo.

## Lo ZX Spectrum 128K
Lo stesso programma gira sullo ZX Spectrum 128K e sul +2, da nastro (`river_raid.tap`). Misurato
sul 128K di Xpeccy+ (`PNMACHINE=ZX128`: il suo layout ULA.128, la sua contention), 27 percorsi
dal ponte 50:

- Con i tempi del Pentagon: 8 020 cuciture (sul Pentagon 423). Lì il raggio legge la riga r
  14 365 + 228 r cicli dopo l'INT; l'immagine, rallentata, prendeva in mediana 73 000 cicli (sul
  Pentagon 61 300).
- A rallentare di più era il codice delle righe eseguito dal banco 3: spostato nel banco 6 (le
  immagini dei giocatori nel banco 3, lette molto meno), con `PIC_AT` 19 000: 2 879 cuciture;
  `pp_rows` spostati da $6B00 nel banco dell'anello: 2 124. Il resto sono le scritture nello
  schermo, rallentate su qualsiasi 128K.
- Ora: il gioco 49,8 fotogrammi al secondo, 21,2 immagini al secondo (sul Pentagon 23,0), 2 081
  cuciture, 288 sprite mancanti.
- La neve della ULA: con la tabella IM 2 a $5B00 (I $5B) ogni refresh leggeva la memoria
  rallentata, 8,2 milioni in una partita; con la tabella a $9C00 nessuno.

## Oltre i 3,5 MHz
Sulle macchine turbo il disco e il nastro caricano la build turbo (*La build turbo*, sotto); la
build 128K regge comunque quando il turbo è acceso sotto di essa, come racconta questa sezione.
Il Pentagon 1024 di Xpeccy+ ha un turbo a 7 MHz (Alt+T): il processore due volte più veloce, il
fotogramma e il raggio gli stessi. Prima il programma non lo sapeva: un ciclo da 2 fotogrammi
finiva prima del primo INT, l'HALT prendeva quello, e il gioco andava fino a 95 dei suoi
fotogrammi al secondo.

Un'immagine ogni fotogramma non entra nell'ordine vecchio (l'immagine, poi il lavoro del
fotogramma): dietro il raggio l'ultima riga del fiume si può scrivere solo dopo che il raggio
l'ha letta, ~107 000 dei 143 360 cicli del processore dopo l'INT, quindi l'immagine finisce a
~130 000 e il lavoro (20 000-55 000) passa il prossimo INT. Perciò in un ciclo da 1 il lavoro
viene prima e l'immagine dopo: il suo inizio è allora il tempo del lavoro più l'attesa. Il
lavoro è stato misurato per parti (`PNLSEG`, `PNLSYM`): cresce con gli sprite (2 250 per sprite:
`PIC1_SPRITE`) e con ogni nuova riga del fiume (0-2 per fotogramma, 6 000 ciascuna:
`PIC1_LINE`); il resto varia di ~2 600 cicli (coi soli sprite ~3 300-4 000), sparso nelle
decorazioni del fiume. `PIC1_AT` (77 000) e questi sono stati adattati a `PNBEAM` (ponti 1, 20 e
50, `-stress` e il giocatore inventato: ogni immagine nella sua finestra con ~1 800 cicli di
margine, il minimo di ritardi). Prima, coi soli sprite, col giocatore inventato dal ponte 50 97
immagini su 2 790 cominciavano prima della loro finestra (strappate); ora nessuna. Dopo un ciclo
da 1 in ritardo segue `GF_TWO` (1) ciclo da 2 (con 2: 47,0 immagini al secondo con `-stress` dal
ponte 50, con 4: 45,6; senza: il gioco rallentava a 45 dei suoi fotogrammi al secondo e la
velocità veniva misurata di nuovo).

Dove i cicli da 1 sono in ritardo di continuo (lo Scorpion ZS 256 Turbo+ dell'utente a 7 MHz: 41 in circa uno schermo e mezzo), un'immagine alternata a ogni fotogramma e a fotogrammi alterni scatta più che a 3,5 MHz. Perciò i cicli da 2 dopo uno in ritardo raddoppiano ogni volta (fino a `GF_BACK`, 64) finché dall'ultima serie sono arrivati in tempo meno di `GF_OK` (32) cicli da 1, poi di nuovo `GF_TWO`. Pentagon 1024 a 7 MHz, il giocatore simulato dal ponte 50: prima 97 in ritardo, 196 cambi di ciclo, 48,4 immagini al secondo; ora 30, 88, 45,3. Lo Scorpion con il lavoro più pesante di 6 000 cicli, `-stress` dal ponte 50: prima 248, 498, 45,8; ora 38, 133, 34,5.

Poi l'inizio è stato anticipato di 2 000 cicli (`PIC1_AT` 77 000; sullo Scorpion di 1 000: `PIC1_AT` meno 19 200). Quanto della variabilità del lavoro resta dopo gli sprite e le nuove linee si divide fra molte routine (le cifre del punteggio, le decorazioni del fiume, le collisioni, le rive), nessuna con un decimo, quindi pochi contatori non danno una stima migliore del lavoro; con altrettante poche immagini strappate (0,2%) l'inizio non può essere anticipato oltre. Cicli da 1 in ritardo a 7 MHz, il giocatore simulato dal ponte 50 (3 000 fotogrammi): Pentagon 1024 30 → 17, Scorpion 19 → 14.

La velocità non si capisce dai cicli di un ciclo: un ciclo da 2 a 3,5 MHz e uno da 1 a 7 hanno
gli stessi cicli fino al loro INT, e il primo INT di un ciclo da 2 si perde nell'immagine
(interrupt spenti). Quindi si misura: un fotogramma contato da un INT al successivo, all'avvio
(`int_init`), una volta in ogni reset (un fotogramma perso, lo schermo allora nero) e dopo
`GF_LATE` (3) cicli da 2 in ritardo di fila (il turbo spento: visto in ~10 fotogrammi,
`PNTURBOAT=500:1`). Il turbo acceso a metà partita si vede al prossimo schianto
(`PNTURBOAT=500:2`: allo schianto 526 fotogrammi dopo).

A 14 MHz (`PNTURBO=4`, il turbo dello ZX Evolution) il raggio ha passato l'ultima riga del fiume
solo ~214 000 dei 286 720 cicli del fotogramma dopo l'INT, ma il lavoro del fotogramma e
l'immagine (insieme sotto i 130 000) ci stanno dopo con margine: solo cicli da 1, `PIC4_AT`
adattato come sopra (ogni immagine nella sua finestra con ~8 800 cicli di margine, l'ultima
finisce ~11 000 prima del prossimo INT), nessuno in ritardo in nessuna prova misurata. Due cose
sono emerse solo lì: l'impulso dell'INT dura più del gestore di `int_init` e dell'HALT della
misura, quindi lo stesso INT veniva preso due volte e il conteggio dava ~0 (ora sotto i 256
passi non viene preso); e passando da 7 a 14 MHz un ciclo da 1 risultava "in ritardo" (il suo
conteggio oltre 2 200) e i cicli da 2 andavano poi a 2 fotogrammi in 1, finché un conteggio
oltre 4 400 a 7 MHz non è diventato il segno di un turbo più veloce.

Lo Scorpion ZS 256 Turbo+ (`PNMACHINE=SCORPTP`): 316 righe per fotogramma, il suo raggio sullo
schermo 14 404 cicli dopo l'INT, come quello del 128K (il suo conteggio da INT a INT è di un 128K:
valgono quelle attese). Il suo turbo attende a ogni accesso alla RAM mentre il raggio è sullo
schermo (*Le attese della memoria*, sotto), quindi il lavoro è più lungo: un adattamento suo
(`PIC1_128`: `PIC1_AT` meno 19 200; 2 500 a sprite, 7 000 a riga), 49,4–50,0 immagini al secondo a
7 MHz, prima 35,9–45,5. Il suo turbo acceso prima dell'inizio di una partita è visto al reset di
quella partita.

## La build turbo (due schermi)
Dietro il raggio, con un'immagine ogni fotogramma a 7 MHz, l'ultima riga del fiume si può scrivere
solo ~107 000 dei 143 360 cicli del fotogramma dopo l'INT, e l'inizio dell'immagine va indovinato
dal lavoro che la precede. La build turbo (`BUILD_TURBO`, `cfg.inc`: `PN_TWO_SCREENS`,
`PN_RING_8000`, `PN_SPR_PLAIN`) disegna nello schermo non mostrato (lo schermo B, banco 7 a $C000,
mentre è mostrato A, poi A) e lo mostra dal prossimo INT (`pic_flip`, nell'attesa di `gf_mid`):
niente raggio, niente attesa, mai strappata. L'immagine è disegnata per prima nel ciclo, subito
dopo l'INT, con gli interrupt spenti: un fotogramma intero per lei, e nessun INT può arrivarci.

- **Spazio.** Lo schermo B è il banco 7, visibile solo a $C000, dove la build 128K tiene il codice
  delle righe (banco 6) e le immagini degli sprite (banchi 7, 3, 4: ~27 KB, già spostate). Quindi
  tutto ciò che serve a un'immagine è andato altrove: l'anello delle righe nella pagina $8000
  ($8A77-$B3FF, 10 633 byte, sopra il codice dell'avvio; la tabella IM 2 a $5B00: le macchine turbo
  non hanno neve), il costruttore delle righe nel banco 4 (`lm_*.asm`, `late_*.asm`), il codice del
  pannello nel banco 3 (`panel_put.asm`), il codice dei colori (`colour_a.asm`, `AT_SLOTS` 32 × 65) e
  il disegno degli sprite (`spr_draw7`) nel banco 7 dopo lo schermo B. Banco 7: lo schermo B
  $C000-$DAFF, le mappe $DB00, le immagini non spostate (`u1`, `u2`, `u4`, `ppl`, `pmis`), i
  fotogrammi del carro, `spr_draw7` ($EB18), il codice dei colori, ~90 byte liberi.
- **Le righe del fiume** sono scritte tramite $C000 per entrambi gli schermi: `pd_rows` (nella
  pagina $8000) mette il banco 5, lo schermo A, a $C000 per le righe di A e tiene il banco 7 per
  quelle di B; gli `LD SP` dei blocchi sono da $C000 in su; l'ultimo blocco va a `pd_end` (di nuovo
  il banco 7, `pp_end`). I 18 blocchi delle righe di colore ci sono due volte, una serie per schermo (`at_rows`, `at_rows_b`: `at_go` salta in quella dello schermo disegnato; cambiarne lo stack, `pt_swap`, costava ~800 cicli a immagine). Gli interrupt sono spenti in tutta l'immagine (prima
  nelle righe erano accesi: `irq_pic` metteva sullo stack solo il suo ritorno, nella riga in
  scrittura, e il bordo delle righe di colore era rifatto nero dopo; con l'immagine per prima nel
  ciclo non serve né l'uno né l'altro: il lavoro sul Pentagon 1024 SL dal ponte 80 90 018 → 89 082
  cicli a fotogramma).
- **Gli sprite** sono tenuti come sono e spostati mentre si disegnano (`spr_plain.asm`, gli
  interrupt spenti lì, `POP` sulle immagini): la riga di un singolo (2 byte, anche quella dei jet)
  con `POP DE`, spostata in E, D, A (a destra di n < 5, altrimenti a sinistra di 8 − n), di un doppio
  (3) con `POP DE`, `DEC SP`, `POP AF` (AF' la parte del terzo), di un quadruplo (6) con 3 `POP BC`
  attraverso le tabelle di spostamento (`HT`), del carro (maschera e immagine, 3 byte ciascuna) con
  `POP`, spostata in E, D, C, A da una catena di passi in cui si entra secondo lo spostamento, AND
  NOT, poi OR. Le righe scendono con `INC H` e si contano per carattere (`DJNZ`, `.nx` alla sua
  fine). Niente oltre i bordi dello schermo: un oggetto oltre quello destro `.redge`, il carro solo
  con i suoi byte sullo schermo (le sue scritture iniziate e lasciate dove sta il bordo: `.tktab`),
  il proiettile `.rbe`. `spr_draw7` con il giocatore a tutta velocità dal ponte 50: 29 400 cicli a
  immagine con le tabelle di spostamento, ora 26 300.
- **Il pannello** è disegnato nello schermo A (`panel_put.asm`, entrambe le build: le righe di un
  carattere con `INC D`, i posti delle righe costanti); le posizioni cambiate sono segnate in
  `pn_bits` (8 byte, un bit ciascuna; la lancetta un bit di `pn_any`) e copiate in B da `pn_copy`
  (banco 7) prima che B sia mostrato (`pic_flip`). Copiare il pannello intero (~24 500 cicli) era la
  maggior parte dei cicli in ritardo.
- **Il ciclo**: all'INT l'immagine del ciclo prima nello schermo non mostrato (gli interrupt
  spenti), poi gli interrupt accesi e il lavoro del fotogramma; `gf_mid` attende il prossimo INT
  con `HALT` e mostra l'immagine (`pic_flip`). Un ciclo di 1 in ritardo (un INT arrivato prima della
  sua fine) non attende: il ciclo seguente parte subito, non disegna immagini (quella prima non è
  ancora mostrata) e la mostra al suo INT; i cicli di 1 continuano. 3 in ritardo di fila
  (`GF_LATE`) misurano di nuovo la velocità. Prima l'immagine veniva dopo il lavoro: l'INT di un
  ciclo in ritardo poteva arrivare mentre gli sprite si disegnavano con gli interrupt spenti e
  andare perso, e i cicli di 1 in ritardo portavano cicli di 2 (il ripiegamento, dopo `GF_TWOS` di
  essi per sempre, `GF_STAY`); sullo Scorpion dal ponte 80 il gioco faceva 48,0 fotogrammi al
  secondo, ora 49,6.
- **I fotogrammi pesanti** (il giocatore a tutta velocità dal ponte 80, 60 000 fotogrammi; lavoro di
  130 000 cicli o più contro il resto): +27 000 cicli, di cui gli sprite +10 400 (14-16 sullo schermo
  contro 10, il carro in quasi tutti, spesso al bordo), le voci e i test degli oggetti +4 800, le
  nuove righe del fiume +3 300 (due per fotogramma, entrambe con una decorazione), le righe di colore
  +1 500. Un carro costa ~5 200 cicli (~10 righe sullo schermo, ~440 ciascuna: le scritture ~270,
  lo spostamento ~130); al bordo le sue righe passavano per un buffer (+268 a riga), ora solo i suoi
  byte sullo schermo: il fotogramma più pesante 141 500 → 139 700 cicli. I tratti di riva delle
  righe decorate (~140 cicli a riga per niente attraverso `cq_bank`) e `ds_obj` (~370 a slot)
  lasciano ~0,2K ciascuno da guadagnare.
- **Sul Pentagon 1024 SL a 7 MHz** nessun ciclo in ritardo in 110 000 fotogrammi dal ponte 80 a
  tutta velocità; 50,0 immagini al secondo in ogni prova misurata (README.it.md), anche a 14 MHz.

## Le attese della memoria sulle macchine turbo
«7 MHz» va veloce quanto lo lascia la sua memoria:

- **Pentagon 1024 SL** (quello di Xpeccy+): nessuna attesa a 7 MHz.
- **Scorpion ZS 256 Turbo+**: la sua memoria (41256, lo schermo compreso) è condivisa con il
  video, 4 cicli di memoria ogni 8 punti. Il PLD del suo turbo (`turbo.jed`, TURBO 15.3, in
  [romychs/Scorpion256TPlus](https://github.com/romychs/Scorpion256TPlus)) fa andare il processore
  col clock dei punti a 7 MHz e tiene WAIT su un accesso alla RAM (non alla ROM) finché `RAS_` è
  nella sua fase libera, e sulle righe dello schermo anche `H1`: un punto su quattro lì, uno su due
  sul bordo; ogni accesso di I/O attende anch'esso, e mentre INT è alto il turbo è spento. A
  3,5 MHz gli accessi del processore cadono da soli nelle fasi libere. Xpeccy+ lo modella da quel
  repository (`hardware/scorpion.c`, `scotp_cont`). Il lavoro della build turbo lì è ~12% in più
  che sul Pentagon 1024 e il fotogramma 70 784 × 2 cicli: 49,0 immagini al secondo dal ponte 80
  (157 cicli in ritardo in 20 000 fotogrammi), il gioco 49,8 fotogrammi al secondo.
- **ATM Turbo 2+** (lo schema v7.10): la sua memoria è larga 16 bit (due file da 8 565RU7, `WE0`,
  `WE1`, i loro dati agganciati da D40-D44), un ciclo ogni 4 cicli di 14 MHz (D15 da `F1`), il
  clock del processore (`FZ`) dallo stesso registro. In turbo un accesso alla RAM (`RAMCS`, non un
  refresh) imposta D69, che tiene WAIT; la richiesta è presa al confine del ciclo seguente (D68 con
  `R`), quel ciclo è del processore (`DIS`), e `WRES` (`R` OR `DIS`) la cancella; i refresh vanno al
  video. Quindi attende solo il prossimo ciclo della sua memoria, 0-1 cicli o 1-2 (decidono i
  ritardi delle porte; una polarità è stata presa da ciò che il circuito deve fare). Il fotogramma
  è 69 888 × 2 cicli. Misurato sul core del Pentagon con il suo fotogramma e le sue attese
  (`PNMACHINE=ATMTP`, il giocatore a tutta velocità dal ponte 80, 20 000 fotogrammi): senza attese
  50,0 immagini al secondo; 0-1 cicli (0,34 per accesso, 8% dei cicli) 29,7, il programma ha scelto
  all'avvio cicli di 2; con il video che tiene in più un ciclo su quattro 46,5; 1-2 cicli (29%) ~24,
  la velocità presa per una classe più lenta e il gioco troppo veloce (69-73 suoi fotogrammi al
  secondo). La misura della velocità non è stabile con le attese della memoria: per dopo. L'ATM
  Turbo 2+ di Xpeccy+ non ha attese del turbo. Il programma non accende alcun turbo: lo fa
  l'utente prima di caricare.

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
  $FFFF (nero): `PUSH BC` (BC = $FFFF mentre si disegna l'immagine); 0 (acqua): `PUSH AF`;
  altrimenti `LD DE,nn` / `PUSH DE`. Poi `LD HL` con il codice della riga precedente (la riga
  successiva dello schermo) e `JP (IY)`. Al massimo 65 byte.
- **L'anello**: banco 6, $C000-$EFFF; il codice di ogni riga dopo il precedente (di nuovo
  dall'inizio dove la più lunga non ci starebbe), il suo posto in `ln_lo` / `ln_hi` secondo il
  numero di riga. Un'immagine ha bisogno delle 161 più nuove; una riga nuova prende il posto di
  una di ~256 righe prima.
- **Il colore** (a colori: `colour_on`, tasto C): un blocco di 8 righe ha una riga di attributi,
  calcolata alla sua riga di mezzo (`at_make`: celle di riva verdi, celle con acqua ciano, la
  strada bianca) e trasformata in codice come una riga (`at_build`: `PUSH BC` verde, `PUSH AF`
  ciano, `LD DE,nn` / `PUSH DE`), 32 posti a $F500 nel banco 6. Un'immagine li esegue per primi
  (`at_go`, `at_rows`: blocchi propri); le prime 16 righe del fiume sono nere.
- **Un'immagine** (`pic_draw`): banco 6 acceso; il suo primo salto si imposta quando cambia il tipo
  d'immagine (`at_kind`: a colori le righe di colore, altrimenti subito il fiume); BC $FFFF, AF 0;
  le righe 0-159 tramite un blocco (`pp_rows`, fatti all'avvio: `LD SP` con la fine della riga
  nello schermo A, `LD IY` con il blocco successivo, `JP (HL)`), il codice della riga la scrive e
  salta indietro. Poi `spr_draw`. I blocchi sono fatti a $6B00 e copiati a $F000 del banco 6, dove
  girano ($4000-$7FFF sul 128K è rallentato).
- **Decorazioni** (`dk_gen`, all'avvio, nel banco 1): per ogni larghezza (3, 4, 5, 6, 8, 10 byte)
  e 4 spostamenti (primo punto a 0, 4, 8, 12 nella sua parola; uno spostamento dispari si prende
  come il pari successivo, 2 punti più a sinistra: `dk_find`) ogni fila è conservata come parole
  già posate su ogni motivo della riva ($FF, 0, $DD, $77, $AA: il motivo AND la maschera, OR
  l'immagine), 14 620 byte. La decorazione di una riga semplice è allora una copia LDI in `rl_buf`
  (`dk_putb`), un altro motivo (quello della riga che lampeggia, $55) si calcola dalle file $FF e
  0. `dk_find` ricorda la fila dell'ultima decorazione (`dkc_*`): la fila della riga successiva è
  il blocco successivo, trovato dal suo posto.
- **Righe semplici** (`cq_make`, `cq_body`): due rive o quattro (un'isola), le parole di una
  decorazione in un tratto di riva (`cq_deco`, `dk_putb`; `cq_bank` le mette come
  `LD DE,nn` / `PUSH DE`, le parole del tratto ai due lati sul posto, senza chiamata), o sopra la
  parola di un pezzo di riva (`dk_putbx`, `cq_bodyx`: quella parola viene sostituita in
  `cq_pieces` mentre si fa il codice della riga, `cq_fix` la rimette; le rive pari di un'isola
  `cq_bankb`), e un'isola stretta le cui due rive stanno in una parola (`cq_bodyj`, `cq_join`: la
  parola da entrambe secondo `cr_masks`, che deve iniziare a inizio pagina). La pagina dei pezzi
  secondo la fase della riga (`cq_hi4`, secondo `rl_cache`).
- **Costo**: in un'immagine lenta il codice delle righe ~38 700 cicli e i blocchi ~4 000; i soli 15
  `PUSH` per riga sarebbero ~26 400. Una riga nuova ~5 300 cicli con la sua parte del gioco in
  un'immagine lenta (~4 100 in media): lì 4 righe nuove, quasi sempre tutte con una decorazione
  (le sue parole passano per `rl_buf`: il banco delle decorazioni e quello dell'anello stanno
  entrambi a $C000; ognuna è un `LD DE,nn` / `PUSH DE` nel codice), e di nuovo una riga di
  colore.

## Sprite
- **Voci** (`sprites.asm`): una per slot d'oggetto (`ds_obj`, da `display`), una per giocatore
  (`spr_players`: aereo, il suo proiettile, carro, missile dell'elicottero, granata), riempite
  solo nel fotogramma di un'immagine (`display`), nell'ordine del disegno: prima riga, numero di
  righe, byte, spostamento (0-7), larghezza e immagine.
- **Le loro immagini** (`shapes_make`, all'avvio): ogni riga 1,5 volte più larga e spostata a
  destra di 0-7 punti, un byte in più per riga. Singole: 12 punti, secondo la parità del primo
  clock (2, 1, 2, 1… o 1, 2, 1, 2…), 3 byte; doppie 4 byte; quadruple 7. Le righe degli oggetti per
  dimensione (sm_map1, sm_map2, sm_map4: riga r delle forme della cartuccia su j) nel banco 7: 168
  righe singole × 16 blocchi × 3 byte, 40 doppie × 8 × 4, 80 quadruple × 8 × 7. I fotogrammi dei
  giocatori senza righe vuote sopra e sotto (`pl_make`, `pl_trim`) nel banco 3: 207 righe × 16 ×
  3, il missile × 8 × 4. I fotogrammi del carro con maschera (i suoi punti e i vicini) nel banco 4
  (`tk_make`). La riga del proiettile in 16 modi in `bl_tab`, larga 2 punti con qualsiasi parità.
- **Per immagine**: il deposito di carburante e l'aereo del giocatore sempre con l'immagine dei
  clock pari (la più spessa), la mongolfiera con una mista (le funi sottili da entrambi i lati:
  `sp_seta`, `ds_obj`); le righe del ponte retinate con $77 / $DD (`bd_make`), più scure della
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
nel banco 3, `pn_widen`, ogni punto per 2, 1, 2, 1…), uno dispari da metà byte (`pn_wofont`: lo
stesso spostato di 4 punti all'avvio): ogni sua riga la successiva con `INC D`, la fine del carattere al suo posto noto (`panel_put.asm`,
`PN_CROSS`; i posti delle righe costanti): ~820 cicli (~950 con l'indirizzo della riga calcolato,
~1 900 prima dei caratteri allargati). `needle_put` mette la lancetta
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
- **Il disco** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC), `RIVERRAS` (il test di velocità,
  `tools/pndetect.py`: un fotogramma contato a $8000, 35 cicli a conteggio), `RIVERRAI.C` (la build
  128K: il programma, il banco 0 e il codice del banco 4 compressi da `lz_pack.lua`), `RIVERRAT` (la
  build turbo, compressa allo stesso modo) e con la tua ROM `RIVERRAI.D`. Il BASIC esegue il test:
  un conteggio di 3 000 o più (7 MHz e oltre) carica `RIVERRAT`, altrimenti `RIVERRAI.C`. `.scl` o
  `.trd`. Sul nastro lo stesso: "Speed" (il test), la build 128K, poi la build turbo (`-DTAPE
  -DBUILD_TURBO`), caricata sopra a 7 MHz o più, altrimenti saltata dal caricamento della cartuccia
  della build 128K.
- **Decompressione** (`unpack.asm`): RIVERRAI.C si carica sotto la fine del programma; il
  decompressore si copia a $6000 e decomprime prima il banco 0, poi il programma sopra il file.
- **La cartuccia** (`load_rom.asm`): tramite TR-DOS (#3D13): unità A, poi B, lettura del catalogo,
  RIVERRAI.D (in qualsiasi maiuscolo/minuscolo) a $A000. Un errore del disco (nessun disco, non
  formattato) torna senza la domanda del TR-DOS (la sua uscita al BASIC è intercettata). Senza il
  file un messaggio, poi di nuovo dopo un tasto. Il font del sistema che le serve si carica sopra
  tabelle che si riempiono solo quando il fiume scorre.
- **Il nastro** (`tools/mktap.py`, costruito con `-DTAPE`): il caricatore BASIC (`CLEAR`,
  `LOAD "" CODE`, `RANDOMIZE USR`) e il programma impacchettato, come sul disco; la cartuccia
  dal nastro (`load_tap.asm`: LD-BYTES della ROM, il blocco seguente lungo 8192 byte, un header
  prima saltato). `tools/rom2tap.py` aggiunge la tua ROM a un nastro, `tools/rom2trd.py` a un Mentre il programma si carica tutto è nero (`BORDER 0`, `PAPER 0`, `INK 0`, `CLS`, `POKE 23624,0`: anche il "Bytes:" non si vede); mentre aspetta la cartuccia, un messaggio sul blu ("Insert the cassette with the cartridge River_Raid.rom"), poi di nuovo nero fino alla prima immagine (`PNTAPSHOT=prefisso` di `pncheck`: lo schermo ogni 100 fotogrammi).
  disco (TRD o SCL).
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
A colori, sul Pentagon e sullo ZX Spectrum 128K di Xpeccy+ (`pncheck`: fotogrammi di gioco al
secondo su 50, immagini al secondo su 25; il giocatore inventato non può schiantarsi; conta
anche il tempo dell'avvio):

| prova | Pentagon: gioco | immagini | cicli di 3 | 128K: gioco | immagini | cicli di 3 |
|---|---|---|---|---|---|---|
| la modalità attract, 3 000 fotogrammi | 47,5 | 24,8 | 24 su 1 482 | 47,3 | 24,9 | 17 su 1 488 |
| dal ponte 1, 9 000 fotogrammi | 49,1 | 24,9 | 46 su 4 479 | 49,0 | 24,6 | 153 su 4 428 |
| dal ponte 5, 15 000 fotogrammi | 49,4 | 24,7 | 157 su 7 427 | 49,3 | 24,1 | 557 su 7 235 |
| dal ponte 80, 30 000 fotogrammi | 49,6 | 23,1 | 2 286 su 13 907 | 49,5 | 21,4 | 4 375 su 12 877 |
| `-stress` dal ponte 80, 30 000 fotogrammi | 49,3 | 19,5 | 6 610 su 11 818 | 49,5 | 17,6 | 8 938 su 10 589 |

Il gioco tiene la velocità dell'Atari: ciò che non entra in 2 fotogrammi va in cicli di 3 (*Il
ciclo*, sopra). Si perdono i fotogrammi dei cicli di 2 che non entrano prima del passaggio ai
cicli di 3. 24 percorsi dei ponti 1-20 (seed 1-24, 18 500 fotogrammi ciascuno), il Pentagon: il
gioco 50,0 fotogrammi al secondo (173 persi), 24,8 immagini al secondo, 3 828 cicli di 3 su
220 211, 30 immagini con una cucitura e 18 con uno sprite mancante; il 128K: 49,9 (603 persi),
24,3, 13 240, 470 e 222. `tools/routes.sh` gioca i seed 1-27 dal ponte 1: una modifica si
misura su tutti, non su un percorso.

Un ciclo di 3 arriva dove il fiume va a tutta velocità (4 righe nuove a ciclo), con decorazioni
e molti oggetti insieme; il suo lavoro è ~158 700 cicli (tre fotogrammi di gioco e
un'immagine), un ciclo in media ~145 900 con l'attesa prima dell'immagine. Per routine
(`PNOVER`, `PNPROF`, il Pentagon, gli stessi 24 percorsi):

| routine | un ciclo di 3 | in media |
|---|---|---|
| il codice delle righe (il fiume) | 38 000 | 37 000 |
| `spr_draw` | 15 600 | 13 400 |
| `collide` | 8 300 | 3 700 |
| l'attesa prima dell'immagine | 7 800 | 9 000 |
| `dh_pf` (i giocatori contro il fiume) | 6 800 | 4 500 |
| `cq_bodyp` | 5 000 | 2 200 |
| `display` | 4 400 | 3 700 |
| i blocchi tra le righe (`pp_rows`) | 4 000 | 4 000 |
| `move_objects` | 4 000 | 2 500 |
| `dh_lists` | 3 100 | 2 200 |
| `draw_line` | 2 600 | 1 100 |
| `ds_obj` | 2 500 | 2 000 |
| `sound_driver` | 2 200 | 1 500 |
| `scroll_objects` | 2 200 | 900 |
| `cq_make` | 2 200 | 800 |
| `rl_make` | 2 100 | 900 |

`test_ghost` della build di prova sono ~340 cicli a immagine che il gioco non ha. `PNCYC`
(fotogrammi, lavoro e attesa di ogni giro) e `tools/cycles.py` confrontano due build giro per giro
nella stessa partita.

[../CODE.it.md](../CODE.it.md)): il controllo del bordo di un oggetto tiene per slot l'acqua più
stretta sulle sue righe (`es_tab`: entrambi gli intervalli, la sua larghezza), anche mentre è
tagliato alla fine del fiume, e si fa solo dove il gioco lo legge (`moveObjects`: un fotogramma
ogni due dell'oggetto, sveglio; così anche il port C++), il carro sulla strada di riva tiene gli
intervalli di riva sulle sue righe e il suo risultato finché sta fermo (come la sua prima riga che
tocca, quindi anche tagliato alla fine del fiume), nessuna collisione con le esplosioni (il gioco
non reagisce a nessuna; così anche il port C++), le righe dell'aereo e del carro contro il fiume
in un ciclo breve proprio, missili e proiettili come un unico rettangolo, gli oggetti sopra tutti
e tre gli sprite saltano i loro test di collisione (`.lmin`), le righe degli sprite alternate
(sopra), le righe di colore prima delle righe del fiume; le righe delle decorazioni trovate
dall'ultima e messe nelle parole di una riga semplice (anche sopra la parola di un pezzo di riva),
le isole strette come righe semplici, i caratteri del pannello spostati in anticipo e la
lancetta tolta con i byte sotto.

Da allora: le file delle decorazioni sono conservate posate sui motivi della riva e copiate con
LDI, la successiva si trova dal posto dell'ultima, i tratti di riva accanto senza chiamata; le
parole dell'acqua sono `PUSH AF` (0); i numeri del pannello si confrontano prima con ciò che è già
sullo schermo; il ciclo delle righe di colore con DJNZ; le code degli sprite in `dh_lists`
srotolate.

## La build per lo ZX Spectrum 48K (in lavorazione)
`BUILD_48K` (`cfg.inc`: `PN_48K`, `PN_ONE_SCREEN`, `PN_SPR_PLAIN`, `PN_DECO_PLAIN`; `make z48`,
`make tap48`): gli sprite della build turbo (non spostati, spostati mentre si disegnano) e
l'unico schermo della build 128K, in 48K senza paging: i banchi 5, 2 e 0 fissi, le macro `BANK`
vuote. A colori come sul 128K (gli attributi a blocchi di 8 linee: `colour48.asm`; C bianco e
nero, la carta del fiume bianca), il suono dell'AY come sul 128K.

- **Memoria.** La pagina $8000 contiene il programma (`render48.asm`, `panel_put.asm`,
  `spr_plain.asm`, il codice tardivo), le mappe degli oggetti, la tabella IM 2, le immagini
  degli sprite (`u1`, `u2`, `u4`, `ppl`, `pmis`, i fotogrammi del carro); il banco 0 il gioco.
  Sono spariti i dati tenuti due volte: le righe dispari dell'aereo (è sempre pari), le righe
  del carro (costruite nello schermo per `tk_make`), il margine dei fotogrammi del carro (77
  righe), `sx_dot` (calcolato da `rl_dots`: `sx_get`), il buco di allineamento della tabella IM
  2. Il suono dell'AY (~1 000 byte: il codice ~530, `ay_fpal` 256, il codice del rumore 168) è
  tornato quando all'anello sono servite 16 caselle in meno (sotto): `ay_fpal` nelle variabili
  basse, il codice del rumore dopo di esse ($5EC0, copiato lì da `start`; lo spazio dello stack
  128 byte, 64 il massimo visto: PNSPLOW, PNFREE), `ay_fntsc` (non usata) costruita sulle
  caselle di $5B00 prima che ci siano. Libero dopo: 13 byte e una casella. I pezzi della RAM
  dell'Atari mai scritti nelle esecuzioni lunghe (PNFREE: $60CC-$60FF, $64C6-$64FF, $6557-$65FF,
  $7040-$70FE) tengono 8 caselle, `rq` e le sue variabili; `start_attract` azzera le pagine
  $6000, $6500 e $7000 (`clear_atari_vars`, quella del pannello) prima di `spans_clear`, quindi
  niente di ciò che sta lì deve servire dopo (il codice del rumore lì andava perso). Il codice
  dei colori (`colour48.asm`, con quello di `main48.asm`) è copiato all'avvio nei dati della
  cartuccia che il gioco non legge mai ($B500-$B7F3), la sua tabella `AK` a $B800.
- **L'immagine.** Un anello del codice delle linee, come sul 128K ma più corto (`cl_gen`, da
  `rl_buf` dopo `rl_draw` e `pd_put`): da destra 15 `PUSH`, poi `JP (IY)`; $0000 con `PUSH AF`,
  $FFFF con `PUSH BC` (AF, BC così mentre si disegna l'immagine), la prima altra parola della
  linea una volta in DE e `PUSH DE`, il resto tramite HL: `LD HL,nn`, o `LD H,n` / `LD L,n` dove
  è cambiato un byte. Contato su 718 linee in gioco: 207,9 tick per linea contro 225,5 nel
  codice del 128K (`LD DE,nn` / `PUSH DE` e il suo `LD HL,nn` / `JP (IY)`); il guadagno è
  soprattutto lo spazio. `cl_gen` ~165 tick per parola (la parola in B, C, le parole di DE e HL
  nei suoi stessi `CP`, i `JR` verso i loro caricamenti cambiati una volta caricati: veloce come
  con loro in variabili, 8 posti in più; una via corta per una parola uguale alla precedente era
  più lenta: sono poche). `cl_make` lo mette al posto successivo dell'anello (i pezzi di
  `rv_regs`, unità di 32 byte: la pagina $8000 fino ai dati della cartuccia, l'`ov_exp4`
  liberato a $6600, la pagina di `pd_edge`, la fine del banco 0, $5B00, i bit liberi della RAM
  dell'Atari), tramite `cl_tmp` dove al pezzo mancano `CL_MAX` (62) byte; `cl_drop` trasforma le
  linee più vecchie il cui codice è stato sovrascritto in `cl_black` (15 `PUSH BC`), e `CL_AGE`
  (240) le tiene sotto 256. Le righe del fiume solo da `RV_TOP` (16), le 16 in alto nere; una
  linea trasformata in codice 16 linee dopo (`RQ_LAG`), il suo colore e la sua decorazione
  tenuti in `rq` (16 voci da 8 byte). `pic_draw` → `rv_draw` → `rv_rows`: il suo ciclo negli
  altri registri (il codice delle linee non li usa): HL' la fine della riga nello schermo, DE'
  la sua linea in `ln_lo`/`ln_hi`, B' le righe rimaste; ogni riga il codice della sua linea con
  `JP (IX)`, SP da HL', ritorno con `JP (IY)` (AF' tiene $0000): 116 tick per passo di riga (131
  con lo schermo in IX e la linea nel codice del ciclo stesso); l'INT (`int48.asm`) rimette solo
  i 2 byte dello schermo sotto SP. Le pagine spostate delle collisioni (`HT_LO`, `HT_HI`) sono
  anche le immagini quadruple di `spr_plain` (il ponte): date una volta all'anello, disegnavano
  i ponti neri; non sono nell'anello.
- **Gli sprite** si disegnano due righe alla volta subito dopo le due del fiume (`co_run` in
  main48.asm): ogni sprite (`spr_one`) sul suo piccolo stack (`CO_STK`, `CO_SN` 3 insieme, un
  quarto aspetta che se ne liberi uno), restituisce il controllo prima di una riga pari
  (`co_yield`, nei passi di riga di `spr_plain.asm`; di nuovo con `co_resume`), così il pennello
  può coglierne al massimo due righe fra quelle del fiume e le sue, mai un pezzo. Il loro ordine
  è quello del 128K (`rv_draw` li elenca in `CO_LST`: i posti degli oggetti nell'ordine di
  `spr_tab`, proiettile, missile e granata prima del primo oggetto non sopra di loro, il carro
  dopo l'ultimo non sotto di esso, l'aereo per ultimo), e ogni coppia di righe disegna quelli
  accesi in quell'ordine (`co_tab`, per i loro posti), quelli che partono lì fra loro, così dove
  si sovrappongono sopra c'è lo stesso (le immagini del 128K: 0 diverse). `co_sort` li mette in
  `co_sq` per le coppie delle loro prime righe una volta per immagine (`co_scan`, che cercava il
  successivo a ogni partenza: 2 600 tick per immagine, ora 1 200). Riga per riga:
  15,0/12,3/11,2/9,4 immagini al secondo (l'avvio, i ponti 1, 20, 50), due alla volta
  18,6/15,3/13,9/11,6, ora 20,4/16,5/14,9/12,5; ogni sprite dopo le righe del fiume fino alla
  sua ultima (ne mancava un pezzo intero quando il pennello passava in mezzo: 3,9 righe per
  immagine al ponte 20) 25,0/22,1/19,9/17,1. Ora manca ~1 riga per immagine per un frame
  (1,9–2,3% delle righe degli sprite). Al ponte 20 il lavoro della lista ~14 000 tick per
  immagine (il prossimo che parte 1 700, il giro 4 000, le partenze 2 600, le fini 900, `co_run`
  3 500, `co_sort` 1 200), i cambi di stack ~3 700.
- **Il pennello.** L'immagine inizia dopo la parte di gioco del fotogramma (l'attesa della build
  128K, accorciata per gli sprite, `PIC_TOPW` (16 righe) dopo), la sua prima riga ~16 700-35 700
  cicli dopo l'INT; il pennello legge la riga r a 14 340 + 224 r (la riga 16 a 17 924). Una riga va
  scritta dopo che il pennello l'ha letta e prima che la rilegga: la fine dell'immagine al massimo
  ~119 600 cicli dopo l'INT. Un'immagine dura in media ~93 000-111 000 cicli, fino a ~131 000 (il
  fiume ~80 000, gli sprite il resto: ~2 400 l'uno, ~730 dei quali prima della prima riga; l'ordine
  di `rv_draw` ~2 600), quindi il pennello raggiunge le pesanti in basso, che è mostrato un
  fotogramma dopo (strappato): 39-59% delle immagini nei primi ponti, 98-99% dai ponti 50-80, in
  media dalla riga ~130-141 (con il fiume dalla riga 0: 74-99%). Con gli interrupt spenti
  nell'immagine gli INT al suo interno vanno persi: il gioco ~35-43 dei suoi fotogrammi al secondo.
  Il suono (`ay_frame`, prima dell'immagine) la fa iniziare ~1 000 cicli dopo: ~7% di immagini
  strappate in più. Tutto questo con gli slot delle righe, prima del codice delle righe; con il codice delle righe il gioco 49,1-49,6 dei suoi fotogrammi al secondo, 25,7-27,1 immagini (l'avvio, i ponti 1 e 20).
- **Nessuna attesa dopo un'immagine.** I dati di un'immagine (`spr_tab`, `rd_top`: una copia per
  disegnare, fatta da `display`; i frame durante l'immagine eseguono solo `collide`) li fa il
  frame del gioco dopo di essa (`PIC_NEED`): una copia, letta mentre l'immagine si disegna. I
  frame venivano solo dagli INT, così quando il frame dell'ultimo INT era già passato m48
  aspettava il prossimo (~6 000 tick per immagine). Ora m48 esegue subito quel frame (nessuno in
  attesa, nessuno in anticipo) e l'INT dopo non ne esegue nessuno (`ih_ahead`): il gioco al
  massimo un frame avanti ai suoi INT, tanti frame quanti INT (582 immagini in 1 500 frame al
  ponte 20, ora 594). Nelle partite corte il gioco sembra più lento (48,3 in 1 500 frame):
  l'inizializzazione all'avvio, ~54 frame, ha gli interrupt spenti (PNMISS).
- **Guardato, non preso** (ponte 20, tick per immagine). I frame del gioco ~50 000 (per tempo:
  49,6 al secondo qualunque siano le immagini), sparsi: le collisioni ~15 000 (il ciclo sugli
  slot di `collide` ~5 800, `dh_lists`, `dh_pf`, `dh_sprites`, `dh_obj`), nessuna istruzione
  oltre ~250; il puntatore della forma (`ds_rowp`) fatto solo dove si legge ha risparmiato ~150
  (e costato un posto dell'anello). I colori (`ak_batch`, a ogni blocco spostato, allora ~15
  000): 4 800 con i pezzi direttamente in `ak_wfill` con `JP (IY)` (6 100 con una chiamata e
  salti automodificati per pezzo); i `PUSH` dimezzerebbero solo i 330 tick delle celle su ~900
  di una riga (il resto i 5 pezzi), un codice per blocco come sul 128K 1-2K byte. Un cambio di
  sprite (~200 tick) tiene BC, HL, IX, IY: tutti e quattro vivi dopo, tranne IX per il
  proiettile. Nessuna linea fatta è tutta terra (le righe su `cl_black`: il riempimento del
  fiume dopo uno schianto e all'avvio). Il margine dell'anello (PNRING, 3 000 frame): la linea
  più vecchia disegnata di 158 linee fa, la più giovane sovrascritta 176/176/162 dai ponti
  1/20/50: 4 linee di margine.
- **Controllata contro le immagini del 128K** (`check48`): il giro del 128K scrive le 144 righe
  di ogni immagine (il colore di ogni punto come si vede: l'inchiostro dove un punto è acceso, la
  carta dove è spento, nessuno in una cella il cui inchiostro è la sua carta) e il suo fotogramma
  (`PNPICROWS`), il giro del 48K confronta gli stessi fotogrammi (`PNPICCMP`; `PNPICALL`,
  `PNPICDIFF`, `PNPICAT`: i fotogrammi diversi, le loro immagini); quello della build turbo pure
  (`check-turbo`). Ha trovato il motivo del ponte: quello del 128K era dello schermo, quello del 48K
  e della build turbo si muoveva con l'immagine (2 punti di scarto sui ponti a un clock dispari: ora
  lo sposta `bd_make`), e la maschera del carro: quella del 128K finiva ai suoi 3 byte, il punto a
  sinistra del bit 7 non spento (ora 4 byte, il primo il byte alla sua sinistra). Ora 0 fotogrammi
  diversi.
- **Provato prima:** il fiume tenuto sullo schermo e scorso lì (le 8 righe più nuove in `rcl`, gli
  sfondi degli sprite salvati e rimessi): ~545 cicli a riga leggendo e scrivendo lo schermo, ~10
  immagini al secondo, strappate a metà schermo; le righe impacchettate nell'anello (serie di parole
  di riva e d'acqua): fino a 3 278 byte per 161 righe, niente posto con l'AY. Un'immagine per prima
  a un tempo fisso dopo l'INT: lo strappo ~10 righe più in basso, ma il 5-8% di immagini in meno
  (l'attesa a vuoto).
  L'immagine iniziata 1 000 o 2 000 cicli prima (`PIC_TOPW` minore): 2 911 o 2 684 strappate su
  7 300 invece di 3 286, ma 86 o 1 377 iniziate prima che il pennello avesse passato la riga 16
  (la stima dell'attesa sbaglia fino a ~5 000). L'aereo subito dopo le sue righe, come il carro:
  altrettante strappate. Le righe già sullo schermo (un'immagine contro quella prima): solo il 12%.
- **Contato, non costruito:** la casella della riga successiva nei 2 byte liberi della casella
  invece di cercarla: 506 cicli per riga, non 502 (il suo puntatore salvato e caricato dalla
  memoria); il ciclo delle righe srotolato per carattere (solo `INC IXH`, `INC IYH`): ~19 cicli
  per riga, ~2 500 per immagine, ma ~500 byte di codice; la preparazione degli sprite e l'ordine di
  `rv_draw` più corti: ~1 000 per immagine. La tabella IM 2 nella ROM ($FF da $386E, I $39, un JR
  a $FFFF): 257 byte, ma non sulle ROM dei cloni.
- **Il nastro** (la parte 48K di `unpack.asm`): il BASIC carica il file a $6000; si scompatta prima
  il flusso del banco 0, poi `load_rom` carica la cartuccia a $A000, poi il flusso del programma
  (sotto $8000 nel file, la sua uscita non lo raggiunge mai) si scompatta sopra il codice 6502 della
  cartuccia.

## Provato e scartato
- **Due schermi** (disegnare in B mentre si mostra A, scambio all'INT): così era il port prima.
  Dal ponte 5: 23,1 immagini e 45,9 fotogrammi di gioco al secondo; uno schermo allora: 23,2 e 46,1. Questo era a 3,5 MHz; la build
  turbo ha due schermi (sopra): a 7 MHz costa di più il raggio.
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
- **Le file delle decorazioni come codice** (`LD DE,nn` / `PUSH DE` pronti, copiati con LDI nel
  codice della riga invece che costruiti): dal banco 1 all'anello nel banco 6 non si copia
  direttamente, perciò l'anello è stato spostato nella pagina $8000 (sotto). Solo la larghezza 10
  (una montagna): l'immagine più lenta di un percorso sui ponti 1-10 con sforamento 2 012 → 1 718;
  tutte le larghezze (come dati solo le file $FF e 0: 14 620 → 5 848 byte): nel rumore. Nelle
  immagini lente la decorazione è quasi sempre larga 3, 2 parole a riga: la sua copia costava
  poco.
- **Una decorazione pronta per ognuno dei 3 motivi della riva** (le sue parole o il suo codice):
  18 000 o 36 000 byte invece dei 12 000 di maschere e disegni di ora (nel banco 1 ne restano
  ~4 300 liberi).
- **La risposta di `cq_deco` tenuta per la riga successiva**: ~230 cicli a riga, e la sua chiave
  (le parole della decorazione e delle rive) uguale solo nel 44%: le rive dell'isola vanno di
  sbieco.
- **`ds_edge_test` che prova prima l'intervallo dove l'oggetto era l'ultima volta**, l'acqua più
  stretta di ogni intervallo calcolata solo quando serve: le righe dell'intervallo 1 restavano
  indietro, e il caso tagliato alla fine del fiume (che conta su di esse) si perdeva: più lento.
- **L'anello delle righe nella pagina $8000** (la fabbrica delle righe, le sue tabelle e il codice
  del colore nel banco 6, il codice del pannello nel banco 3, `spr_draw` nei banchi 4, 3 e 7 allo
  stesso indirizzo): i cambi di banco e la strada verso le tabelle del banco 0 costano 200-300
  cicli a riga nuova; su 27 percorsi dei ponti 1-10 33 immagini lente contro 27, sforamento totale
  100 100 cicli contro 83 400. Annullato.
- **La fila di una decorazione direttamente dal banco 1** nel codice della riga: la copia in
  `rl_buf` costa 32 cicli a parola; i cambi di banco e il calcolo del posto a riga costano di più.
- **La risposta di `cq_make` per la riga successiva**: nelle immagini più pesanti dei ponti 1-10
  nessuna di 71 righe ha ripetuto i numeri della precedente (le rive vanno in diagonale).
- **Accelerare `cq_body`** (srotolare i tratti, scrivere motivo e pagina dei pezzi nel codice una
  volta a riga, tabelle invece di aritmetica): nelle immagini lente i suoi tratti hanno 0-1 parola
  (la decorazione occupa la riva), e ciò che guadagna una riga lo costa la preparazione.
- **LDI in `cq_bank`** (il codice delle parole steso in anticipo): ~300-450 cicli nell'immagine più
  pesante, e la parola di un pezzo di riva sotto una decorazione sposta i confini delle parole a
  riga.
- **Scrivere i byte degli sprite sopra quelli vuoti invece di OR**: sono il 77%, ma interamente
  sopra byte vuoti stanno solo 3,3 sprite su 8,3 in un'immagine lenta: ~1 100 cicli nel caso
  migliore, senza il controllo.
- **Calcolare i registri AY solo quando il POKEY cambia**: cambia nel 96% dei fotogrammi delle
  immagini lente.
- **Lavoro del primo dei due fotogrammi solo per l'immagine**: non ce n'è: le voci degli sprite si
  fanno solo nel secondo, display del primo fotogramma sono solo collisioni, la riga di colore si
  fa una volta per blocco.
- **Collisioni** (`display`, `dh_pf`, `dh_obj`, `dh_lists`: un quarto di un'immagine lenta) e
  **`ds_edge_test`**: codice uniforme, tempo secondo il numero degli oggetti e delle loro righe
  (+4 200 in un'immagine: un oggetto vicino alla riva, i suoi varchi più stretti si ricalcolano
  sulle righe nuove, poi ogni riga secondo i numeri della linea): niente da tagliare.
- **Non scrivere le parole già sullo schermo** (un secondo codice per riga: le parole diverse dalla
  riga 4 prima): il 67% delle parole di un'immagine lenta è già al suo posto (13 700 cicli nel caso
  migliore), ma un salto costa 27 cicli (`LD HL,-n` / `ADD HL,SP` / `LD SP,HL`: il codice di una
  riga non conosce il suo posto), le righe toccate dagli sprite (la metà) vanno intere (restano
  5 100), e il secondo codice, la marcatura delle righe degli sprite e la scelta costano
  ~4 600-6 600: non resta nulla, e per i suoi 4-7K non c'è posto.
- **Un'immagine ogni 3 fotogrammi dove non ce la fa, il gioco non aspetta**: il gioco scapperebbe
  avanti all'immagine, e questa non lo raggiungerebbe più.
