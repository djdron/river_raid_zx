# River Raid per gli ZX Spectrum moderni

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | Italiano | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, di Carol Shaw) sulle macchine ZX Spectrum di oggi:
lo **ZX Spectrum Next** e **TS-Conf** (ZX Evolution / Pentevo), e sul **Pentagon 128** e sullo **ZX Spectrum 128K** e **48K**. Tutti i
port si basano sul
port in C++ di [djdron/river_raid](https://github.com/djdron/river_raid), che ricostruisce come
l'originale fa ogni cosa ed è verificato con esso fotogramma per fotogramma. La logica del gioco
è quella dell'originale, fotogramma per fotogramma, nella stessa RAM agli stessi indirizzi;
ogni macchina la mostra con il proprio hardware.

Un progetto amatoriale non ufficiale a scopo didattico, non affiliato ad Activision né a
Microsoft. Il gioco non è incluso: il programma legge durante l'esecuzione la tua immagine
della cartuccia.

## I port

| | [ZX Spectrum Next](next/README.it.md) | [TS-Conf](tsconf/README.it.md) (ZX Evolution / Pentevo) | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.it.md) | [ZX Spectrum 48K](pentagon/README.it.md) (in lavorazione) |
|---|---|---|---|---|
| File | `river_raid.nex` (aperto dal Browser) | `river_raid.spg` (avviato da Wild Commander) | `river_raid.scl`, un disco TR-DOS (`RUN "RIVERRAI"`); `river_raid.tap` sul 128K (Tape Loader); entrambi contengono la build 128K e la build turbo, sceglie un test di velocità | `river_raid48.tap` (`LOAD ""`) |
| La ROM | `River_Raid.rom` nella stessa cartella del .nex | `River_Raid.rom` ovunque sulla scheda SD (FAT16/32) | `RIVERRAI.D` sul disco nell'unità A o B; sul nastro, un file CODE dopo il gioco | sul nastro, un file CODE dopo il gioco |
| Il fiume | Layer 2, i punti della riva di ogni riga disegnati con la voce del loro colore (una palette) | la modalità a 16 colori con scorrimento hardware, i punti della riva di ogni riga disegnati con la voce del loro colore (una palette) | lo schermo dello Spectrum, a colori con gli attributi (o in bianco e nero, C): ogni riga trasformata una volta in codice che la scrive; un'immagine ogni 2 fotogrammi (3 finché 2 non bastano), disegnata dietro il raggio; nella build turbo a ogni frame, nello schermo non mostrato | lo schermo dello Spectrum, in bianco e nero: ogni linea trasformata una volta in codice che la spinge (più corto di quello del 128K), ogni immagine ridisegnata dietro il pennello, le righe di ogni sprite due alla volta subito dopo quelle del fiume |
| Nemici, aereo, missili | sprite | sprite | disegnati sopra il fiume (le loro immagini fatte all'avvio; la build 128K le fa già spostate, la build turbo le sposta mentre disegna) | disegnati sopra il fiume, spostati mentre si disegnano (come nella build turbo) |
| Pannello, scritta scorrevole | la tilemap | il livello di tile 1 (come la tilemap del Next), sprite | i caratteri del pannello; niente scritta scorrevole né logo | i caratteri del pannello |
| Il suono | POKEY emulato dal programma nel DAC (zxnDMA), i toni puri sull'AY | i toni puri sugli AY, il resto (rumore, esplosioni, il missile) su una General Sound, se c'è (POKEY emulato dallo Z80 della scheda), altrimenti sul Covox (dalla CPU principale, come sulla scheda); mono | tutto sull'AY: i toni puri, i rumori con il rumore dell'AY attraverso un tono basso | tutto sull'AY, come il 128K (dove c'è) |
| CPU | 28 MHz (basta anche 14, quasi 7; a 3,5 tutto il suono sul primo AY, come quello del Pentagon) | 14 MHz (sul Covox basta anche 7, con una General Sound 3,5; sul Covox a 3,5 tutto il suono sul primo AY, come quello del Pentagon) | 3,5 MHz: 25 immagini al secondo, 21–24 nei punti più carichi (dal ponte 80); la build turbo a 7 o 14 MHz (Pentagon 1024 SL, Scorpion ZS 256 Turbo+, ZX Evolution): due schermi, 50 immagini al secondo | 3,5 MHz: 12–20 immagini al secondo, il gioco alla velocità dell'Atari |
| TV | PAL 50 Hz o NTSC 60 Hz (CAPS + 1) | PAL 50 Hz | PAL 50 Hz | PAL 50 Hz |
| Dettagli | [next/README.it.md](next/README.it.md) | [tsconf/README.it.md](tsconf/README.it.md) | [pentagon/README.it.md](pentagon/README.it.md) | [pentagon/README.it.md](pentagon/README.it.md) |

Il gioco è completo su tutti e tre: la modalità attract, le partite 1-8 (partenza dal ponte 1,
5, 20 o 50; un giocatore o due a turno), l'aereo, il carburante e i depositi, i nemici, i carri
armati, i missili degli elicotteri, i ponti, il punteggio, le vite, il record, la pausa, il
pannello; sul Next e su TS-Conf anche la scritta scorrevole con il logo arcobaleno. Tutti e tre
sono a colori e suonano tutti i suoni. Nessuno è ancora stato provato su hardware reale: tutti sono verificati
sull'emulatore [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (i suoi core Next, TSConf e
Pentagon). La build 48K (nel port Pentagon, in lavorazione) è in bianco e nero.

## Dove trovarlo

I programmi vengono compilati su GitHub a ogni push:
[Actions](https://github.com/djdron/river_raid_zx/actions), il workflow `build`, i suoi quattro artefatti: `river_raid.nex`,
`river_raid.spg`, `river_raid.scl` e `river_raid.tap`. Serve il tuo `River_Raid.rom`: l'immagine
della cartuccia, 8192 byte, senza intestazione (come la usa il port in C++). Senza, un messaggio
la chiede, e dopo un tasto il programma la cerca di nuovo.

## Comandi

| | Tastiera | Joystick |
|---|---|---|
| volare | Q A O P | Kempston |
| fuoco | Spazio o M | fuoco |
| START | Invio | (Next: START su un pad Mega Drive) |
| SELECT (la partita, 1-8) | G | (Next: A su un pad Mega Drive) |
| pausa | H | |

Il Next ha qualche tasto in più (PAL/NTSC, il suono, la velocità della CPU, il tempo del
fotogramma sul bordo): [next/README.it.md](next/README.it.md). Su TS-Conf e sul Pentagon T
mostra il lavoro del fotogramma sul bordo; su TS-Conf CAPS + 3 la velocità della CPU; sul Pentagon C
colore o bianco e nero.
Sul Next e su TS-Conf C passa tra i colori NTSC e PAL e V tra i modelli di colore Altirra e atari800, come nel port C++.

## Come viene verificato

Tutto ciò che cambia il comportamento del gioco si fa prima nel port in C++, poi nel codice che
i port condividono (`src/`). Ogni port ha una verifica che esegue il programma sul core di
Xpeccy+ senza finestra, accanto al port in C++ con lo stesso input e lo stesso contatore di
POKEY, e li confronta dopo ogni fotogramma: lo stato del gioco, il generatore del fiume, il
pannello e l'immagine pixel per pixel (`make check` per tutti, oppure `make -C src/next
check`, `make -C src/tsconf check`, `make -C src/pentagon check`; un giocatore inventato gioca centinaia di migliaia di
fotogrammi). Il programma per il Next è confrontato anche con la cartuccia originale stessa,
eseguita su libatari800 (`make -C src/next check-original`).

## Compilazione

```
make deps          # sjasmplus, il port in C++ e Xpeccy+ in deps/ (git, un compilatore C/C++, make, cmake, zlib)
make               # tutti: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg, src/pentagon/build/river_raid.scl, river_raid.tap
make -C src/next   # solo quello del Next (make -C src/tsconf, make -C src/pentagon: solo il loro)
```

Per compilare serve solo sjasmplus; le verifiche richiedono il resto e la tua ROM in `rom/River_Raid.rom`.

## Il repository

| Percorso | Cosa |
|---|---|
| `src/` | il codice che i port condividono: la logica del gioco, il generatore del fiume, il posizionamento degli oggetti e le collisioni, i caratteri del pannello, il driver audio e l'emulazione di POKEY (ciò che differisce tra le macchine sotto `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`) |
| `src/next/` | il codice proprio dello ZX Spectrum Next, il suo Makefile, gli strumenti e le verifiche ([next/README.it.md](next/README.it.md)) |
| `src/tsconf/` | il codice proprio di TS-Conf, il suo Makefile, gli strumenti e le verifiche, il programma per la General Sound in `gs/` ([tsconf/README.it.md](tsconf/README.it.md)) |
| `src/pentagon/` | il codice proprio del Pentagon, il suo Makefile, gli strumenti e le verifiche ([pentagon/README.it.md](pentagon/README.it.md)) |
| `Makefile`, `tools/` | `make` e `make check` per tutti i port, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | la compilazione su GitHub: il .nex, lo .spg, lo .scl, il .tap e il .tap del 48K |
| [docs/HOW_IT_WORKS.it.md](docs/HOW_IT_WORKS.it.md) | come immagine, collisioni e suono dell'Atari sono fatti sul Next, su TS-Conf e sul Pentagon, per tutti |
| [next/NOTES.it.md](next/NOTES.it.md) | come è fatto il programma per il Next e cosa si è scoperto, con i numeri |
| [tsconf/NOTES.it.md](tsconf/NOTES.it.md) | ciò che è proprio del port per TS-Conf: la scheda, l'INT, la General Sound e il Covox, l'avvio, con i numeri |
| [pentagon/NOTES.it.md](pentagon/NOTES.it.md) | ciò che è proprio del port per il Pentagon: l'immagine dietro il raggio, il codice delle righe del fiume, gli sprite, il disco, con i numeri |
| [CODE.it.md](CODE.it.md) | il codice che i port condividono, routine per routine: il gioco, il fiume, le collisioni, il suono |
| [next/CODE.it.md](next/CODE.it.md) | i file propri del Next routine per routine, con i numeri misurati su di esso |
| [tsconf/CODE.it.md](tsconf/CODE.it.md) | il sorgente assembly del port per TS-Conf routine per routine, e come differiscono le due macchine |
| [pentagon/CODE.it.md](pentagon/CODE.it.md) | il sorgente assembly del port per il Pentagon routine per routine |
| [HANDOFF.it.md](HANDOFF.it.md) | lo stato del progetto, per riprendere il lavoro |

## Licenza

Il codice e la documentazione propri del progetto sono sotto licenza MIT, vedi
[LICENSE](LICENSE). `src/next/palette.inc`, `palettes.inc` e `src/tsconf/palette_ts.inc`, `palettes_ts.inc` sono ricavati dal
modello di palette del port in C++ (MIT). `src/font.inc` è il font di AltirraOS (Copyright (C)
2008-2018 Avery Lee; libero da copiare e distribuire con la sua nota, che il file conserva),
come lo ha il port in C++: la ROM del sistema operativo Atari non fa parte della cartuccia. Le
verifiche usano [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) e l'assembler [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); nessuno dei due è incluso, `make deps`
li scarica. River Raid stesso (la ROM, il suo codice, la grafica e il suono) appartiene ai
titolari dei diritti e non è coperto da questa licenza.
