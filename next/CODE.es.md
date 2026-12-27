# El código fuente en ensamblador del port para ZX Spectrum Next, archivo por archivo

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | Español | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Para programadores de Z80: el código propio del ZX Spectrum Next en `src/next/` (la memoria, el fotograma, el arranque, el Layer 2, los sprites y el Copper, la preparación del panel, el AY y el DAC, la carga del cartucho), y las cifras medidas en el Next para todo. El código que comparten los dos ports está en [../CODE.es.md](../CODE.es.md), el propio de TS-Conf en [../tsconf/CODE.es.md](../tsconf/CODE.es.md). El hardware propio del Next tal como lo usa este código: instrucciones Z80N (`nextreg`, `mul`), slots de 8K, Layer 2 guardado por columnas, el Copper, el tilemap, sprites con escala, el zxnDMA y el DAC, tres AY, 50 y 60 Hz.

## Las cifras

Los tiempos son ticks del núcleo del Next a 28 MHz por fotograma, de media, del histograma de
nxcheck (`NXHISTALL=archivo`, luego `python3 src/next/tools/prof.py build/test.sym archivo 60`, dividido
por los fotogramas), en la compilación de la comprobación (el código del juego: no hay memoria
de pantalla en ninguna). Dos partidas:

- **A**: PAL, bot 1, 3 000 fotogramas desde el principio (la partida temprana de siempre): ~65 100 por fotograma de media, ~159 200 como máximo;
- **B**: `-stress` desde el puente 80, PAL, 6 000 fotogramas (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: todos los slots ocupados, velocidad máxima, disparando siempre): ~97 200 de media, ~158 800 como máximo (NTSC ~93 900 / ~157 000; a 14 MHz PAL ~79 800 / ~141 500 de ~283 500, NTSC ~77 100 / ~139 900 de ~240 000, ninguno tarde).

Un fotograma tiene ~567 000 ticks en PAL y ~481 000 en NTSC (la mitad a 14 MHz). El trabajo de un fotograma va desde el inicio de `apply` (tras `wait_frame`) hasta `frame_done`: todo menos la espera. `apply` (y con él `panel_frame`) es ~13 900 de él (`NXHISTAPPLY`), la mitad la lista de sprites (315 bytes); el histograma de abajo empieza después. El tiempo de una rutina son solo sus propias instrucciones: las rutinas que llama se cuentan con sus propios nombres.

Por partes (A / B):

| parte | A | B |
|---|---|---|
| la visualización: colocación de los objetos y colisiones (`display_simple`, `display_objs`, `display_hits`) | 16 000 | 32 000 |
| sonido (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 21 000 | 31 500 |
| líneas nuevas del río (`river_gen`, `render_line`, `rl_row`) | 7 700 | 17 700 |
| sprites y la lista del Copper (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| la lógica del juego y el resto (`prepare`, `main_loop`, `move_objects`, `random_step`, la impresión del panel, …) | 10 200 | 10 700 |

Las rutinas más costosas (A / B):

| rutina | A | B | archivo |
|---|---|---|---|
| `pk_noise` | 3 900 | 10 800 | sound_pulses |
| `rl_row` | 4 800 | 10 600 | render |
| `display` (código propio) | 4 200 | 8 100 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_obj` | 3 200 | 7 200 | display_objs |
| `ds_edge_test` | 2 000 | 6 300 | display_simple |
| `dh_pf` | 2 300 | 4 900 | dh_pf |
| `move_objects` | 1 200 | 2 300 | game |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `scroll_objects` | 400 | 1 000 | river_gen |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `ay_out` | 1 200 | 1 200 | sound_ay_run |
| `pk_g4` | 0 | 1 200 (~11 000 en un fotograma cuando suena el misil) | sound_pulses |
| `render_line` (código propio) | 700 | 1 600 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 600 | ay_tones |
| `deco_frame` | 400 | 400 | sprites |

El fotograma más pesado de B (~165 000, antes de los últimos cambios en el display y los objetos): el sonido ~43 000 (el ruido y el misil en el DAC: `pk_noise` ~10 600, `pk_g4` ~11 400), las líneas nuevas del río ~35 000 (`rl_cols` ~25 600), la colocación y las pruebas del borde (`display`, `ds_obj`, `ds_edge_test`) ~36 000, las colisiones (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~14 000. Eso era cuando `rl_cols` llenaba toda la fila con el color de la orilla y luego el agua encima; ahora la fila se escribe en una sola pasada (`rl_row`), en B ~10 600 de media (eran ~28 000).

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
| 6 | $C000–$DFFF | 6: código; $DE00–$DFFF los huecos de la fila por reloj (`rl_slo`, render.asm) | — |
| 7 | $E000–$FFFF | 1: variables, tablas (entre ellas los huecos de la orilla `bg_*`), la pila (desde $0000 hacia abajo hasta por encima de $FF00) | — |

La página 4 acaba en ~$9A2C (de $A000), la página 6 en ~$DAF4 (de $DE00), la página 7 en ~$6DF5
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
3. `wait_frame`: consulta la línea de vídeo activa (NR $1E/$1F) hasta `wait_line` (208 NTSC, 220 PAL), debajo del rótulo desplazable, donde en pantalla no cambia nada.
4. `apply`: todo lo construido se activa a la vez (desplazamiento y colores del Layer 2, los atributos de los sprites, los tiles del panel, la lista del Copper).
5. `pokey_frame` (página 13 en $4000), justo después de `apply` (como en TS-Conf): las muestras del fotograma ahora mostrado en el anillo del DAC y sus tonos al AY (a 3,5 MHz en su lugar todo el sonido en el primer AY).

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

## render.asm: una línea en el Layer 2

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Primero `line_bank`. Los relojes de color 20–179 (`WINDOW_FIRST`) de la línea en la fila A de Layer 2, según sus números, en una sola pasada (`rl_row`): donde empieza cada tramo, el hueco de su reloj se vuelve `ld a,r` de su color (B el de la orilla: su entrada, `rl_sub`, en una línea que parpadea, `bg_s2` = 224, el del borde; C el del borde, 2; D el del agua, 3; E el de la orilla tras el primer hueco, en una isla pequeña el del borde), la dirección de `rl_slo` por reloj (antes de la fila: su inicio; después: su final); tras la pasada los huecos vuelven a ser nop (sus direcciones en la pila). Los tramos: la orilla hasta 4 relojes antes del primer hueco del agua, el borde 4 relojes, el agua, el borde 4 relojes; con un segundo hueco lo mismo otra vez, la isla en medio; la orilla hasta el final de la fila. Las decoraciones son sprites (sprites.asm). En la página 6. | 700 / 1 600 |
| `rl_row` | `render_line` | Toda la fila, color A: por cada página de 8K de Layer 2 (`nextreg $52`, `ld h,$40`) 16 relojes, cada uno con su hueco (`nop` o `ld a,r`) y sus 2 columnas hacia abajo (`ld (hl),a`, `inc h` dos veces: Layer 2 se guarda por columnas, byte x·256 + y). 26 ciclos del procesador por reloj. | 4 800 / 10 600 |
| `line_bank` | `render_line` | Como el de TS-Conf (tsconf/CODE.es.md): `lineBankColour` del port en C++, calculado solo cuando puede cambiar, junto a un puente (`road_row`, llevado por `place_object`, `restore_checkpoint` y `scroll_objects`); un color nuevo pone `rl_sub`, su entrada: 1, luego 4–10. En bank_colours.asm (página 6). | 50 (tras un puente: 30) |
| `bank_init` | `start` (página 7, tras `panel_init`) | Los colores de la orilla, cada uno una vez: $D2, $D6, los de las 20 filas de la carretera (`bank_cols`, `bank_n`, como mucho 8), las entradas 1, luego 4–10 de Layer 2 (`bank_set`). | una vez |
| `bank_set` | `bank_init`, `apply` | Las entradas de la orilla del Layer 2: sus colores (E = 1) o negro (E = 0, los colores apagados: `apply`, cuando cambia `show_bank`, `ap_bank_on`). | |

## display_objs.asm

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `ds_obj` | `display`, por objeto con filas | Los dos sprites del objeto, escritos enteros en el sitio de su slot (`spr_obj` + 10 × slot): su imagen de `obj_pic` (por clase, tipo y reflejo: página + reflejado, clase × 16 + tipo; ninguna: `ob_miss`, compilaciones de prueba, no se dibuja), X = 2·(x − 52) con el banco y el bit 8 de X, la escala (ancho doble o cuádruple), las 16 primeras filas desde su primera línea, las 16 siguientes (patrón + 1) cuando el tipo tiene más de 16 filas, si no oculto (byte 3 = $40); un sprite cuya primera fila está bajo el río, oculto. Un objeto cuya primera línea está en la línea 28 o por encima (sobre el borde superior del río) se sube k = start − y filas, así que sus sprites son toda su forma y la ventana de recorte de los sprites la corta. Al final de la página 4. | 3 200 / 7 300 |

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
| `pf_colours` | `panel_frame` | PF0-PF2 del panel en este fotograma (`panel_colours`, src/panel_colours.asm): PF0 $1E, PF1 $8E (el gris del panel $06 para el del jugador mientras parpadea), PF2 $1E ($8E para el jugador 2 marcado), en la paleta del tilemap (offsets 0-2, píxel 1); luego de nuevo elegida la paleta de Layer 2. | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | La paleta `pal_sel` (bit 0 colores NTSC, bit 1 modelo atari800) de `pal_tables` (la página 16 mientras tanto en $4000) a `palette`; luego los 128-255 de los sprites, los bancos de los objetos (`op_bankn`, `op_bankc`), los sprites del panel, el PF3 de los tiles y el rótulo deslizante, el gris del Copper (`cp_built` 0) y `bank_set`. En bank_colours.asm. | una vez |

Datos: `copper_start` (índice 1 de la paleta del Layer 2, un NOP donde estaba NR $4A (el color de T), scroll Y y X del tilemap 0: sus líneas las de la pantalla, nada en las filas fuera del panel), `copper_panel_ntsc`/`_pal` (en la página 7, copper_panels.asm: `tv_setup` copia una en `copper_panel` a través del slot 2; la misma disposición, así que los desplazamientos valen para ambas: línea 200: el scroll Y del tilemap para la primera fila del panel (`CP_PANEL_Y`, puesto por `tv_setup`), los colores 0–10 del Layer 2 negros (`CP_COLOURS`: también las entradas de la orilla, ya que las filas bajo el panel muestran líneas viejas del río) y la ventana de los sprites desde la línea 215 hacia abajo (`OBJ_LAST` + 1, bajo las filas de cualquier objeto; la aguja y el logo más abajo); 201: gris (`COPPER_GREY`, puesto por `tv_setup`); el scroll Y del tilemap por fila del panel; línea 230 (240 PAL): los colores 0–10 de vuelta (`CP_RESTORE`: los de la orilla por `build_copper`, los del borde y el agua por `apply`, `CP_EDGE_BACK`); scroll Y y X del texto desplazable (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); en `wait_line`: la ventana de los sprites otra vez la del río). `apply` envía los bytes del borde al scroll X (`.cp_send`) cuando la lista no se envía entera.

## sound_ay.asm (página 7), sound_ay_run.asm (página 13): los tonos puros en el AY

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound encendido, los AY mono, `ay_tables` (las de PAL y NTSC, en la página 13), `ay_quiet`. | |
| `sound_init7` | `sound_init` | `ay_init`, las tablas de POKEY en la página 1, `snd_mod15/31`, el DMA programado (no habilitado). | |
| `poly_make` | `start` | El contador de 17 bits de POKEY en los ticks a las páginas 14–15 (16K, en $0000): por su recurrencia q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 bits a la vez de los 3 bytes anteriores, valores iniciales $CF, $37, $33 (como la General Sound del TS-Conf); no se guarda en el .nex. | |
| `ay_frame` | `pokey_frame` | `src/ay_tones.asm` ([../CODE.es.md](../CODE.es.md)): el canal 1 de POKEY el A del segundo AY, 2 el A del tercero, 3 el B del primero, 4 el C del primero; `ay_mask` le dice a `pokey_frame` que los salte; enviados enseguida (`ay_done`: `ay_out`). | 600 / 600 |
| `ay_out` | `ay_frame` | Los 15 registros que usan los cuatro canales, desde `ay_regs`: del primer AY 2–5, 7, 9, 10, del segundo y del tercero 0, 1, 7, 8 (el primero queda seleccionado). | 1 200 / 1 200 |
| `ay_quiet` | `pokey_frame` (sonido apagado), `ay_init` | `ay_regs` a cero, los mezcladores $3F, `ay_off` (los tres chips en silencio). | |
| `pn_frame`, `pn_leave` | `pokey_frame` a 3,5 MHz (`cpu_down` 3) | Todo el sonido en el primer AY, sin muestras: `src/ay_one.asm` y `src/sound_ay_noise.asm` en el módulo `pn` (página 13; [../CODE.es.md](../CODE.es.md)); a la entrada el anillo callado, `ay_off`, el periodo del ruido 31, `pn.ay_resend`; a la salida (`pn_leave`) `ay_off`. | |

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

## Lo que conviene saber antes de cambiar el código

- **El slot 2** es una ventana de trabajo: una rutina que necesita una página ahí la mapea y no la restaura; el siguiente usuario mapea la suya. **El slot 3** debe seguir siendo la página 12 mientras suena el sonido.
- **Medir**: `NXHISTALL=archivo` (todos los fotogramas) o `NXHIST=archivo` (un fotograma) y `src/next/tools/prof.py`; `NXSLOW=T` lista los fotogramas de más de T ciclos. `NXHISTAPPLY=archivo` hace lo mismo para `apply` (desde el final de `wait_frame`) e imprime su media y su máximo; `src/next/tools/prof_local.py build/test.sym archivo fotogramas [rutina…]` reparte el tiempo también por etiquetas locales (`ds_edge_test.row`, `panel_frame.mod`, …). Los fotogramas más pesados: `-stress` con `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 por fotograma, no está en las tablas de arriba): la lista de sprites
