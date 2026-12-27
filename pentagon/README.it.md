# River Raid per il Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | Italiano | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Il port per il Pentagon 128: uno Z80 a 3,5 MHz, 128K, un AY, TR-DOS. I suoi file, il Makefile e
la compilazione sono in `src/pentagon/`. Il gioco stesso (la logica, la visualizzazione, il
generatore del fiume, i caratteri del pannello, il driver audio) è il codice che condivide con i
port per lo ZX Spectrum Next e TS-Conf in `src/` ([la pagina principale](../README.it.md)),
mostrato alla maniera del Pentagon: sullo schermo normale dello Spectrum, a colori (con gli
attributi) o in bianco e nero. 50 Hz: il fotogramma della macchina.

Due build: la build 128K (3,5 MHz: il Pentagon 128, lo ZX Spectrum 128K e il +2) disegna
l'immagine nell'unico schermo dietro il raggio; la build turbo (7 o 14 MHz: il Pentagon 1024 SL,
lo Scorpion ZS 256 Turbo+, lo ZX Evolution) disegna nello schermo non mostrato e lo mostra dal
prossimo INT, un'immagine ogni fotogramma (sotto). Entrambe sono sul disco e sul nastro: un test
di velocità all'avvio carica quella adatta. Accendi il turbo prima di caricare.

Un disco, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. Il BASIC carica `RIVERRAS`, il test di
velocità (un fotogramma contato a $8000), e poi a 7 MHz o più `RIVERRAT` (la build turbo),
altrimenti `RIVERRAI` (la build 128K). Il programma trova da solo la tua cartuccia: il file
`RIVERRAI.D` nell'unità A o B (sotto).

Un nastro, `river_raid.tap`, per lo ZX Spectrum 128K e il +2 (Tape Loader nel menu 128) e per le
macchine turbo: prima il test di velocità, poi la build 128K, poi la build turbo, caricata sopra
di essa a 7 MHz o più (il caricamento veloce di un emulatore, o una scheda che carica con il turbo
acceso); a 3,5 MHz la build 128K salta il blocco della build turbo (su un vero 128K circa 100 s di
nastro in più). La build 128K all'avvio riconosce la macchina dalla lunghezza del suo fotogramma e
disegna l'immagine secondo il suo raggio. La cartuccia va sul nastro dopo il gioco come file CODE
(`tools/rom2tap.py` la aggiunge; `tools/rom2trd.py` la mette su un disco).

Una terza build, per lo ZX Spectrum 48K, è in lavorazione: `river_raid48.tap` (`make tap48`), a
colori (con gli attributi; C in bianco e nero), con il suono dell'AY dove c'è. `LOAD ""` la
carica, e chiede la cartuccia sul nastro dopo di essa, come quella del 128K. Senza paginazione e
con uno schermo ridisegna ogni immagine da un anello del codice delle linee del fiume (ogni
linea trasformata una volta in codice che la spinge, più corto di quello del 128K: le parole più
comuni nei registri), dietro il pennello, due righe alla volta, le due righe di ogni sprite
subito dopo quelle del fiume (ogni sprite sul suo piccolo stack), così uno sprite non sfarfalla
mai a pezzi: il pennello può coglierne al massimo due righe mancanti (circa una riga per
immagine, per un frame). Le 16 righe in alto del fiume restano nere (come a colori sul 128K),
ogni linea fatta quando arriva alla riga 16. Un'immagine è più lunga di un frame, così le righe
in basso a volte si vedono un frame dopo; il gioco tiene quasi la velocità dell'Atari: 49,5–49,6
dei suoi frame al secondo, 20,4, 16,5, 14,9 e 12,5 immagini (l'avvio, il giocatore inventato dai
ponti 1, 20 e 50; [NOTES.it.md](NOTES.it.md), *La build per lo ZX Spectrum 48K*).

Come è fatto e cosa si è scoperto, con i numeri: [NOTES.it.md](NOTES.it.md). Il sorgente routine
per routine: [CODE.it.md](CODE.it.md). Come funziona il gioco su tutte le macchine, per tutti:
[docs/HOW_IT_WORKS.it.md](../docs/HOW_IT_WORKS.it.md).

- L'immagine: i punti sono gli stessi a colori e in bianco e nero: la riva pochi punti (secondo la
  sua tonalità), il bordo un punto sì e uno no, l'acqua vuota. A colori (C cambia; il programma
  parte a colori) gli attributi danno la carta: le celle di riva verdi, quelle con acqua ciano, la
  strada del ponte bianca, l'inchiostro nero; niente BRIGHT; le prime 16 righe del fiume restano
  nere. Il fiume è largo 240 punti (i 160 clock colore dell'Atari 1,5 volte più larghi: un clock 2
  punti, il successivo 1) e alto 160 righe; sotto, 32 righe di pannello. Un'immagine ogni 2
  fotogrammi di gioco, 25 al secondo, o ogni 3 finché 2 non bastano (16,7 al secondo): il gioco
  tiene la velocità dell'Atari. La build turbo: un'immagine ogni fotogramma, 50 al secondo (una in
  ritardo mostrata un fotogramma dopo, la successiva non disegnata).
- La build 128K non ha un secondo schermo: ogni immagine è disegnata direttamente nello schermo
  mostrato dietro il raggio (una riga solo dopo che il raggio l'ha letta, e prima che la legga un
  fotogramma dopo), con gli interrupt spenti: prima le righe di colore, poi le righe del fiume, poi
  gli sprite. Né strappi né sfarfallio.
- La build turbo ne ha due: l'immagine va in quello non mostrato (lo schermo B, banco 7, mentre è
  mostrato A, poi A), nello stesso ordine, per prima nel ciclo, subito dopo l'INT, con gli
  interrupt spenti, ed è mostrata dal prossimo INT; nessuna attesa del raggio. Il pannello è disegnato in A e copiato in B per i caratteri cambiati.
- Il fiume: ogni riga, una volta, quando il gioco la fa, diventa codice che ne scrive i 30 byte
  (`LD DE,nn` / `PUSH DE`, il nero `PUSH BC`); sta in un anello (nel banco 6; nella build turbo
  nella pagina $8000, visibile qualunque schermo sia a $C000). Un'immagine sono 160 di questi
  codici, uno per riga dello schermo. Le righe di colore (una ogni 8 righe) sono codice dello
  stesso tipo.
- Gli oggetti, l'aereo, il suo proiettile, il carro armato e i missili sono messi sul fiume in OR
  (i jet in XOR, il carro con una maschera: visibile su qualunque motivo). Le loro immagini sono
  fatte allargate all'avvio; la build 128K le fa anche spostate a destra di 0-7 punti (banchi 7, 3
  e 4) e le disegna riga per riga, alternando da sinistra a destra e ritorno; la build turbo le
  tiene non spostate accanto allo schermo B nel banco 7 e sposta ogni riga mentre la disegna (nei
  registri, letta con `POP`), niente oltre i bordi dello schermo. Il deposito di carburante e
  l'aereo sempre nella versione più spessa, la mongolfiera con funi sottili su entrambi i lati, il
  proiettile sempre largo 2 punti, il ponte retinato (più scuro della strada) invece che nero. Il motivo del ponte si muove con la sua immagine, uguale nelle tre build.
- Le decorazioni (case, strade, montagne) sono semplicemente nell'immagine della riga del fiume.
- Il pannello: punti, indicatore del carburante e la sua lancetta, vite e ponte, 3 righe di
  caratteri, scritti quando cambiano. Senza la scritta scorrevole e il logo arcobaleno. I caratteri del giocatore sono omessi mentre sull'Atari lampeggiano (mentre l'aereo aspetta o il fiume si riempie).
- Il suono: tutto sull'AY. I toni puri (segnale di partenza, motore, colpi, missili) come sulle
  altre macchine; i rumori del POKEY (il rombo del motore, uno schianto, le esplosioni, lo
  scoppio di un proiettile) con il rumore dell'AY attraverso un tono basso, il missile
  dell'elicottero ronza (tono e rumore). Lo stesso codice suona il suono di TS-Conf e del Next a
  3,5 MHz.
- Comandi: Q A O P, Spazio o M fuoco, Invio START, G SELECT, H pausa, C colore o bianco e nero, T
  il lavoro del fotogramma sul bordo (bianco l'INT e la preparazione, verde il pannello, ciano il
  suono e gli sprite sopra l'immagine, rosso la visualizzazione, giallo l'immagine, blu la logica,
  magenta una riga del fiume, nero le attese); joystick Kempston (porta $1F).

Velocità della build 128K, sul Pentagon e sullo ZX Spectrum 128K di Xpeccy+, a colori (fotogrammi
di gioco al secondo, su 50 dell'Atari; immagini al secondo, su 25; il tempo dell'avvio conta nelle
prime due righe; il giocatore inventato non può schiantarsi):

| prova | Pentagon: gioco | immagini | 128K: gioco | immagini |
|---|---|---|---|---|
| la modalità dimostrativa, 3 000 fotogrammi | 47,5 | 24,8 | 47,3 | 24,9 |
| a tutta velocità, sparando sempre, dall'avvio (`-stress`), 3 000 fotogrammi | 47,4 | 24,7 | 47,1 | 24,1 |
| il giocatore inventato dal ponte 1, 9 000 fotogrammi | 49,1 | 24,8 | 49,0 | 24,6 |
| il giocatore inventato dal ponte 5, 15 000 fotogrammi | 49,4 | 24,7 | 49,3 | 23,9 |
| il giocatore inventato dal ponte 80, 30 000 fotogrammi | 49,6 | 23,1 | 49,5 | 21,1 |
| `-stress` dal ponte 80, 30 000 fotogrammi | 49,3 | 19,5 | 49,5 | 17,6 |

Quando il lavoro di un'immagine non sta in 2 fotogrammi, i cicli successivi durano 3 fotogrammi
ciascuno finché il lavoro resta pesante: il gioco tiene la velocità dell'Atari, e si disegnano
meno immagini. Su 24 percorsi dei ponti 1-20 (i semi 1-24 del giocatore inventato, 18 500
fotogrammi ciascuno): sul Pentagon 3 828 cicli di 3 su 220 211, 173 fotogrammi di gioco persi in
tutto; sul 128K 13 240 e 603. Del lavoro di un ciclo il codice delle righe del fiume è un quarto
(~37 000 cicli), il disegno degli sprite ~13 400.

La build turbo (immagini al secondo, su 50; il giocatore inventato non può schiantarsi; 3 000
fotogrammi ciascuna, il gioco con il tempo dell'avvio 49,1–49,5; dal ponte 80 20 000 fotogrammi):

| prova | Pentagon 1024 SL, 7 MHz | a 14 MHz | Scorpion ZS 256 Turbo+, 7 MHz |
|---|---|---|---|
| la modalità dimostrativa | 50,0 | 50,0 | 50,0 |
| il giocatore inventato dal ponte 1 | 50,0 | 50,0 | 50,0 |
| il giocatore inventato dal ponte 20 | 50,0 | 50,0 | 50,0 |
| `-stress` dal ponte 20 | 50,0 | 50,0 | 50,0 |
| `-stress` dal ponte 50 | 50,0 | 50,0 | 48,1 |
| il giocatore inventato dal ponte 80 | 50,0 | 50,0 | 49,0 |

Sul Pentagon 1024 SL a 7 MHz nessun ciclo fa tardi: il lavoro di un fotogramma è in media
~82 000–107 000 cicli su 143 360, il più pesante di 60 000 fotogrammi a tutta velocità dal ponte
80 (fino al ponte 136) 139 700. Il turbo dello Scorpion attende a ogni accesso alla RAM mentre il
raggio è sullo schermo (il suo PLD: sotto), quindi lì il lavoro è ~12% maggiore e i suoi
fotogrammi più pesanti non ci stanno: 157 cicli di 1 in ritardo in 20 000 fotogrammi dal ponte 80.
L'immagine di un ciclo in ritardo è mostrata un fotogramma dopo e il ciclo seguente non ne
disegna, così il gioco tiene la sua velocità: 49,8 fotogrammi di gioco al secondo dal ponte 80,
48,9 con `-stress` dal ponte 50 (contato il tempo dell'avvio; prima 44,6, quando l'INT in ritardo
arrivava durante il disegno degli sprite e andava perso).

La build 48K (in lavorazione) sullo ZX Spectrum 48K di Xpeccy+, con il suono (il giocatore
inventato non può schiantarsi dai ponti 50 e 80; immagini strappate: le righe in basso mostrate un
fotogramma dopo):

| esecuzione | gioco | immagini | strappate | dalla riga (in media) |
|---|---|---|---|---|
| la modalità attract, 3 000 fotogrammi | 42,8 | 16,0 | 39% | 141 |
| il giocatore inventato dall'avvio, 9 000 fotogrammi | 43,2 | 17,8 | 59% | 141 |
| `-stress` dall'avvio, 20 000 fotogrammi | 43,3 | 17,7 | 48% | 140 |
| il giocatore inventato dal ponte 80, 20 000 fotogrammi | 35,0 | 14,8 | 99% | 130 |
| `-stress` dal ponte 50, 20 000 fotogrammi | 35,1 | 12,9 | 98% | 130 |

Un'immagine lì dura in media ~93 000-111 000 cicli, fino a ~131 000 (le 144 righe del fiume ~556
l'una, gli sprite il resto), il fotogramma 69 888: è disegnata con gli interrupt spenti, così gli
INT al suo interno vanno persi e il gioco è più lento di quello dell'Atari. Con i tempi del
Pentagon la stessa build dal ponte 80: 15,2 immagini al secondo, il gioco 35,2.

La velocità del processore è misurata all'avvio, di nuovo in ogni reset (uno schianto, una nuova
partita) e quando i cicli di 2 (a 14 MHz di 1) continuano a fare tardi: il turbo abbassato o
passato da 7 a 14 è visto in pochi fotogrammi, quello acceso da 3,5 MHz al prossimo schianto. La
build turbo resta ai cicli di 1: l'immagine di uno in ritardo è mostrata al prossimo INT, e 3 in
ritardo di fila misurano di nuovo la velocità.

«7 MHz» non è lo stesso su ogni macchina: il Pentagon 1024 SL (come lo ha Xpeccy+) va in turbo
senza attese; lo Scorpion ZS 256 Turbo+ (il suo PLD `turbo.jed`, 15.3) tiene WAIT su un accesso
alla RAM finché il video non libera la memoria: un punto su quattro sulle righe dello schermo, uno
su due sul bordo; l'ATM Turbo 2+ (secondo lo schema v7.10) attende il prossimo ciclo della sua
memoria (ogni 2 punti), quanti cicli lo decidono i ritardi delle porte (`PNMACHINE=ATMTP`, sotto);
il suo fotogramma è anche il più corto, 69 888 cicli a 3,5 MHz. I fotogrammi: il Pentagon 71 680,
lo Scorpion Turbo+ 70 784 (316 righe).

Memoria (la build 128K): $4000 lo schermo A, le variabili e lo stack; $6000 la RAM dell'Atari
($0000-$1FFF) con le tabelle del port nei suoi buchi; $8000 il programma (banco 2; il codice che
l'avvio non usa copiato sopra quello dell'avvio alla sua fine, il disegno degli sprite a $A000,
la cartuccia a $A000-$BFFF, i suoi dati usati da $B48D); a $C000 il gioco (banco 0), il codice
delle righe del fiume e delle righe di colore (banco 6), le immagini degli sprite (banchi 7 e 3),
i fotogrammi del carro e il codice copiato all'avvio (banco 4), le decorazioni (banco 1). La build
turbo: la tabella IM 2 a $5B00; l'anello delle righe del fiume nella pagina $8000 ($8A77-$B3FF)
accanto al programma; il banco 7 lo schermo B, le immagini degli sprite e le loro mappe, i
fotogrammi del carro, il disegno degli sprite, il codice dei colori (i blocchi delle sue righe due volte, una serie
per schermo); il banco 4 il costruttore
delle righe, il banco 3 il codice e i caratteri del pannello, il banco 1 le decorazioni.
La build 48K: nessun cambio di banchi (i banchi 5, 2, 0 a $4000, $8000, $C000); il programma nella
pagina $8000 e nel banco 0; le immagini delle righe del fiume in 172 caselle da 32 byte dove c'è
posto (la pagina $8000 fino ai dati della cartuccia a $B48D, sopra il codice dell'avvio; la fine del
banco 0; $5B00; $6F40 nella RAM dell'Atari); il codice 6502 della cartuccia a $A000-$B48C non usato,
il programma sopra.

Questi comandi si eseguono in `src/pentagon/` (dall'alto: `make -C src/pentagon …`; `make deps`
nella radice):

    make            build/river_raid.scl: il gioco su un'immagine di disco TR-DOS
                    (RUN "RIVERRAI"), entrambe le build e il test di velocità, senza cartuccia;
                    e il nastro di make tap
    make trd-rom    build/river_raid_rom.trd: lo stesso con la tua ROM sul disco (RIVERRAI.D):
                    solo tua, non distribuirla
    make check      esegue la build di test sul Pentagon di Xpeccy+ e la confronta con il port
                    C++ dopo ogni fotogramma (FRAMES=... quanti, 3000 di default), poi avvia il
                    disco con la tua ROM (ROM del Pentagon di Xpeccy+ e TR-DOS 5.04T), sul
                    Pentagon e sul Pentagon 1024 SL a 7 MHz (la build turbo)
    make tap        build/river_raid.tap: il gioco su nastro (ZX Spectrum 128K, +2 e le macchine
                    turbo), senza cartuccia
    make tap-rom    build/river_raid_rom.tap: lo stesso con la tua ROM: solo per te
    make check128   la build di test sullo ZX Spectrum 128K di Xpeccy+ contro il port C++, poi
                    il nastro con la tua ROM suonato lì (le sue ROM 128K), poi caricato veloce a
                    7 MHz (la build turbo)
    make turbo      la sola build turbo e la sua build di test (build/turbo/build)
    make check-turbo  la sua prova sul Pentagon 1024 SL e sullo Scorpion ZS 256 Turbo+ di Xpeccy+ a 7 MHz
                    le sue immagini contro quelle del 128K negli stessi giri (l'avvio, il ponte 2)
    make tap48      build/river_raid48.tap: la build 48K su nastro (LOAD ""), senza cartuccia
    make tap48-rom  build/river_raid48_rom.tap: lo stesso con la vostra ROM: solo per voi
    make z48        la build di prova della build 48K (build/z48/build)
    make check48    la sua esecuzione sullo ZX Spectrum 48K di Xpeccy+ contro il port in C++,
                    poi il nastro 48K con la vostra ROM suonato lì (LOAD "" digitato)
                    le sue immagini contro quelle del 128K negli stessi giri (l'avvio, il ponte 2)

Il .scl è compilato anche su GitHub (il workflow `build`: il suo artefatto). La cartuccia: metti
River_Raid.rom (8192 byte) sul disco nell'unità A o B come file `RIVERRAI.D` (nome e tipo in
qualunque maiuscolo; lo fa `make trd-rom`). Senza: un messaggio ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), e dopo un tasto le unità vengono riguardate.
Fino alla prima immagine lo schermo è nero.

`build/tools/pncheck` gioca anche: `-bot N` (il giocatore inventato), `-stress`, `-start N`;
PNBRIDGE=n (ogni partita dal ponte n), PNGHOST=1 (l'aereo non può schiantarsi), NXGAME=n; PNPROF,
PNSLOW, PNOVER=file (dove va il tempo: `tools/slow.py`, `tools/over.py`; PNLONG=n: i cicli più
lunghi di n fotogrammi, 1 per la build turbo), PNCYC=file (fotogrammi e lavoro di ogni ciclo:
`tools/cycles.py` confronta due build ciclo per ciclo), PNBEAM=file (le scritture di ogni
immagine rispetto al raggio: `tools/beam.py`), PNCOLOUR=n (colore e bianco e nero alternati ogni n
fotogrammi), PNLINES=file, PNWAV/PNWAVCPP=file (il suono dell'AY e del port C++, da ascoltare),
PNSPR (le voci degli sprite alla fine). `pncheck -trd disk build frames out.ppm` avvia un disco.
`PNMACHINE=ZX128` esegue tutto sul 128K; `pncheck -tap nastro build fotogrammi out.ppm` vi suona
un nastro (PNTAPEFLASH=1: caricato subito, il turbo acceso dall'inizio).

PNTURBO=2: il turbo acceso (il processore due volte più veloce, il fotogramma lo stesso; 4: 14
MHz); PNTURBOAT=f:m: passato a m al fotogramma di gioco f, la velocità e i cicli come li vede il
programma stampati quando cambiano. PNMACHINE=P1024 o SCORPTP: il Pentagon 1024 SL o lo Scorpion
ZS 256 Turbo+ di Xpeccy+, il loro turbo quello della scheda (impostato dopo il reset);
PNMACHINE=ATMTP: il fotogramma e le attese del turbo dell'ATM Turbo 2+ sul core del Pentagon
(PNATMWAIT=bv: b 0 o 1 attese in più per accesso, v 1: il video tiene un ciclo su quattro sulle
righe dello schermo; n nessuna). Con la build turbo pncheck controlla anche che ogni scrittura di
uno sprite sia al suo posto e che il pannello dello schermo B sia quello di A quando è mostrato.

Il lavoro di ogni fotogramma: PNFRAMES=file (una riga per fotogramma: il lavoro, i cicli del codice
delle righe del fiume, immagini, cicli; PNCOUNT=nome@banco,...: anche le chiamate di ciascuno),
PNHEAVY=n con PNFRAMEPROF=file (i cicli a ogni indirizzo nei fotogrammi da n in su separati dagli
altri; PNFRAMEFROM=n dal fotogramma n). Gli schermi: PNSHOT=prefisso (lo schermo mostrato ogni
PNSHOTN fotogrammi), PNSHOTHASH=file (il suo hash ogni fotogramma; PNHASH31=1: senza la colonna
31, sotto il nero), PNTAPSHOT=prefisso (mentre carica un nastro).

PNOVLO/PNOVHI (più immagini in PNOVER), PNPHASE=1 (i cicli di PNOVER anche per parte del ciclo),
PNSPRB=1, PNSND=1, PNSKIP=1 (quanto darebbe al meglio lasciare fuori del lavoro: i byte degli
sprite sopra quelli vuoti, l'AY quando il POKEY è come prima, le parole già sullo schermo);
`tools/routes.sh` (FRAMES=n) gioca i semi 1-27 del giocatore inventato dal ponte 1 e conta le
immagini lente di tutti.

La build 48K: `PNMACHINE=ZX48` (il core ZX Spectrum 48K di Xpeccy+: il suo layout, $4000-$7FFF
rallentata, nessun cambio di banchi; `-tap` con esso suona il nastro 48K, digitando `LOAD ""`);
pncheck controlla la casella di ogni riga e ogni riga di ogni immagine contro la sua riga per le
fasce dell'immagine, e il raggio per righe (le immagini strappate, la riga dello strappo).
PNSPAN=a,b (i cicli dall'INT all'etichetta a e da a all'etichetta b), PNSPR=1 (il tempo degli sprite
per tipo, la loro preparazione e le righe), PNSHOTTANK=1 (PNSHOT solo dove il carro tocca un
oggetto), PNBMDBG=1 (i tempi della prima riga strappata), PNWATCH=hex (i cambi di un byte e il PC),
PNROWS=1 (le righe sbagliate e gli sprite sopra), PNDUMP=file (i 64K alla fine). PNSTART=1 (l'inizio della prima riga del fiume dopo l'INT, a migliaia). Qualsiasi build:
PNFREE=a-b,c-d (esadecimale; quei byte riempiti di rumore al fotogramma 30, alla fine i tratti mai
scritti: memoria che il gioco non usa, se l'esecuzione resta la stessa), PNSPLOW=1 (il punto più
basso dello stack sopra $5C00), PNBORDER=file (T acceso, ogni cambio di colore del bordo e ogni
INT, per ciclo).
