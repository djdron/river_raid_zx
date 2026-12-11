# River Raid auf dem Pentagon 128 — Notizen

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | Deutsch | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Wie der Port für den Pentagon gemacht ist und was sich unterwegs gezeigt hat, mit Zahlen. Das
Spiel (seine Logik, der Flussgenerator, das Setzen der Objekte und die Kollisionen, der
Soundtreiber) ist Code, den alle Ports teilen, in `src/`: was man darüber gelernt hat, steht in
[next/NOTES.de.md](../next/NOTES.de.md) beim Next. Hier das Eigene des Pentagon
(`src/pentagon/`). Die Routinen einzeln: [CODE.de.md](CODE.de.md).

## Der Rechner, wie er benutzt wird
- **CPU**: Z80 mit 3,5 MHz, 71 680 Takte pro Frame (320 Zeilen zu 224). Der Pentagon hat keine
  Bremsung: jede Bank ist so schnell wie die anderen. Keine Z80N-Befehle.
- **Speicher**: $4000-$7FFF immer Bank 5 (Bildschirm A, dann Variablen, Stack und der RAM des
  Atari bei $6000), $8000-$BFFF immer Bank 2 (das Programm, das Cartridge bei $A000); nur
  $C000-$FFFF wechselt: Bank 0 (das Spiel), 3 (der Code der Fluss- und Farbzeilen), 7 (die Bilder
  der Objekte und ihre Karten), 6 (die Bilder der Spieler, die Zeichen der Anzeige), 4 (die
  Frames des Panzers, beim Start kopierter Code), 1 (die Dekorationen). Eine Bank wird durch
  Schreiben des ganzen $7FFD-Werts an Ort und Stelle eingeschaltet (`BANK n`: ROM 48K,
  Bildschirm A, Bank n): welche Bank an ist, wird nirgends gespeichert.
- **Bildschirm**: nur Bildschirm A. Bildschirm B (Bank 7) wird nie gezeigt: in seinem Speicher
  liegen die Sprites.
- **Interrupts**: IM 2 (Tabelle bei $5B00, JP bei $5C5C). Sie sind die ganze Zeit aus, außer
  dem `EI` / `HALT`, mit dem der Zyklus jedes Bildes beginnt; der INT beendet nur dieses HALT
  (`irq` ist `RET`).

## Der Zyklus (`main_frame`)
Ein Bild alle 2 Spiel-Frames:

1. `EI`, `HALT`: der INT, mit dem der Zyklus beginnt.
2. Der Rest des Frames des letzten Bildes (`gf_c`: `vbi`, `pn_frame` die Anzeige, `ay_frame`
   der Ton).
3. Der Anfang des nächsten Frames (`gf_a`: `read_input`, `prepare`, `display`).
4. Das Warten (unten), dann `pic_draw`: das Bild des vorigen Frames in Bildschirm A, Interrupts
   aus. Es endet nach dem nächsten INT, der nicht angenommen wird.
5. Der Rest dieses Frames (`gf_b`: `main_loop`; `gf_c`).
6. Der Frame des nächsten Bildes (`gf_a`: sein `display` füllt die Sprite-Einträge, `spr_on`;
   `gf_b`), dann `pic_start`: das Bild ist fertig.

Passt die Arbeit nicht in 2 Frames, wartet das HALT auf den nächsten INT: das Bild hat 3 Frames
gebraucht, und das Spiel läuft entsprechend langsamer.

## Zeichnen hinter dem Strahl
Auf dem Pentagon in Xpeccy+ liest der Strahl Bildschirmzeile r ab 17 990 + 224 r Takten nach dem
INT, 128 Takte lang. Eine Zeile darf geschrieben werden, wenn der Strahl sie schon gelesen hat,
und muss fertig sein, bevor er sie ein Bild später liest: jede Zeile hat ein Fenster von einem
Frame. In Farbe kommen zuerst die Farbzeilen (ihr Code, 18 Zeilen zu 30 Attributen), dann der
Fluss von oben nach unten (~290 Takte pro Zeile: langsamer als der Strahl mit seinen 224, so dass
er ihn nie einholt), dann die Sprites in fester Reihenfolge, die oberen zuerst (Geschoss, Rakete,
Granate, die Objekt-Slots von oben nach unten, Panzer, Flugzeug unten): die Sprites werden früher
gezeichnet, weiter vom Strahl weg. `PNBEAM` schreibt die Schreibvorgänge jedes Bildes nach Zeilen
auf, und `tools/beam.py` rechnet aus, welche Startzeitpunkte passen: mit der Reihenfolge von Fluss
und Sprites wie jetzt passt jedes Bild des Attract-Modus zu einem Start von ~20 500 bis ~31 100
Takten nach dem INT, das des erfundenen Spielers ab Brücke 80, unzerstörbar, von ~21 500 bis
~22 600.

Auf dem Spectrum sagt nichts, wie spät es ist, darum wird das Warten vor dem Zeichnen aus dem
errechnet, was davor war: `display` kostet etwa 9 500 + 1 750 Takte pro Sprite des Bildes (seine
Sprites), und das Warten füllt den Rest bis `PIC_AT` auf (24 000 Takte; ein ganz schwarzes Bild
2 500 mehr: seine Zeilen sind schneller als der Strahl, also entscheidet die letzte Zeile). Im
Frame eines Resets werden die Sprites nicht gezählt: sein display macht ihre Arbeit nicht (die
Einträge der Spieler bleiben, wie sie waren). Ein ganz schwarzes Bild hat keine Sprites, und
danach macht der Zyklus es länger als einen Frame (`PIC_BLACK_PAD`), damit es den nächsten INT
passiert wie die anderen: auch die Zyklen eines Resets dauern 2 Frames, nicht 1 (solange der
Bildschirm schwarz ist, ist das Spiel nicht schneller).

## Der Fluss
- **Das Bild einer Zeile** (`render_line`, in `push_line`): `rl_make` nimmt die Zahlen der Zeile
  (die Lücken von Wasser und Ufer, spans.asm, wie bei TS-Conf), ihre Muster nach Farbton und
  Ort (wenige Punkte für das Ufer, die Kante jeder zweite Punkt, das Wasser leer); eine einfache
  Zeile (zwei oder vier Ufer, keine Dekoration: `cq_make`) wird direkt aus ihren Ufern zu Code
  (`cq_body`: Abschnitte ganzer Wörter, die Kante jedes Ufers ein fertiges Stück, `cq_pieces`,
  `cq_road` nach dem Farbton des Ufers); sonst zeichnet `rl_draw` ihre 30 Bytes in `rl_buf`,
  Abschnitt für Abschnitt (`rl_run`), darüber die Dekorationszeile (`pn_deco`, `dk_put` aus den
  beim Start verschobenen Dekorationen in Bank 1).
- **Ihr Code** (`cl_line`): von rechts nach links, ein Wort wie das in DE: `PUSH DE`; $FFFF
  (schwarz): `PUSH BC` (BC = $FFFF, solange ein Bild gezeichnet wird); $AAAA (helles Ufer):
  `PUSH AF`; sonst `LD DE,nn` / `PUSH DE`. Dann `LD HL` mit dem Code der vorigen Zeile (der
  nächsten Bildschirmzeile) und `JP (IY)`. Höchstens 65 Bytes.
- **Der Ring**: Bank 3, $C000-$F4FF; der Code jeder Zeile nach dem vorigen (wieder von vorn, wo
  die längste nicht mehr passen würde), sein Platz in `ln_lo` / `ln_hi` nach der Zeilennummer.
  Ein Bild braucht die 161 neuesten; eine neue Zeile nimmt den Platz einer ~256 Zeilen alten.
- **Die Farbe** (in Farbe: `colour_on`, Taste C): ein Block von 8 Zeilen hat eine Zeile
  Attribute, an seiner mittleren Zeile errechnet (`at_make`: Ufer-Felder grün, Felder mit Wasser
  cyan, die Straße weiß) und wie eine Zeile zu Code gemacht (`at_build`: `PUSH BC` grün,
  `PUSH AF` cyan, `LD DE,nn` / `PUSH DE`), 32 Plätze bei $F500 in Bank 3. Ein Bild führt sie
  zuerst aus (`at_go`, `at_rows`: eigene Blöcke); die obersten 16 Zeilen des Flusses sind schwarz.
- **Ein Bild** (`pic_draw`): Bank 3 an; sein erster Sprung wird gesetzt, wenn sich die Art des
  Bildes ändert (`at_kind`: in Farbe die Farbzeilen, sonst gleich der Fluss); BC $FFFF, AF
  $AAAA; die Zeilen 0-159 über einen Block (`pp_rows`, beim Start gemacht: `LD SP` mit dem Ende
  der Zeile in Bildschirm A, `LD IY` mit dem nächsten Block, `JP (HL)`), der Code der Zeile
  schreibt sie und springt zurück. Dann `spr_draw`.
- **Kosten**: in einem langsamen Bild der Code der Zeilen ~37 600 Takte und die Blöcke ~4 000;
  allein die 15 `PUSH` pro Zeile ~26 400. Eine neue Zeile zu machen ~3 300 Takte; die meisten
  Bilder haben 2-3 neue Zeilen, die langsamen bis zu 6.

## Sprites
- **Einträge** (`sprites.asm`): einer pro Objekt-Slot (`ds_obj`, aus `display`), einer pro
  Spieler (`spr_players`: Flugzeug, sein Geschoss, Panzer, Rakete des Hubschraubers, Granate),
  nur im Frame eines Bildes gefüllt (`spr_on`), in der Reihenfolge des Zeichnens: erste Zeile,
  Zahl der Zeilen, Byte, Verschiebung (0-7), Breite und Bild.
- **Ihre Bilder** (`shapes_make`, beim Start): jede Zeile 1,5-mal so breit und um 0-7 Punkte
  nach rechts verschoben, ein Byte mehr pro Zeile. Einfache: 12 Punkte, nach der Parität des
  ersten Takts (2, 1, 2, 1… oder 1, 2, 1, 2…), 3 Bytes; doppelte 4 Bytes; vierfache 7. Die
  Zeilen der Objekte nach Größe (sm_map1, sm_map2, sm_map4: Zeile r der Formen des Cartridge auf
  j) in Bank 7: 168 einfache Zeilen × 16 Blöcke × 3 Bytes, 40 doppelte × 8 × 4, 80 vierfache × 8 ×
  7. Die Frames der Spieler ohne leere Zeilen oben und unten (`pl_make`, `pl_trim`) in Bank 6:
  207 Zeilen × 16 × 3, die Rakete × 8 × 4. Die Frames des Panzers mit Maske (seine Punkte und
  ihre Nachbarn) in Bank 4 (`tk_make`). Die Zeile des Geschosses auf 16 Arten in `bl_tab`, 2
  Punkte breit bei jeder Parität.
- **Nach Bild**: das Tanklager und das Flugzeug des Spielers immer nach dem Bild der geraden
  Takte (dem dickeren), der Ballon nach einem gemischten (die Seile dünn auf beiden Seiten:
  `sp_seta`, `sp_setb`); die Zeilen der Brücke gerastert mit $77 / $DD (`bd_make`), dunkler
  als die Straße.
- **Zeichnen** (`spr_draw`, bei $A000, beim Start aus Bank 4 kopiert): jeder Eintrag die Adresse
  seiner Zeile in Bildschirm A über `sd_rlo` / `sd_rhi`, seine Bank eingeschaltet (ein Objekt 7:
  das Bild über die Karte und `sd_base`; ein Spieler 6), dann nach Breite: 3 oder 4 Bytes pro
  Zeile über `POP` und OR, 7 per OR, die Jets 3 per XOR, der Panzer durch die Maske (AND, dann
  OR), die 3 Bytes des Geschosses aus Registern. Die Zeilen abwechselnd von links nach rechts und
  zurück (die ungeraden Zeilen der Bilder beim Start umgekehrt gespeichert, `zz_make`; die
  Richtung der ersten Zeile nach einem Bit ihrer Adresse): kein `DEC L` zurück zum Zeilenanfang.
- **Früher**: einfache wurden mit Registern verschoben (~225 Takte pro Zeile), doppelte und
  vierfache mit den Kollisionstabellen; dann wurden alle Bilder fertig verschoben (~18 300
  Takte in einem langsamen Bild), `POP` und Zeilenadressen aus einer Tabelle, keine Sortierung
  (die Reihenfolge ist fest), und die Zeilen abwechselnd: jetzt ~13 200.

## Die Anzeige
`pn_frame` (nach jedem Spiel-Frame): die Stellen, die das Spiel geändert hat (`pf_dirty`), und
nach einem Reset alle, 10 pro Frame; `char_put` setzt ein 12 Punkte breites Zeichen (seine
Glyphe beim Start in Bank 6 gestreckt, `pn_widen`) an seinen Platz in Bildschirm A, ein ungerades
ab der Mitte eines Bytes; `needle_put` die Nadel der Tankanzeige. In den Zeilen 160-191; ohne
Laufschrift und Logo.

## Der Ton
Alles auf dem AY (`src/ay_one.asm`, `src/sound_ay_noise.asm`, gemeinsam mit dem Ton von TS-Conf
und dem Next bei 3,5 MHz; die reinen Töne über `src/ay_tones.asm`, wie auf allen Rechnern):
POKEY-Kanal 1 (Startsignal, Ereignisse, Signal für wenig Treibstoff, Motor) auf A, 3 (Schüsse,
Bonusleben) auf C, 2 (Rakete des Hubschraubers, Explosionen) und 4 (Granate des Panzers) auf B,
2 vor 4. Das Rauschen des POKEY (der 17-Bit-Zähler: das Brummen des Motors, ein Absturz,
Explosionen, das Platzen einer Granate) ist das Rauschen des AY (das langsamste, Periode 31) über
einen tiefen Ton von 16 × (AUDF + 1): Rauschen nur, solange der Ton oben ist, so dass es etwa in
derselben Höhe brummt wie beim Atari. Die Rakete (der 4-Bit-Zähler des POKEY) ein Ton von 27 ×
(AUDF + 1) mit dem Rauschen: ein Summen. Nach jedem Spiel-Frame werden nur die geänderten
Register ausgegeben (`ay_out`, `ay_shown`).

## Start und Diskette
- **Die Diskette** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: lädt die nächste Datei und startet
  sie), `RIVERRAI.C` (das Programm, Bank 0 und der Code von Bank 4, gepackt von `lz_pack.lua`),
  und mit deinem ROM `RIVERRAI.D`. `.scl` oder `.trd`.
- **Entpacken** (`unpack.asm`): RIVERRAI.C wird unterhalb des Programmendes geladen; der
  Entpacker kopiert sich nach $6000 und entpackt zuerst Bank 0, dann das Programm über die Datei.
- **Das Cartridge** (`load_rom.asm`): über TR-DOS (#3D13): Laufwerk A, dann B, das Verzeichnis
  lesen, RIVERRAI.D (in beliebiger Schreibweise) nach $A000. Ein Diskettenfehler (keine
  Diskette, nicht formatiert) kommt ohne die Frage von TR-DOS zurück (sein Rücksprung ins BASIC
  wird abgefangen). Ohne die Datei eine Meldung, dann nach einer Taste noch einmal. Die
  Schrift des Betriebssystems, die es braucht, wird über Tabellen geladen, die erst gefüllt
  werden, wenn der Fluss läuft.
- **Die Arbeit des Starts**: die Bilder der Sprites, die Zeichen der Anzeige, die verschobenen
  Dekorationen, die Frames des Panzers, die umgedrehten ungeraden Zeilen der Bilder, die
  gerasterte Brücke; dann wird der Code von Bank 4 an seinen Platz gesetzt (`at_install`:
  `spr_draw`, der Farbcode, das AY-Rauschen), und zuletzt kopiert `lt_install` den Code, den der
  Start nicht braucht (`render_late.asm`: der Code der einfachen Zeilen, die Dekorationen auf
  einer Zeile, `sd_base`, `pl_base`), über den eigenen Code des Starts. Die Attribute von
  Bildschirm A sind bis zum ersten Bild schwarz.

## Geschwindigkeit
In Farbe, der erfundene Spieler ab Brücke 5, unzerstörbar, 15 000 Frames: 97 Bilder von 7 499
brauchen 3 Frames; ihre Arbeit (`PNOVER`, `tools/over.py`) ~149 200 Takte pro Bild gegen 143 360
in 2 Frames.

| Teil | Takte |
|---|---|
| Code der Zeilen (der Fluss) | 37 600 |
| `spr_draw` | 13 200 |
| `display` | 9 400 |
| neue Zeilen machen (`cq_body`, `cq_bank`, `cq_make`, `cl_line`, `rl_make`, `rl_run`, `draw_line`) | 16 000 |
| `dh_pf` (die Spieler gegen den Fluss) | 4 900 |
| `ds_edge_test` | 4 400 |
| die Blöcke zwischen den Zeilen | 4 000 |
| `sp_set` | 2 900 |
| die Farbe (`at_go` und seine Zeilen, `at_build`) | 3 900 |
| das Warten vor einem Bild | 3 000 |

`PNCYC` (Frames und Arbeit jedes Zyklus) und `tools/cycles.py` vergleichen zwei Builds Zyklus
für Zyklus im selben Spiel; so wurde jede Änderung unten gemessen.

Was die Arbeit seit der ersten Fassung schneller gemacht hat (die Teile des gemeinsamen Codes in
[../CODE.de.md](../CODE.de.md)): die Kantenprüfung eines Objekts hält pro Slot das schmalste
Wasser auf seinen Zeilen (`es_tab`: beide Lücken, seine Breite), der Panzer auf der Uferstraße
hält die Uferlücken auf seinen Zeilen und sein Ergebnis, solange er steht, die Zeilen von
Flugzeug und Panzer gegen den Fluss in einer eigenen kurzen Schleife, Raketen und Geschosse als
ein Rechteck, Objekte über allen drei Sprites überspringen ihre Kollisionstests (`ds_lmin`), die
Zeilen der Sprites abwechselnd (oben), die Farbzeilen vor den Flusszeilen.

## Versucht und verworfen
- **Zwei Bildschirme** (in B zeichnen, während A gezeigt wird, Umschalten beim INT): so war der
  Port früher. Ab Brücke 5: 23,1 Bilder und 45,9 Spiel-Frames in der Sekunde; ein Bildschirm
  damals: 23,2 und 46,1.
- **Zeichnen im INT** nach einem festen Warten von ~25 000 Takten: 21,8 und 43,4.
- **Den Code neuer Zeilen während des Wartens machen**: eine Zeile braucht 4 000-9 500 Takte,
  und nichts sagt, wie viel vergangen ist, also passen höchstens 2 Zeilen, und ~10 000 werden
  trotzdem gewartet.
- **spr_draw während des Wartens vorbereiten** (Adresse, Bild und Bank jedes Sprites in eine
  Liste): 6 100 Takte für 3 100 weniger Zeichnen, und schwere Bilder begannen zu spät.
- **Die Sprites nach Zeilen sortieren**: die feste Reihenfolge (die oberen zuerst) passt genauso
  zum Strahl und kostet nichts.
- **Die Arbeit über die nächsten Frames verteilen** (ein Teil des Bildes später gezeichnet):
  nicht nötig; die Arbeit selbst muss weniger werden.
- **Den Code einer schon früher gemachten Zeile wiederverwenden**: benachbarte Zeilen
  unterscheiden sich im Muster des Ufers; gleiche wie 2-4 Zeilen davor nur in 13-20% der Fälle.
- **Ausgerollte `PUSH` der Abschnitte** (Einsprung über ein berechnetes `JR`): die meisten
  Abschnitte sind 1-3 Wörter, also wurde es langsamer.
- **Leere Zeilen der Sprites für die Kollisionen abschneiden**, pro Frame oder nach dem größten
  Frame: langsamer, als sie zu prüfen.
- **Blaues Wasser** (Papier 1): die Stufen der Attribute entlang des Ufers fallen zu sehr auf.
