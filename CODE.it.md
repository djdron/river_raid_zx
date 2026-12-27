# Il sorgente assembly comune, file per file

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | Italiano | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Per programmatori Z80 che vogliono leggere il codice o renderlo più veloce: il codice che i port condividono in `src/` (la logica del gioco, il generatore del fiume, il posizionamento degli oggetti e le collisioni, i caratteri del pannello, il driver audio e i campioni di POKEY). Per ogni file: cosa contiene, il compito di ogni routine, chi la chiama e quando, come funziona e quanto costa (i tick del Next, A / B come in [next/CODE.it.md](next/CODE.it.md)). Ciò che differisce tra le macchine è sotto `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`; i file propri di ogni macchina sono in [next/CODE.it.md](next/CODE.it.md), [tsconf/CODE.it.md](tsconf/CODE.it.md) e [pentagon/CODE.it.md](pentagon/CODE.it.md). Il perché del progetto è in [next/NOTES.it.md](next/NOTES.it.md) e [HANDOFF.it.md](HANDOFF.it.md); il quadro a parole semplici in [docs/HOW_IT_WORKS.it.md](docs/HOW_IT_WORKS.it.md).

## L'ordine nel fotogramma

Cosa si calcola quando nel fotogramma. Questa parte è uguale in tutti i port (`main_frame` nel river_raid.asm di ogni port; il reset ha un suo percorso breve, descritto lì):

1. L'istantanea per l'immagine, `read_input`, `prepare` (carro e proiettile sotto lo schermo, vite, ponti, punti).
2. `display`: `dh_lists`, `obj_off`, `dh_sprites` (`dh_pf`: aereo, proiettili, missile e carro contro la riva; `dh_pair`: gli sprite tra loro). Poi per ogni slot di oggetto: `ds_obj` (il suo sprite, di ogni port il suo), `ds_edge_test` (il tocco della riva, per girarsi), `dh_obj` (i colpi del proiettile, della granata e dell'aereo). Nel fotogramma senza immagine il Pentagon esegue `collide`: lo stesso senza `obj_off` e `ds_obj`.
3. `build_sprites`: aereo, colpi, missile, decorazioni della riva.
4. `main_loop`: `random_read`, `drive_tank`, `move_objects` (passo, animazione e svolta secondo il flag di tocco del punto 2), poi `fly_plane` (`crash` o `explode` secondo le collisioni del punto 2, `steer`, `change_speed`, sparo) oppure l'esplosione e una nuova vita. Poi `main_loop_end`: `move_missile`, `move_shell`, `scroll_river`. Per ogni nuova riga del fiume `push_line`: `next_line` (`count_lines`, `change_island`, `move_bank`, `start_decoration`, `draw_line` con `place_object`, `scroll_objects`), poi `render_line` disegna la riga nell'immagine.
5. `vbi`: `sound_driver` (i registri POKEY per il fotogramma dopo), `bank_colour`, `scroller_step`, `random_step`, il contatore dei fotogrammi.
6. `wait_frame`, poi la parte propria del port (sotto), e di nuovo il punto 1.

Le collisioni del punto 2 si calcolano sull'immagine già mostrata, e il punto 4 le legge nello stesso fotogramma. Così era anche sull'Atari: l'hardware coglieva le collisioni mentre disegnava il fotogramma, e il gioco le leggeva dopo.

Il proprio di ogni port:

- **Next** («Il fotogramma» in [next/CODE.it.md](next/CODE.it.md)): `wait_frame` interroga la riga del raggio (208 NTSC, 220 PAL); `apply` rende tutto attivo insieme (scorrimento e colori di Layer 2, attributi degli sprite, tile del pannello, lista del Copper); `pokey_frame` mette i campioni del fotogramma nell'anello del DAC e i toni sull'AY.
- **TS-Conf** («Il fotogramma» in [tsconf/CODE.it.md](tsconf/CODE.it.md)): `wait_frame` attende con HALT l'INT del fotogramma sotto il pannello; poi `apply`, `panel_draw`, `snd_frame`. Con il General Sound `apply` manda alla scheda i registri, e `snd_frame` suona solo i toni AY. Con il Covox i campioni li fa `snd_frame` stesso, e l'INT di riga li suona ~320 volte a fotogramma.
- **Pentagon** («Il ciclo» in [pentagon/CODE.it.md](pentagon/CODE.it.md)): un'immagine ogni 2 fotogrammi, o ogni 3 finché 2 non bastano (`gf_extra`, `gf_mode`). `main_frame` fa HALT, finisce l'ultimo fotogramma (`gf_c`: `vbi`, il pannello, il suono dell'AY), comincia il seguente (`gf_a`: `read_input`, `prepare`; `collide`, solo la parte di gioco della visualizzazione), disegna l'immagine precedente dietro il raggio con gli interrupt spenti (`pic_draw`), poi il resto di quel fotogramma e tutto il seguente (`gf_b`, `gf_c`; `gf_a`, `display` con le voci degli sprite, `gf_b`).

## play.asm: il ciclo principale (A197–A6EA)

La logica del gioco che l'originale esegue nel suo ciclo principale, come la ha il port in C++.
Lo stato sta agli indirizzi della RAM dell'originale.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `main_loop` | `main_frame` (non durante un reset) | A197–A6EA: legge RANDOM (`random_read`), l'aereo (`fly_plane`) o l'esplosione/ritorno (`respawn_or_game_over`), `drive_tank`, `move_objects`, poi `main_loop_end`. Torna prima quando inizia un reset. | 620 / 620 |
| `main_loop_end` | `main_loop`, `finish_reset` | A5B7–A6EA: il missile e il colpo del carro (`move_missile`, `move_shell`), `scroll_river`, START/SELECT. | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD: la velocità aggiunta due volte a fotogramma a una frazione; ogni riporto è un `push_line` (una nuova riga del fiume: la parte costosa, vedi river_gen). | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4: carburante, sterzata (`steer`), velocità (`change_speed`), sparo, il proiettile (`move_bullet`), gli esiti delle collisioni: `explode` (un oggetto colpito o speronato: punti), `crash`. | 290 / 480 |
| `steer`, `change_speed` | `fly_plane` | La X dell'aereo con una frazione sotto il pixel; la velocità $40–$FE. | |
| `explode` | `fly_plane` | A4E0–A589: lo slot diventa un'esplosione, i punti (BCD), il bonus di un ponte. | |
| `crash` | `fly_plane`, `explode` | sub $B1C0: l'aereo si schianta, con un suono d'evento; `section_checkpoint`. | |
| `move_bullet` | `fly_plane`, `crash` | BULLET_Y = A (l'originale disegna anche il proiettile nelle righe del missile 2; `dh_lists` le prende da BULLET_Y). | |
| `new_game`, `reset` | START, game over, nuova vita | sub $B0F1: il fiume e gli oggetti azzerati (`restore_checkpoint`), nessun numero di riga (`spans_clear`), `busy` = 13 o 8 fotogrammi. | |
| `clear_layer2_page` | `main_frame` durante `busy`, `restart` | Due delle 10 pagine del Layer 2 pulite a fotogramma (`l2_clear` conta); nessuna nel primo fotogramma del reset (`l2_wait`: la sua immagine è ancora mostrata), e intanto `apply` nasconde le righe del fiume (`l2_hidden`). ~1 100 a fotogramma in media su A, ma una pagina sono 8 KB di scritture nei fotogrammi in cui gira. | 1 100 / 570 |
| `finish_reset`, `finish_respawn`, `respawn_or_game_over` | | Dopo il reset: le decorazioni via con l'immagine (`deco_clear`), il fiume riprende dal checkpoint, il giocatore successivo o il game over. | |
| `swap_players`, `update_high_score`, `set_up_game`, `select_game` | | Due giocatori, record con i suoi byte di controllo, il numero di partita. | |
| `show_lives`, `show_score`, `show_bridges`, … | il ciclo, il VBI | I caratteri del pannello nella RAM dell'Atari ($1000). | 620 / 720 |
| `print_bcd` | le `show_*` | B086: byte BCD come cifre, zeri iniziali vuoti. | 1 200 / 1 400 |
| `read_input` | `main_frame` (non nelle build di test) | La tastiera (Q A O P, Space/M, Enter, G, H, CAPS + 1/2; sul Next e su TS-Conf C e V, la palette: `pal_toggle`), Kempston 1 e 2 e il pad Mega Drive nei byte di joystick, grilletto e console dell'Atari. T (alla pressione) commuta `tm_show`, spento: il colore di riserva nero. Su TS-Conf e sul Pentagon: niente CAPS + 1/2, un Kempston per entrambi i giocatori, niente pad Mega Drive. CAPS + 3 la velocità della CPU a turno: del Next 28, 14, 7, 3,5 MHz (`cpu_down`), di TS-Conf 14, 7, 3,5 (`cpu_spd`). C sul Pentagon: colore o bianco e nero (`colour_on`). | — |

## game.asm: parti del gioco per fotogramma e il VBI

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `random_read` | `main_loop` (A205) | Il RANDOM di POKEY: il contatore a 17 bit com'è al punto di lettura. Le verifiche contano queste letture. | |
| `random_step` | `vbi` | Il contatore avanti di un fotogramma: una mappa lineare fissa (17 colonne in `random.inc`, NTSC o PAL), 4 bit alla volta: per ognuno dei 4 nibble dei bit 0–15 una voce da 3 byte di `rnd_tab` (pagina 1, 256 byte allineati: 64 k + 4 v) in XOR, la colonna del bit 16 (`rnd_col16`) se impostato. Era bit per bit, ~2 300. | 560 / 560 |
| `rnd_tables` | fine di `tv_setup` | `rnd_tab` e `rnd_col16` dalle colonne dello standard (`rnd_cols`): ogni voce lo XOR delle colonne del suo valore. | |
| `bank_colour` | `vbi`, `start_attract` | sub $AFD0: la tonalità della riva (cambia mentre in alto entra un ponte). | 200 / 200 |
| `start_attract` | `restart` | Lo stato della modalità attract alla sua prima riga (partita 1, niente aereo). | |
| `push_line` | `scroll_river`, `start_attract` | Una nuova riga del fiume: `next_line` (river_gen) scrive i numeri della riga (`draw_line`), poi a `line_done` lo scorrimento avanza di una riga e `render_line` la disegna in Layer 2. | |
| `prepare` | `main_frame` | AE99–AF38 all'inizio del fotogramma: il carro e il colpo usciti in basso dallo schermo, il colore del colpo, vite, ponti e punti del pannello. L'originale mette anche le forme nella memoria player-missile; qui gli sprite e le collisioni le prendono dalla ROM. | ~2 000 (3 000 con le copie) |
| `drive_tank` | `main_loop` | A21B: il carro sulla strada avanza, spara sul bordo del fiume. | |
| `move_objects` | `main_loop` | A26C–A2ED: gli oggetti negli slot si animano e si muovono (navi ed elicotteri girano al bordo: il flag del bordo dello slot dal display). | 1 200 / 2 300 |
| `move_missile`, `move_shell` | `main_loop_end` | Il missile dell'elicottero, il colpo del carro. | |
| `vbi` | `main_frame` | B2A5–B43E: `sound_driver`, il contatore dei fotogrammi, i colori del fotogramma successivo (`bank_colour`), `scroller_step`, `random_step`. In PAL a fine partita vede alcuni valori di prima di sub $B21A (`vbi_before`). | 420 / 430 |
| `scroller_step` | `vbi`, `start_attract` | B44B: la scritta scorrevole di un ciclo di colore a fotogramma in modalità attract, ferma in gioco. | |

## river_gen.asm: il generatore del fiume (A711–AE93)

Una riga del fiume alla volta, come la genera l'originale: il LFSR a 24 bit, sezioni e blocchi,
larghezze della riva e dell'isola, decorazioni (case, montagne), strade e ponti, gli oggetti
ogni 16 righe. La sua uscita sono i numeri della riga (spans.asm: i vuoti della sua acqua e
della sua riva) e, quando comincia una decorazione, i suoi sprite (`deco_add`); niente si
disegna in un buffer di riga.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `next_line` | `push_line` | Una riga: `count_lines`, `move_bank`, `change_island`, `scroll_objects`, `place_object`, poi `draw_line`. | 210 / 290 |
| `count_lines` | `next_line` | A711: conta le righe; all'inizio di blocchi e sezioni prepara ciò che viene (`choose_section_width`, `start_decoration`, checkpoint). | 160 / 210 |
| `move_bank` (+ `bank_hit_setup`, `bank_hits_left/right`) | `next_line` | A826: la posizione della riva per questa riga, senza finire contro l'oggetto che sta ancora entrando. | 350 / 570 |
| `change_island`, `choose_section_width` | | L'isola verso la larghezza voluta. | |
| `draw_line` | `next_line` | AA8C–AB75 come `drawLine` del port C++: nessun byte, solo dove vanno le parti. x la posizione del generatore (BANK, + ISLAND_WIDTH senza isola; WATER_WIDTH; l'inizio di un'isola x + WW / 2, la sua fine x + 2·IW con il riporto, poi la riva destra x + WW / 2); il bordo di ogni riva 4 clock da x + 28 (una sinistra: la fine della riva, poi l'acqua da x + 32) o x + 32 (una destra: la fine dell'acqua, poi la riva da x + 36), clock = 32 + il pixel; nei numeri della riga a `span_top` − 1: i vuoti dell'acqua (`eg_*`) e della riva (`bg_*`). Un'isola più stretta di 6 è acqua; una più stretta di 8 ha un solo vuoto della riva (`bg_s2` l'inizio della riva destra, `bg_e3` = $FF); una riga lampeggiante nessuna riva (`bg_e1` = 32, `bg_s2` = 224). La riga della decorazione su una riva o un'isola larga: `dl_deco` (riva sinistra e isola da DECO_OFFSET, la riva destra da 49 − offset − larghezza). | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A: la riga successiva della decorazione (l'indirizzo della sua bitmap avanza); la sua prima riga (`deco_new`, impostato da `start_decoration`) mette i suoi sprite (`deco_add`, al byte D). | |
| `scroll_objects` | `next_line` | AB76: tutto una riga più giù; quando lo slot più basso lascia lo schermo, gli slot scorrono. | 560 / 820 |
| `place_object`, `choose_enemy`, `position_object`, `place_tank` | `next_line` | Ogni 16 righe un nuovo oggetto nel prossimo slot libero; all'inizio di un blocco forse un carro su una strada. | |
| `step_lfsr` | molti | sub $B183: il LFSR a 24 bit. | 140 / 200 |
| `section_checkpoint`, `restore_checkpoint`, `start_game` | | Il punto di ripartenza; una nuova partita dal ponte 1 (o `start_bridges_hi` nelle build di prova). | |

Il costo del generatore è per ogni nuova riga: la velocità si aggiunge due volte a fotogramma a
una frazione e ogni riporto è una riga, quindi 0–2 righe a fotogramma, di più quanto più veloce
vola l'aereo.

## spans.asm: i numeri di ogni riga del fiume per le collisioni col playfield

Ogni riga del fiume è qualche numero al suo indice in un anello di 256 (la riga del fiume k
dall'alto a `span_top` + k): i vuoti della sua acqua `eg_e1`–`eg_s2` e `eg_e3`–`eg_s4` (pagina
12; il secondo con un'isola, altrimenti $FF $FF: un vuoto senza nulla, come anche un secondo
vuoto della riva mancante) e i vuoti della sua riva `bg_e1`–`bg_s2`, `bg_e3`–`bg_s4` (pagina 1:
tra le strisce di verde; una riga lampeggiante, la cui riva ha il colore del bordo, non ne ha).
Clock 32–224. `draw_line` li scrive direttamente dal generatore (sopra); le collisioni li
leggono, e `render_line` disegna la riga da essi. Il bordo sta in un vuoto della riva fuori
dall'acqua, la riva fuori dai vuoti della riva. Un rettangolo dentro un vuoto non tocca niente
sulla riga.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`, `new_game` | Niente su nessuna riga: il primo vuoto di ogni tipo tutta la riga (una pagina alla volta; il secondo allora non si guarda mai). | |


## display_simple.asm: gli oggetti piazzati, le loro collisioni

Come `collide` del port C++ (la sua unica visualizzazione, sul ramo `main`): niente DLI.
Ogni oggetto sta alla y del suo slot, tagliato al fiume, e le sue collisioni sono semplice
geometria. Ciò che lascia: i due sprite di ogni oggetto al posto del suo slot (`ds_obj`), i
risultati delle collisioni in HIT e i flag del bordo degli slot.

`display` (~4 500 / 8 700 propri), un ciclo assemblato due volte (`DS_LOOP`): `display` e il `collide` del Pentagon (il suo fotogramma senza immagine: lo stesso ciclo senza le chiamate degli sprite, `obj_off` e `ds_obj`; nel port C++ è `collide`, le righe dei suoi oggetti le disegna poi `drawRiver`):

1. `dh_lists` (i descrittori degli altri sprite), `dh_sprites` (HIT = $FF, poi gli altri sprite con la riva e tra loro).
2. `.slot`, per ogni slot da FIRST_SLOT: IY sul tipo dello slot (pagina 5: tipo, X, dimensione a IY + 11, + 22, + 33, letti lì, senza copie; il suo byte basso è il numero dello slot, `SLOT_KIND` all'inizio di una pagina), Y, i flag e il tipo tenuti (C, D, E; `ds_flags`); l'inizio = max(y, $5D); la prima riga = y + height[tipo] − inizio (≥ $80: uscito in alto, il successivo); X = inizio + 3 (oltre 255: la fine); righe = min(row + 1, 256 − X); `ds_rowp` il byte della prima riga; `ds_obj` (i suoi sprite). La prima riga della forma è calcolata sul posto (`ds_rowp`; la riga dei colori non serve: le immagini degli sprite li portano). Le tabelle della ROM (altezza, forma) si leggono con somme a 8 bit (`ROM_SHAPES` all'inizio di una pagina). Uno slot vuoto (tipi 0 e 1: la forma vuota della ROM) è saltato del tutto: niente sprite, niente test. Non si tiene una copia del numero dello slot: `ds_obj` e `ds_edge_test` leggono IYL.
3. Il bordo (P3PF) per i tipi 8–$0D (IY + 0: elicotteri, mongolfiere, navi ci girano): `ds_edge_test`, poi i flag dello slot (bit 0). Solo dove `move_objects` lo legge in questo fotogramma (un fotogramma ogni due dell'oggetto: il bit 0 di (slot ^ FRAME_COUNT ^ SLOT_PARITY) a zero; sveglio, o ogni 16 fotogrammi, quando può essere svegliato), e ogni fotogramma mentre l'oggetto è tagliato alla fine del fiume (`ds_cut`: l'ultimo disegnato; dopo si legge il bit lasciato dal suo ultimo fotogramma disegnato); altrimenti il bit resta (come nel port C++). La parte di quel test che dipende dal fotogramma (FRAME_COUNT ^ SLOT_PARITY, i 4 bit bassi di FRAME_COUNT) si calcola una volta a chiamata e si mette nel codice (`.parity`, `.woken`).
4. Contro il proiettile, la granata (non un ponte) e l'aereo: `dh_obj`; un contatto salva lo slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), così resta l'ultimo scendendo lo schermo. Un oggetto la cui ultima riga è sopra le prime righe di tutti e tre (calcolato una volta a chiamata dopo `dh_sprites` e messo nel codice, `.lmin`) non ne incontra nessuno: nessun test. Un'esplosione (tipi 2–6, il tipo guardato prima di ogni `dh_obj`) non si controlla: il gioco non reagisce a nessuna, e nell'originale un'esplosione sopra un nemico lasciava passare l'aereo attraverso di lui (come nel port C++).
5. `.end`: `test_ghost` (build di test).

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, per ogni oggetto dei tipi 8–$0D | A = $02 se il tratto di una riga (dal suo primo punto all'ultimo) tocca il bordo sulla sua riga del fiume (`rowTouches` del port in C++). L'oggetto viaggia col fiume, quindi le sue righe restano le stesse: per slot `es_tab` (8 byte, spostata con gli slot da `scroll_objects`, svuotata da `place_object` e a un riavvio) tiene la voce della sua ultima riga, l'acqua più stretta dell'intervallo 1 sulle sue righe (l'inizio maggiore, la fine minore) e, cercata solo quando il rettangolo non vi sta dentro, quella dell'intervallo 2, ciascuna con quante delle sue righe vi sono (si aggiungono solo le nuove, che entrano in alto), e la sua larghezza (impostata da `place_object` secondo la dimensione). Il rettangolo (da X a X + larghezza; oltre il clock 255 nessuno) dentro una delle due: nessun bordo su nessuna riga, subito. Altrimenti per riga contro gli intervalli d'acqua della riga (`eg_*`, l'indice della riga avanza di uno); dentro uno, la riga successiva; dopo una riga dentro il secondo intervallo le righe successive provano prima quello (`.row2`). Altrimenti il primo e l'ultimo punto della riga (il byte della riga: `ds_rowp` meno le righe passate) (`edge_lo`/`edge_hi` scalati secondo la dimensione, più X) contro i numeri della riga (`ln_edge`), non punto per punto. Tagliato alla fine del fiume (la sua prima riga la prima della voce, non più righe) la voce resta com'è: le sue righe stanno tra quelle della voce, la loro acqua più stretta non è più larga (quella dell'intervallo 2 solo se le ha tutte, altrimenti rifatta dalle righe visibili). | 2 000 / 6 300 |

## display_hits.asm: le collisioni come geometria

Nessun registro di collisione e nessuna lettura: una collisione conta se avviene in qualunque
punto delle righe degli sprite. Cinque altri sprite sono descritti da descrittori da 9 byte in `dh_desc` (ciò che resta uguale copiato da `dh_template` una volta all'avvio, `dh_init`; il resto lo riempie `dh_lists` a ogni fotogramma): la base delle righe (byte basso, alto), la fine delle righe (la riga dopo l'ultima; oltre 255, 255), x, dimensione, numero dello sprite, prima riga, righe, larghezza in clock (`DH_SIZE` = 9; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Una
riga sulla riga L è il byte a base + L: la forma del fotogramma dalla ROM (base = il suo indirizzo
− la prima riga, `dh_shape`, `dh_base`); le righe del missile e del proiettile sono già i loro punti (`dh_mrow` $C0, `dh_brow` $80: le maschere della memoria player-missile dell'Atari, che separavano i missili che condividono un byte, non servono), quindi nessuna riga è mascherata o ruotata. Dopo un reset (`pm_empty`, fino al
prossimo `prepare`) nessuna riga. Un fotogramma vuoto (la forma vuota della ROM a $B900: l'aereo nella demo, nessun carro) non ha righe (`dh_shape`) e non tocca niente: `dh_pf` e `dh_pair` tornano subito.

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `dh_lists` | inizio di `display` | Righe, posizioni e basi dei descrittori; poi la fine di ciascuno (campo 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF (a parole), poi HIT 0 dove: il carro tocca il bordo (P1PF; solo il carro sulla strada di riva, bit 7 di `TANK_FIRES`: quello su un ponte non lo legge mai), l'aereo la riva (P2PF), il missile e il proiettile la riva o il bordo (M0PF, M2PF): `dh_pf`; l'aereo e la granata (P2PL bit 0), il missile e l'aereo (M0PL): `dh_pair`. | |
| `tk_edge` | `dh_sprites` | Il tocco del bordo da parte del carro tenuto finché sta fermo: per la sua X (`tk_result`: per tipo la sua prima riga che tocca + 1, o $FE nessuna), sulle stesse righe del fiume (va con lui), la stessa immagine. Tagliato alla fine del fiume (le sue righe in alto visibili, il resto su nessuna riga: lì nessun tocco) tocca se quella riga si vede; tagliato all'inizio non tenuto. Altrimenti `dh_pf` (la riga che tocca dal suo B'). | |
| `dh_pf` | `dh_sprites`, `tk_edge` | Nella pagina 12 sul Next (`dh_pf.asm`). Uno sprite vuoto (nessuna riga): niente. A: 1 il carro (il bordo: su un intervallo di riva e non dentro l'acqua), 2 l'aereo (la riva: non dentro un intervallo di riva), 3 il missile o il proiettile (l'una o l'altro: non dentro l'acqua; B la tabella dei loro punti). Le righe del missile e del proiettile sono tutte uguali: i punti della loro riga come un rettangolo contro l'acqua su ogni riga (`DH_GAP1`), e quella è la risposta. Quelle dell'aereo e del carro: prima il rettangolo contro gli intervalli su tutte le righe dello sprite insieme (gli intervalli di riva del carro tenuti finché viaggia col fiume, `tk_cache`; prima la riva, dato che il carro ci sta per lo più sopra), dentro su ognuna: niente; altrimenti riga per riga dalla riga dove ne è uscito, in un breve ciclo proprio di ciascuno (`.lp`, `.lt`: le righe in HL', B', la voce della riga in B, X in C): il primo punto della riga e oltre l'ultimo (`edge_lo`, `edge_hi`, più X, 8 bit, non tagliati al campo di gioco) contro gli intervalli della riga; `rowTouches` del port in C++. NZ al primo contatto. | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ: le righe di due sprite si incontrano: `hit_setup` sui loro rettangoli (IX: qualsiasi dimensione, il missile doppio; IY: singolo), poi sulle righe che hanno entrambi i loro bit in `hit_test`: IX e IY puntano alle due righe (IX, IY consumati). | |
| `dh_bits`, `dh_end` | `dh_obj`, `dh_lists` | I bit dello sprite IX sulla riga A: il byte della riga, già in alto (Z: nessuno); la riga dopo la sua ultima (`dh_lists` la mette nel campo 2 una volta per fotogramma). | 70 / 60 |
| `dh_obj` | `display`, per oggetto (proiettile, colpo del carro, aereo) | NZ: lo sprite IX tocca le righe dell'oggetto corrente (`ds_rowp`, dalla riga di X = `ds_counter`, `ds_rows` righe, a X e dimensione dello slot: IY + 22, + 33). Prima le righe comuni (`ds_l1`, `ds_l2` da `display`, la fine dello sprite: la maggior parte degli oggetti non ne ha), poi `hit_setup` sul riquadro dell'oggetto (8, 16 o 32 cicli) e su quello dello sprite; per riga il byte della riga dell'oggetto (zero: la successiva) e i bit dello sprite in `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: i riquadri (A da B, largo C, dimensione A; B da D, largo E) non si incontrano; altrimenti `hit_test` preparato per loro: il byte di B scorso a destra di D = (X di B − X di A) & 7 (pagine `HT_LO` + D e `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), i byte K e K + 1 di A (K = quella differenza >> 3: il byte stesso, le pagine di `ov_exp2` o `ov_exp4`, oltre `HT_ZERO`). Nessun taglio al playfield: gli sprite ci restano (l'aereo fantasma è tenuto nei cicli 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: il byte L di A e il byte C di B si incontrano: quattro letture da tabella e AND, niente calcolato (~100 cicli). | |
| `hit_init` | `tv_setup` | Le tabelle nella RAM dell'Atari che nessun altro usa: zeri a $0A00, un byte così com'è a $1800, scorso a destra di D a $1100 + D × 256 e ciò che lascia al byte successivo a $1800 + D × 256 (D 1–7); `start_attract` le lascia. | una volta |

## display.asm

`RIVER_FIRST` e `display_simple.asm`. Il vecchio modello a cicli del DLI (il Beam del port in
C++) non c'è più: il riferimento dei controlli è il port in C++.


## panel.asm (pagina 6): i caratteri del pannello

| routine | chiamata | cosa e come |
|---|---|---|
| `panel_put`, `panel_put_de` | chi scrive nel pannello | Un carattere nel pannello a HL (DE): nulla se è già lì; altrimenti scritto e la sua posizione elencata in `pf_dirty` (60 o più: tutte). |
| `panel_colours` (`panel_colours.asm`) | il codice del pannello di ogni port | I colori del pannello in questo fotogramma (DLI B67F-B6AA): E quello del giocatore (0 PF0; 1 PF1, il giocatore 2 una volta perso un aereo della partita: allora PF2 $8E), D il colore che si spegne (E mentre l'aereo aspetta o il fiume si riempie, non nella modalità attract, nei fotogrammi in cui i bit 5-4 di $18 sono 0; altrimenti $FF). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, la fine partita | B byte BCD a HL come cifre a DE, '0' = C, zeri iniziali vuoti; nulla in modalità attract. Per ogni posto (punteggio, record o punteggio dell'altro, ponti, ponti dell'altro) tiene la base delle cifre e i byte stampati (`pb_cache`) e torna subito quando sono gli stessi. |
| `show_lives` | `prepare` e altri | I simboli delle vite; nulla quando il loro numero è quello stampato per ultimo (`sl_last`). |
| `pb_forget` | `start_attract` | I numeri stampati per ultimi dimenticati (tutti ristampati). |

I posti che si sovrappongono dimenticano quelli degli altri: le vite e i ponti dell'altro
giocatore, il testo di fine partita al posto delle vite.

## sound.asm: il driver del suono e i campioni di POKEY

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: il driver dell'originale: canale 1 il bip di partenza, suoni d'evento, il bip di carburante basso o il motore; 2 un'esplosione o il missile; 3 lo sparo o una vita bonus; 4 il colpo del carro. Scrive AUDF/AUDC di POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | I DAC accesi (NR $08), l'anello e i canali zitti, `sound_init7` (pagina 7: l'AY, le tabelle di POKEY, il DMA programmato), poi, rimappata la pagina 12, il DMA acceso ($87) alla riga del fotogramma (`wait_frame`): i suoi campioni stanno rispetto ai fotogrammi allo stesso modo, quanto che duri l'avvio. | |
| `pokey_frame` | `main_frame`, subito dopo `apply` | I campioni del fotogramma ora mostrato (come quello di TS-Conf). A 3,5 MHz (`cpu_down` 3) nessuno: `pn_frame`, tutto il suono sul primo AY (`ay_one.asm`; l'anello zittito una volta, gli AY zittiti all'entrata e all'uscita: `pn_leave`). Altrimenti `ay_frame` (i toni puri all'AY, inviati subito; tutti e quattro lì: l'anello zittito una volta, `snd_idle`, e fatto), poi quanti: dove è il DMA (il suo indirizzo riletto), fino a `SND_LEAD` (640, 2 fotogrammi) avanti, al massimo `SND_CAP` (700); se il DMA li ha superati, da dove si trova. Poi: `snd_fill` (il tratto a 0), ogni canale non sull'AY: volume × il guadagno del fotogramma (`snd_gain_set`: 8, o 7–4 quando i volumi sommano oltre 31, `mul d,e`) come livello costante (solo volume, o AUDF ≤ 4: metà) o `pk_channel` (i suoi cambi come + e − nell'anello), poi `snd_sum` (la somma progressiva fa i livelli). Pagine 14–15 a $0000 nel frattempo (il contatore a 17 bit). | 1 400 / 1 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 per passo di volume, o il massimo che tiene i livelli a 255 o meno quando i volumi dei canali sul DAC sommano più di 31 (7 fino a 36, 6 fino a 42, 5 fino a 51, altrimenti 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE byte di A da HL nell'anello (due tratti al riavvolgimento), ciascuno con PUSH dalla sua fine in giù (SP salvato). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | La somma progressiva su DE campioni: `add a,(hl) / ld (hl),a / inc l`, srotolata 8 volte, con ingresso al punto giusto per il resto (`jp` automodificato), pagina per pagina nell'anello. ~8 400 cicli per ~270 campioni: circa 31 per campione. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM per l'altezza di un rumore (non `random_read`, che le verifiche contano). | |

L'anello: 1024 byte a $7C00 (pagina 12), allineati a 1K, inviati alla porta $DF dallo zxnDMA in
modalità burst con prescaler 55 (15 909 Hz), riavviato alla fine. Livelli 0–240.

## sound_pulses.asm, sound_handlers.asm: le commutazioni di un canale

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, per canale con AUDF ≥ 5 | Prepara: i valori parziali del volume (× 0–3 su 4, per una commutazione dentro un campione), i passi del periodo per i contatori a 4 e 5 bit (`snd_mod15/31`), il periodo come campioni e cicli × 64 inseriti nei cicli; il primo impulso (`CH_D`, `CH_F`); K = impulsi in questo fotogramma (una divisione a 12 bit, srotolata: i tick sono sotto 4 × SND_CAP < 4096; sul Covox del TS-Conf invece da una tabella, `DIV_TABLE`); poi il ciclo per il suo tipo. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Un tono: l'uscita commuta a ogni impulso. | |
| `pk_noise` | `pk_channel` | Rumore: i bit del contatore a 17 bit in ordine (a $0000), le commutazioni di un byte in una volta: i suoi bit xor i bit prima di loro (il primo contro l'uscita), uno fuori da C (i registri alternativi solo per il byte dopo) a impulso, un bit acceso sopra di loro prende il byte dopo; D ciò che aggiunge la prossima commutazione (C spenta, −C accesa). Commutazioni all'inizio del campione (nessuna parte su due campioni). | 3 900 / 10 800 |
| `pk_g4` | `pk_channel` | Il contatore a 4 bit lasciato passare da quello a 5 (AUDC 010: il missile dell'elicottero): i due contatori come un numero m (`g4_crt`: m = b + 31 ((e − b) mod 15)), un impulso m + s, `g4_tab` per m ($FF non passato, altrimenti il bit); un ciclo per l'uscita spenta (la commuta un 1) e uno per accesa (uno 0), a una commutazione si prosegue nell'altro; alla fine i contatori di nuovo da m. Commutazioni all'inizio del campione. | 0 / 1 200 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Gli altri tipi tramite gestori. | |
| `pk_on`, `pk_off`, `pk_part*` | i cicli | La commutazione di un tono o del resto a un impulso: il campione riceve il cambio meno la parte prima della commutazione, il campione successivo quella parte (nessun ronzio da campioni interi; il rumore e il missile commutano invece all'inizio del campione). | |
| `pk_done` | i cicli | Il resto dei tick del fotogramma in `CH_D`, `CH_F`, l'uscita conservata. | |

## ay_tones.asm: i toni puri sugli AY (tutti i port)

| routine | chiamata | cosa e come | A / B |
|---|---|---|---|
| `ay_tables` | l'avvio | La frazione di N per AUDF in `ay_fpal`, `ay_fntsc` del port (256 byte ciascuna): round((AUDF + 1) × f / 256), f 116 PAL, 108 NTSC; N = 3 (AUDF + 1) + essa (= (AUDF + 1) × 3,454 / 3,422). | una volta |
| `ay_frame` (macro `AY_FRAME KEEP`) | `pokey_frame` (Next), `snd_frame` (TS-Conf), `gf_c` (Pentagon) | Ogni port lo fa dopo i posti dei suoi canali (KEEP 1: un chip, i canali POKEY 2 e 4 su un canale AY, prima il 2). I mixer $3F (ciascuno di `AY_X1`–`AY_X4` una volta), poi ogni canale POKEY che suona un tono puro (bit 7-4 di AUDC 1010 o 1110), srotolato (`ay_c1`–`ay_c4`, macro `AY_CH`): il periodo del suo canale AY dalla tabella, il volume tramite `ay_vol`, il bit di tono del mixer, il suo bit in `ay_mask` (il DAC o la scheda lo tralascia); altrimenti volume 0. Poi `ay_done`: l'`ay_out` del port, solo i registri che usano i quattro canali (15 sul Next, 14 su TS-Conf, 10 su un AY). | 600 / 600 |
| `ay_off` | suono spento, l'avvio | Tutti i chip (da $FF in giù fino a `AY_LAST`) zitti: mixer $3F, volumi 0. | |
| `ay_vol` | `ay_frame` | Il volume lineare di POKEY al più vicino dell'AY (la tabella YM del Next; da 8, il solito del gioco, il massimo). | |

Ogni port dice quale canale AY è ogni canale POKEY e dove sono i suoi registri in `ay_regs` (`AY_Pn`, `AY_Vn`, `AY_Xn`, `AY_Bn`): `src/next/sound_ay_run.asm`, `src/tsconf/sound_ay.asm`, e per un AY `src/ay_one.asm`.

## ay_one.asm, sound_ay_noise.asm: tutto il suono su un AY

Il suono del Pentagon, e quello di TS-Conf (sul Covox) e del Next a 3,5 MHz, dove non c'è tempo
per i campioni (lì nel modulo `pn`, accanto al codice AY proprio del port; il suo primo chip).

| routine | chiamata | cosa e come |
|---|---|---|
| `ay_frame` | come sopra | `AY_FRAME 1`: POKEY 1 su A, 3 su C, 2 e 4 su B (prima il 2); poi `ay_noise`. |
| `ay_noise` | `ay_done` | Il rumore del POKEY (bit 7-4 di AUDC 1000: il suo contatore a 17 bit) come il rumore dell'AY (periodo 31) attraverso un tono basso di 16 × (AUDF + 1), entrambi accesi nel mixer (il rumore solo finché il tono è alto): quello di 1 su A (il motore, uno schianto), di 2 su B (un'esplosione), altrimenti il contatore a 4 bit di 2 (0100: il missile) come tono di 27 × (AUDF + 1) con il rumore, altrimenti quello di 4 (lo scoppio della granata) quando 2 lì non è un tono. Poi `ay_out`. |
| `ay_out` | `ay_noise` | I 10 registri usati, ciascuno solo quando non è come sul chip (`ay_shown`). |
| `ay_resend` | l'avvio, l'entrata in 3,5 MHz | Niente mostrato: ogni registro inviato. |

## Il codice macchina che i port condividono

Ciò che i port facevano ciascuno per conto suo ma allo stesso modo ora sta in un solo file; ogni
port lo include nella pagina dove c'è posto (il codice comune può stare in qualsiasi pagina); ciò
che un port fa a modo suo lo fornisce come procedura con lo stesso nome (un hook), non con `ifdef`:

| file | port | cosa |
|---|---|---|
| `vars_shared.asm` | tutti | le variabili del codice comune in un blocco (sul Pentagon nella pagina 4 della RAM dell'Atari, $6400: il gioco non la tocca, e lì il banco non si cambia) |
| `macros.inc`, `tables.inc` | tutti | piccole ripetizioni come macro: `TM_COLOUR`, `RL_N` (gli 8 numeri di una riga), `RND_START`, `RESTART_CLEAR`, `L2_WAIT`, `SHOW_FRAME`, `PF_DIRTY`, `TEXT_X0`, `PN_ENTER`, `AY_FIRST`, `BULLET_DE`, le parti della creazione dei campioni `SND_AHEAD`, `SND_N`, `SND_SUM`, `SND_W_NEXT`, `SND_CHANNELS` (il livello del Next secondo `NEXTBUILD`); le tabelle in gruppi per pagina (`OV_TABLES`, `EG_TABLES`, `BG_TABLES`, `EDGE_TABLES`, `SND_TABLES`), ognuna il port la mette dove c'è posto |
| `checks.asm` | tutti | ciò che i controlli impostano e leggono (`rnd_init` … `test_ghost`) |
| `lz_unpack.asm` | tutti | `lz_stream`: il flusso di `lz_pack.lua` da HL a DE, fino a BC |
| `lr_msg.asm` | tutti | il messaggio senza cartuccia (`lr_lines`; `lr_msg` di ogni port prepara il suo schermo e ci cade dentro) |
| `dh_tables.asm` | tutti | le tabelle delle collisioni (`ov_exp2`, `ov_exp4`, `edge_lo`/`edge_hi`, `edge2_*`) |
| `game_frame.asm` | Next, TS-Conf | il fotogramma di gioco (`gf_a`, `gf_b`, `gf_c` sul Pentagon sono le sue parti) |
| `pics.asm`, `vars_pics.asm` | Next, TS-Conf | le immagini degli oggetti e dei giocatori dalle forme della ROM (`obj_pics`, `op_index`, `pl_frames`, `obj_lookup`, `op_row`, `dp_widths`; dal port `op_start`, `op_draw`, `op_pal`, `pl_write`, `dp_one`) |
| `pl_sprites.asm` | Next, TS-Conf | gli sprite dei giocatori nell'ordine di `drawRiver` (`pl_sprites`, `pl_pattern`; dal port `pl_sprite`) |
| `line_bank.asm` | Next, TS-Conf | il colore della riva per riga (`line_bank`, `bank_init`; dal port `bank_new`, `bank_done`) |
| `char_sets.asm`, `ds_obj.inc` | Next, TS-Conf | la copia dei set di caratteri all'avvio; riga e immagine di `ds_obj` (`DS_LINE`, `DS_PIC`) |
| `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc` | Next, TS-Conf, il programma del General Sound | contatore e tabelle del POKEY (`poly_make`, `tables_make`, `snd_tables_init`), la somma dei livelli, i campi di un canale (`CH_*`) |

Prima di spostare una tabella, guardare come viene letta: parte del codice prende solo la sua
pagina (`ld h,high cr_masks / ld l,d` in `cr_body` vuole che inizi a inizio pagina) o conta su due
tabelle una dopo l'altra (`sound_init` sul Next azzera insieme `pokey_audf`, `pokey_audc` e
`snd_ch`); entrambi i casi ora li controlla un assert.

## Include

- `vars.inc`: gli indirizzi RAM dell'Atari delle variabili del gioco (i nomi dell'originale).
- `palette.inc`: la palette dell'Atari come colori del Next (fatta da `src/next/tools/mkpalette`).
- `random.inc`: le colonne del passo di RANDOM (`src/next/tools/mkrandom`).
- `font.inc`: il font del sistema (`src/next/tools/mkfont`, quello di AltirraOS, con la sua nota).
- `poly.inc`: le sequenze a 4 e 5 bit di POKEY (`src/next/tools/mkpoly`); quella a 17 bit la fa il programma all'avvio (`poly_make`).

## Cose da sapere prima di modificare il codice

- **Il codice automodificante** è comune nei cicli caldi: valori immediati e destinazioni di salto inseriti (`.ex1/.ex2` di `ds_edge_test`; `.q/.bx0/.bx1/.tb3` di `dh_pf`; `.jp` di `snd_sum`; `.pf/.pq` dei `pk_*`). Una variante va verificata byte per byte (un `add a,a` rimasto ha una volta raddoppiato il suono).
- **Punti d'ingresso srotolati**: `snd_sum` salta nel mezzo di un blocco `rept` per il resto.
- **Le tabelle sono allineate alla pagina** così che `ld h,high table / ld l,index` sia la ricerca: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, la palette.
- **I controlli**: dopo ogni modifica, `nxcheck` confronta a ogni fotogramma con il port C++ lo
- **Una riscrittura** si verifica più in fretta con una build di prova che a ogni fotogramma esegue il nuovo modo accanto al vecchio e conta dove differiscono (fatto per le righe delle collisioni, il posizionamento, i cursori), poi si elimina il vecchio.
