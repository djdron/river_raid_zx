# River Raid per TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | Italiano | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Il port per TS-Conf (ZX Evolution / Pentevo): un progetto a sé con la propria compilazione,
separato da quello per lo ZX Spectrum Next ([NEXT.it.md](../NEXT.it.md); entrambi: [la pagina
principale](../README.it.md)). Condivide solo `../deps` (sjasmplus, il port in C++, Xpeccy+:
`make deps` nella cartella principale).

Il gioco funziona come sul Next (la stessa logica, lo stesso display e generatore del fiume,
copiati in `src/`), mostrato alla maniera del TS-Conf. Solo 50 Hz (PAL): il quadro della
scheda.

Come funziona su entrambe le macchine, per tutti: [../docs/HOW_IT_WORKS.it.md](../docs/HOW_IT_WORKS.it.md).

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
  esso.
- Il livello di tile 0 è anche il nero sopra il fiume.
- I comandi: Q A O P, Spazio o M per sparare, Invio START, G SELECT, H pausa, T il lavoro del fotogramma sul bordo (un colore per parte, come sul Next), CAPS + 3 la velocità della CPU: 14, 7, 3,5 MHz a turno; Kempston.
- Il suono: tutto su una General Sound (la scheda originale o una NeoGS), se c'è: lo Z80 della
  scheda suona il POKEY come il DAC del Next (`gs/`, `pokey_frame` del Next e i suoi impulsi, i
  bit del contatore a 17 bit li crea la scheda stessa dalla loro ricorrenza), in mono (gli stessi campioni a tutti e quattro i canali: 1 e 2 sinistro, 3 e 4 destro), a 15 820 campioni al secondo (il suo INT,
  37 500 al secondo, ne prende 108 su 256). L'avvio carica il programma nella scheda tramite il
  suo firmware (`gs_load.asm`; avviato di nuovo, trova il programma ancora lì); poi l'apply
  invia i registri del POKEY una volta per fotogramma (`sound_gs.asm`). Senza scheda (o se non
  risponde): solo i toni puri (il motore, i bip, lo sparo, il bonus, il fischio del colpo del
  carro) sui due AY del TurboSound, come li suona il Next (`sound_ay.asm`): i canali 1 e 2 del
  POKEY su A e B del secondo chip, 3 e 4 su B e C del primo. In Xpeccy: attiva la General Sound
  (e il TurboSound NedoPC per gli AY).

A 14 MHz il lavoro di un fotogramma prende in media ~41 000 tick nella modalità attract
(~60 000 al massimo), ~62 000 a velocità piena sparando sempre dal ponte 80 (-stress), ~91 000
al massimo, su ~287 000; a 7 MHz -stress dal ponte 80 ~54 000 / ~79 000 su ~143 400 (nessun
fotogramma in ritardo); a 3,5 MHz (CAPS + 3) nessun fotogramma arriva in ritardo né nel gioco
normale né a velocità piena dall'inizio (bot 1, -stress: ~50 000 al massimo, su ~71 700); solo
a velocità piena dal ponte 80, con tutti gli slot occupati, ne ritarda circa uno su quaranta.

Memoria (finestre da 16K): $0000 la RAM dell'Atari (pagina 1; il lavoro dell'avvio, pagina 3,
mentre gira), $4000 buffer, il font del SO a $7D00 (pagina 5; `render_line` ci mette una pagina
dell'immagine mentre disegna), $8000 il programma e la cartuccia a $A000 (pagina 2), $C000 il
programma, i buffer e lo stack (pagina 6); l'immagine del fiume dalla pagina 32, la mappa delle
tile nella pagina 7, i punti delle tile nella pagina 8, quelli degli sprite da 24.

    make          build/river_raid.spg: il programma per Wild Commander (SPG 1.0); trova da
                  solo River_Raid.rom sulla scheda SD (sotto)
    make sna      build/river_raid.sna: uno snapshot 128K con dentro la tua ROM (../rom/River_Raid.rom)
    make check    esegue la build di prova sul core TSConf di Xpeccy+ e la confronta con il port
                  in C++ fotogramma per fotogramma: lo stato e l'immagine di ogni fotogramma
                  (FRAMES=... quanti, 3000 di default) e, con una General Sound (quella di
                  Xpeccy+, firmware gs105b.rom), i registri che riceve la scheda
    make palette  riscrive src/palette_ts.inc (i colori del port in C++ ai livelli della scheda)

`build/tools/tscheck` sa anche giocare: `-bot N` (il giocatore inventato di nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME come in nxcheck; TSSPEED=1 a 7 MHz; TSBORDER=1 T acceso (TSFULL=1 con TSSHOT=k: i fotogrammi col bordo); TSGS=neo una NeoGS,
TSGS=0 nessuna scheda (si verificano i toni dell'AY); TSWAV=file, TSWAVCPP=file i campioni
della scheda e il POKEY del port in C++ alla stessa frequenza (WAV da ascoltare).

Lo .spg viene compilato anche su GitHub (il workflow `tsconf`: il suo artefatto). Metti
River_Raid.rom (l'immagine della cartuccia, 8192 byte) ovunque sulla scheda SD: il programma la
cerca all'avvio (`load_rom.asm`: la sua prima partizione o l'intera scheda, FAT16 o FAT32,
prima la radice, poi le sue cartelle, fino a 8 livelli; il nome lungo con qualsiasi maiuscola o
quello corto RIVER_~1.ROM). Senza: un bordo rosso. Mentre l'avvio lavora lo schermo è nero
(`screen_black`: tutta la CRAM nera in un colpo, qualunque modalità abbia lasciato Wild
Commander: il suo schermo ZX nella pagina 5 è proprio dove l'avvio mette i suoi buffer).

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd cartella` esegue lo .spg con una
cartella dell'host come scheda SD (`-img file`: l'immagine di una scheda); `-sna
build/river_raid.sna 600 out.ppm` lo snapshot.
