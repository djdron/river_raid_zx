# River Raid per il Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | Italiano | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Il port per il Pentagon 128: uno Z80 a 3,5 MHz, 128K, un AY, TR-DOS. I suoi file, il Makefile e
la compilazione sono in `src/pentagon/`. Il gioco stesso (la logica, la visualizzazione, il
generatore del fiume, i caratteri del pannello, il driver audio) è il codice che condivide con i
port per lo ZX Spectrum Next e TS-Conf in `src/` ([la pagina principale](../README.it.md)),
mostrato alla maniera del Pentagon: sullo schermo normale dello Spectrum, a colori (con gli
attributi) o in bianco e nero. 50 Hz: il fotogramma della macchina.

Un disco, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. Il programma trova da solo la tua
cartuccia: il file `RIVERRAI.D` nell'unità A o B (sotto).

Un nastro, `river_raid.tap`, per lo ZX Spectrum 128K e il +2 (Tape Loader nel menu 128): lo
stesso programma, che all'avvio riconosce la macchina dalla lunghezza del suo fotogramma e
disegna l'immagine secondo il suo raggio. La cartuccia va sul nastro dopo il gioco come file
CODE (`tools/rom2tap.py` la aggiunge; `tools/rom2trd.py` la mette su un disco).

Come è fatto e cosa si è scoperto, con i numeri: [NOTES.it.md](NOTES.it.md). Il sorgente routine
per routine: [CODE.it.md](CODE.it.md). Come funziona il gioco su tutte le macchine, per tutti:
[docs/HOW_IT_WORKS.it.md](../docs/HOW_IT_WORKS.it.md).

- L'immagine: uno schermo (A). I punti sono gli stessi a colori e in bianco e nero: la riva pochi
  punti (secondo la sua tonalità), il bordo un punto sì e uno no, l'acqua vuota. A colori (C
  cambia; il programma parte a colori) gli attributi danno la carta: le celle di riva verdi, quelle
  con acqua ciano, la strada del ponte bianca, l'inchiostro nero; niente BRIGHT; le prime 16 righe
  del fiume restano nere. Il fiume è largo 240 punti (i 160 clock colore dell'Atari 1,5 volte più
  larghi: un clock 2 punti, il successivo 1) e alto 160 righe; sotto, 32 righe di pannello.
  Un'immagine ogni 2 fotogrammi di gioco, 25 al secondo, o ogni 3 finché 2 non bastano (16,7 al
  secondo): il gioco tiene la velocità dell'Atari.
  Oltre i 3,5 MHz (il turbo a 7 MHz del Pentagon 1024, i 14 dello ZX Evolution) un'immagine ogni fotogramma, 50 al
  secondo, e ogni 2 finché 1 non basta.
- Nessun secondo schermo: ogni immagine è disegnata direttamente nello schermo mostrato dietro il
  raggio (una riga solo dopo che il raggio l'ha letta, e prima che la legga un fotogramma dopo),
  con gli interrupt spenti: prima le righe di colore, poi le righe del fiume, poi gli sprite. Né
  strappi né sfarfallio.
- Il fiume: ogni riga, una volta, quando il gioco la fa, diventa codice che ne scrive i 30 byte
  (`LD DE,nn` / `PUSH DE`, il nero `PUSH BC`); sta in un anello nel banco 6. Un'immagine sono 160
  di questi codici, uno per riga dello schermo. Le righe di colore (una ogni 8 righe) sono codice
  dello stesso tipo.
- Gli oggetti, l'aereo, il suo proiettile, il carro armato e i missili sono messi sul fiume in OR
  (i jet in XOR, il carro con una maschera: visibile su qualunque motivo). Le loro immagini sono
  fatte all'avvio, già allargate e spostate a destra di 0-7 punti (banchi 7, 3 e 4), e disegnate
  riga per riga, alternando da sinistra a destra e ritorno. Il deposito di carburante e l'aereo
  sempre nella versione più spessa, la mongolfiera con funi sottili su entrambi i lati, il
  proiettile sempre largo 2 punti, il ponte retinato (più scuro della strada) invece che nero.
- Le decorazioni (case, strade, montagne) sono semplicemente nell'immagine della riga del fiume.
- Il pannello: punti, indicatore del carburante e la sua lancetta, vite e ponte, 3 righe di
  caratteri, scritti quando cambiano. Senza la scritta scorrevole e il logo arcobaleno.
- Il suono: tutto sull'AY. I toni puri (segnale di partenza, motore, colpi, missili) come sulle
  altre macchine; i rumori del POKEY (il rombo del motore, uno schianto, le esplosioni, lo
  scoppio di un proiettile) con il rumore dell'AY attraverso un tono basso, il missile
  dell'elicottero ronza (tono e rumore). Lo stesso codice suona il suono di TS-Conf e del Next a
  3,5 MHz.
- Comandi: Q A O P, Spazio o M fuoco, Invio START, G SELECT, H pausa, C colore o bianco e nero, T
  il lavoro del fotogramma sul bordo; joystick Kempston (porta $1F).

Velocità sul Pentagon e sullo ZX Spectrum 128K di Xpeccy+, a colori (fotogrammi di gioco al
secondo, dei 50 dell'Atari; immagini al secondo, di 25; il tempo dell'avvio conta nelle prime due
righe; il giocatore inventato non può schiantarsi):

| prova | Pentagon: gioco | immagini | 128K: gioco | immagini |
|---|---|---|---|---|
| la modalità attract, 3 000 fotogrammi | 47,5 | 24,8 | 47,3 | 24,9 |
| a tutta velocità, sparando sempre, dall'avvio (`-stress`), 3 000 fotogrammi | 47,5 | 24,7 | 47,3 | 24,7 |
| il giocatore inventato dal ponte 1, 9 000 fotogrammi | 49,1 | 24,9 | 49,0 | 24,6 |
| il giocatore inventato dal ponte 5, 15 000 fotogrammi | 49,4 | 24,7 | 49,3 | 24,1 |
| il giocatore inventato dal ponte 80, 30 000 fotogrammi | 49,6 | 23,1 | 49,5 | 21,4 |
| `-stress` dal ponte 80, 30 000 fotogrammi | 49,3 | 19,5 | 49,5 | 17,6 |

Quando il lavoro di un'immagine non entra in 2 fotogrammi, i cicli successivi ne prendono 3
ciascuno finché il lavoro resta pesante: il gioco tiene la velocità dell'Atari, e si disegnano
meno immagini. Su 24 percorsi dei ponti 1-20 (i seed 1-24 del giocatore inventato, 18 500
fotogrammi ciascuno): sul Pentagon 3 828 cicli di 3 su 220 211, 173 fotogrammi di gioco persi in
tutto; sul 128K 13 240 e 603. Del lavoro di un ciclo il codice delle righe del fiume è un quarto
(~37 000 cicli), il disegno degli sprite ~13 400.

A 7 MHz (il Pentagon di Xpeccy+ col turbo acceso, `PNTURBO=2`), 3 000 fotogrammi ciascuna prova,
immagini al secondo su 50: la modalità attract 50,0; il giocatore inventato dal ponte 1 49,8,
dal ponte 20 49,3; `-stress` dal ponte 20 49,2, dal ponte 50 47,8; il gioco ovunque 48,6
(contato il tempo dell'avvio). A 14 MHz (`PNTURBO=4`) 50,0 in tutte queste prove, anche
`-stress` dal ponte 50 (col giocatore inventato 49,8-49,9: un fotogramma a ogni reset per
misurare la velocità); il gioco 49,1-49,3. Ogni immagine dietro il raggio, anche sul 128K. La
velocità del processore si misura all'avvio, di nuovo una volta in ogni reset (uno schianto, una
nuova partita), quando i cicli da 2 (a 14 MHz da 1) continuano a fare tardi, e a 7 MHz quando un
ciclo da 1 è più lungo del suo fotogramma: il turbo abbassato o passato da 7 a 14 si vede in
pochi fotogrammi, quello acceso da 3,5 MHz al prossimo schianto. Sullo Scorpion ZS 256 Turbo+ di
Xpeccy+ a 7 MHz (`PNMACHINE=SCORPTP`) 49,4-50,0 in tutte queste prove.

Memoria: $4000 lo schermo A, le variabili e lo stack; $6000 la RAM dell'Atari ($0000-$1FFF) con
le tabelle del port nei suoi buchi; $8000 il programma (banco 2; il codice che all'avvio non
serve viene copiato alla fine dell'avvio sopra il codice dell'avvio, il disegno degli sprite a
$A000, la cartuccia a $A000-$BFFF, i suoi dati usati da $B48D); a $C000 il gioco (banco 0), il
codice delle righe del fiume e di colore (banco 6), le immagini degli sprite (banchi 7 e 3), i
fotogrammi del carro e il codice copiato all'avvio (banco 4), le decorazioni (banco 1).

Questi comandi si eseguono in `src/pentagon/` (dall'alto: `make -C src/pentagon …`; `make deps`
nella radice):

    make            build/river_raid.scl: il gioco su un'immagine di disco TR-DOS
                    (RUN "RIVERRAI"), senza la cartuccia
    make trd-rom    build/river_raid_rom.trd: lo stesso con la tua ROM sul disco (RIVERRAI.D):
                    solo tua, non distribuirla
    make check      esegue la build di test sul Pentagon in Xpeccy+ e la confronta con il port
                    in C++ dopo ogni fotogramma (FRAMES=... quanti, predefinito 3000), poi avvia
                    il disco con la tua ROM (ROM del Pentagon da Xpeccy+ e TR-DOS 5.04T)
    make tap        build/river_raid.tap: il gioco su nastro (ZX Spectrum 128K, +2), senza
                    cartuccia
    make tap-rom    build/river_raid_rom.tap: lo stesso con la tua ROM: solo per te
    make check128   la build di prova sullo ZX Spectrum 128K di Xpeccy+ contro il port C++,
                    poi il nastro con la tua ROM suonato lì (le sue ROM 128K)

Il .scl si compila anche su GitHub (workflow `build`: il suo artefatto). La cartuccia: metti
River_Raid.rom (8192 byte) sul disco nell'unità A o B come file `RIVERRAI.D` (nome e tipo in
qualsiasi maiuscolo/minuscolo; lo fa `make trd-rom`). Senza, un messaggio ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), e dopo un tasto le unità vengono riesaminate.
Fino alla prima immagine lo schermo è nero.

`build/tools/pncheck` gioca anche: `-bot N` (il giocatore inventato), `-stress`, `-start N`;
PNBRIDGE=n (ogni partita dal ponte n), PNGHOST=1 (l'aereo non si schianta), NXGAME=n; PNPROF,
PNSLOW, PNOVER=file (dove va il tempo: `tools/slow.py`, `tools/over.py`), PNCYC=file (fotogrammi e
lavoro di ogni ciclo: `tools/cycles.py` confronta due build ciclo per ciclo), PNBEAM=file (le
scritture di ogni immagine rispetto al raggio: `tools/beam.py`), PNCOLOUR=n (colore e bianco e nero
alternati ogni n fotogrammi), PNLINES=file, PNWAV/PNWAVCPP=file (il suono dell'AY e del port in
C++, da ascoltare), PNSPR (le voci degli sprite alla fine). `pncheck -trd disk build frames
out.ppm` avvia un disco. `PNMACHINE=ZX128` fa girare tutto sul 128K; `pncheck -tap nastro build
fotogrammi out.ppm` vi suona un nastro.

PNTURBO=2: il turbo acceso (il processore due volte più veloce, il fotogramma lo stesso);
PNTURBOAT=f:m: passato a m al fotogramma di gioco f, la velocità e i cicli come li vede il
programma stampati quando cambiano. PNMACHINE=P1024 o SCORPTP: il Pentagon 1024 SL o lo Scorpion
ZS 256 Turbo+ di Xpeccy+, il turbo quello della scheda (impostato dopo il reset).

PNOVLO/PNOVHI (più immagini in PNOVER), PNPHASE=1 (i cicli di PNOVER anche per parti del giro),
PNSPRB=1, PNSND=1, PNSKIP=1 (quanto darebbe al massimo saltare del lavoro: byte degli sprite sopra
quelli vuoti, AY con POKEY invariato, parole già sullo schermo); `tools/routes.sh` (FRAMES=n)
gioca i semi 1-27 del giocatore inventato dal ponte 1 e conta le immagini lente su tutti.
