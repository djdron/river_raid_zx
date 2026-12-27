# El código fuente común en ensamblador, archivo por archivo

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | Español | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Para programadores de Z80 que quieran leer el código o hacerlo más rápido: el código que comparten los ports en `src/` (la lógica del juego, el generador del río, la colocación de los objetos y las colisiones, los caracteres del panel, el driver de sonido y las muestras de POKEY). Para cada archivo: qué contiene, la tarea de cada rutina, quién la llama y cuándo, cómo funciona y cuánto cuesta (los ticks del Next, A / B como en [next/CODE.es.md](next/CODE.es.md)). Lo que difiere entre las máquinas va bajo `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`; los archivos propios de cada máquina están en [next/CODE.es.md](next/CODE.es.md), [tsconf/CODE.es.md](tsconf/CODE.es.md) y [pentagon/CODE.es.md](pentagon/CODE.es.md). El porqué del diseño está en [next/NOTES.es.md](next/NOTES.es.md) y [HANDOFF.es.md](HANDOFF.es.md); la imagen en palabras sencillas en [docs/HOW_IT_WORKS.es.md](docs/HOW_IT_WORKS.es.md).

## El orden en el fotograma

Qué se calcula cuándo en el fotograma. Esta parte es igual en todos los ports (`main_frame` en el river_raid.asm de cada port; el reinicio tiene su propio camino corto, descrito allí):

1. La instantánea para la imagen, `read_input`, `prepare` (tanque y proyectil bajo la pantalla, vidas, puentes, puntos).
2. `display`: `dh_lists`, `obj_off`, `dh_sprites` (`dh_pf`: el avión, las balas, el misil y el tanque contra la orilla; `dh_pair`: los sprites entre sí). Luego para cada slot de objeto: `ds_obj` (su sprite, el de cada port), `ds_edge_test` (el toque de la orilla, para girar), `dh_obj` (los impactos de la bala, el proyectil y el avión). En el fotograma sin imagen el Pentagon ejecuta `collide`: lo mismo sin `obj_off` ni `ds_obj`.
3. `build_sprites`: avión, balas, misil, decoraciones de la orilla.
4. `main_loop`: `random_read`, `drive_tank`, `move_objects` (paso, animación y giro según la bandera de toque del punto 2), luego `fly_plane` (`crash` o `explode` según las colisiones del punto 2, `steer`, `change_speed`, disparo) o la explosión y una vida nueva. Luego `main_loop_end`: `move_missile`, `move_shell`, `scroll_river`. Por cada línea nueva del río `push_line`: `next_line` (`count_lines`, `change_island`, `move_bank`, `start_decoration`, `draw_line` con `place_object`, `scroll_objects`), luego `render_line` dibuja la línea en la imagen.
5. `vbi`: `sound_driver` (los registros POKEY del fotograma siguiente), `bank_colour`, `scroller_step`, `random_step`, el contador de fotogramas.
6. `wait_frame`, luego la parte propia del port (abajo), y de nuevo el punto 1.

Las colisiones del punto 2 se calculan sobre la imagen ya mostrada, y el punto 4 las lee en el mismo fotograma. Así era también en el Atari: el hardware detectaba las colisiones mientras dibujaba el fotograma, y el juego las leía después.

Lo propio de cada port:

- **Next** («El fotograma» en [next/CODE.es.md](next/CODE.es.md)): `wait_frame` consulta la línea del haz (208 NTSC, 220 PAL); `apply` activa todo a la vez (desplazamiento y colores de Layer 2, atributos de los sprites, tiles del panel, lista del Copper); `pokey_frame` pone las muestras del fotograma en el anillo del DAC y los tonos en el AY.
- **TS-Conf** («El fotograma» en [tsconf/CODE.es.md](tsconf/CODE.es.md)): `wait_frame` espera con HALT la INT del fotograma bajo el panel; luego `apply`, `panel_draw`, `snd_frame`. Con el General Sound `apply` envía a la tarjeta los registros, y `snd_frame` solo suena los tonos AY. Con el Covox las muestras las hace el propio `snd_frame`, y la INT de línea las saca ~320 veces por fotograma.
- **Pentagon** («El ciclo» en [pentagon/CODE.es.md](pentagon/CODE.es.md)): una imagen cada 2 fotogramas, o cada 3 mientras 2 no alcanzan (`gf_extra`, `gf_mode`). `main_frame` hace HALT, termina el último fotograma (`gf_c`: `vbi`, el panel, el sonido del AY), empieza el siguiente (`gf_a`: `read_input`, `prepare`; `collide`, solo la parte de juego de la visualización), dibuja la imagen anterior tras el haz con las interrupciones apagadas (`pic_draw`), luego el resto de ese fotograma y todo el siguiente (`gf_b`, `gf_c`; `gf_a`, `display` con las entradas de los sprites, `gf_b`).

## play.asm: el bucle principal (A197–A6EA)

La lógica del juego que el original ejecuta en su bucle principal, como la tiene el port en C++.
El estado está en las direcciones de la RAM del original.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `main_loop` | `main_frame` (no durante un reinicio) | A197–A6EA: lee RANDOM (`random_read`), el avión (`fly_plane`) o la explosión/vuelta (`respawn_or_game_over`), `drive_tank`, `move_objects`, luego `main_loop_end`. Vuelve antes cuando empieza un reinicio. | 620 / 620 |
| `main_loop_end` | `main_loop`, `finish_reset` | A5B7–A6EA: el misil y el proyectil del tanque (`move_missile`, `move_shell`), `scroll_river`, START/SELECT. | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD: la velocidad sumada dos veces por fotograma a una fracción; cada acarreo es un `push_line` (una línea nueva del río: la parte cara, ver river_gen). | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4: combustible, giro (`steer`), velocidad (`change_speed`), disparo, la bala (`move_bullet`), los resultados de las colisiones: `explode` (un objeto alcanzado o embestido: puntos), `crash`. | 290 / 480 |
| `steer`, `change_speed` | `fly_plane` | La X del avión con una fracción por debajo del píxel; la velocidad $40–$FE. | |
| `explode` | `fly_plane` | A4E0–A589: el slot se convierte en una explosión, los puntos (BCD), la bonificación de un puente. | |
| `crash` | `fly_plane`, `explode` | sub $B1C0: el avión se estrella, con un sonido de evento; `section_checkpoint`. | |
| `move_bullet` | `fly_plane`, `crash` | BULLET_Y = A (el original también dibuja la bala en las filas del misil 2; `dh_lists` las toma de BULLET_Y). | |
| `new_game`, `reset` | START, game over, vida nueva | sub $B0F1: el río y los objetos reiniciados (`restore_checkpoint`), sin números de línea (`spans_clear`), `busy` = 13 u 8 fotogramas. | |
| `clear_layer2_page` | `main_frame` durante `busy`, `restart` | Dos de las 10 páginas del Layer 2 limpiadas por fotograma (`l2_clear` cuenta); ninguna en el primer fotograma del reinicio (`l2_wait`: su imagen aún se muestra), y mientras tanto `apply` oculta las líneas del río (`l2_hidden`). ~1 100 por fotograma de media en A, pero una página son 8 KB de escrituras en los fotogramas en que se ejecuta. | 1 100 / 570 |
| `finish_reset`, `finish_respawn`, `respawn_or_game_over` | | Tras el reset: las decoraciones se van con la imagen (`deco_clear`), el río sigue desde el punto de control, el siguiente jugador o el game over. | |
| `swap_players`, `update_high_score`, `set_up_game`, `select_game` | | Dos jugadores, récord con sus bytes de comprobación, el número de partida. | |
| `show_lives`, `show_score`, `show_bridges`, … | el bucle, el VBI | Los caracteres del panel en la RAM del Atari ($1000). | 620 / 720 |
| `print_bcd` | las `show_*` | B086: bytes BCD como dígitos, ceros a la izquierda en blanco. | 1 200 / 1 400 |
| `read_input` | `main_frame` (no en las builds de prueba) | El teclado (Q A O P, Space/M, Enter, G, H, CAPS + 1/2; en el Next y en TS-Conf C y V, la paleta: `pal_toggle`), Kempston 1 y 2 y el mando Mega Drive, a los bytes de joystick, gatillo y consola del Atari. T (al pulsar) conmuta `tm_show`, apagado: el color de reserva negro. En TS-Conf y el Pentagon: sin CAPS + 1/2, un Kempston para los dos jugadores, sin mando Mega Drive. CAPS + 3 la velocidad de la CPU por turno: del Next 28, 14, 7, 3,5 MHz (`cpu_down`), de TS-Conf 14, 7, 3,5 (`cpu_spd`). C en el Pentagon: color o blanco y negro (`colour_on`). | — |

## game.asm: partes del juego por fotograma y el VBI

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `random_read` | `main_loop` (A205) | El RANDOM de POKEY: el contador de 17 bits tal como está en el punto de lectura. Las verificaciones cuentan estas lecturas. | |
| `random_step` | `vbi` | El contador avanza un fotograma: una aplicación lineal fija (17 columnas en `random.inc`, NTSC o PAL), 4 bits a la vez: para cada uno de los 4 nibbles de los bits 0–15 una entrada de 3 bytes de `rnd_tab` (página 1, 256 bytes alineados: 64 k + 4 v) por XOR, la columna del bit 16 (`rnd_col16`) si está puesto. Antes era bit a bit, ~2 300. | 560 / 560 |
| `rnd_tables` | final de `tv_setup` | `rnd_tab` y `rnd_col16` a partir de las columnas del estándar (`rnd_cols`): cada entrada el XOR de las columnas de su valor. | |
| `bank_colour` | `vbi`, `start_attract` | sub $AFD0: el tono de la orilla (cambia mientras entra un puente arriba). | 200 / 200 |
| `start_attract` | `restart` | El estado del modo de demostración en su primera línea (partida 1, sin avión). | |
| `push_line` | `scroll_river`, `start_attract` | Una línea nueva del río: `next_line` (river_gen) escribe los números de la línea (`draw_line`), luego en `line_done` el desplazamiento avanza una línea y `render_line` la dibuja en Layer 2. | |
| `prepare` | `main_frame` | AE99–AF38 al principio del fotograma: el tanque y el proyectil que salieron por abajo, el color del proyectil, las vidas, los puentes y los puntos del panel. El original también pone las formas en la memoria player-missile; aquí los sprites y las colisiones las toman de la ROM. | ~2 000 (3 000 con las copias) |
| `drive_tank` | `main_loop` | A21B: el tanque en la carretera avanza, dispara en el borde del río. | |
| `move_objects` | `main_loop` | A26C–A2ED: los objetos en los slots se animan y se mueven (barcos y helicópteros giran en el borde: el indicador de borde del slot desde el display). | 1 200 / 2 300 |
| `move_missile`, `move_shell` | `main_loop_end` | El misil del helicóptero, el proyectil del tanque. | |
| `vbi` | `main_frame` | B2A5–B43E: `sound_driver`, el contador de fotogramas, los colores del fotograma siguiente (`bank_colour`), `scroller_step`, `random_step`. En PAL al terminar la partida ve algunos valores de antes de sub $B21A (`vbi_before`). | 420 / 430 |
| `scroller_step` | `vbi`, `start_attract` | B44B: el rótulo desplazable un ciclo de color por fotograma en modo de demostración, quieto en el juego. | |

## river_gen.asm: el generador del río (A711–AE93)

Una línea del río cada vez, como la genera el original: el LFSR de 24 bits, secciones y
bloques, anchos de la orilla y de la isla, decoraciones (casas, montañas), carreteras y
puentes, los objetos cada 16 líneas. Su salida son los números de la línea (spans.asm: los
huecos de su agua y de su orilla) y, cuando empieza una decoración, sus sprites (`deco_add`);
no se dibuja nada en un búfer de línea.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `next_line` | `push_line` | Una línea: `count_lines`, `move_bank`, `change_island`, `scroll_objects`, `place_object`, luego `draw_line`. | 210 / 290 |
| `count_lines` | `next_line` | A711: cuenta las líneas; al empezar bloques y secciones prepara lo que viene (`choose_section_width`, `start_decoration`, puntos de control). | 160 / 210 |
| `move_bank` (+ `bank_hit_setup`, `bank_hits_left/right`) | `next_line` | A826: la posición de la orilla para esta línea, sin chocar con el objeto que todavía está entrando. | 350 / 570 |
| `change_island`, `choose_section_width` | | La isla hacia el ancho deseado. | |
| `draw_line` | `next_line` | AA8C–AB75 como `drawLine` del port en C++: sin bytes, solo dónde van las partes. x la posición del generador (BANK, + ISLAND_WIDTH sin isla; WATER_WIDTH; el comienzo de una isla x + WW / 2, su final x + 2·IW con el acarreo, luego la orilla derecha x + WW / 2); el borde de cada orilla 4 relojes desde x + 28 (una izquierda: el final de la orilla, luego el agua desde x + 32) o x + 32 (una derecha: el final del agua, luego la orilla desde x + 36), relojes = 32 + el píxel; en los números de la línea en `span_top` − 1: los huecos del agua (`eg_*`) y de la orilla (`bg_*`). Una isla más estrecha que 6 es agua; una más estrecha que 8 tiene un solo hueco de orilla (`bg_s2` el comienzo de la orilla derecha, `bg_e3` = $FF); una línea que parpadea no tiene orilla (`bg_e1` = 32, `bg_s2` = 224). La fila de la decoración en una orilla o una isla ancha: `dl_deco` (orilla izquierda e isla desde DECO_OFFSET, la orilla derecha desde 49 − desplazamiento − ancho). | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A: la fila siguiente de la decoración (la dirección de su mapa de bits avanza); su primera fila (`deco_new`, puesto por `start_decoration`) pone sus sprites (`deco_add`, en el byte D). | |
| `scroll_objects` | `next_line` | AB76: todo una línea más abajo; cuando el slot más bajo sale de la pantalla, los slots se desplazan. | 560 / 820 |
| `place_object`, `choose_enemy`, `position_object`, `place_tank` | `next_line` | Cada 16 líneas un objeto nuevo en el siguiente slot libre; al empezar un bloque, quizá un tanque en una carretera. | |
| `step_lfsr` | muchas | sub $B183: el LFSR de 24 bits. | 140 / 200 |
| `section_checkpoint`, `restore_checkpoint`, `start_game` | | El punto de reanudación; una partida nueva desde el puente 1 (o `start_bridges_hi` en las compilaciones de prueba). | |

El coste del generador es por cada línea nueva: la velocidad se suma dos veces por fotograma a
una fracción y cada acarreo es una línea, así que 0–2 líneas por fotograma, más cuanto más rápido
vuela el avión.

## spans.asm: los números de cada línea del río para las colisiones con el playfield

Cada línea del río son unos pocos números en su índice de un anillo de 256 (la línea del río k
desde arriba en `span_top` + k): los huecos de su agua `eg_e1`–`eg_s2` y `eg_e3`–`eg_s4`
(página 12; el segundo con una isla, si no $FF $FF: un hueco vacío, igual que un segundo hueco
de la orilla que falta) y los huecos de su orilla `bg_e1`–`bg_s2`, `bg_e3`–`bg_s4` (página 1:
entre las franjas de verde; una línea que parpadea, cuya orilla tiene el color del borde, no
tiene ninguno). Relojes 32–224. `draw_line` los escribe directamente desde el generador
(arriba); las colisiones los leen, y `render_line` dibuja la línea con ellos. El borde está en
un hueco de la orilla fuera del agua, la orilla fuera de los huecos de la orilla. Un rectángulo
dentro de un hueco no toca nada en la línea.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`, `new_game` | Nada en ninguna línea: el primer hueco de cada tipo toda la línea (una página cada vez; el segundo entonces nunca se mira). | |


## display_simple.asm: los objetos colocados, sus colisiones

Como `collide` del port en C++ (su única visualización, en la rama `main`): sin DLI.
Cada objeto está en la y de su slot, recortado al río, y sus colisiones son geometría simple.
Lo que deja: los dos sprites de cada objeto en el sitio de su slot (`ds_obj`), los resultados
de las colisiones en HIT y las banderas de borde de los slots.

`display` (~4 500 / 8 700 propios), un bucle ensamblado dos veces (`DS_LOOP`): `display` y el `collide` del Pentagon (su fotograma sin imagen: el mismo bucle sin las llamadas de los sprites, `obj_off` y `ds_obj`; en el port C++ es `collide`, las líneas de sus objetos las dibuja luego `drawRiver`):

1. `dh_lists` (los descriptores de los demás sprites), `dh_sprites` (HIT = $FF, después los demás sprites con la orilla y entre sí).
2. `.slot`, por cada slot desde FIRST_SLOT: IY en la clase del slot (página 5: tipo, X, tamaño en IY + 11, + 22, + 33, leídos allí, sin copias; su byte bajo es el número del slot, `SLOT_KIND` al principio de una página), Y, las banderas y la clase guardadas (C, D, E; `ds_flags`); el inicio = max(y, $5D); la primera fila = y + height[tipo] − inicio (≥ $80: salió por arriba, el siguiente); X = inicio + 3 (pasado 255: el final); filas = min(row + 1, 256 − X); `ds_rowp` el byte de la primera fila; `ds_obj` (sus sprites). La primera fila de la forma se calcula en el sitio (`ds_rowp`; la fila de colores no hace falta: las imágenes de los sprites los llevan). Las tablas de la ROM (altura, forma) se leen con sumas de 8 bits (`ROM_SHAPES` al principio de una página). Un slot vacío (clases 0 y 1: la forma vacía de la ROM) se salta entero: sin sprites, sin pruebas. No se guarda copia del número del slot: `ds_obj` y `ds_edge_test` leen IYL.
3. El borde (P3PF) para los tipos 8–$0D (IY + 0: helicópteros, globos, barcos giran en él): `ds_edge_test`, luego las banderas del hueco (bit 0). Solo donde `move_objects` lo lee en este fotograma (un fotograma de cada dos del objeto: el bit 0 de (slot ^ FRAME_COUNT ^ SLOT_PARITY) a cero; despierto, o cada 16 fotogramas, cuando puede despertarse), y cada fotograma mientras el objeto está cortado al final del río (`ds_cut`: el último dibujado; después se lee el bit que dejó su último fotograma dibujado); si no, el bit se queda (como en el port de C++). La parte de esa prueba que depende del fotograma (FRAME_COUNT ^ SLOT_PARITY, los 4 bits bajos de FRAME_COUNT) se calcula una vez por llamada y se pone en el código (`.parity`, `.woken`).
4. Contra la bala, el proyectil (no un puente) y el avión: `dh_obj`; un contacto guarda el slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), así que queda el último bajando la pantalla. Un objeto cuya última línea está por encima de las primeras líneas de los tres (calculado una vez por llamada tras `dh_sprites` y puesto en el código, `.lmin`) no se encuentra con ninguno: ninguna prueba. Una explosión (tipos 2–6, su tipo mirado antes de cada `dh_obj`) no se prueba: el juego no reacciona a ninguna, y en el original una explosión sobre un enemigo dejaba pasar el avión a través de él (como en el port de C++).
5. `.end`: `test_ghost` (builds de prueba).

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, por cada objeto de las clases 8–$0D | A = $02 si el tramo de una fila (de su primer punto al último) toca el borde en su línea del río (`rowTouches` del port en C++). El objeto viaja con el río, así que sus líneas no cambian: por slot `es_tab` (8 bytes, movida con los slots por `scroll_objects`, vaciada por `place_object` y en un reinicio) guarda el registro de su última línea, el agua más estrecha del hueco 1 en sus líneas (el mayor inicio, el menor final) y, buscada solo cuando el rectángulo no está dentro, la del hueco 2, cada una con cuántas de sus líneas hay en ella (solo se añaden las nuevas, que entran por arriba), y su ancho (puesto por `place_object` según su tamaño). El rectángulo (de X a X + ancho; pasado el reloj 255 ninguno) dentro de alguna: ningún borde en ninguna línea, enseguida. Si no, por fila contra los huecos de agua de la línea (`eg_*`, el índice de la línea avanzando de uno en uno); dentro de uno, la fila siguiente; tras una fila dentro del segundo hueco las filas siguientes lo prueban primero (`.row2`). Si no, el primer y el último punto de la fila (el byte de la fila: `ds_rowp` menos las filas pasadas) (`edge_lo`/`edge_hi` escalados según el tamaño, más X) contra los números de la línea (`ln_edge`), no punto a punto. Cortado al final del río (su primera línea la primera de la entrada, no más filas) la entrada queda como está: sus líneas están entre las de la entrada, su agua más estrecha no es más ancha (la del hueco 2 solo si tiene todas, si no se rehace con las líneas visibles). | 2 000 / 6 300 |

## display_hits.asm: las colisiones como geometría

Ningún registro de colisión ni lectura: una colisión cuenta si ocurre en cualquier punto de las
filas de los sprites. Cinco sprites más se describen con descriptores de 9 bytes en `dh_desc` (lo que no cambia se copia de `dh_template` una vez al arrancar, `dh_init`; el resto lo llena `dh_lists` en cada fotograma): la base de las filas (byte bajo, alto), el final de las filas (la línea después de la última; pasado 255, 255), x, tamaño, número de sprite, primera línea, filas, ancho en relojes (`DH_SIZE` = 9; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Una fila en la
línea L es el byte en base + L: la forma del fotograma desde la ROM (base = su dirección − la
primera línea, `dh_shape`, `dh_base`); las filas del misil y de la bala son ya sus puntos (`dh_mrow` $C0, `dh_brow` $80: las máscaras de la memoria player-missile del Atari, que separaban los misiles que comparten un byte, no hacen falta), así que ninguna fila se enmascara ni se gira. Tras un reinicio (`pm_empty`, hasta el siguiente `prepare`)
ninguna fila. Un fotograma vacío (la forma vacía de la ROM en $B900: el avión en la demo, ningún tanque) no tiene filas (`dh_shape`) y no toca nada: `dh_pf` y `dh_pair` vuelven enseguida.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `dh_lists` | inicio de `display` | Filas, posiciones y bases de los descriptores; luego el final de cada uno (campo 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF (por palabras), luego HIT 0 donde: el tanque toca el borde (P1PF; solo el tanque en la carretera de la orilla, bit 7 de `TANK_FIRES`: el de un puente nunca lo lee), el avión la orilla (P2PF), el misil y la bala la orilla o el borde (M0PF, M2PF): `dh_pf`; el avión y el proyectil (P2PL bit 0), el misil y el avión (M0PL): `dh_pair`. | |
| `tk_edge` | `dh_sprites` | El toque del borde por el tanque guardado mientras está quieto: por su X (`tk_result`: por tipo su primera fila que toca + 1, o $FE ninguna), en las mismas líneas del río (va con él), la misma imagen. Cortado al final del río (sus filas de arriba visibles, el resto en ninguna línea: ahí no toca) toca si esa fila se ve; cortado al principio no se guarda. Si no, `dh_pf` (la fila que toca, de su B'). | |
| `dh_pf` | `dh_sprites`, `tk_edge` | En la página 12 en el Next (`dh_pf.asm`). Un sprite vacío (sin filas): nada. A: 1 el tanque (el borde: en un hueco de orilla y no dentro del agua), 2 el avión (la orilla: no dentro de un hueco de orilla), 3 el misil o la bala (cualquiera: no dentro del agua; B la tabla de sus puntos). Las filas del misil y de la bala son todas iguales: los puntos de su fila como un rectángulo contra el agua en cada línea (`DH_GAP1`), y esa es la respuesta. Las del avión y el tanque: primero el rectángulo contra los huecos en todas las líneas del sprite a la vez (los huecos de orilla del tanque guardados mientras viaja con el río, `tk_cache`; la orilla primero, ya que el tanque está casi siempre en ella), dentro en todas: nada; si no, línea a línea desde la línea donde salió de ellos, en un bucle corto propio de cada uno (`.lp`, `.lt`: las filas en HL', B', el registro de la línea en B, X en C): el primer punto de la fila y pasado el último (`edge_lo`, `edge_hi`, más X, 8 bits, no recortados al campo de juego) contra los huecos de la línea; `rowTouches` del port en C++. NZ al primer contacto. | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ: las filas de dos sprites se encuentran: `hit_setup` con sus rectángulos (IX: cualquier tamaño, el misil doble; IY: simple), luego en las líneas que tienen los dos, sus bits a `hit_test`: IX e IY apuntan a las dos filas (IX, IY gastados). | |
| `dh_bits`, `dh_end` | `dh_obj`, `dh_lists` | Los bits del sprite IX en la línea A: el byte de la fila, ya arriba (Z: ninguno); la línea después de su última fila (`dh_lists` la pone en el campo 2 una vez por fotograma). | 70 / 60 |
| `dh_obj` | `display`, por objeto (bala, proyectil, avión) | NZ: el sprite IX toca las filas del objeto actual (`ds_rowp`, desde la línea de X = `ds_counter`, `ds_rows` de ellas, en la X y el tamaño del hueco: IY + 22, + 33). Primero las líneas comunes (`ds_l1`, `ds_l2` de `display`, el fin del sprite: la mayoría de los objetos no comparte ninguna), después `hit_setup` sobre el recuadro del objeto (8, 16 o 32 ciclos) y el del sprite; por línea el byte de la fila del objeto (cero: la siguiente) y los bits del sprite a `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: los recuadros (A desde B, de ancho C, tamaño A; B desde D, de ancho E) no se encuentran; si no, `hit_test` preparado para ellos: el byte de B desplazado a la derecha D = (X de B − X de A) & 7 (páginas `HT_LO` + D y `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), los bytes K y K + 1 de A (K = esa diferencia >> 3: el propio byte, las páginas de `ov_exp2` u `ov_exp4`, más allá `HT_ZERO`). Sin recorte al playfield: los sprites no salen de él (el avión fantasma se mantiene en los ciclos 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: el byte L de A y el byte C de B se encuentran: cuatro consultas a tablas y AND, nada calculado (~100 ciclos). | |
| `hit_init` | `tv_setup` | Las tablas en la RAM del Atari que nadie más usa: ceros en $0A00, un byte tal cual en $1800, desplazado a la derecha D en $1100 + D × 256 y lo que deja para el byte siguiente en $1800 + D × 256 (D 1–7); `start_attract` las deja. | una vez |

## display.asm

`RIVER_FIRST` y `display_simple.asm`. El antiguo modelo por ciclos de la DLI (el Beam del port a
C++) ya no está: la referencia de las comprobaciones es el port a C++.


## panel.asm (página 6): los caracteres del panel

| rutina | llamada | qué y cómo |
|---|---|---|
| `panel_put`, `panel_put_de` | quien escribe en el panel | Un carácter en el panel en HL (DE): nada si ya está ahí; si no, se escribe y su posición se apunta en `pf_dirty` (60 o más: todas). |
| `panel_colours` (`panel_colours.asm`) | el código del panel de cada port | Los colores del panel en este fotograma (DLI B67F-B6AA): E el del jugador (0 PF0; 1 PF1, el jugador 2 una vez perdido un avión de la partida: entonces PF2 $8E), D el color que se apaga (E mientras el avión espera o el río se llena, no en el modo de demostración, en los fotogramas cuyos bits 5-4 de $18 son 0; si no $FF). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, el fin de partida | B bytes BCD en HL como dígitos en DE, '0' = C, ceros a la izquierda en blanco; nada en modo de demostración. Para cada lugar (puntuación, récord o puntuación del otro, puentes, puentes del otro) guarda la base de los dígitos y los bytes impresos (`pb_cache`) y vuelve enseguida cuando son iguales. |
| `show_lives` | `prepare` y otros | Los símbolos de las vidas; nada cuando su número es el impreso la última vez (`sl_last`). |
| `pb_forget` | `start_attract` | Se olvidan los últimos números impresos (todo se vuelve a imprimir). |

Los lugares que se solapan olvidan los de los otros: las vidas y los puentes del otro jugador,
el texto de fin de partida en el lugar de las vidas.

## sound.asm: el controlador de sonido y las muestras de POKEY

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: el controlador del original: canal 1 el pitido de salida, sonidos de evento, el pitido de combustible bajo o el motor; 2 una explosión o el misil; 3 el disparo o una vida extra; 4 el proyectil del tanque. Escribe AUDF/AUDC de POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | Los DAC encendidos (NR $08), el anillo y los canales en silencio, `sound_init7` (página 7: el AY, las tablas de POKEY, el DMA programado), luego, mapeada de nuevo la página 12, el DMA encendido ($87) en la línea del fotograma (`wait_frame`): sus muestras quedan respecto a los fotogramas igual, dure lo que dure el arranque. | |
| `pokey_frame` | `main_frame`, justo después de `apply` | Las muestras del fotograma que se muestra ahora (como el de TS-Conf). A 3,5 MHz (`cpu_down` 3) ninguna: `pn_frame`, todo el sonido en el primer AY (`ay_one.asm`; el anillo silenciado una vez, los AY silenciados a la entrada y la salida: `pn_leave`). Si no, `ay_frame` (los tonos puros al AY, enviados enseguida; si están los cuatro allí: el anillo silenciado una vez, `snd_idle`, y listo), luego cuántas: dónde está el DMA (su dirección releída), hasta `SND_LEAD` (640, 2 fotogramas) por delante, como mucho `SND_CAP` (700); si el DMA las ha adelantado, desde donde está. Luego: `snd_fill` (el tramo a 0), cada canal que no está en el AY: volumen × la ganancia del fotograma (`snd_gain_set`: 8, o 7–4 cuando los volúmenes suman más de 31, `mul d,e`) como nivel constante (solo volumen, o AUDF ≤ 4: la mitad) o `pk_channel` (sus cambios como + y − en el anillo), luego `snd_sum` (la suma acumulada da los niveles). Páginas 14–15 en $0000 mientras tanto (el contador de 17 bits). | 1 400 / 1 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 por paso de volumen, o el mayor que mantiene los niveles en 255 o menos cuando los volúmenes de los canales en el DAC suman más de 31 (7 hasta 36, 6 hasta 42, 5 hasta 51, si no 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE bytes de A desde HL en el anillo (dos tramos al dar la vuelta), cada uno con PUSH desde su final hacia abajo (SP guardado). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | La suma acumulada sobre DE muestras: `add a,(hl) / ld (hl),a / inc l`, desenrollada 8 veces, con entrada en el punto adecuado para el resto (`jp` automodificado), página a página en el anillo. ~8 400 ciclos para ~270 muestras: unos 31 por muestra. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM para el tono de un ruido (no `random_read`, que cuentan las verificaciones). | |

El anillo: 1024 bytes en $7C00 (página 12), alineados a 1K, enviados al puerto $DF por el zxnDMA
en modo ráfaga con preescalador 55 (15 909 Hz), reiniciado al final. Niveles 0–240.

## sound_pulses.asm, sound_handlers.asm: las conmutaciones de un canal

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, por canal con AUDF ≥ 5 | Prepara: los valores parciales del volumen (× 0–3 de 4, para una conmutación dentro de una muestra), los pasos del periodo para los contadores de 4 y 5 bits (`snd_mod15/31`), el periodo como muestras y ciclos × 64 insertado en los bucles; el primer pulso (`CH_D`, `CH_F`); K = pulsos en este fotograma (una división de 12 bits, desenrollada: los ticks están por debajo de 4 × SND_CAP < 4096; en el Covox del TS-Conf en su lugar una tabla, `DIV_TABLE`); luego el bucle de su tipo. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Un tono: la salida conmuta en cada pulso. | |
| `pk_noise` | `pk_channel` | Ruido: los bits del contador de 17 bits por turno (en $0000), las conmutaciones de un byte de una vez: sus bits xor los bits anteriores (el primero frente a la salida), uno fuera de C (los registros alternativos solo para el byte siguiente) por pulso, un bit puesto encima de ellos toma el byte siguiente; D lo que suma la próxima conmutación (C apagada, −C encendida). Conmutaciones al inicio de la muestra (sin parte en dos muestras). | 3 900 / 10 800 |
| `pk_g4` | `pk_channel` | El contador de 4 bits dejado pasar por el de 5 (AUDC 010: el misil del helicóptero): los dos contadores como un número m (`g4_crt`: m = b + 31 ((e − b) mod 15)), un pulso m + s, `g4_tab` por m ($FF no pasa, si no el bit); un bucle para la salida apagada (la conmuta un 1) y otro para encendida (un 0), en una conmutación se sigue en el otro; al final los contadores de vuelta desde m. Conmutaciones al inicio de la muestra. | 0 / 1 200 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Los demás tipos mediante manejadores. | |
| `pk_on`, `pk_off`, `pk_part*` | los bucles | La conmutación de un tono o del resto en un pulso: la muestra recibe el cambio menos la parte anterior a la conmutación, la muestra siguiente esa parte (sin zumbido de muestras enteras; el ruido y el misil conmutan en cambio al inicio de la muestra). | |
| `pk_done` | los bucles | El resto de los ticks del fotograma en `CH_D`, `CH_F`, la salida guardada. | |

## ay_tones.asm: los tonos puros en los AY (todos los ports)

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `ay_tables` | el arranque | La fracción de N por AUDF en `ay_fpal`, `ay_fntsc` del port (256 bytes cada una): round((AUDF + 1) × f / 256), f 116 PAL, 108 NTSC; N = 3 (AUDF + 1) + ella (= (AUDF + 1) × 3,454 / 3,422). | una vez |
| `ay_frame` (macro `AY_FRAME KEEP`) | `pokey_frame` (Next), `snd_frame` (TS-Conf), `gf_c` (Pentagon) | Cada port lo hace después de los sitios de sus canales (KEEP 1: un chip, los canales POKEY 2 y 4 en un canal AY, primero el 2). Los mezcladores $3F (cada uno de `AY_X1`–`AY_X4` una vez), luego cada canal POKEY que toca un tono puro (bits 7-4 de AUDC 1010 o 1110), desenrollado (`ay_c1`–`ay_c4`, macro `AY_CH`): el periodo de su canal AY de la tabla, el volumen mediante `ay_vol`, el bit de tono del mezclador, su bit en `ay_mask` (el DAC o la tarjeta lo deja fuera); si no, volumen 0. Luego `ay_done`: el `ay_out` del port, solo los registros que usan los cuatro canales (15 en el Next, 14 en TS-Conf, 10 en un AY). | 600 / 600 |
| `ay_off` | sonido apagado, el arranque | Todos los chips (de $FF hacia abajo hasta `AY_LAST`) en silencio: mezcladores $3F, volúmenes 0. | |
| `ay_vol` | `ay_frame` | El volumen lineal de POKEY al más cercano del AY (la tabla YM del Next; desde 8, el habitual del juego, el máximo). | |

Cada port dice qué canal AY es cada canal POKEY y dónde están sus registros en `ay_regs` (`AY_Pn`, `AY_Vn`, `AY_Xn`, `AY_Bn`): `src/next/sound_ay_run.asm`, `src/tsconf/sound_ay.asm`, y para un AY `src/ay_one.asm`.

## ay_one.asm, sound_ay_noise.asm: todo el sonido en un AY

El sonido del Pentagon, y el de TS-Conf (en el Covox) y del Next a 3,5 MHz, donde no hay tiempo
para muestras (allí en el módulo `pn`, junto al código AY propio del port; su primer chip).

| rutina | llamada | qué y cómo |
|---|---|---|
| `ay_frame` | como arriba | `AY_FRAME 1`: POKEY 1 en A, 3 en C, 2 y 4 en B (primero el 2); luego `ay_noise`. |
| `ay_noise` | `ay_done` | El ruido del POKEY (bits 7-4 de AUDC 1000: su contador de 17 bits) como el ruido del AY (periodo 31) a través de un tono grave de 16 × (AUDF + 1), los dos encendidos en el mezclador (el ruido solo mientras el tono está alto): el de 1 en A (el motor, un choque), el de 2 en B (una explosión), si no el contador de 4 bits de 2 (0100: el misil) como tono de 27 × (AUDF + 1) con el ruido, si no el de 4 (el estallido del proyectil) cuando 2 no es un tono allí. Luego `ay_out`. |
| `ay_out` | `ay_noise` | Los 10 registros usados, cada uno solo cuando no está como en el chip (`ay_shown`). |
| `ay_resend` | el arranque, la entrada en 3,5 MHz | Nada mostrado: cada registro enviado. |

## El código de máquina que comparten los ports

Lo que los ports hacían cada uno por su cuenta pero igual está ahora en un solo archivo; cada port
lo incluye en la página donde hay sitio (el código común puede estar en cualquier página); lo que
un port hace a su manera lo da como una rutina con el mismo nombre (un hook), no con `ifdef`:

| archivo | ports | qué |
|---|---|---|
| `vars_shared.asm` | todos | las variables del código común en un bloque (en el Pentagon en la página 4 de la RAM del Atari, $6400: el juego no la toca, y allí el banco no se cambia) |
| `macros.inc`, `tables.inc` | todos | repeticiones pequeñas como macros: `TM_COLOUR`, `RL_N` (los 8 números de una línea), `RND_START`, `RESTART_CLEAR`, `L2_WAIT`, `SHOW_FRAME`, `PF_DIRTY`, `TEXT_X0`, `PN_ENTER`, `AY_FIRST`, `BULLET_DE`, las partes de la creación de muestras `SND_AHEAD`, `SND_N`, `SND_SUM`, `SND_W_NEXT`, `SND_CHANNELS` (el nivel del Next según `NEXTBUILD`); las tablas en grupos por página (`OV_TABLES`, `EG_TABLES`, `BG_TABLES`, `EDGE_TABLES`, `SND_TABLES`), cada una la pone el port donde hay sitio |
| `checks.asm` | todos | lo que las pruebas ponen y leen (`rnd_init` … `test_ghost`) |
| `lz_unpack.asm` | todos | `lz_stream`: el flujo de `lz_pack.lua` de HL a DE, hasta BC |
| `lr_msg.asm` | todos | el mensaje sin cartucho (`lr_lines`; `lr_msg` de cada port prepara su pantalla y cae en él) |
| `dh_tables.asm` | todos | las tablas de colisiones (`ov_exp2`, `ov_exp4`, `edge_lo`/`edge_hi`, `edge2_*`) |
| `game_frame.asm` | Next, TS-Conf | el fotograma de juego (`gf_a`, `gf_b`, `gf_c` en el Pentagon son sus partes) |
| `pics.asm`, `vars_pics.asm` | Next, TS-Conf | las imágenes de los objetos y jugadores a partir de las formas de la ROM (`obj_pics`, `op_index`, `pl_frames`, `obj_lookup`, `op_row`, `dp_widths`; del port `op_start`, `op_draw`, `op_pal`, `pl_write`, `dp_one`) |
| `pl_sprites.asm` | Next, TS-Conf | los sprites de los jugadores en el orden de `drawRiver` (`pl_sprites`, `pl_pattern`; del port `pl_sprite`) |
| `line_bank.asm` | Next, TS-Conf | el color de la orilla por línea (`line_bank`, `bank_init`; del port `bank_new`, `bank_done`) |
| `char_sets.asm`, `ds_obj.inc` | Next, TS-Conf | la copia de los juegos de caracteres al arrancar; línea e imagen de `ds_obj` (`DS_LINE`, `DS_PIC`) |
| `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc` | Next, TS-Conf, el programa del General Sound | contador y tablas del POKEY (`poly_make`, `tables_make`, `snd_tables_init`), la suma de niveles, los campos de un canal (`CH_*`) |

Antes de mover una tabla, mirar cómo se lee: parte del código toma solo su página
(`ld h,high cr_masks / ld l,d` en `cr_body` exige que empiece al principio de una página) o cuenta
con dos tablas seguidas (`sound_init` en el Next borra juntas `pokey_audf`, `pokey_audc` y
`snd_ch`); ahora ambos casos los comprueba un assert.

## Includes

- `vars.inc`: las direcciones de RAM del Atari de las variables del juego (los nombres del original).
- `palette.inc`: la paleta del Atari como colores del Next (hecha por `src/next/tools/mkpalette`).
- `random.inc`: las columnas del paso de RANDOM (`src/next/tools/mkrandom`).
- `font.inc`: la fuente del sistema (`src/next/tools/mkfont`, la de AltirraOS, con su nota).
- `poly.inc`: las secuencias de 4 y 5 bits de POKEY (`src/next/tools/mkpoly`); la de 17 bits la hace el programa al arrancar (`poly_make`).

## Lo que conviene saber antes de cambiar el código

- **El código automodificable** es habitual en los bucles calientes: valores inmediatos y destinos de salto insertados (`.ex1/.ex2` de `ds_edge_test`; `.q/.bx0/.bx1/.tb3` de `dh_pf`; `.jp` de `snd_sum`; `.pf/.pq` de los `pk_*`). Una variante se comprueba byte a byte (un `add a,a` que se quedó una vez duplicó el sonido).
- **Puntos de entrada desenrollados**: `snd_sum` salta al medio de un bloque `rept` para el resto.
- **Las tablas están alineadas a página** para que `ld h,high table / ld l,index` sea la búsqueda: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, la paleta.
- **Las comprobaciones**: tras cualquier cambio, `nxcheck` compara en cada fotograma con el
- **Una reescritura** se comprueba más rápido con una compilación de prueba que en cada fotograma ejecuta la forma nueva junto a la vieja y cuenta dónde difieren (hecho para las filas de las colisiones, la colocación, los cursores), y luego se borra la vieja.
