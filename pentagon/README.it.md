# River Raid per il Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | Italiano | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Il port per il Pentagon 128: uno Z80 a 3,5 MHz, 128K, un AY, TR-DOS. I suoi file, il Makefile e
la compilazione sono in `src/pentagon/`. Il gioco stesso (la logica, la visualizzazione, il
generatore del fiume, i caratteri del pannello, il driver audio) è il codice che condivide con i
port per lo ZX Spectrum Next e TS-Conf in `src/` ([la pagina principale](../README.it.md)),
mostrato alla maniera del Pentagon: in bianco e nero, sullo schermo normale dello Spectrum. 50 Hz:
il fotogramma della macchina.

Un disco, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. Il programma trova da solo la tua
cartuccia: il file `RIVERRAI.D` nell'unità A o B (sotto).

Come è fatto e cosa si è scoperto, con i numeri: [NOTES.it.md](NOTES.it.md). Il sorgente routine
per routine: [CODE.it.md](CODE.it.md). Come funziona il gioco su tutte le macchine, per tutti:
[docs/HOW_IT_WORKS.it.md](../docs/HOW_IT_WORKS.it.md).

- L'immagine: uno schermo (A), in bianco e nero: la riva nera, il bordo un punto sì e uno no,
  l'acqua bianca. Il fiume è largo 240 punti (i 160 clock di colore dell'Atari 1,5 volte più
  larghi: un clock 2 punti, poi 1) e alto 160 righe; sotto, le 32 righe del pannello.
  Un'immagine ogni 2 fotogrammi del gioco: 25 al secondo.
- Nessun secondo schermo: ogni immagine è disegnata nello schermo mostrato, dietro il raggio
  (una riga solo dopo che il raggio l'ha letta, e finita prima che la rilegga un fotogramma
  dopo), con gli interrupt spenti. Niente strappi, niente sfarfallio.
- Il fiume: ogni riga diventa una volta, quando il gioco la fa, codice che ne spinge i 30 byte
  (`LD DE,nn` / `PUSH DE`, il nero con `PUSH BC`), tenuto in un anello nel banco 3. Un'immagine
  esegue il codice di 160 righe, uno per riga dello schermo.
- Gli oggetti, l'aereo, il suo proiettile, il carro armato e i missili vanno sopra il fiume in OR
  (i jet e il carro in XOR: bianchi sulla riva nera). Le loro immagini sono fatte all'avvio, già
  allargate e spostate a destra di 0-7 punti (banchi 7 e 6), e disegnate dall'alto in basso per
  righe.
- Le decorazioni (case, strade, montagne) sono nell'immagine della riga del fiume stessa.
- Il pannello: il punteggio, l'indicatore del carburante e la sua lancetta, le vite e il ponte, 3
  righe di caratteri, scritte quando cambiano. Niente scritta scorrevole né logo arcobaleno.
- Il suono: i toni puri sull'AY (il bip dell'avvio, il motore, gli spari, i missili: un chip, tre
  canali). I rumori (le esplosioni, il fruscio del fiume) mancano.
- I comandi: Q A O P, Spazio o M per sparare, Invio START, G SELECT, H pausa, T il lavoro del
  fotogramma sul bordo; un joystick Kempston (porta $1F).

Velocità, sul Pentagon di Xpeccy+ (fotogrammi di gioco al secondo, dei 50 dell'Atari; immagini al
secondo, di 25):

| prova | gioco | immagini |
|---|---|---|
| la modalità attract, 3 000 fotogrammi | 48,7 | 25,0 |
| il giocatore inventato, dall'inizio | 48,3 | 24,8 |
| a tutta velocità, sparando sempre, dall'inizio (`-stress`) | 47,8 | 24,6 |
| il giocatore inventato dal ponte 5, che non può schiantarsi, 15 000 fotogrammi | 44,9 | 22,6 |
| il giocatore inventato dal ponte 80, 15 000 fotogrammi | 44,5 | 22,4 |
| `-stress` dal ponte 80, 15 000 fotogrammi | 43,6 | 21,9 |
| il giocatore inventato dal ponte 80, che non può schiantarsi, 30 000 fotogrammi (fino al ponte 106) | 36,8 | 18,4 |
| `-stress` dal ponte 80, che non può schiantarsi, 30 000 fotogrammi (fino al ponte 125) | 33,7 | 16,9 |

Quando il lavoro di un'immagine supera 2 fotogrammi, ne prende 3, e il gioco va tanto più piano. Dal ponte 80 il giocatore inventato si schianta spesso (circa 45 volte in 15 000 fotogrammi), e le immagini di un riavvio sono leggere; senza schianti, con tutti gli slot pieni, sono le ultime due righe.

Memoria: $4000 lo schermo A, le variabili e lo stack; $6000 la RAM dell'Atari (il suo
$0000-$1FFF) con le tabelle del port nei suoi buchi; $8000 il programma (banco 2; il disegno degli
sprite a $9E00, la cartuccia a $A000, i suoi dati usati da $B48D); a $C000 il gioco (banco 0), il
codice delle righe del fiume (banco 3), le immagini degli sprite (banchi 7 e 6). I banchi 1 e 4
sono liberi.

Questi comandi si eseguono in `src/pentagon/` (dalla radice: `make -C src/pentagon …`; `make deps`
nella radice):

    make            build/river_raid.scl: il gioco su un'immagine di disco TR-DOS
                    (RUN "RIVERRAI"), senza cartuccia
    make trd-rom    build/river_raid_rom.trd: lo stesso con la tua ROM (RIVERRAI.D): solo tua,
                    tienila per te
    make check      esegue la build di test sul Pentagon di Xpeccy+ e la confronta con il port in
                    C++ dopo ogni fotogramma (FRAMES=... quanti, 3000 di default), poi avvia il
                    disco con la tua ROM (le ROM del Pentagon di Xpeccy+ e TR-DOS 5.04T)

Lo .scl è compilato anche su GitHub (il workflow `build`: il suo artefatto). La cartuccia: metti
River_Raid.rom (8192 byte) sul disco nell'unità A o B come file `RIVERRAI.D` (nome e tipo in
qualunque maiuscolo/minuscolo; lo fa `make trd-rom`). Senza: un messaggio ("Put the cartridge
file River_Raid.rom onto disk A or B as RIVERRAI.D"), e dopo un tasto le unità vengono riguardate.
Fino alla prima immagine lo schermo è nero.

`build/tools/pncheck` gioca anche: `-bot N` (il giocatore inventato), `-stress`, `-start N`;
PNBRIDGE=n (ogni partita dal ponte n), PNGHOST=1 (l'aereo non può schiantarsi), NXGAME=n;
PNPROF, PNSLOW, PNOVER=file (dove va il tempo: `tools/slow.py`, `tools/over.py`), PNBEAM=file (le
scritture di ogni immagine rispetto al raggio: `tools/beam.py`), PNLINES=file,
PNWAV/PNWAVCPP=file (i toni dell'AY e del port in C++, da ascoltare). `pncheck -trd disco build
fotogrammi out.ppm` avvia un disco.
