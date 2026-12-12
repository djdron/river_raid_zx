# El código fuente en ensamblador del port para el Pentagon, archivo por archivo

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | Español | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Para programadores de Z80 que quieran leer el código del port para el Pentagon o hacerlo más
rápido. El juego en sí (su lógica, el generador del río, la colocación de los objetos y las
colisiones, el driver de sonido, el sonido en el AY) es el código que todos los ports comparten en
`src/`; [../CODE.es.md](../CODE.es.md) describe esas rutinas, y este documento solo dice lo que
aquí cambia. Lo propio del Pentagon, en `src/pentagon/` (la imagen detrás del haz, el código de
las líneas del río, el color, los sprites, el panel, el arranque desde un disco TR-DOS), se
describe aquí rutina por rutina, con su coste. El resumen está en [README.es.md](README.es.md), el
porqué en [NOTES.es.md](NOTES.es.md).

## El Pentagon junto al Next y TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 a 3,5 MHz, 71 680 ciclos por fotograma, sin ralentización |
| El fotograma | un fotograma de juego por fotograma, la imagen activa enseguida (`apply`) | 2 fotogramas de juego por imagen: HALT, trabajo, la imagen detrás del haz con las interrupciones apagadas (`main_frame`) |
| Memoria | ventanas de 8K o 16K en cualquier sitio | $4000 banco 5 y $8000 banco 2 fijos; solo cambia $C000 (`BANK n`: el valor de $7FFD escrito en el sitio) |
| El río | una capa de color desplazada por hardware, una línea nueva escrita en su línea | la pantalla del Spectrum: cada línea convertida una vez en código que escribe sus 30 bytes (banco 3); una imagen ejecuta 160 |
| El color de la orilla por líneas | una entrada de paleta por color | atributos, una línea cada 8 líneas, convertida en código como las líneas (en color; C: blanco y negro) |
| Sprites | sprites por hardware | puestos sobre el río con OR / XOR / máscara, sus imágenes ensanchadas y desplazadas al arrancar (bancos 7, 6, 4) |
| El panel | tilemap / capa de tiles 1, texto desplazable, logo | 3 líneas de caracteres en las líneas de pantalla 160-191, escritas al cambiar; sin texto desplazable ni logo |
| Sonido | POKEY emulado (DAC, General Sound, Covox), los tonos en el AY | todo en un AY: los tonos, los ruidos a través de un tono grave (`src/ay_one.asm`, `src/sound_ay_noise.asm`) |
| Cartucho | esxDOS / tarjeta SD | TR-DOS: RIVERRAI.D en la unidad A o B |
| Herramientas | `nxcheck`, `tscheck` | `pncheck` (el núcleo Pentagon de Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/cycles.py`, `tools/beam.py` |

## Las cifras

Ciclos a 3,5 MHz; una imagen tiene 2 fotogramas, 143 360 ciclos. `the work` de `pncheck` son los
ciclos de un fotograma fuera de HALT: ~52 300 en el modo de demostración, ~54 700 con el jugador
inventado desde el puente 80, ~54 700 con `-stress` desde el puente 80 (en color). Las imágenes
lentas (3 fotogramas) del jugador inventado desde el puente 5, sin poder estrellarse, en color
(`PNOVER=file`, luego `tools/over.py file build/test.sym`): ~145 400 ciclos por imagen.

| rutina | ciclos | archivo |
|---|---|---|
| el código de las líneas (las líneas del río) | 39 100 | (banco 3) |
| `spr_draw` | 16 500 | spr_draw |
| `display` | 10 700 | display_simple (común) |
| `dh_pf` | 5 100 | dh_pf (común) |
| `cq_body` | 4 800 | render_late |
| los bloques entre las líneas (`pp_rows`) | 4 000 | (banco 5) |
| `move_objects` | 3 500 | game (común) |
| `sp_set` | 3 200 | sprites |
| `cq_bank` | 3 000 | render_late |
| la espera antes de una imagen (`main_frame`) | 2 200 | river_raid |
| `dh_lists` | 2 200 | display_hits (común) |
| `draw_line` | 2 100 | river_gen (común) |
| `ds_obj` | 2 100 | sprites |
| `at_build` | 1 900 | colour_a |
| `rl_make` | 1 800 | render |
| `cq_make` | 1 800 | render_late |
| `scroll_objects` | 1 700 | game (común) |
| `ds_edge_test` | 1 600 | display_simple (común) |
| `sound_driver` | 1 500 | sound (común) |
| `dh_obj` | 1 400 | display_hits (común) |
| `dk_putb` | 1 200 | render |
| `cl_line` | 1 200 | render |

(`over.py` nombra una rutina por la etiqueta global más cercana por debajo de la dirección; el
código del banco 3 es «the lines' code», el de los bloques «(pic_draw blocks)». El código tardío
está donde estaba el del arranque: `symmap.py` deja fuera ahí las etiquetas del arranque (salvo
las de render_late.asm) y llama datos a las zonas de las imágenes. El trabajo del arranque cuenta
en la primera imagen: déjela fuera.) `PNCYC=file` escribe los fotogramas, el trabajo y la espera
de cada ciclo, y `tools/cycles.py old new` compara dos versiones ciclo a ciclo en la misma
partida: los ciclos lentos, su trabajo, cuánto ahorró cada cambio.

## La memoria mientras corre el código

| dirección | banco | qué |
|---|---|---|
| $4000-$5AFF | 5 | la pantalla A |
| $5B00-$5C00 | 5 | la tabla IM 2 (257 bytes $5C), el JP de la interrupción en $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`, `rl_mask` (en la página de `rl_buf`), `rl_buf`, variables, `ay_regs`, `ay_fpal`, `pl_trim`, `spr_tab` (en $5E00), `bl_tab` |
| $5F00-$5FFF | 5 | la pila |
| $6000-$7FFF | 5 | la RAM del Atari ($0000-$1FFF); en sus huecos `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), `ov_exp4` ($0600), las tablas de colisión (HT, $0A00, $1000-$1FFF), `pp_rows` ($0B00-$0FFF) |
| $8000-$91C6 | 2 | el programa: fotograma, imagen, líneas, variables; `ov_exp2` |
| $91C7-$959F | 2 | el código tardío (`render_late.asm`, copiado del banco 4 al final del arranque) |
| $91C7-$9B91 | 2 | código y tablas del arranque (hasta que el código tardío se pone encima) |
| $9E00-$9FFF | 2 | `sd_rlo`, `sd_rhi`: el primer byte de cada línea de la pantalla |
| $A000-$A32E | 2 | `spr_draw`, luego el código del color (`colour_a.asm`) y `at_rows` hasta $A4FF |
| $A500-$A7FF | 2 | `sx_dot` (el punto de un reloj), `ay_noise` ($A600), `dk_tab` ($A700) |
| $A800-$B3FF | 2 | `cq_road`: los trozos de orilla según el tono de la orilla (antes, tablas del arranque) |
| $B400-$B48C | 2 | las variables del color y su pila, `ay_shown` |
| $B48D-$BFFF | 2 | los datos del cartucho |
| $C000-$FCD2 | 0 | el juego (hasta $E989), las tablas de las líneas (`eg_*`, debajo al arrancar la fuente del sistema, `bg_*`, `edge_*`, ...), variables, `pn_font` |
| $C000-$FEFF | 3 | el código de las líneas del río (el anillo, hasta $F4FF), el código de las líneas de color (`AT_SLOTS`, $F500) |
| $C000-$FBFF | 7 | `sm_map1/2/4`, las imágenes de los objetos `o1`, `o2`, `o4` |
| $C000-$EAEF | 6 | `pn_wfont` (los caracteres ensanchados del panel), las imágenes de los jugadores `pl`, `pl_missile` |
| $C000-$E6FF, $F000-$FB2D | 4 | los fotogramas del tanque con máscara; código puesto en su sitio al arrancar (`colour.asm`, y las imágenes de `spr_draw`, del código del color, de `ay_noise`, del código tardío) |
| $C000- | 1 | las decoraciones desplazadas (`dk_gen`) |

## El ciclo

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: el ciclo empieza con el INT; el INT solo termina el HALT (`irq`: `RET`, las
   interrupciones siguen apagadas).
2. `gf_c` del fotograma de la imagen anterior (tras el primer ciclo, `gf_due`): `vbi`,
   `pn_frame`, `ay_frame`, `step_done` (aquí las comprobaciones comparan el juego).
3. `gf_a` del fotograma siguiente (`spr_on` 0): `read_input`, `prepare`, `display`,
   `display_done`.
4. La imagen está lista (`pic_phase`): contar los sprites encendidos, esperar, `pic_draw`. La
   espera: (24 000 − 9 500 − 1 750 × número de sprites) ciclos, 2 500 más para una imagen toda
   negra, no menos de 0; 26 ciclos por paso. En el fotograma de un reinicio (`gf_busy`) los
   sprites no se cuentan.
5. `gf_b` (`main_loop`, o durante un reinicio `clear_layer2_page` y `finish_reset`) y `gf_c`.
6. El fotograma de la imagen siguiente (`spr_on` 1): `gf_a` (su `display` llena las entradas de
   los sprites, `display_done` la línea de arriba `rd_top` y las entradas de los jugadores),
   `gf_b`; `pic_start`.

## Los archivos compartidos (`src/`)

Iguales para todas las máquinas, salvo los puntos bajo `PNBUILD`:

- `river_gen.asm`: `dl_deco` llama a `pn_deco` (la línea de la decoración en la imagen de la línea).
- `spans.asm`: `spans_clear` llama a `img_clear` (el código de todas las líneas negro).
- `play.asm`: `read_input` como TS-Conf (sin CAPS + 1, CAPS + 2, el segundo Kempston, el mando
  Mega Drive), y C: color o blanco y negro (`colour_on`); su CAPS + 3 aquí no hace nada.
- `game.asm`: `tm_colour` escribe el borde (puerto $FE).
- `vars.inc`: la RAM del Atari en $6000 (`ATARI_BASE`), `TEXT_LO` trasladado allí, `SLOT_Y` y
  `SLOT_FLAGS` según `SLOT_KIND` (IY + d en `display`).
- `ay_one.asm`, `sound_ay_noise.asm`: el sonido del Pentagon, común con el de TS-Conf y del Next a
  3,5 MHz.

## river_raid.asm: el arranque, el ciclo, el INT

| rutina | desde | qué y cómo |
|---|---|---|
| `start` | RIVERRAI.C, después de `unpack` | `load_rom` (builds para disco), DI, los atributos de la pantalla A negros, el borde negro en el INT, pila, IM 2; `init_tables`, `screens_init`, `shapes_make`, `bd_make`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `dk_gen`, `cq_roads`, `tk_make`, `zz_make`, `rl_cache`, `ay_tables`, `ay_off`, `at_install`, `ay_resend`, `at_init_slots`, `at_make_rows`, `at_clear`, la semilla de RANDOM, luego `lt_install`. |
| `lt_install` | final de `start` | El código tardío (`render_late.asm`, guardado en el banco 4) sobre el código propio del arranque, luego `restart`. |
| `restart` | `lt_install`, reinicio | `tv_setup`, `img_clear`, variables, `start_attract`; sigue en `main_frame`. |
| `main_frame` | — | El ciclo de arriba. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Un fotograma de juego en tres partes (el `main_frame` del Next y TS-Conf sin sus imágenes): del principio a la visualización, el bucle principal, el resto. `gf_busy`: la vía del reinicio de este fotograma, tomada en `gf_a` y guardada para `gf_b`. |
| `irq` | INT | `RET` (`irq_copy`, lo mismo: para las comprobaciones). |
| `clear_layer2_page` | `gf_b` durante `busy` | Los dos fotogramas de imagen negra de TS-Conf, contados (`l2_clear`, `l2_wait`): `pic_start` los dibuja negros. |
| `BANK n`, `BANK_BC n`, `B4_CALL l` (macros) | en todas partes | Banco n en $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC conserva BC); B4_CALL: banco 4, llamada, de nuevo banco 0. |

## render.asm: las líneas del río, la imagen, el panel

| rutina | desde | qué y cómo | ciclos |
|---|---|---|---|
| `display_done` | `gf_a` | En el fotograma de una imagen: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | El código de cada línea `black_code`, el anillo desde el principio. | |
| `render_line` | `push_line` | `rl_make` (banco 0: los números de la línea, cómo hacerla); en la línea central de un bloque `at_make` (banco 4); banco 3: `cl_line`, luego `at_build` cuando los colores del bloque son nuevos; de nuevo banco 0. | |
| `rl_make` | `render_line` | Los 8 números de la línea (sus huecos de agua y de orilla: `eg_*`, `bg_*` en `span_top`) en `rl_n`; sus patrones (`rl_banks`: las orillas según tono y lugar, los bordes según el bit 0 del lugar; el agua vacía). Sin decoración en el río: `rl_lines`. Si no (`dk_find`), una línea simple cuya decoración está sobre sus orillas (`cq_make`, `cq_deco`, `dk_putb`, `dk_putbx`), o `rl_draw` en `rl_buf`, y encima su línea (`dk_put`). | 1 800 |
| `rl_lines` | `rl_make` | Una línea sin decoración: `cq_make` (simple), si no `rr_make` (sus tramos). | |
| `rr_make`, `rr_add` | `rl_lines` | Los tramos de la línea (orilla, borde, agua) en orden: el patrón de cada uno (`rr_pat`) y el punto donde termina (`rr_end`). | |
| `cr_body`, `cw_emit` | `cl_line` | El código de una línea según sus tramos, desde la derecha: palabras enteras un `LD DE,nn` (si DE no tiene ya lo mismo) y un `PUSH DE` cada una (`PUSH BC` $FFFF); una palabra con finales de tramos: los patrones insertados según `cr_masks`. | |
| `rl_banks`, `rl_cache` | `rl_make` | El patrón de la orilla según el brillo del color de la línea (como el Atari: los verdes, la carretera del puente: `rd_pats`, cuanto más oscuro, más puntos), su `PUSH` (`PUSH BC` $FFFF, `PUSH AF` $AAAA) y los trozos de sus orillas (`cq_pieces`, 4 juegos `cq_road`); recalculados solo cuando cambia el color. | |
| `rl_draw` | `rl_make` | Los 30 bytes de la línea en una pasada desde la izquierda: orilla, borde de 4 relojes a ambos lados de cada hueco de agua, agua, cada tramo hasta su final (`rl_run`). | |
| `rl_run` | `rl_draw` | Un tramo de un patrón desde el final del anterior hasta el reloj A (`rl_dots`: su punto): el primer byte bajo una máscara (`rl_mask`, `rl_mask2`), los bytes enteros intermedios con un salto a un relleno desenrollado, los puntos del último guardados para el tramo siguiente. | |
| `dk_find`, `dk_put` | `rl_make` | La línea de la decoración en una línea (mediante su bloque desplazado en el banco 1, `dk_gen`; el último guardado: `dkc_*`), luego sobre las palabras de `rl_buf`: cada una AND con la máscara, OR con la imagen (pares de bytes con una lectura). | |
| `dk_putb` | `rl_make` | Las palabras de la decoración de una línea simple (`cq_w0` a `cq_w1`) a `rl_buf`: el patrón de la orilla (`rl_bank`) AND su máscara, OR su dibujo, 2 bytes por paso. | 1 200 |
| `dk_putbx` | `rl_make` | `dk_putb`, luego igual la palabra de la pieza de orilla de debajo (`cq_ovw`) a `cq_ovm`, esa palabra quitada del tramo de orilla (`cq_w0` o `cq_w1` movido). | |
| `cl_line` | `render_line` | El código de una línea en el sitio siguiente del anillo (desde el principio donde la más larga no cabría), su sitio en `ln_lo` / `ln_hi` según el número. Lo hace `cq_body` (una línea simple), `cr_body` (por tramos) o a partir de las palabras de `rl_buf` (con una decoración): desde la derecha, una palabra como la de DE `PUSH DE`; $FFFF `PUSH BC`; $AAAA `PUSH AF`; si no, `LD DE,nn` / `PUSH DE`; luego `LD HL` con el código de la línea anterior, `JP (IY)`. | 2 500 |
| `sp_tank`, `sp_tk` | `spr_players`, `sp_set` | La entrada del tanque: su fotograma con máscara (banco 4), dibujado a través de ella (SE_W 5). | |
| `row_addr` | panel, `pp_make` | El primer byte del río de la línea B en la pantalla A. | |
| `pic_start` | `main_frame` | Todo negro (`pc_black`: los dos fotogramas de un reinicio) o no, en color o no (`pc_colour`); `pc_code` el código de la línea de arriba (`ln_lo` en `rd_top` o `black_code`); `PIC_READY`. | |
| `pic_draw` | `main_frame` | Banco 3; `at_pic`; su primer salto (`pd_go`, fijado por `at_kind`): en color `at_go` (las líneas de color, luego `pd_rows`), si no `pd_rows`: HL el código de la línea de arriba, BC $FFFF, AF $AAAA (`pd_af` con POP), `JP pp_rows`; en `pp_end` la pila de vuelta, `spr_draw` (no sobre una imagen toda negra), banco 0. La primera imagen pone los atributos de la pantalla A (`screen_attrs`). Tras una imagen toda negra, un bucle hasta el final del fotograma (`PIC_BLACK_PAD`), para que también ella pase el INT siguiente. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: una línea negra. | |
| `char_put` | `pn_char` | El carácter de la posición A del panel, glifo L: sus líneas de 12 puntos en su byte de la pantalla A, 8 líneas sin bucle (`CP_EVEN`: un byte y la mitad izquierda del siguiente de `pn_wfont`; `CP_ODD`: la mitad derecha de un byte y el siguiente de `pn_wofont`, los glifos desplazados 4 puntos al arrancar; banco 6). | |
| `needle_put` | `pn_frame` | La aguja del combustible (3 puntos, 10 líneas) en el reloj A con OR, guardando los 20 bytes de debajo (`pn_under`, desde `pn_uaddr`). | |
| `needle_off` | `pn_frame` | Quitar la aguja: los bytes sobre los que estaba, de vuelta. | |
| `screen_attrs` | `pic_draw` | Los atributos de B líneas desde HL: las columnas del río y del panel papel blanco, tinta negra, el resto negro (la primera imagen: las líneas del panel; las del río, `at_kind`). | |

Los sitios de las imágenes de los sprites (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`,
`SPR_BANK`, `PL_BANK`, `TK_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pn_wofont`, `pl`, `pl_missile`)
también están aquí.

## render_late.asm: código que el arranque no necesita

Ensamblado para $91C7 (tras el código fijo), guardado en la imagen del banco 4, copiado sobre el
código del arranque por `lt_install`.

| rutina | desde | qué y cómo |
|---|---|---|
| `cq_make` | `rl_lines`, `rl_make` | Una línea simple (como la línea del original, $AA8C: tramos de bytes enteros, trozos de borde de una tabla según su sitio en el byte): los primeros puntos de sus orillas (`cq_x`), 2 o 4 (`cq_k`), los trozos de los patrones (`cq_hi4`); `cq_on` 0 si no es simple (parpadeante, una isla pequeña, un borde al final del río, dos orillas en una palabra). `cq_on`: 0 no simple (dos bordes en una palabra, salvo una isla estrecha), 1 simple, 2 una decoración sobre la palabra de una pieza de orilla (`cq_deco`), 3 una isla estrecha (sus dos orillas en una palabra). |
| `cq_body` | `cl_line` | El código de una línea simple desde la derecha: el tramo de palabras enteras de cada orilla (`CQ_RUN`: `LD DE,nn` y un `PUSH DE` cada una), su trozo (1 o 2 palabras `cq_pieces`), la orilla hasta el principio de la línea (`cq_bank`). |
| `cq_bank` | `cq_body` | Un tramo de orilla de palabras enteras, con las palabras de la decoración de `rl_buf` dentro (`cq_w0`–`cq_w1`). (`LD DE,nn` / `PUSH DE`) |
| `cq_bodyx`, `cq_fix` | `cl_line` (`cq_on` 2) | `cq_body` con la palabra de la pieza de orilla bajo la decoración cambiada en `cq_pieces` (`cq_ovp`, `cq_ovm`), devuelta después (`cq_fix`, por el final de `cq_body` parcheado); las orillas gemelas de una isla: `cq_bankb`. |
| `cq_bankb` | el tramo del medio de `cq_body` (`cq_ova`) | La pieza cambiada para un par de orillas de la isla, devuelta para el otro, luego `cq_bank`. |
| `cq_bodyj`, `cq_join` | `cl_line` (`cq_on` 3) | Una isla estrecha: la orilla 3, la palabra de las orillas 2 y 1 de `cq_join` (`cr_masks`: los puntos de agua entre ellas), la palabra izquierda de la orilla 1 si la hay, la orilla 0, la orilla hasta el principio de la línea. |
| `pn_deco` | `dl_deco` | La línea de la decoración en la línea que se hace (su byte, su ancho, su mapa de bits) para `rl_make` (registros mediante EXX). |
| `cq_deco` | `rl_make` | Si las palabras de la decoración están sobre las orillas de una línea simple (entonces las inserta `cq_bank`). Su última o primera palabra la de una pieza de orilla (`.ovr`, `.ovl`: `cq_on` 2, la palabra de la pieza en `cq_ovw`, su sitio en `cq_ovp`); si no, no simple. |
| `sd_base` | `spr_draw` | El bloque de imágenes de un objeto según tamaño, paridad y desplazamiento (64 palabras, en una página). |
| `pl_base` | `sp_set` | El bloque de fotogramas de un jugador según paridad y desplazamiento (16 palabras). |

## colour.asm (banco 4), colour_a.asm (en $A32F): el color

| rutina | desde | qué y cómo |
|---|---|---|
| `at_make` | `render_line` (la línea central de un bloque) | La línea de atributos del bloque (`at_buf`): celdas de orilla `AT_LAND` (verde), con agua `AT_MIXED`, toda agua `AT_WATER` (cian), la carretera `AT_ROAD` (blanco); desenrollado. |
| `at_build` | `render_line` | La línea del bloque k en código (`AT_SLOTS + 80 k`, banco 3) como una línea del río: `PUSH BC` verde, `PUSH AF` cian, `LD DE,nn` / `PUSH DE`, luego `LD HL` con el bloque siguiente, `JP (IY)`. |
| `at_pic` | `pic_draw` | El tipo de imagen (negra, blanco y negro, en color: `at_state`) ha cambiado: `at_kind`; en color el código del primer bloque (`at_first`, según `rd_top`). |
| `at_kind` | `at_pic` | Los atributos del río una vez (0 o papel blanco) y el primer salto de `pic_draw` (`pd_go`: `at_go` en color, si no `pd_rows`). |
| `at_go` | `pic_draw` | BC verde, AF cian, `JP at_rows`: 18 bloques (`LD SP`, `LD IY`, `JP (HL)`, hechos por `at_make_rows`), el último salta a `pd_rows`. |
| `at_install` | `start` | El código del color en `AT_CODE`, `spr_draw` en $A000, `ay_noise` en $A600; el periodo del ruido 31; `sd_rlo`, `sd_rhi`. |
| `pp_make` | `start` | `pp_rows`: las líneas 0-159, 8 bytes cada una: `LD SP` con el final de la línea en la pantalla A, `LD IY` con el bloque siguiente (el último `pp_end`), `JP (HL)`. |
| `cq_roads` | `start` | `cq_road`: `cq_pieces` con los 4 tonos de orilla más claros. |
| `at_init_slots`, `at_make_rows`, `at_clear` | `start` | El código de los bloques negro, `at_rows`, nada hecho aún. |

## render_init.asm: el trabajo del arranque

| rutina | desde | qué y cómo |
|---|---|---|
| `screens_init` | `start` | El mapa de bits de la pantalla A borrado (los atributos negros hasta la primera imagen). |
| `shapes_make` | `start` | Banco 7. Tablas: `S1_EVEN`, `S1_ODD` (los 8 puntos de un byte como 12, según la paridad del primer reloj), `D3` (cada punto triple). Las líneas de los objetos se marcan en `sm_map1/2/4` según el tipo (sus clases, en los dos sentidos, y las explosiones); `.map` da a cada línea marcada su j y la hace: `.s1` (las dos paridades, 8 desplazamientos: `o1 + 3 j` en 16 bloques de `O1_N` × 3; mixta para el globo, `.mix`), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`), cada una mediante `.moved` (los bytes, luego 7 veces un punto más a la derecha); `.words` los desplazamientos de los mapas (3 j, 4 j, 7 j). Banco 6: `pl_make`, el misil (`pl_missile`, 8 × 4 bytes), la línea de la bala (`bl_tab`, `.bl8`; en un reloj impar su punto y el siguiente). |
| `stretch` | `shapes_make` | Los 8 puntos de un byte, cada uno del ancho que da una lista, en 24 bits. |
| `pl_make` | `shapes_make` | Los 10 fotogramas del avión, 8 del tanque y 7 del proyectil (punteros a las formas del cartucho): las líneas de cada fotograma de la primera no vacía a la última, desplazadas, en `pl` (`.single`); en `pl_trim` el k de la primera, las líneas vacías arriba, el número de líneas. |
| `bd_make` | `start` | Las líneas del puente (clase 14, `o4`, cada desplazamiento) alternando AND con $77 y $DD. |
| `rl_masks` | `start` | `rl_dots` (el punto de un reloj), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | Los 64 caracteres del panel (`pn_font`) de 12 puntos de ancho en `pn_wfont` (banco 6). |
| `dk_gen` | `start` | Las líneas de las decoraciones, desplazadas, con máscaras, en el banco 1 (`dk_tab`: según el ancho y el sitio del primer punto). |
| `tk_make` | `start` | Los fotogramas del tanque a partir de las líneas de `pl` con una máscara (sus puntos y los vecinos, una línea más arriba y abajo), desplazados, en el banco 4. |
| `zz_make` | `start`, después de `tk_make` | Las líneas impares de las imágenes al revés (`o1`, `o2`, `pl`, `pl_missile`: según la dirección de la línea), para que `spr_draw` dibuje las líneas alternadas. |

## spr_draw.asm: los sprites sobre la imagen

`spr_draw` (la imagen en el banco 4, puesta en $A000 por `at_install`) recorre `spr_tab` en su
orden, por las entradas encendidas: el primer byte de su línea mediante `sd_rlo` / `sd_rhi`; la
imagen de un objeto (banco 7: el desplazamiento según el mapa + `sd_base` según tamaño, paridad y
desplazamiento); de un jugador (banco 6, o 4 para el tanque). Luego según el ancho (`SE_W` en
IYH): `.w3` (3 bytes por línea mediante `POP`, OR), `.w4` (4 mediante `POP`), `.x3` (3 con XOR:
los jets), `.m3` (el tanque: máscara e imagen mediante `POP DE`, AND, luego OR), `.w7` (7, OR),
`.b1` (la bala: sus 3 bytes de la entrada, cada línea). `.x3`, `.w3`, `.w4` dibujan las líneas
alternando de izquierda a derecha y de vuelta (`.a3f`, `.b3r`, `.a3r`, `.b3f`; `.a4f`, `.a4r`: la
dirección de la primera línea según el bit 0 de la dirección de la imagen, el bit 2 para 4 bytes);
`SD_CNT` las líneas hasta el final de una celda de carácter, `SD_NX` la celda siguiente (como
desde el primer byte de la línea: K de `SD_ROW`, `SD_NX`), `SD_ROW` una línea más abajo. Las
interrupciones están apagadas: `POP` lee la imagen (`sd_sp` la pila).

## sprites.asm: las entradas de los sprites

Una entrada (8 bytes, `SE_*`): su primera línea en el río ($FF: apagada), el número de líneas,
byte, desplazamiento (0-7), para la bala el suyo, ancho (3, 4, 7; 1: simple con XOR; 2: la bala;
5: con máscara), imagen (de un objeto su línea y tamaño; de un jugador una dirección). `SPR_N` =
16 en el orden del dibujo: bala, misil, proyectil, 11 slots, tanque, avión.

| rutina | desde | qué y cómo |
|---|---|---|
| `obj_off` | `display` | En el fotograma de una imagen: las entradas de los slots apagadas (desenrollado). |
| `ds_obj` | `display`, por objeto | Su entrada (mediante IXL, IXH): línea (`ds_rowp`), el mapa de su tamaño (0, 1, 2), ancho (3, 4, 7), `sp_set`; un jet con XOR (`sp_xor`); el depósito de combustible con `sp_seta`, el globo con `sp_setb`. |
| `spr_players` | `display_done` | Las entradas de los jugadores: el avión (fotograma según `pl_trim`, `sp_seta`), la bala (8 líneas; su línea de `bl_tab`), el tanque (`sp_tank`), el misil del helicóptero, el proyectil. |
| `sp_set` | `ds_obj`, `spr_players` | El punto en la pantalla (`sx_dot` mediante DE: su byte y su desplazamiento), la paridad de un simple (+4); líneas por encima del río descartadas, por debajo no hay ninguna; la imagen de un jugador `pl_base` + 3 k; del misil `pl_missile + 4 s`; del tanque `sp_tk`. |
| `sp_seta`, `sp_setb` | `ds_obj`, `spr_players` | `sp_set` siempre con la imagen de los relojes pares (la más gruesa) o, para el globo, con la mixta. |

## panel_pn.asm: el panel, las decoraciones

| rutina | desde | qué y cómo |
|---|---|---|
| `pn_init` | `start` | El juego de caracteres del panel, como el juego lo construye en $0800 (la fuente del sistema y los caracteres del cartucho), en `pn_font`; dibujarlo todo. |
| `pn_frame` | `gf_c` | Las posiciones cambiadas (`pf_dirty`) o todas, 10 por fotograma (`pn_rest`); la aguja donde está ahora el combustible. (al redibujarlo todo la aguja se quita primero; movida: `needle_off`, `needle_put`) |
| `pn_char` | `pn_frame` | El código del carácter de una posición al glifo, `char_put`. |
| `pd_init` | `start` | Para cada byte de 4 relojes de una decoración: las máscaras de sus 6 puntos, negra, de orilla y de borde (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: `src/ay_tones.asm` y `src/ay_one.asm` (un AY: POKEY 1 en A, 3 en C, 2 y 4 en B,
  2 antes que 4; `ay_out` solo los registros cambiados, `ay_shown`; `ay_resend` todos);
  `ay_noise` (`src/sound_ay_noise.asm`) en la imagen del banco 4, en $A600.
- `load_rom.asm`: el cartucho mediante TR-DOS (#3D13): unidad A, luego B; el catálogo se lee en el
  sitio de la RAM del Atari, RIVERRAI.D (en mayúsculas o minúsculas) se encuentra y se lee en
  $A000; un error del disco vuelve mediante `lr_derr` (la salida de TR-DOS al BASIC interceptada:
  `lr_hook`); sin el archivo, `lr_msg` y una tecla.
- `unpack.asm`: el descompresor de RIVERRAI.C (copiado a $6000) y los flujos comprimidos por
  `lz_pack.lua` en la compilación: banco 0, el programa, el código del banco 4.

## Las herramientas (`src/pentagon/tools/`)

- `pncheck.cpp`: ejecuta la build de prueba (`-DTEST`) en el Pentagon de Xpeccy+ junto al port en
  C++: el estado del juego, el generador del río y el panel después de cada fotograma; el código de
  cada línea del río se decodifica y se compara con la línea de la que se hizo, las líneas de cada
  imagen con sus líneas; el anillo nunca ocupa una línea que una imagen aún necesita. Sus opciones
  están en la cabecera del archivo.
- `mktrd.py`: el disco (TRD o SCL) con RIVERRAI.B, RIVERRAI.C y, con la ROM, RIVERRAI.D.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` por rutinas (`symmap.py`: dirección y
  banco en $C000 al nombre de una rutina).
- `cycles.py`: dos archivos `PNCYC` comparados: fotogramas y trabajo de los ciclos, los lentos.
- `beam.py`: las imágenes de `PNBEAM` respecto al haz: la ventana de cada una y su propio inicio. (contado desde el manejador del INT, 20-23 ciclos después del INT; los 17 989 del haz son la disposición del Pentagon en Xpeccy+).
