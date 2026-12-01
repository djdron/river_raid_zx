# El código fuente en ensamblador del port para ZX Spectrum Next, archivo por archivo

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | Español | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Para programadores de Z80 que quieran leer el código o hacerlo más rápido. Para cada archivo: qué
contiene, qué hace cada rutina, quién la llama y cuándo, cómo funciona y cuánto cuesta. El porqué
de las decisiones está en [next/NOTES.es.md](next/NOTES.es.md) y [HANDOFF.es.md](HANDOFF.es.md); la
visión general en palabras sencillas, en [docs/HOW_IT_WORKS.es.md](docs/HOW_IT_WORKS.es.md).

Este es el código del Next: sus propios archivos en `src/next/` y el código que comparten los dos ports en `src/`. El port para TS-Conf ([tsconf/CODE.es.md](tsconf/CODE.es.md)) usa también la parte común: `play.asm`, `game.asm`, `river_gen.asm`, `spans.asm`, `display*.asm`, `dh_pf.asm`, `panel.asm`, `sound.asm`, `sound_pulses.asm`, `sound_handlers.asm` se describen aquí para ambos (lo que difiere, bajo `ifdef NEXTBUILD` / `TSBUILD`, se enumera allí); el resto aquí, la imagen, los sprites, el Copper, el panel, el sonido por el DAC, el arranque, es propio del Next. Una tabla de en qué se diferencian las dos máquinas está al principio de tsconf/CODE.es.md. El hardware propio del Next tal como lo usa este código: instrucciones Z80N (`nextreg`, `mul`), slots de 8K, Layer 2 guardado por columnas, el Copper, el tilemap, sprites con escala, el zxnDMA y el DAC, tres AY, 50 y 60 Hz.

## Las cifras

Los tiempos son ticks del núcleo del Next a 28 MHz por fotograma, de media, del histograma de
nxcheck (`NXHISTALL=archivo`, luego `python3 src/next/tools/prof.py build/test.sym archivo 60`, dividido
por los fotogramas), en la compilación de la comprobación (el código del juego: no hay memoria
de pantalla en ninguna). Dos partidas:

- **A**: PAL, bot 1, 3 000 fotogramas desde el principio (la partida temprana de siempre): ~69 900 por fotograma de media, ~144 400 como máximo;
- **B**: `-stress` desde el puente 80, PAL, 6 000 fotogramas (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: todos los slots ocupados, velocidad máxima, disparando siempre): ~122 700 de media, ~161 900 como máximo (NTSC ~118 900 / ~153 700; a 14 MHz PAL ~100 700 / ~134 300 de ~283 500, NTSC ~97 600 / ~129 300 de ~240 000, dos fotogramas tarde al principio).

Un fotograma tiene ~567 000 ticks en PAL y ~481 000 en NTSC (la mitad a 14 MHz). `apply` (y con
él `panel_frame`) corre después del trabajo medido (debajo de la línea que se desplaza) y no
está en estos números: ~13 900 por fotograma (`NXHISTAPPLY`), la mitad la lista de sprites (315
bytes). El tiempo de una rutina son solo sus propias instrucciones: las rutinas que llama se
cuentan con sus nombres.

Por partes (A / B):

| parte | A | B |
|---|---|---|
| la visualización: colocación de los objetos y colisiones (`display_simple`, `display_objs`, `display_hits`) | 16 900 | 34 700 |
| sonido (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 25 500 | 37 900 |
| líneas nuevas del río (`river_gen`, `render_line`, `rl_cols`, `rl_next`) | 15 300 | 35 300 |
| sprites y la lista del Copper (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| la lógica del juego y el resto (`prepare`, `main_loop`, `move_objects`, `random_step`, la impresión del panel, …) | 11 000 | 12 300 |

Las rutinas más costosas (A / B):

| rutina | A | B | archivo |
|---|---|---|---|
| `rl_cols` | 11 300 | 26 000 | render |
| `pk_noise` | 4 600 | 13 000 | sound_pulses |
| `display` (código propio) | 4 800 | 9 400 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_edge_test` | 2 400 | 7 800 | display_simple |
| `ds_obj` | 3 400 | 7 700 | display_objs |
| `dh_pf` | 2 300 | 5 000 | dh_pf |
| `move_objects` | 2 000 | 3 900 | game |
| `ay_out` | 3 400 | 3 400 | sound_ay_run |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `ay_frame` | 2 200 | 2 800 | sound_ay_run |
| `rl_next` | 1 000 | 2 300 | spans |
| `scroll_objects` | 600 | 1 400 | river_gen |
| `pk_g4` | 0 | 1 400 (~9 000 en un fotograma cuando suena el misil) | sound_pulses |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `render_line` (código propio) | 500 | 1 100 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `deco_frame` | 400 | 400 | sprites |

El fotograma más pesado de B (~161 900): el sonido ~49 000 (el ruido y el misil en el DAC: `pk_noise` ~13 800, `pk_g4` ~8 100), las líneas nuevas del río ~35 000 (`rl_cols` ~25 600), la colocación y las pruebas del borde (`display`, `ds_obj`, `ds_edge_test`) ~36 000, las colisiones (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~16 000. `rl_cols` es la rutina más cara: llena toda la fila con el color de la orilla y luego el agua encima.

(`prof.py` toma el nombre de una rutina de la etiqueta global más cercana por debajo de la
dirección, así que una etiqueta de datos justo antes del código puede quedarse con su tiempo;
los símbolos de la página 12 en $6000-$7FFF corresponden a `panel_init` en la página 7 en las
mismas direcciones, que se ejecuta una vez al arrancar.)

## La memoria mientras se ejecuta el código

Slots de 8K ($0000, $2000, … $E000) y las páginas que contienen:

| slot | dirección | normalmente | remapeado por |
|---|---|---|---|
| 0–1 | $0000–$3FFF | 30–31: la RAM del Atari en las direcciones del original | `pokey_frame`: 14–15, el contador de 17 bits de POKEY (`poly_make`), mientras genera las muestras |
| 2 | $4000–$5FFF | variable: ninguna página fija | `render_line`: 18–27 (Layer 2, una página por cada 32 columnas); `panel_frame`: 11 (el mapa del tilemap); `panel_init`: 10, 11; `pokey_frame` y lo que llama: 13 (`SOUND_PAGE`, el código del sonido; también `sound_init`, por `ay_quiet`) |
| 3 | $6000–$7FFF | 12: búferes (`sprite_list`: `spr_deco`, `spr_obj`, `spr_pl`; `copper_list`, `ov_exp2`/`ov_exp4` (los puntos de un byte ensanchados, `dh_obj`), los huecos del borde `eg_*` (`ds_edge_test`), el anillo del DAC en $7C00); `dh_pf` en $7A00 (`P12_CODE`, copiado de la página 7 al arrancar: sin sitio en la página 6) | solo al arrancar: 7 (`panel_init`, `sound_init7`, `load_rom`). **Nunca mientras suena el sonido**: el DMA lee el anillo a través de este slot |
| 4 | $8000–$9FFF | 4: código | — |
| 5 | $A000–$BFFF | 5: el cartucho, leído de River_Raid.rom | — |
| 6 | $C000–$DFFF | 6: código | — |
| 7 | $E000–$FFFF | 1: variables, tablas (entre ellas los huecos de la orilla `bg_*`), la pila (desde $0000 hacia abajo hasta por encima de $FF00) | — |

La página 4 acaba en ~$9B79 (de $A000), la página 6 en ~$D4C0 (de $E000), la página 7 en ~$6DDC
(la compilación los imprime): la desaparición del horario del DLI, de la memoria de pantalla y
de la caché de los sprites dejó sitio. Mover código entre páginas es como se encontraba sitio
antes (`display_objs.asm` estaba en el hueco antes de la alineación de la paleta en la página
4, ahora al final de ella).

Las interrupciones están apagadas todo el tiempo (`di` al arrancar): el fotograma se marca
consultando la línea del raster (`wait_frame`), el sonido con el DMA, los colores y las filas
del panel con el Copper.

## El fotograma

`main_frame` (river_raid.asm), en cada fotograma:

1. Una instantánea de lo que muestra la imagen de este fotograma (`scroll`, los colores del borde y del agua, el jugador), `read_input`, CAPS + 1 (`restart` en el otro estándar).
2. Normalmente: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Durante un reinicio (`busy`, los fotogramas en que el original limpia la memoria: 13 NTSC, 8 PAL): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` en el último) → `vbi`.
3. `pokey_frame`: las muestras del fotograma en el anillo del DAC y los tonos del AY.
4. `wait_frame`: consulta la línea de vídeo activa (NR $1E/$1F) hasta `wait_line` (208 NTSC, 220 PAL), debajo del rótulo desplazable, donde en pantalla no cambia nada.
5. `apply`: todo lo construido se activa a la vez (desplazamiento y colores del Layer 2, los atributos de los sprites, los tiles del panel, la lista del Copper).

Con T activado (`tm_show`), cada una de estas partes pone primero el color del borde (`TM_COLOUR`: llama a `tm_colour` solo con T activado; apagado cuesta ~30 ciclos por parte): naranja `apply`, gris `prepare` (y `clear_layer2_page` durante un reinicio), rojo `display`, amarillo `build_sprites`, azul `main_loop`, magenta `push_line` (una línea nueva del río, dentro de `main_loop`), blanco `vbi`, cian `pokey_frame`, negro el tiempo que sobra. `push_line` pone magenta y luego de nuevo azul.

El orden importa: `display` usa el estado que dejó el `main_loop` del fotograma anterior (igual
que el DLI del Atari muestra el estado del fotograma anterior), y `build_sprites` usa lo que dejó
`display`.

---

## river_raid.asm: el fotograma, el arranque, la memoria

El archivo principal: disposición de la memoria, `include`, ensamblado de las páginas
(`mmu`/`org`), variables de la página 1 y búferes de la página 12, ganchos para las
compilaciones de prueba.

| rutina | llamada | qué y cómo |
|---|---|---|
| `start` | al cargar | `load_rom` (no en las compilaciones de prueba), RANDOM sembrado desde R, 28 MHz, mapea las páginas, `init_tables`, `init_video`, `panel_init` (página 7 mapeada), luego `restart`. |
| `restart` | `start`; CAPS + 1 | La máquina "encendida" en el estándar de `tv_pal`: `tv_setup`, Layer 2 limpio (las 10 páginas de una vez), `sound_init`, `start_attract`, cae en `main_frame`. |
| `main_frame` | cada fotograma | Ver *El fotograma*. ~340 ciclos propios. |
| `wait_frame` | `main_frame` | Espera activa sobre NR $1F frente a `wait_line`. Su tiempo es ocio, no trabajo. |
| `unpack` | el cargador NEX (banco 9 en $C000) | Lo primero: las páginas 4–7, 12–13 en $0000–$BFFF y desempaquetadas allí desde `packed` (bits de bandera en B, longitudes en código de Elias, desplazamientos de uno o dos bytes, hasta $C000), interrupciones apagadas mientras; el mapa del cargador de vuelta (ROM, banco 5, páginas 4, 5); `entry`. Luego `start` pone las páginas 0 y 1 en $C000. ~322 000 instrucciones; `nxcheck -nex` lo ejecuta en el núcleo y compara las páginas. |
| `init_tables` | `start` | Una vez: los descriptores de las colisiones (`dh_init`), los bytes ensanchados (`ov_exp2`, `ov_exp4`), la lista de sprites sin nada mostrado (`obj_off`, `deco_clear`, los jugadores ocultos), una lista del Copper vacía. |
| `tv_setup` | `restart` | Los ajustes del estándar: NR $05 50/60 Hz, `wait_line`, el mapa aleatorio, la parte del panel del Copper (`copper_panel_ntsc`/`_pal` copiadas, el gris insertado, `COPPER_GREY`), el primer desplazamiento Y del tilemap, ventanas de recorte (Layer 2 hasta la última línea gris del panel, sprites, tilemap). |
| `init_video` | `start` | Borde negro, sin ULA, transparencia global $E3, Layer 2 de 320×256×8 en el banco 9, orden de capas (tilemap sobre sprites sobre Layer 2), las paletas: las 4 entradas del Layer 2, las 128–255 de los sprites = los colores del Atari, NR $15 con el recorte de sprites en modo sobre el borde. |
| `test_ghost` | compilaciones de prueba, tras `display` cuando `test_ghost_on` | NXGHOST de nxcheck: las colisiones del avión y el combustible ajustados para que no pueda estrellarse. |

Además: la
`palette` (color Atari → color Next, 256 bytes) y `random_columns`, las variables `TEST`
(`start_bridges_hi`, `snd_passed`, `test_ghost_on`).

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
| `read_input` | `main_frame` (no en las compilaciones de prueba) | El teclado (Q A O P, Espacio/M, Intro, G, H, CAPS + 1/2), Kempston 1 y 2 y el mando de Mega Drive en los bytes de joystick, gatillo y consola del Atari. T (al pulsar) conmuta `tm_show`, apagado: el color de respaldo negro. | — |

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
| `move_objects` | `main_loop` | A26C–A2ED: los objetos en los slots se animan y se mueven (barcos y helicópteros giran en el borde: el indicador de borde del slot desde el display). | 2 000 / 3 700 |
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

## render.asm: una línea en el Layer 2

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Primero `line_bank`. Los relojes de color 20–179 (`WINDOW_FIRST`) de la línea en la fila A de Layer 2, según sus números: toda la fila del color de la orilla (su entrada, `rl_sub`; en una línea que parpadea, `bg_s2` = 224, del color del borde), encima los huecos del agua (`.gap`, color 3), los bordes (`.edges`: 4 relojes a cada lado de cada hueco, color 2), el interior de una isla pequeña (un solo hueco de orilla: color 2). Cada uno con `rl_cols` (color A del reloj B al reloj C en la fila L). Las decoraciones son sprites (sprites.asm). En la página 6. | 500 / 1 100 |
| `rl_cols` | `render_line` | Color A en los relojes de B a C − 1 de la fila L: 2 columnas por reloj, escritas bajando por las columnas (Layer 2 se guarda por columnas, byte x·256 + y, 32 columnas una página de 8K; `inc h` la columna siguiente), página a página en el slot 2 (`rl_next`). | 11 300 / 26 000 |
| `line_bank` | `render_line` | Como el de TS-Conf (tsconf/CODE.es.md): `lineBankColour` del port en C++, calculado solo cuando puede cambiar, junto a un puente (`road_row`, llevado por `place_object`, `restore_checkpoint` y `scroll_objects`); un color nuevo pone `rl_sub`, su entrada: 1, luego 4–10. En bank_colours.asm (página 6). | 50 (tras un puente: 30) |
| `bank_init` | `start` (página 7, tras `panel_init`) | Los colores de la orilla, cada uno una vez: $D2, $D6, los de las 20 filas de la carretera (`bank_cols`, `bank_n`, como mucho 8), las entradas 1, luego 4–10 de Layer 2 (`bank_set`). | una vez |
| `bank_set` | `bank_init`, `apply` | Las entradas de la orilla del Layer 2: sus colores (E = 1) o negro (E = 0, los colores apagados: `apply`, cuando cambia `show_bank`, `ap_bank_on`). | |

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
| `rl_next` | `rl_cols` | La página siguiente de Layer 2 en el slot 2 (aquí: la página 4 está llena). | 1 000 / 2 300 |


## display_simple.asm: los objetos colocados, sus colisiones

Como `displayGeometry` del port en C++ (su única visualización, en la rama `oop`): sin DLI.
Cada objeto está en la y de su slot, recortado al río, y sus colisiones son geometría simple.
Lo que deja: los dos sprites de cada objeto en el sitio de su slot (`ds_obj`), los resultados
de las colisiones en HIT y las banderas de borde de los slots.

`display` (~4 800 / 9 400 propios):

1. `dh_lists` (los descriptores de los demás sprites), `dh_sprites` (HIT = $FF, después los demás sprites con la orilla y entre sí).
2. `.slot`, para cada slot desde FIRST_SLOT: IY sobre el tipo de aspecto del slot (página 5: tipo, X, tamaño en IY + 11, + 22, + 33, leídos allí, sin copia), Y e indicadores guardados (C, D; `ds_flags`); el inicio = max(y, $5D); la primera fila = y + height[type] − inicio (≥ $80: desaparecido arriba, el siguiente); X = inicio + 3 (pasado 255: el final); filas = min(fila + 1, 256 − X); `ds_rowp` el byte de la primera fila; `ds_obj` (sus sprites). Las primeras filas de forma y colores se calculan en el sitio (DE, BC para `ds_obj`). Las tablas de la ROM (altura, forma, colores) se leen con sumas de 8 bits (`ROM_SHAPES` y `ROM_COLOURS` empiezan al principio de página). Un slot vacío (tipos 0 y 1: la forma vacía de la ROM) se salta entero: ni sprites ni pruebas.
3. El borde (P3PF) para los tipos 8–$0D (IY + 0: helicópteros, globos, barcos giran en él): `ds_edge_test`, luego las banderas del hueco (bit 0).
4. Contra la bala, el proyectil del tanque (no un puente) y el avión: `dh_obj`; un contacto guarda el slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), así que queda el último bajando por la pantalla.
5. `.end`: `test_ghost` (builds de prueba).

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, por objeto de los tipos 8–$0D | A = $02 si el tramo de una fila (de su primer punto al último) toca el borde en su línea del río (el `rowTouches` del port a C++). El recuadro del objeto (de X a X + 8, 16 o 32 ciclos; nada más allá del ciclo 255) por fila contra los huecos de agua de la línea (`eg_*`, el índice de la línea avanzando de uno en uno); dentro de uno, la fila siguiente. Si no, el primer y el último punto de la fila (`edge_lo`/`edge_hi` según el tamaño, más X) contra los números de la línea (`ln_edge`), sin punto a punto. | 2 400 / 7 800 |

## display_objs.asm

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `ds_obj` | `display`, por objeto con filas | Los dos sprites del objeto, escritos enteros en el sitio de su slot (`spr_obj` + 10 × slot): su imagen de `obj_pic` (por clase, tipo y reflejo: página + reflejado, clase × 16 + tipo; ninguna: `ob_miss`, compilaciones de prueba, no se dibuja), X = 2·(x − 52) con el banco y el bit 8 de X, la escala (ancho doble o cuádruple), las 16 primeras filas desde su primera línea, las 16 siguientes (patrón + 1) cuando el tipo tiene más de 16 filas, si no oculto (byte 3 = $40); un sprite cuya primera fila está bajo el río, oculto. Un objeto cuya primera línea está en la línea 28 o por encima (sobre el borde superior del río) se sube k = start − y filas, así que sus sprites son toda su forma y la ventana de recorte de los sprites la corta. Al final de la página 4. | 3 400 / 7 700 |

## display_hits.asm: las colisiones como geometría

Ningún registro de colisión ni lectura: una colisión cuenta si ocurre en cualquier punto de las
filas de los sprites. Cinco sprites más se describen con descriptores de 10 bytes en `dh_desc`
(lo que no cambia se copia de `dh_template` una vez al arrancar, `dh_init`; el resto lo rellena `dh_lists` en cada fotograma): la base de las filas (baja), máscara (ya girada a los sitios de los puntos), el final de las filas (la línea tras la última; pasado 255, 255), x, tamaño, número de sprite, primera línea, filas, ancho en ciclos, la base (alta)
(`DH_SIZE` = 10; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Una fila en la
línea L es el byte en base + L: la forma del fotograma desde la ROM (base = su dirección − la
primera línea, `dh_shape`, `dh_base`); las filas del misil y de la bala son `dh_ones` (todo unos)
bajo sus máscaras, giradas a los sitios de los puntos ya en la plantilla ($03 en 6: $C0; el bit 5 de la bala en 2: $80), así que ninguna fila se gira. Tras un reinicio (`pm_empty`, hasta el siguiente `prepare`)
ninguna fila. Un fotograma vacío (la forma vacía de la ROM en $B900: el avión en la demo, ningún tanque) no tiene filas (`dh_shape`) y no toca nada: `dh_pf` y `dh_pair` vuelven enseguida.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `dh_lists` | inicio de `display` | Filas, posiciones y bases de los descriptores; luego el final de cada uno (campo 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF, luego HIT 0 donde: el tanque toca el borde (P1PF), el avión la orilla (P2PF), el misil y la bala la orilla o el borde (M0PF, M2PF): `dh_pf`; el avión y el proyectil del tanque (P2PL bit 0), el misil y el avión (M0PL): `dh_pair`. | |
| `dh_pf` | `dh_sprites` | En la página 12 (`dh_pf.asm`, como el del TS-Conf). Un sprite vacío (sin filas): nada. Primero el recuadro contra los huecos en todas las líneas del sprite a la vez (`DH_GAP`; A: bit 0 los del agua `eg_*`, bit 1 los de la orilla `bg_*`): dentro en todas, nada; si no, línea a línea: el byte de la fila bajo la máscara (ninguno: la línea siguiente), el ciclo de su primer punto y tras el último de las tablas ya hechas (B: `edge_lo`, o `edge2_lo` para los puntos duplicados del misil; más X, 8 bits, sin recortar al playfield) en la prueba a la que apunta DE: `.tedge` (el tanque: no dentro del agua y en un hueco de la orilla), `.tbank` (el avión: no dentro de un hueco de la orilla), `.tunder` (el misil, la bala: no dentro del agua); el `rowTouches` del port en C++. NZ al primer contacto. | 2 300 / 5 000 |
| `dh_pair` | `dh_sprites` | NZ: las filas de dos sprites se encuentran: `hit_setup` sobre sus recuadros (IX: cualquier tamaño, el del misil doble; IY: sencillo), después en cada línea común sus bits (`dh_bits`) a `hit_test`. | |
| `dh_bits`, `dh_end` | `dh_pf`, `dh_pair`, `dh_obj` | Los bits del sprite IX en la línea A: el byte de la fila bajo la máscara, ya arriba (Z: ninguno); la línea tras la última suya (`dh_lists` la pone en el campo 2 una vez por fotograma). | 400 / 500 |
| `dh_obj` | `display`, por objeto (bala, proyectil, avión) | NZ: el sprite IX toca las filas del objeto actual (`ds_rowp`, desde la línea de X = `ds_counter`, `ds_rows` de ellas, en la X y el tamaño del hueco: IY + 22, + 33). Primero las líneas comunes (`ds_l1`, `ds_l2` de `display`, el fin del sprite: la mayoría de los objetos no comparte ninguna), después `hit_setup` sobre el recuadro del objeto (8, 16 o 32 ciclos) y el del sprite; por línea el byte de la fila del objeto (cero: la siguiente) y los bits del sprite a `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: los recuadros (A desde B, de ancho C, tamaño A; B desde D, de ancho E) no se encuentran; si no, `hit_test` preparado para ellos: el byte de B desplazado a la derecha D = (X de B − X de A) & 7 (páginas `HT_LO` + D y `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), los bytes K y K + 1 de A (K = esa diferencia >> 3: el propio byte, las páginas de `ov_exp2` u `ov_exp4`, más allá `HT_ZERO`). Sin recorte al playfield: los sprites no salen de él (el avión fantasma se mantiene en los ciclos 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: el byte L de A y el byte C de B se encuentran: cuatro consultas a tablas y AND, nada calculado (~100 ciclos). | |
| `hit_init` | `tv_setup` | Las tablas en la RAM del Atari que nadie más usa: ceros en $0A00, un byte tal cual en $1800, desplazado a la derecha D en $1100 + D × 256 y lo que deja para el byte siguiente en $1800 + D × 256 (D 1–7); `start_attract` las deja. | una vez |

## display.asm

`RIVER_FIRST` y `display_simple.asm`. El antiguo modelo por ciclos de la DLI (el Beam del port a
C++) ya no está: la referencia de las comprobaciones es el port a C++.


## sprites.asm: sprites, el Copper, `apply`, el panel

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | No durante un reset (los sprites como los dejó el último fotograma). `deco_frame`; los jugadores ocultos, luego el avión, su bala, el tanque, el misil del helicóptero, el proyectil (en el orden en que los dibuja `drawRiver`, el último encima): cada uno el patrón de su fotograma hecho al arrancar (`pl_plane`, `pl_tank`, `pl_shell`, `pl_bullet`, `pl_missile`) en su posición en su propia entrada (`spr_pl` + 5 k), `pl_sprite`; `build_copper`. | 900 / 1 000 |
| `pl_sprite` | `build_sprites` | Patrón A ($FF: ninguno) en la línea D (ninguno bajo el río), posición E, desplazamiento de paleta C: los 5 bytes de atributos en HL (X = 2·(x − 52), 9 bits; Y; el desplazamiento; el patrón; 4 bits, el medio patrón). | ~100 por sprite |
| `obj_off` | `display` (a su comienzo), `init_tables` | Los sprites de los objetos ninguno mostrado (byte 3 = $40 en cada uno de los 2 × 11; `ds_obj` pone los dibujados). | 900 / 900 |
| `deco_add` | `dl_deco` (la primera fila de una decoración) | Los 6 sprites de la siguiente decoración, por turnos (`deco_next`, `DECO_MAX` = 6): su fila superior en Layer 2 (scroll + RIVER_TOP − filas, `deco_row`), el ancla (X = 8 × su byte − 40, 9 bits; banco de paleta `DECO_BANK` 7; su primer patrón; ancla de un compuesto, ancho doble) y 5 relativos a ella (32 puntos a la derecha, 16 filas abajo: desplazamientos X, Y; sus patrones de `deco_pic` según el ancho, ninguno: oculto); luego `deco_frame` para su Y. HL y BC se conservan. | |
| `deco_frame` | `build_sprites`, `deco_add` | Por cada decoración mostrada (`DECO_Y`, desenrollado): la Y del ancla = su fila superior − `show_scroll`; pasado el final del río (Y ≥ 200) el ancla oculta (y con ella los seis); su segunda fila bajo el río oculta (ninguna línea de un sprite pasa de `OBJ_LAST`, donde la ventana de recorte de los sprites pasa a ser la del panel). | 400 / 400 |
| `deco_clear` | `init_tables`, `finish_reset` | Ninguna decoración: los 36 sprites ocultos, `deco_next` 0. | |
| `build_copper` | `build_sprites` | Solo cuando cambió el estándar (`cp_built` 0, `tv_setup`) o los colores se apagaron o encendieron (`colour_bank` 0 o no, contra `cp_bank_on`): las entradas de la orilla restauradas tras el gris del panel (`CP_RESTORE`: sus colores, negro mientras los colores están apagados), luego `copper_start` y la parte del panel (`copper_panel`) en la lista, el WAIT final. `cp_full` = 1. En bank_colours.asm. | 100 / 100 |
| `apply` | tras `wait_frame` | El desplazamiento de Layer 2 (NR $17), la lista de sprites desde el sprite 0 entera (puerto $57: 315 bytes, dos OTIR), los colores del borde y del agua de las decoraciones (banco 7 de la paleta de sprites: negros mientras las filas del río están ocultas), los colores del proyectil, el tanque y el avión (paleta de sprites), los colores 0, 2, 3 de Layer 2, su ventana de recorte (mientras Layer 2 se borra tras un reset, desde su segundo fotograma: solo las filas del panel, `l2_hidden`; `l2_clip_y2` la última fila de la ventana de `tv_setup`), `panel_frame`, el Copper: parado, la lista entera enviada si `cp_full`, si no solo el byte del desplazamiento X de la línea que se desplaza, reiniciado (modo %11). La pantalla apagada tras mucho tiempo sin actividad (IDLE_TIME). No está en los números de arriba. | — |
| `panel_frame` | `apply` | El panel: solo las posiciones que `panel_put` ha enumerado (`pf_dirty`; todas tras la copia de `start_attract` y `tv_setup`), cada una desde `.cells` (la celda de su mitad izquierda; el primer carácter de la fila solo su mitad derecha), 2 celdas del tile 2·código + mitad y los bits del color como desplazamiento de paleta. El rótulo desplazable (mitad h en 8h − X0, X0 = 16·TEXT_LO + 38 − 2·FINE_SCROLL): un anillo en la fila de mapa 26 (mitad h en la columna h mod 40; solo se escriben las mitades nuevas desde el último fotograma, `.ring_write`; las 40 tras un salto), el desplazamiento X X0 mod 320 (9 bits: `CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); la ventana de recorte del tilemap S = X0 & 7 puntos más corta por la derecha (la columna que da la vuelta); el sprite 70 (patrón 20, desplazamiento de paleta 6) en X 320 − S con la mitad h0 + 40 (sus 64 bytes escritos cuando cambia: `.spr_pattern`). Los sprites de la aguja y del logo. | ~1 700 el rótulo desplazable, ~200 el panel, ~1 400 aguja y logo |

Datos: `copper_start` (índice 1 de la paleta del Layer 2, un NOP donde estaba NR $4A (el color de T), scroll Y y X del tilemap 0: sus líneas las de la pantalla, nada en las filas fuera del panel), `copper_panel_ntsc`/`_pal` (en la página 7, copper_panels.asm: `tv_setup` copia una en `copper_panel` a través del slot 2; la misma disposición, así que los desplazamientos valen para ambas: línea 200: el scroll Y del tilemap para la primera fila del panel (`CP_PANEL_Y`, puesto por `tv_setup`), los colores 0–10 del Layer 2 negros (`CP_COLOURS`: también las entradas de la orilla, ya que las filas bajo el panel muestran líneas viejas del río) y la ventana de los sprites desde la línea 215 hacia abajo (`OBJ_LAST` + 1, bajo las filas de cualquier objeto; la aguja y el logo más abajo); 201: gris (`COPPER_GREY`, puesto por `tv_setup`); el scroll Y del tilemap por fila del panel; línea 230 (240 PAL): los colores 0–10 de vuelta (`CP_RESTORE`: los de la orilla por `build_copper`, los del borde y el agua por `apply`, `CP_EDGE_BACK`); scroll Y y X del texto desplazable (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); en `wait_line`: la ventana de los sprites otra vez la del río). `apply` envía los bytes del borde al scroll X (`.cp_send`) cuando la lista no se envía entera.

## panel.asm (página 6): los caracteres del panel

| rutina | llamada | qué y cómo |
|---|---|---|
| `panel_put`, `panel_put_de` | quien escribe en el panel | Un carácter en el panel en HL (DE): nada si ya está ahí; si no, se escribe y su posición se apunta en `pf_dirty` (60 o más: todas). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, el fin de partida | B bytes BCD en HL como dígitos en DE, '0' = C, ceros a la izquierda en blanco; nada en modo de demostración. Para cada lugar (puntuación, récord o puntuación del otro, puentes, puentes del otro) guarda la base de los dígitos y los bytes impresos (`pb_cache`) y vuelve enseguida cuando son iguales. |
| `show_lives` | `prepare` y otros | Los símbolos de las vidas; nada cuando su número es el impreso la última vez (`sl_last`). |
| `pb_forget` | `start_attract` | Se olvidan los últimos números impresos (todo se vuelve a imprimir). |

Los lugares que se solapan olvidan los de los otros: las vidas y los puentes del otro jugador,
el texto de fin de partida en el lugar de las vidas.

## sound.asm: el controlador de sonido y las muestras de POKEY

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: el controlador del original: canal 1 el pitido de salida, sonidos de evento, el pitido de combustible bajo o el motor; 2 una explosión o el misil; 3 el disparo o una vida extra; 4 el proyectil del tanque. Escribe AUDF/AUDC de POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | Los DAC encendidos (NR $08), el anillo y los canales en silencio, `sound_init7` (página 7: el AY, las tablas de POKEY, el DMA programado), luego el DMA habilitado ($87) una vez remapeada la página 12. | |
| `pokey_frame` | `main_frame` | `ay_frame` (los tonos puros al AY; los cuatro allí: el anillo silenciado una vez, `snd_idle`, y listo), luego cuántas muestras: las líneas que quedan antes de `wait_line` (NR $1E/$1F), dónde está el DMA (su dirección releída), hasta `SND_LEAD` (760) por delante, al menos `SND_MIN_LEAD` (200), como máximo `SND_CAP` (700). Luego: `snd_fill` (el tramo a 0), cada canal que no está en el AY: volumen × la ganancia del fotograma (`snd_gain_set`: 8, o 7–4 cuando los volúmenes suman más de 31, `mul d,e`) como nivel constante (solo volumen, o AUDF ≤ 4: la mitad) o `pk_channel` (sus conmutaciones como + y − en el anillo), luego `snd_sum` (la suma acumulada da los niveles). Páginas 14–15 en $0000 mientras tanto (el contador de 17 bits). | 2 400 / 2 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 por paso de volumen, o el mayor que mantiene los niveles en 255 o menos cuando los volúmenes de los canales en el DAC suman más de 31 (7 hasta 36, 6 hasta 42, 5 hasta 51, si no 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE bytes de A desde HL en el anillo (dos tramos al dar la vuelta), cada uno con PUSH desde su final hacia abajo (SP guardado). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | La suma acumulada sobre DE muestras: `add a,(hl) / ld (hl),a / inc l`, desenrollada 8 veces, con entrada en el punto adecuado para el resto (`jp` automodificado), página a página en el anillo. ~8 400 ciclos para ~270 muestras: unos 31 por muestra. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM para el tono de un ruido (no `random_read`, que cuentan las verificaciones). | |

El anillo: 1024 bytes en $7C00 (página 12), alineados a 1K, enviados al puerto $DF por el zxnDMA
en modo ráfaga con preescalador 55 (15 909 Hz), reiniciado al final. Niveles 0–240.

## sound_pulses.asm, sound_handlers.asm: las conmutaciones de un canal

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, por canal con AUDF ≥ 5 | Prepara: los valores parciales del volumen (× 0–3 de 4, para una conmutación dentro de una muestra), los pasos del periodo para los contadores de 4 y 5 bits (`snd_mod15/31`), el periodo como muestras y ciclos × 64 insertado en los bucles; el primer pulso (`CH_D`, `CH_F`); K = pulsos en este fotograma (una división de 12 bits, desenrollada: los ticks están por debajo de 4 × SND_CAP < 4096); luego el bucle de su tipo. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Un tono: la salida conmuta en cada pulso. | |
| `pk_noise` | `pk_channel` | Ruido: el siguiente bit del contador de 17 bits en cada pulso (los bits en fila, mapeados en $0000); sus conmutaciones al inicio de la muestra (+ o − el volumen, sin repartir entre dos muestras). | 4 600 / 12 900 |
| `pk_g4` | `pk_channel` | El contador de 4 bits filtrado por el de 5 bits (AUDC 010: el misil del helicóptero): ambos contadores como un solo número m (`g4_crt`: m = b + 31 ((e − b) mod 15)), un pulso m + s, `g4_tab` para cada m ($FF no pasa, si no el bit); los contadores recuperados de m al final. Conmutaciones al inicio de la muestra. | 0 / 1 400 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Los demás tipos mediante manejadores. | |
| `pk_on`, `pk_off`, `pk_part*` | los bucles | La conmutación de un tono o del resto en un pulso: la muestra recibe el cambio menos la parte anterior a la conmutación, la muestra siguiente esa parte (sin zumbido de muestras enteras; el ruido y el misil conmutan en cambio al inicio de la muestra). | |
| `pk_done` | los bucles | El resto de los ticks del fotograma en `CH_D`, `CH_F`, la salida guardada. | |

## sound_ay.asm (página 7), sound_ay_run.asm (página 13): los tonos puros en el AY

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound encendido, el primer AY en mono, solo tonos, en silencio. | |
| `sound_init7` | `sound_init` | `ay_init`, las tablas de POKEY en la página 1, `snd_mod15/31`, el DMA programado (no habilitado). | |
| `poly_make` | `start` | El contador de 17 bits de POKEY en los ticks a las páginas 14–15 (16K, en $0000): por su recurrencia q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 bits a la vez de los 3 bytes anteriores, valores iniciales $CF, $37, $33 (como la General Sound del TS-Conf); no se guarda en el .nex. | |
| `ay_frame` | `pokey_frame` | Para cada canal de POKEY con un tono puro (AUDC 101x o 111x, no solo volumen, volumen ≠ 0): su propio canal AY (`ay_slot`: 1 la A del segundo AY, 2 la A del tercero, 3 la B del primero, 4 la C del primero), el periodo N = (AUDF + 1) × 3,454 (PAL) / 3,422 (NTSC) mediante `mul d,e`, el volumen mediante `ay_vol`, el bit de tono del mezclador; `ay_mask` le dice a `pokey_frame` que los salte. Los registros de este fotograma en `ay_q` (3 fotogramas × 33: los 0–10 de los tres chips, por turno vía `ay_qi`), y salen los de 2 fotogramas antes. | 2 200 / 2 800 |
| `ay_out` | `ay_frame`, `ay_init`, `ay_quiet` | Los registros 0–10 de los tres AY desde HL (el primero queda seleccionado, B = $FF). | 3 400 / 3 400 |
| `ay_quiet` | `pokey_frame` (sonido apagado), `ay_init` | Todo en silencio (volúmenes 0, mezclador $3F). | |

`sound_ay_run.asm` está en la página 13 ($4000), no en la 7, para que `pokey_frame` nunca mapee la página
7 sobre el anillo (ver NOTES: el chasquido).

## panel_init.asm (página 7, al arrancar)

| rutina | llamada | qué y cómo |
|---|---|---|
| `panel_init` | `start` (página 7 en $6000) | Los juegos de caracteres del Atari construidos donde los construye el juego (fuente del sistema de `font.inc`, los símbolos del cartucho), cada carácter como dos tiles (tiles 0–127 los del panel, 128–255 los del rótulo desplazable) en las páginas 10–11, la paleta y los registros del tilemap (NR $6B/$6C/$6E/$6F, recorte), los patrones de los sprites de la aguja y del logo, `edge_lo`/`edge_hi` (el primer y el último punto encendido de cada byte, para la prueba del borde); `edge2_lo`/`edge2_hi`: lo mismo, duplicado (los puntos de un sprite de tamaño 1, para `dh_pf`). |
| `pl_pics` | `panel_init`, antes de `obj_pics` (página 7) | Los 10 fotogramas del avión (14 filas), los 8 del tanque (11 filas) y los 7 del proyectil (16 filas) desde sus tablas de punteros en la ROM, como `prepare` los copia a la memoria de player-missile: un patrón de 4 bits cada uno (un punto: 2 píxeles de valor 1), compartido por los fotogramas con una misma dirección, ninguno para uno totalmente vacío ($FF); la bala (8 filas de un punto) y el misil del helicóptero (una fila de 4 puntos). Patrones desde 0 (20 en total). |
| `obj_pics` | `panel_init` (página 7) | Las imágenes de los objetos: para los tipos 7–15 las clases que pueden tener (la suya, las de `ROM_NEXT_KIND` por debajo de $0C, las de la explosión desde 2 y 3), cada una también reflejada, height + 1 filas; 58 imágenes como patrones de 4 bits desde 24 (un patrón cada 16 filas), el valor de un punto el lugar del color de su fila en el banco de paleta 14 (tipos 12, 15) o 15 (los demás); `obj_lookup` (`obj_head`/`obj_e`) guarda cada imagen una vez; `obj_pic` (2 páginas: derecha, reflejada; clase × 16 + tipo) el patrón con su banco en el bit 7, para `ds_obj`. |
| `deco_pics` | `panel_init`, tras `obj_pics` | Las imágenes de las decoraciones para cada ancho (3, 4, 5, 6, 8, 10 bytes): su mapa de bits como hasta 3 × 2 sprites (16 puntos = 4 bytes a lo ancho, a doble ancho; 16 filas abajo), la primera fila del mapa de bits la más baja; el valor de un punto: la orilla transparente (0), negro 1, el borde 2, el agua 3 (banco de paleta 7; 1 negro aquí, 2 y 3 por `apply`); 18 patrones tras los de los objetos, `deco_pic` (6 × ancho + 3 × fila + columna, $FF ninguno). |

## load_rom.asm (página 7)

| rutina | llamada | qué y cómo |
|---|---|---|
| `load_rom` | `start` (no en las compilaciones de prueba) | Abre River_Raid.rom en la carpeta del programa mediante esxDOS (F_OPEN, F_READ, F_CLOSE; con el nombre corto donde no se ven los nombres largos) y lee sus 8192 bytes en $A000 (página 5). Sin él: `lr_msg` (un mensaje en el centro de la pantalla ULA, con la fuente y los colores del Atari) hasta pulsar una tecla, luego otra vez. Bajo NextZXOS primero se vuelven a montar las tarjetas (IDE_MOUNT mediante M_P3DOS, como REMOUNT: lo que había leído antes de la tarjeta no se guarda), de vuelta a la unidad y la carpeta del programa (M_GETSETDRV, F_GETCWD, F_CHDIR). Comprobado solo en un Next real. |

## Includes

- `vars.inc`: las direcciones de RAM del Atari de las variables del juego (los nombres del original).
- `palette.inc`: la paleta del Atari como colores del Next (hecha por `tools/mkpalette`).
- `random.inc`: las columnas del paso de RANDOM (`tools/mkrandom`).
- `font.inc`: la fuente del sistema (`tools/mkfont`, la de AltirraOS, con su nota).
- `poly.inc`: las secuencias de 4 y 5 bits de POKEY (`tools/mkpoly`); la de 17 bits la hace el programa al arrancar (`poly_make`).

## Lo que conviene saber antes de cambiar el código

- **El código automodificable** es habitual en los bucles calientes: valores inmediatos y destinos de salto insertados (`.bx1/.be1/.bx2/.be2/.ex1/.ex2/.s1/.s2` de `ds_edge_test`; `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test` de `dh_pf`; `.jp` de `snd_sum`; `.pf/.pq` de los `pk_*`). Una variante se comprueba byte a byte (un `add a,a` que se quedó una vez duplicó el sonido).
- **Puntos de entrada desenrollados**: `snd_sum` salta al medio de un bloque `rept` para el resto.
- **El slot 2** es una ventana de trabajo: una rutina que necesita una página ahí la mapea y no la restaura; el siguiente usuario mapea la suya. **El slot 3** debe seguir siendo la página 12 mientras suena el sonido.
- **Las tablas están alineadas a página** para que `ld h,high table / ld l,index` sea la búsqueda: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, la paleta.
- **Las comprobaciones**: tras cualquier cambio, `nxcheck` compara en cada fotograma con el
  port en C++ el estado, cada línea del río en Layer 2 con las orillas de la línea del port, el
  color de la orilla por línea, la lista y la memoria del Copper y la imagen entera de cada
  fotograma. La serie completa lleva ~25 minutos en 2 núcleos (HANDOFF.es.md, *Método*). Un
  ensamblado fallido deja las páginas viejas: mirad primero la salida de la compilación.
- **Medir**: `NXHISTALL=archivo` (todos los fotogramas) o `NXHIST=archivo` (un fotograma) y `src/next/tools/prof.py`; `NXSLOW=T` lista los fotogramas de más de T ciclos. `NXHISTAPPLY=archivo` hace lo mismo para `apply` (desde el final de `wait_frame`) e imprime su media y su máximo; `src/next/tools/prof_local.py build/test.sym archivo fotogramas [rutina…]` reparte el tiempo también por etiquetas locales (`ds_edge_test.row`, `panel_frame.mod`, …). Los fotogramas más pesados: `-stress` con `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 por fotograma, no está en las tablas de arriba): la lista de sprites
  ~6 600 (315 bytes: los 63 sprites en cada fotograma), la línea que se desplaza ~1 700, la
  aguja y el logo ~1 400, el panel ~200 (solo lo que cambió), la lista del Copper ~1 400.
- **Una reescritura** se comprueba más rápido con una compilación de prueba que en cada fotograma ejecuta la forma nueva junto a la vieja y cuenta dónde difieren (hecho para las filas de las colisiones, la colocación, los cursores), y luego se borra la vieja.
