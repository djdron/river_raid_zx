# River Raid per TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | Italiano | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Il port per TS-Conf (ZX Evolution / Pentevo): i suoi file, Makefile e compilazione in
`src/tsconf/`, il gioco stesso (la logica, la visualizzazione, il generatore del fiume, i
caratteri del pannello, il driver audio) il codice che condivide con il port per ZX Spectrum
Next in `src/` ([next/README.it.md](../next/README.it.md); entrambi: [la pagina principale](../README.it.md)), mostrato
alla maniera di TS-Conf. Solo 50 Hz (PAL): il fotogramma della scheda.

Un solo programma, `river_raid.spg`, per Wild Commander (SPG 1.0). I toni puri sugli AY del
TurboSound; i rumori su una General Sound (la scheda originale o una NeoGS), se l'avvio ne trova
una: 14, 7 o 3,5 MHz (CAPS + 3). Senza, i rumori sul Covox (porta $FB), i campioni li fa la CPU
principale: 14 o 7 MHz (a 3,5 tutto il suono sul primo AY, come sul Pentagon).

Come funziona su entrambe le macchine, per tutti: [docs/HOW_IT_WORKS.it.md](../docs/HOW_IT_WORKS.it.md).

Come è fatto su questa scheda e cosa si è scoperto, con i numeri: [NOTES.it.md](NOTES.it.md).

Il sorgente routine per routine, cosa è cambiato nel codice in comune con il Next e una tabella delle differenze tra le due macchine: [CODE.it.md](CODE.it.md).

- Il fiume: la modalità a 16 colori, 320x240, una riga dell'immagine di 256 byte (160 al suo
  inizio), 512 righe ad anello con scorrimento hardware (GYOFFS); una nuova riga del fiume si
  scrive direttamente nella sua riga (`render.asm`), senza copie.
- Il colore della riva per riga: una palette (PALSEL 0) tiene i colori della riva, i due verdi
  e quelli della strada al ponte (voci 1 e 9-15, impostate una volta all'avvio), con 2 e 3 bordo
  e acqua; i punti di riva di ogni nuova riga sono disegnati nella voce del suo colore
  (`line_bank`, calcolato solo a un ponte; per riga non si commuta niente), così il colore va con la riga: nessun
  INT per cambio, niente da impostare mentre l'immagine è mostrata.
- Gli oggetti, l'aereo, il suo proiettile, il carro, i missili e le decorazioni (case, strade,
  montagne sulle rive): sprite (`sprites.asm`), ognuno con la sua voce nello SFILE, scritta a
  ogni fotogramma e copiata dal DMA; le loro immagini fatte all'avvio dalle forme della
  cartuccia, ogni oggetto largo 16, 32 e 64 punti (gli sprite non hanno scala), ogni
  decorazione come due sprite (64 punti e il resto).
- Il pannello e la riga scorrevole (`panel_ts.asm`): le righe 184-239 sono il livello di tile
  1, come la tilemap del Next: ogni carattere due tile, disegnate una volta all'avvio (la prima
  riga e la riga scorrevole anche come tile disegnate 4 e 1 punti più in basso, così l'offset Y
  del livello non cambia mai); il gioco scrive solo la mappa, i bit del colore come palette
  delle tile. La riga scorrevole è un anello di 32 caratteri sui 512 punti della mappa,
  mostrato da T1XOFFS, che l'INT del fotogramma imposta alla sua riga; il livello di tile 0 il
  grigio sotto i caratteri (lì nasconde gli sprite del fiume); l'ago e il logo sprite sopra di
  esso. I caratteri del giocatore lampeggiano mentre l'aereo aspetta o il fiume si riempie, come sull'Atari (i loro colori impostati a ogni fotogramma).
- Il livello di tile 0 è anche il nero sopra il fiume.
- I comandi: Q A O P, Spazio o M per sparare, Invio START, G SELECT, H pausa, T il lavoro del fotogramma sul bordo (un colore per parte, come sul Next), CAPS + 3 la velocità della CPU: 14, 7, 3,5 MHz a turno (sul Covox a 3,5 tutto il suono sul primo AY); Kempston. C i colori NTSC o PAL, V il modello di colore Altirra o atari800 (come nel port C++; all'avvio PAL e Altirra).
- Il suono: i toni puri sui due AY del TurboSound, come sul Next (`sound_ay.asm`; il codice AY
  condiviso con il Next, `src/ay_tones.asm`); il resto (rumore, esplosioni, il missile) su una
  General Sound (la scheda originale o una NeoGS), se c'è: lo Z80 della scheda lo suona come fa il
  DAC del Next (`src/tsconf/gs/`, il `pokey_frame` del Next e i suoi impulsi, i bit del contatore a
  17 bit fatti dalla scheda dalla loro ricorrenza), in mono (gli stessi campioni a tutti e quattro
  i canali: 1 e 2 a sinistra, 3 e 4 a destra), a 15 820 campioni al secondo (il suo INT, 37 500 al
  secondo, ne prende 108 su 256). L'avvio mette il programma nella scheda tramite il suo firmware
  (`gs_load.asm`; rieseguito, trova il programma ancora lì); poi l'apply manda i registri del
  POKEY una volta a fotogramma (`sound_gs.asm`) e la scheda fa i campioni di quel fotogramma, 2
  fotogrammi avanti al suo INT; subito dopo l'apply gli AY ricevono i toni del fotogramma. Senza
  scheda: il Covox (sotto); una scheda che smette di rispondere: niente suono. In Xpeccy: accendere
  la General Sound.
- Senza General Sound (`covox_init` all'avvio): la CPU principale esegue il codice della scheda
  (`src/pokey_ring.asm`, lo stesso del programma della scheda) subito dopo l'apply in un anello a
  $F800, 2 fotogrammi avanti, i toni sugli AY come con la scheda; l'INT di riga della scheda madre,
  a ogni riga (320 a fotogramma), manda il campione successivo alla porta $FB: 15 812 al secondo.
  L'INT prende ~16% di un fotogramma a 14 MHz e ~31% a 7: entrambi ci stanno, nessuno in ritardo
  nemmeno a piena velocità dal ponte 80; a 3,5 MHz prenderebbe ~60%, quindi lì i campioni si fermano
  e tutto il suono va sul primo AY, come sul Pentagon: i rumori attraverso un tono basso
  (`ay_frame35` in `sound_covox.asm`, `src/ay_one.asm`, `src/sound_ay_noise.asm`). L'anello lo riempie il DMA della scheda madre.
  In Xpeccy: accendere il Covox (il Covox di Xpeccy+ era un quarto di quanto dovrebbe accanto agli
  AY: la sua issue 24, corretta). Gli impulsi di un canale a fotogramma vengono da una tabella di quozienti (pagine 48-79, fatta all'avvio: ~0,3 s), senza divisione.

A 14 MHz il lavoro di un fotogramma (dall'apply a quando il successivo è pronto, tutto tranne
l'attesa) prende in media ~36 500 cicli in modalità attract (~50 300 al massimo), ~58 800 a piena
velocità sparando sempre dal ponte 80 (-stress), ~77 900 al massimo, su ~287 000; a 7 MHz -stress
dal ponte 80 ~47 600 / ~66 400 su ~143 400; a 3,5 MHz (CAPS + 3) ~47 200 / ~65 800 su ~71 700. A
nessuna velocità un fotogramma arriva in ritardo, nemmeno a piena velocità dal ponte 80 con tutti i
posti occupati. Sul Covox, i suoi INT compresi: a 14 MHz ~53 500 / ~69 800 in modalità attract, ~101
000 / ~131 500 a piena velocità dal ponte 80; a 7 MHz ~101 700 / ~135 400 su ~143 400; a 3,5 MHz
(senza campioni) ~46 400 / ~60 200. Nessuno in ritardo.

Memoria (finestre da 16K): $0000 la RAM dell'Atari (pagina 1; il lavoro dell'avvio, pagina 3,
mentre gira), $4000 buffer, il font del SO a $7D00 (pagina 5; `render_line` ci mette una pagina
dell'immagine mentre disegna), $8000 il programma e la cartuccia a $A000 (pagina 2), $C000 il
programma, i buffer e lo stack (pagina 6); l'immagine del fiume dalla pagina 32, la mappa delle
tile nella pagina 7, i punti delle tile nella pagina 8, quelli degli sprite da 24.

Questi comandi si eseguono in `src/tsconf/` (dalla cartella principale: `make -C src/tsconf …`; `make deps` nella cartella principale):

    make            build/river_raid.spg: il programma per Wild Commander (SPG 1.0); trova da sé
                    River_Raid.rom sulla scheda SD (sotto)
    make sna        build/river_raid.sna: uno snapshot 128K con dentro la tua ROM (rom/River_Raid.rom)
    make check      esegue la versione di test sul core TSConf di Xpeccy+ e la confronta con il
                    port in C++ fotogramma per fotogramma: lo stato e l'immagine di ogni fotogramma
                    (FRAMES=... quanti, 3000 di default); due volte: con una General Sound (quella
                    di Xpeccy+, firmware gs105b.rom: i registri che riceve la scheda) e senza (il
                    Covox: i suoi campioni, quanti ne prende l'INT, il loro volume rispetto al
                    POKEY del port in C++); e la decompressione dello .spg
    make palette    riscrive palette_ts.inc, palettes_ts.inc (i colori del port in C++ ai livelli della scheda)

`build/tools/tscheck` sa anche giocare: `-bot N` (il giocatore inventato di nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME come in nxcheck; TSSPEED=1 a 7 MHz, 0 a 3,5; TSTRACE=n il tick e il PC di ogni istruzione nei fotogrammi n − 1 e n e i trasferimenti del DMA (la linea del tempo di un fotogramma, in TSTRACEOUT o /tmp/tstrace.txt); TSBORDER=1 T acceso (TSFULL=1 con TSSHOT=k: i fotogrammi col bordo); TSGS=neo una NeoGS,
TSGS=0 nessuna scheda (il Covox: i suoi campioni); TSWAV=file, TSWAVCPP=file i campioni
della scheda e il POKEY del port in C++ alla stessa frequenza (WAV da ascoltare).

Lo .spg viene compilato anche su GitHub (il workflow `build`: il suo artefatto). Metti
River_Raid.rom (l'immagine della cartuccia, 8192 byte) ovunque sulla scheda SD: il programma la
cerca all'avvio (`load_rom.asm`: la sua prima partizione o l'intera scheda, FAT16 o FAT32,
prima la radice, poi le sue cartelle, fino a 8 livelli; il nome lungo con qualsiasi maiuscola o
quello corto RIVER_~1.ROM). Senza: un messaggio al centro dello schermo fino a un tasto, poi la
scheda viene cercata di nuovo. Mentre l'avvio lavora lo schermo è nero (`screen_black`: tutta
la CRAM nera in un colpo, qualunque modalità abbia lasciato Wild Commander: il suo schermo ZX
nella pagina 5 è proprio dove l'avvio mette i suoi buffer).

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd cartella` esegue lo .spg con una
cartella dell'host come scheda SD (`-img file`: l'immagine di una scheda); `-sna
build/river_raid.sna 600 out.ppm` lo snapshot.
