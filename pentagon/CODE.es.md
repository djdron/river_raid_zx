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

Dos builds comparten estos archivos (`cfg.inc` elige los módulos): la build 128K (una pantalla,
detrás del haz) y la build turbo (`BUILD_TURBO`: dos pantallas, 7/14 MHz; *Los archivos propios de
la build turbo*, abajo).

## El Pentagon junto al Next y TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 a 3,5 MHz, 71 680 ciclos por fotograma, sin ralentización; el ZX Spectrum 128K: 70 908, frenado (contention) |
| El fotograma | un fotograma de juego por fotograma, la imagen activa enseguida (`apply`) | 2 fotogramas de juego por imagen (3 mientras 2 no bastan): HALT, trabajo, la imagen detrás del haz con las interrupciones apagadas (`main_frame`) |
| Memoria | ventanas de 8K o 16K en cualquier sitio | $4000 banco 5 y $8000 banco 2 fijos; solo cambia $C000 (`BANK n`: el valor de $7FFD escrito en el sitio) |
| El río | una capa de color desplazada por hardware, una línea nueva escrita en su línea | la pantalla del Spectrum: cada línea convertida una vez en código que escribe sus 30 bytes (banco 6); una imagen ejecuta 160 |
| El color de la orilla por líneas | una entrada de paleta por color | atributos, una línea cada 8 líneas, convertida en código como las líneas (en color; C: blanco y negro) |
| Sprites | sprites por hardware | puestos sobre el río con OR / XOR / máscara, sus imágenes ensanchadas y desplazadas al arrancar (bancos 7, 3, 4) |
| El panel | tilemap / capa de tiles 1, texto desplazable, logo | 3 líneas de caracteres en las líneas de pantalla 160-191, escritas al cambiar; sin texto desplazable ni logo |
| Sonido | POKEY emulado (DAC, General Sound, Covox), los tonos en el AY | todo en un AY: los tonos, los ruidos a través de un tono grave (`src/ay_one.asm`, `src/sound_ay_noise.asm`) |
| Cartucho | esxDOS / tarjeta SD | TR-DOS: RIVERRAI.D en la unidad A o B; la cinta: el bloque siguiente (`load_tap.asm`) |
| Herramientas | `nxcheck`, `tscheck` | `pncheck` (el núcleo Pentagon de Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/cycles.py`, `tools/beam.py`; `PNMACHINE=ZX128`, `-tap`: en el 128K de Xpeccy+; `P1024`, `SCORPTP`, `ATMTP`: las máquinas turbo |

## Las cifras

Ciclos a 3,5 MHz; una imagen tiene 2 fotogramas, 143 360 ciclos. `the work` de `pncheck` son los
ciclos de un fotograma fuera de HALT, en color: ~51 000 en modo demo, ~56 100 con el jugador
inventado desde el puente 1, sin poder estrellarse, ~61 000 desde el puente 80 y con `-stress`
desde el puente 80. Las imágenes lentas (3 fotogramas) de 24 recorridos del jugador inventado
desde el puente 1 hasta el ~20, sin poder estrellarse (`PNOVER=file`, luego
`tools/over.py file build/test.sym`): ~145 600 ciclos por imagen; al lado la imagen media.

| rutina | lenta | media | archivo |
|---|---|---|---|
| el código de las líneas (las líneas del río) | 38 700 | 37 000 | (banco 6) |
| `spr_draw` | 17 500 | 13 400 | spr_draw |
| `display` | 11 300 | 7 900 | display_simple (común) |
| `dh_pf` | 5 200 | 4 400 | dh_pf (común) |
| bloques entre líneas (`pp_rows`) | 4 000 | 4 000 | (banco 5) |
| `cq_body` | 3 500 | 500 | render_late |
| `sp_set` | 3 400 | 2 400 | sprites |
| `move_objects` | 3 400 | 2 800 | game (común) |
| `cq_bank` | 3 100 | 700 | render_late |
| `dh_obj` | 2 400 | 700 | display_hits (común) |
| `ds_obj` | 2 200 | 1 500 | sprites |
| `dh_lists` | 2 100 | 2 100 | display_hits (común) |
| `draw_line` | 2 100 | 1 100 | river_gen (común) |
| `rl_make` | 1 900 | 900 | render |
| `at_build` | 1 700 | 600 | colour_a |
| `cq_make` | 1 700 | 800 | render_late |
| `ds_edge_test` | 1 700 | 500 | display_simple (común) |
| `sound_driver` | 1 500 | 1 500 | sound (común) |
| `scroll_objects` | 1 500 | 900 | game (común) |
| `dk_find` | 1 200 | 200 | render |
| `cl_line` | 1 200 | 700 | render |
| `dk_putb` | 1 000 | 100 | render |

(`over.py` nombra una rutina por la etiqueta global más cercana por debajo de la dirección; el
código del banco 6 es «the lines' code», el de los bloques «(pic_draw blocks)». El código tardío
está donde estaba el del arranque: `symmap.py` deja fuera ahí las etiquetas del arranque (salvo
las de render_late.asm) y llama datos a las zonas de las imágenes. El trabajo del arranque cuenta
en la primera imagen: déjela fuera.) `PNCYC=file` escribe los fotogramas, el trabajo y la espera
de cada ciclo, y `tools/cycles.py old new` compara dos versiones ciclo a ciclo en la misma
partida: los ciclos lentos, su trabajo, cuánto ahorró cada cambio.

`PNOVLO`/`PNOVHI` añaden imágenes a PNOVER, `PNPHASE=1` reparte sus ciclos por partes de la vuelta
(display, lógica y resto de cada fotograma, la imagen); `tools/routes.sh` cuenta las imágenes
lentas en las semillas 1-27 del jugador inventado: un recorrido solo muestra las suyas.

## La memoria mientras corre el código (la build 128K)

| dirección | banco | qué |
|---|---|---|
| $4000-$5AFF | 5 | la pantalla A |
| $5B00-$5C5B | 5 | libre (la tabla IM 2 está en $9C00); el JP de la INT en $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`, `rl_mask` (en la página de `rl_buf`), `rl_buf`, variables, `ay_regs`, `ay_fpal`, `pl_trim`, `spr_tab` (en $5E00), `bl_tab` |
| $5F00-$5FFF | 5 | la pila |
| $6000-$7FFF | 5 | la RAM del Atari (su $0000-$1FFF); en sus huecos `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), las variables del código común (`vars_shared.asm`, $0400-$04BF), `ov_exp4` ($0600), tablas de colisiones (HT, $0A00, $1000-$1FFF), `PP_BUILD` ($0B00-$0FFF) |
| $8000-$92F7 | 2 | el programa: fotograma, imagen, líneas, variables; `ov_exp2` ($8C00), `cq_pieces` ($8F00) |
| $92F8-$9ADA | 2 | código tardío (`render_late.asm`, copiado del banco 4 al final del arranque) |
| $92F8-$9CE1 | 2 | código y tablas del arranque (hasta que el código tardío se pone encima) |
| $9C00-$9D00 | 2 | la tabla IM 2 (257 bytes de $5C), puesta tras el arranque (`int_init`) |
| $9E00-$9FFF | 2 | `sd_rlo`, `sd_rhi`: el primer byte de cada línea de la pantalla |
| $A000-$A333 | 2 | `spr_draw`, luego el código del color (`colour_a.asm`) y `at_rows` ($A45E) hasta $A4FF |
| $A500-$A7FF | 2 | `sx_dot` (el punto de un reloj), `ay_noise` ($A600), `dk_tab` ($A700) |
| $A800-$B3FF | 2 | `cq_road`: los trozos de orilla según el tono de la orilla (antes, tablas del arranque) |
| $B400-$B48C | 2 | las variables del color y su pila, `ay_shown` |
| $B48D-$BFFF | 2 | los datos del cartucho |
| $C000-$FFCA | 0 | primero las tablas de líneas, nada del banco perdido en alinearlas (`eg_*` con la fuente del sistema debajo al arrancar, `bg_*`, `edge_*` con `load_rom` debajo, `rnd_tab`, `pd_*` con `pn_font` debajo al arrancar), el juego desde $D000, las variables, `int_init` ($FBDF), `collide` ($FDAC), `ds_obj` ($FF18) |
| $C000-$FEFF | 6 | el código de las líneas del río (el anillo, hasta $EFFF), `pp_rows` ($F000), el código de las líneas de color (`AT_SLOTS`, $F500) |
| $C000-$FBFF | 7 | `sm_map1/2/4`, las imágenes de los objetos `o1`, `o2`, `o4` |
| $C000-$EEEF | 3 | `pn_wfont` (caracteres estirados del panel), imágenes de los jugadores `pl`, `pl_missile`, `pn_wofont` (caracteres desplazados 4 puntos) |
| $C000-$E6FF, $F000-$FF41 | 4 | fotogramas del tanque con máscara; código que se reparte al arrancar (`colour.asm` y las imágenes de `spr_draw`, del código del color, de `ay_noise`, del código tardío) |
| $C000-$F91B | 1 | decoraciones desplazadas, puestas sobre 5 patrones de la orilla (`dk_gen`) |

## La memoria mientras corre el código (la build turbo)

| dirección | banco | qué |
|---|---|---|
| $4000-$5AFF | 5 | la pantalla A |
| $5B00-$5C00 | 5 | la tabla IM 2 (sin nieve en las máquinas turbo); el JP del INT en $5C5C |
| $5C01-$5FFF | 5 | las variables y la pila, como en la build 128K |
| $6000-$7FFF | 5 | la RAM del Atari, sus huecos como en la build 128K; `pp_rows` construidas y ejecutadas en $6B00 (su $0B00-$0FFF) |
| $8000-$89CD | 2 | el programa: `char_put` ($83C3), `pic_flip` ($835A), `pd_rows` ($8444), `pd_end`; `ov_exp2` ($8500); `pn_bits`, `sd_sp` y las tablas de `spr_draw7` ($87C4); `sx_dot` ($8800), `ay_noise` ($8900) |
| $89CE-$8A76 | 2 | el código tardío |
| $8A77-$B3FF | 2 | el código de las líneas del río (el anillo, `ln_ring`, 10 633 bytes); antes allí el código y las tablas del arranque ($89CE-$9344) |
| $B400-$B48C | 2 | las variables del color (`AT_V`) |
| $B48D-$BFFF | 2 | los datos del cartucho |
| $C000-$FFC0 | 0 | el juego, como en la build 128K: `gf_mid` ($FAFD), `int_init` ($FBA3), `collide` ($FD71), `ds_obj` ($FEDD), `sp_tank` ($FF90) |
| $C000-$DAFF | 7 | la pantalla B |
| $DB00-$EB17 | 7 | `sm_map1/2/4` (la v de cada fila), las imágenes sin desplazar: `u1` ($DE00), `u2`, `u4`, `ppl`, `pmis`, los fotogramas del tanque (`TK_AT`, $E638: 6 bytes por fila, ambas paridades) |
| $EB18-$FF79 | 7 | `spr_draw7` (`spr_plain.asm`), el código del color (`AT_CODE` $F3A9, `at_rows`, `at_rows_b`), `pic_draw7` ($F60C, `pp_end`), `pn_copy` ($F6AF), `AT_SLOTS` ($F75A, 32 × 65) |
| $C000-$DDFF, $F000- | 4 | el constructor de líneas (`lm_*.asm`, `late_*.asm`: `cl_line` $C61A, `cq_pieces` $CE00, `cq_road` $D100, `dk_tab` $DD00); el código del color y del arranque (`at_make` $F000) |
| $C000- | 3 | `pn_wfont`, `pn_wofont`, el código del panel (`panel_put.asm`: `pc_char` $C800) |
| $C000-$F91B | 1 | las decoraciones, como en la build 128K |

En la build turbo (dos pantallas) el ciclo empieza con la imagen: en el INT (`main_frame`: `EI`,
`HALT`, `pic_flip`) la imagen del ciclo anterior en la pantalla no mostrada (`pic_draw7`, banco 7,
las interrupciones apagadas), salvo que la anterior aún espere a mostrarse (`pic_show`: la de un
ciclo tardío); luego `EI` (los INT contados desde ahí), `gf_c`, el trabajo del frame (`gf_pre`),
`gf_mid`: un INT ya llegado hace tardío el ciclo (sin espera: el ciclo siguiente enseguida, sin
imagen suya, la tardía mostrada en su INT); si no, `DI`, la comprobación de los INT, `EI`, `HALT`,
`pic_flip` (antes se copian a B los caracteres cambiados del panel: `pn_copy`). Los ciclos de 1
tardíos no traen ciclos de 2: `GF_LATE` (3) seguidos miden otra vez la velocidad (`gf_speed`). Un
ciclo de 2 terminado antes de su primer INT lo espera. La cuenta hasta el INT y su comprobación de
velocidad son solo de las builds de una pantalla.

## El ciclo

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: el ciclo empieza en un INT (`irq` lo cuenta en `ints`, las interrupciones
   siguen apagadas); `ints` de nuevo a 0.
2. `gf_c` del fotograma de la última imagen (tras el primer ciclo, `gf_due`): `vbi`,
   `pn_frame`, `ay_frame`, `step_done` (allí las comprobaciones comparan el juego).
3. `gf_a` del fotograma siguiente (`read_input`, `prepare`), luego `collide`: solo la parte de
   juego de la visualización, sin imagen de este fotograma.
4. Una imagen lista (`pic_phase`): contados los sprites encendidos, la espera, `pic_draw`. La
   espera: (24 000 − 8 440 − 1 100 × los sprites) ciclos, 2 500 más para una imagen toda
   negra, ninguna en 0 o menos; 26 ciclos por paso. En el fotograma de un reinicio (`gf_busy`)
   no se cuentan sprites.
5. `gf_b` (`main_loop`, o durante un reinicio `clear_layer2_page` y `finish_reset`) y `gf_c`.
6. En un ciclo de 3 fotogramas (`gf_three`) `gf_extra`: un fotograma sin imagen (`gf_a`,
   `collide`, las interrupciones encendidas, `gf_b`, `gf_c`; `gf_fit` los INT contados a su
   final).
7. El fotograma de la imagen siguiente: `gf_a`, `display` (la parte de juego y las entradas de
   los sprites en un solo bucle), `display_done` (la línea de arriba `rd_top`, las entradas de
   los jugadores), las interrupciones encendidas, `gf_b`; `pic_start`; `gf_mode` (las
   interrupciones apagadas) fija los fotogramas del ciclo siguiente.

`gf_mode`: si los INT contados muestran que un ciclo de 2 pasó su segundo INT, los
`GF_THREE` (16) ciclos siguientes son de 3; la cuenta vuelve a empezar mientras el fotograma del
medio de 3 termina después de su segundo INT (`gf_fit`); un ciclo de 3 terminado antes de su
segundo INT lo espera (`EI`, `HALT`): el juego nunca más rápido que el del Atari. Los INT se
cuentan solo desde la lógica del segundo fotograma: una imagen puede terminar antes del primer
INT, y ese no debe contar.

Por encima de 3,5 MHz (`gf_fast`: la cuenta de `int_init` de un INT al siguiente 5 900 o más, 1:
7 MHz, en un Pentagon 7 964, en un 128K 7 878; 13 900 o más, 2: 14 MHz, 15 928 y 15 756) ciclos
de 1 fotograma (`gf_one`): `gf_pre` calcula todo el fotograma con las interrupciones activadas
(`gf_a`, `display`, `display_done`, `gf_b`, `pic_start`), luego la espera (`PIC1_AT` o
`PIC4_AT`, menos `PIC1_SPRITE` o `PIC4_SPRITE` por sprite: el trabajo del fotograma crece con
ellos) y la imagen de ese fotograma; `gf_mid` cuenta hasta el siguiente INT (35 ciclos por
paso): un INT antes de la imagen, o 2 200 pasos o más a 7 MHz, 4 400 a 14 (ese INT el segundo),
hacen el ciclo tardío. A 7 MHz siguen `GF_TWO` ciclos de 2 (su imagen tras el primer fotograma,
`PIC2_AT`; las interrupciones activadas salvo en la imagen; tardío con un INT antes de la imagen
o dos después), y 4 400 pasos o más (más largo que su fotograma) significan que el turbo subió;
a 14 MHz solo ciclos de 1. Tras `GF_LATE` ciclos tardíos seguidos (de 2, a 14 MHz de 1), y una
vez en cada reinicio (`gf_calq`: sus fotogramas 3 a 1), `gf_speed` mide de nuevo la velocidad:
de un INT al siguiente (~2 000 pasos a 3,5 MHz, ~4 000 a 7, ~8 000 a 14; los límites 3 000 y 7
000), y el ciclo empieza en ese INT. Por encima de 3,5 MHz el primer INT sigue activo cuando
empieza la cuenta (su pulso más largo que el manejador): por debajo de 256 pasos no se toma por
el siguiente. `pn_waits` pone las esperas (`pic_at`, `pic_atb`, `pic_spr`) y el relleno de la
imagen negra (`pd_pad`: ninguno si es más rápido) según la máquina, la velocidad y el ciclo. A 7
MHz la espera es además más corta en `PIC1_LINE` por cada línea nueva del río del fotograma
(`gf_pre`: el byte bajo de `scroll` antes del fotograma y después); un fotograma como el del
128K a 7 MHz, el del Scorpion ZS 256 Turbo+, tiene las suyas (`PIC1_128`, `PIC1_128_SPRITE`,
`PIC1_128_LINE`). Los ciclos de 1 y de 2 tardíos y las mediciones de la velocidad se cuentan
siempre (`gf_n1`, `gf_n2`, `gf_ns`, dando la vuelta), para leerlos con un depurador (banco 0,
`$3ACB`-`$3ACD`); `pncheck` los imprime.

Donde los ciclos de 1 llegan tarde una y otra vez (el Scorpion ZS 256 Turbo+ del usuario a 7 MHz: 41 en cerca de pantalla y media), una imagen alternando cada fotograma y uno de cada dos tironea más que a 3,5 MHz. Por eso los ciclos de 2 tras uno tardío se duplican cada vez (hasta `GF_BACK`, 64) mientras desde la última serie llegaron a tiempo menos de `GF_OK` (32) ciclos de 1, y después vuelve `GF_TWO`. Pentagon 1024 a 7 MHz, el jugador simulado desde el puente 50: antes 97 tardíos, 196 cambios de ciclo, 48,4 imágenes por segundo; ahora 30, 88, 45,3. El Scorpion con su trabajo 6 000 ciclos más pesado, `-stress` desde el puente 50: antes 248, 498, 45,8; ahora 38, 133, 34,5.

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
- `vars_shared.asm`: las variables del código común, aquí en la página 4 de la RAM del Atari
  ($6400-$64BF: el juego no la toca), borradas al arrancar; allí el banco no se cambia, así que
  `render_line` lee `span_top` y `road_row` con cualquier banco. `pokey_audf`, `pokey_audc` al lado
  (en Next y TS-Conf deben ir antes de `snd_ch`).
- `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm` (en `unpack.asm`), `lr_msg.asm` (en
  `load_rom.asm`), `dh_tables.asm`: como en las otras máquinas ([../CODE.es.md](../CODE.es.md)).

## river_raid.asm: el arranque, el ciclo, el INT

| rutina | desde | qué y cómo |
|---|---|---|
| `start` | RIVERRAI.C, después de `unpack` | `load_rom` (builds para disco), DI, los atributos de la pantalla A negros, el borde negro en el INT, pila, IM 2; `init_tables`, `screens_init`, `shapes_make`, `bd_make`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `dk_gen`, `cq_roads`, `tk_make`, `zz_make`, `rl_cache`, `ay_tables`, `ay_off`, `at_install`, `ay_resend`, `at_init_slots`, `at_make_rows`, `at_clear`, la semilla de RANDOM, luego `lt_install`. |
| `lt_install` | final de `start` | El código tardío (`render_late.asm`, guardado en el banco 4) sobre el código propio del arranque, luego `restart`. `int_init` (banco 0): la tabla IM 2, I; la máquina por su fotograma (`PIC_AT_128`; la velocidad: `pn_speed`). |
| `restart` | `lt_install`, reinicio | `tv_setup`, `img_clear`, variables, `start_attract`; sigue en `main_frame`. |
| `main_frame` | — | El ciclo de arriba. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Un fotograma del juego en tres partes (el `main_frame` del Next y de TS-Conf sin sus imágenes): su comienzo (`read_input`, `prepare`; la visualización tras él la llama `main_frame`: `collide` o `display`), el bucle principal, el resto. `gf_busy`: el camino del reinicio para el fotograma, elegido en `gf_a` y guardado para `gf_b`. |
| `gf_extra` | `main_frame` | El fotograma del medio de un ciclo de 3, sin imagen: `gf_a`, `collide`, `EI`, `gf_b`, `gf_c`; `gf_fit` = `ints`. |
| `gf_mode` | `main_frame` | Al final del ciclo, las interrupciones apagadas: los fotogramas del ciclo siguiente (`gf_three`; si es más rápido `gf_one`, `gf_two`), arriba. |
| `gf_pre`, `gf_mid` | `main_frame` | Antes de la imagen, después: arriba (un ciclo de 2 o 3: `gf_a`, `collide`; `gf_b`, `gf_c`, `gf_extra`). |
| `pn_speed`, `pn_waits` | `int_init`, `gf_speed`; `gf_mid`, `gf_mode` | La velocidad, si es más rápido el ciclo de 1 o 2; las esperas según ellos (`pn_tab`). |
| `gf_speed`, `gf_calq` | `gf_mid`, `gf_mode` | La velocidad medida de nuevo; si toca (en un reinicio). |
| `irq` | INT | `ints` + 1, AF conservado, `RET` (`irq_copy`, lo mismo: para las comprobaciones); las interrupciones siguen apagadas. |
| `clear_layer2_page` | `gf_b` durante `busy` | Los dos fotogramas de imagen negra de TS-Conf, contados (`l2_clear`, `l2_wait`): `pic_start` los dibuja negros. |
| `BANK n`, `BANK_BC n`, `B4_CALL l` (macros) | en todas partes | Banco n en $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC conserva BC); B4_CALL: banco 4, llamada, de nuevo banco 0. |

## render.asm: las líneas del río, la imagen, el panel

| rutina | desde | qué y cómo | ciclos |
|---|---|---|---|
| `display_done` | `main_frame` | En el fotograma de la imagen: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | El código de cada línea `black_code`, el anillo desde el principio. | |
| `render_line` | `push_line` | `rl_make` (banco 0: los números de la línea, cómo hacerla); en la línea central de un bloque `at_make` (banco 4); banco 6: `cl_line`, luego `at_build` cuando los colores del bloque son nuevos; de nuevo banco 0. | |
| `rl_make` | `render_line` | Los 8 números de la línea (huecos de agua y de orilla: `eg_*`, `bg_*` según `span_top`) en `rl_n`; sus patrones (`rl_banks`: los de la orilla según tono y sitio, los de los bordes según el bit 0 del sitio; agua vacía). Sin decoración en el río: `rl_lines`. Si no (`dk_find`) una línea simple cuya decoración está sobre sus orillas (`cq_make`, `cq_deco`; las palabras `dk_putb`, sobre la palabra de un trozo de orilla `dk_putbx`), o `rl_draw` a `rl_buf` y encima su fila (`dk_put`). | 1 900 |
| `rl_lines` | `rl_make` | Una línea sin decoración: `cq_make` (simple), si no `rr_make` (sus tramos). | |
| `rr_make`, `rr_add` | `rl_lines` | Los tramos de la línea (orilla, borde, agua) en orden: el patrón de cada uno (`rr_pat`) y el punto donde termina (`rr_end`). | |
| `cr_body`, `cw_emit` | `cl_line` | El código de una línea según sus tramos, desde la derecha: palabras enteras un `LD DE,nn` (si DE no tiene ya lo mismo) y un `PUSH DE` cada una (`PUSH BC` $FFFF); una palabra con finales de tramos: los patrones insertados según `cr_masks`. | |
| `rl_banks`, `rl_cache` | `rl_make` | El patrón de la orilla según el brillo del color de la línea (como en el Atari: los verdes, la carretera del puente: `rd_pats`, cuanto más oscuro, más puntos), su `PUSH` (`PUSH BC` $FFFF; para el agua `PUSH AF`, 0) y los trozos de sus orillas (`cq_pieces`, 4 juegos `cq_road`); se recalculan solo cuando cambia el color. | |
| `rl_draw` | `rl_make` | Los 30 bytes de la línea en una pasada desde la izquierda: orilla, borde de 4 relojes a ambos lados de cada hueco de agua, agua, cada tramo hasta su final (`rl_run`). | |
| `rl_run` | `rl_draw` | Un tramo de un patrón desde el final del anterior hasta el reloj A (`rl_dots`: su punto): el primer byte bajo una máscara (`rl_mask`, `rl_mask2`), los bytes enteros intermedios con un salto a un relleno desenrollado, los puntos del último guardados para el tramo siguiente. | |
| `dk_find`, `dk_put` | `rl_make` | La fila de una decoración en la línea: sus bloques en el banco 1 (`dk_tab`: según anchura y sitio del primer punto, un desplazamiento impar como el par siguiente, 2 puntos más a la izquierda); la última se recuerda (`dkc_*`): la fila de la línea siguiente es el bloque siguiente si el sitio es el esperado (`dkc_next`; byte y anchura en una comparación de 16 bits), si no su fila según (sitio de sus bytes − sitio del primero) / W; sus palabras en el río (`cq_w0`, `cq_w1`, `dk_n`) y el salto al LDI (`dk_jp`). Luego (`dk_put`) sobre las palabras de `rl_buf`: cada una OR su imagen, AND su fila $FF (máscara OR imagen). | 1 200 |
| `dk_putb` | `rl_make` | Las palabras de una decoración en una línea simple (de `cq_w0` a `cq_w1`) a `rl_buf`: su fila puesta sobre el patrón de la orilla (`rl_bank`: $FF, $DD, $77, $AA), copiada con LDI (`dk_jp`, de 10 en 10; el banco 1 se queda, el banco 6 lo pone `render_line`); otro patrón (el de la línea que parpadea, $55): él OR la imagen, AND la fila $FF. | 1 000 |
| `dk_putbx` | `rl_make` | `dk_putb`, luego igual la palabra de la pieza de orilla de debajo (`cq_ovw`) a `cq_ovm`, esa palabra quitada del tramo de orilla (`cq_w0` o `cq_w1` movido). | |
| `cl_line` | `render_line` | El código de la línea en el siguiente sitio del anillo (desde el principio si el más largo no cabe), su sitio en `ln_lo` / `ln_hi` por número. Lo hacen `cq_body` (una línea simple), `cr_body` (por tramos) o las palabras de `rl_buf` (una decoración encima): de derecha a izquierda, la palabra en DE: `PUSH DE`; $FFFF: `PUSH BC`; 0 (agua): `PUSH AF`; si no `LD DE,nn` / `PUSH DE`; luego `LD HL` con el código de la línea anterior, `JP (IY)`. | 1 200 |
| `sp_tank`, `sp_tk` | `spr_players`, `sp_set` | La entrada del tanque: su fotograma con máscara (banco 4), dibujado a través de ella (SE_W 5). | |
| `row_addr` | `pp_make` | El primer byte del río de la línea B en la pantalla A. | |
| `pic_start` | `main_frame` | Todo negro (`pc_black`: los dos fotogramas de un reinicio) o no, en color o no (`pc_colour`); `pc_code` el código de la línea de arriba (`ln_lo` en `rd_top` o `black_code`); `PIC_READY`. | |
| `pic_draw` | `main_frame` | Banco 6; `at_pic`; su primer salto (`pd_go`, lo pone `at_kind`): en color `at_go` (las líneas de color, luego `pd_rows`), si no `pd_rows`: HL el código de la línea de arriba, BC $FFFF, AF 0 (`pd_af` con POP), `JP pp_rows`; en `pp_end` la pila vuelve, `spr_draw` (no sobre una imagen toda negra), banco 0. La primera imagen pone los atributos de la pantalla A (`screen_attrs`). Tras una imagen toda negra un bucle hasta el final del fotograma (`PIC_BLACK_PAD`), para que también ella pase el INT siguiente. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: una línea negra. | |
| `char_put` | `pn_char` | El carácter de la posición A del panel, glifo L (`panel_put.asm`, su código incluido aquí; en la build turbo en el banco 3, `pc_char`, esta su entrada): los 12 puntos de sus filas en su byte en la pantalla A, 8 filas sin bucle, cada una la siguiente con `INC D`, el final de la fila de caracteres en un sitio conocido (`PN_CROSS`; los sitios de las filas constantes `PN_AT0`-`PN_AT2`, `PN_ATN`) (`CP_EVEN`: un byte y la mitad izquierda del siguiente desde `pn_wfont`; `CP_ODD`: la mitad derecha de un byte y el siguiente desde `pn_wofont`, los glifos desplazados 4 puntos en el arranque; banco 3 puesto). La build turbo marca la posición en `pn_bits` (`PN_MARK`). | ~820 |
| `needle_put` | `pn_frame` | La aguja del combustible (3 puntos, 10 líneas) en el reloj A con OR, guardando los 20 bytes de debajo (`pn_under`, desde `pn_uaddr`). | |
| `needle_off` | `pn_frame` | Quitar la aguja: los bytes sobre los que estaba, de vuelta. | |
| `screen_attrs` | `pic_draw` | Los atributos de B líneas desde HL: las columnas del río y del panel papel blanco, tinta negra, el resto negro (la primera imagen: las líneas del panel; las del río, `at_kind`). | |

Los sitios de las imágenes de los sprites (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`,
`SPR_BANK`, `PL_BANK`, `TK_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pn_wofont`, `pl`, `pl_missile`)
también están aquí.

## render_late.asm: código que el arranque no necesita

Ensamblado para $93F8 (tras el código fijo), guardado en la imagen del banco 4, copiado sobre el
código del arranque por `lt_install`.

| rutina | desde | qué y cómo |
|---|---|---|
| `cq_make` | `rl_lines`, `rl_make` | Una línea simple (como la línea del original, $AA8C: tramos de bytes enteros, trozos de borde de una tabla según su sitio en el byte): los primeros puntos de sus orillas (`cq_x`), 2 o 4 (`cq_k`), los trozos de los patrones (`cq_hi4`); `cq_on` 0 si no es simple (parpadeante, una isla pequeña, un borde al final del río, dos orillas en una palabra). `cq_on`: 0 no simple (dos bordes en una palabra, salvo una isla estrecha), 1 simple, 2 una decoración sobre la palabra de una pieza de orilla (`cq_deco`), 3 una isla estrecha (sus dos orillas en una palabra). |
| `cq_body` | `cl_line` | El código de una línea simple desde la derecha: el tramo de palabras enteras de cada orilla (`CQ_RUN`: `LD DE,nn` y un `PUSH DE` cada una), su trozo (1 o 2 palabras `cq_pieces`), la orilla hasta el principio de la línea (`cq_bank`). |
| `cq_bank` | `cq_body` | Un tramo de orilla de palabras enteras, las palabras de una decoración en él desde `rl_buf` (de `cq_w0` a `cq_w1`, cada una `LD DE,nn` / `PUSH DE`), las palabras del tramo a ambos lados en su sitio (`CQ_RUN`, sin llamada). |
| `cq_bodyx`, `cq_fix` | `cl_line` (`cq_on` 2) | `cq_body` con la palabra de la pieza de orilla bajo la decoración cambiada en `cq_pieces` (`cq_ovp`, `cq_ovm`), devuelta después (`cq_fix`, por el final de `cq_body` parcheado); las orillas gemelas de una isla: `cq_bankb`. |
| `cq_bankb` | el tramo del medio de `cq_body` (`cq_ova`) | La pieza cambiada para un par de orillas de la isla, devuelta para el otro, luego `cq_bank`. |
| `cq_bodyj`, `cq_join` | `cl_line` (`cq_on` 3) | Una isla estrecha: la orilla 3, la palabra de las orillas 2 y 1 de `cq_join` (`cr_masks`: los puntos de agua entre ellas), la palabra izquierda de la orilla 1 si la hay, la orilla 0, la orilla hasta el principio de la línea. |
| `pn_deco` | `dl_deco` | La línea de la decoración en la línea que se hace (su byte, su ancho, su mapa de bits) para `rl_make` (registros mediante EXX). |
| `cq_deco` | `rl_make` | Si las palabras de la decoración están sobre las orillas de una línea simple (entonces las inserta `cq_bank`). Su última o primera palabra la de una pieza de orilla (`.ovr`, `.ovl`: `cq_on` 2, la palabra de la pieza en `cq_ovw`, su sitio en `cq_ovp`); si no, no simple. |
| `sd_base` | `spr_draw` | El bloque de imágenes de un objeto según tamaño, paridad y desplazamiento (64 palabras, en una página). |
| `pl_base` | `sp_set` | El bloque de fotogramas de un jugador según paridad y desplazamiento (16 palabras). |

## colour.asm (banco 4), colour_a.asm (en $A334): el color

| rutina | desde | qué y cómo |
|---|---|---|
| `at_make` | `render_line` (la línea central de un bloque) | La línea de atributos del bloque (`at_buf`): celdas de orilla `AT_LAND` (verde), con agua `AT_MIXED`, toda agua `AT_WATER` (cian), la carretera `AT_ROAD` (blanco); desenrollado. |
| `at_build` | `render_line` | La línea del bloque k en código (`AT_SLOTS + 80 k`, banco 6) como una línea del río: `PUSH BC` verde, `PUSH AF` cian, `LD DE,nn` / `PUSH DE`, luego `LD HL` con el bloque siguiente, `JP (IY)`. |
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
| `shapes_make` | `start` | Banco 7. Tablas: `S1_EVEN`, `S1_ODD` (los 8 puntos de un byte como 12, según la paridad del primer reloj), `D3` (cada punto triple). Las líneas de los objetos se marcan en `sm_map1/2/4` según el tipo (sus clases, en los dos sentidos, y las explosiones); `.map` da a cada línea marcada su j y la hace: `.s1` (las dos paridades, 8 desplazamientos: `o1 + 3 j` en 16 bloques de `O1_N` × 3; mixta para el globo, `.mix`), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`), cada una mediante `.moved` (los bytes, luego 7 veces un punto más a la derecha); `.words` los desplazamientos de los mapas (3 j, 4 j, 7 j). Banco 3: `pl_make`, el misil (`pl_missile`, 8 × 4 bytes), la línea de la bala (`bl_tab`, `.bl8`; en un reloj impar su punto y el siguiente). |
| `stretch` | `shapes_make` | Los 8 puntos de un byte, cada uno del ancho que da una lista, en 24 bits. |
| `pl_make` | `shapes_make` | Los 10 fotogramas del avión, 8 del tanque y 7 del proyectil (punteros a las formas del cartucho): las líneas de cada fotograma de la primera no vacía a la última, desplazadas, en `pl` (`.single`); en `pl_trim` el k de la primera, las líneas vacías arriba, el número de líneas. |
| `bd_make` | `start` | Las filas del puente (del tipo 14, `o4`, cada desplazamiento) con AND con $77 y $DD por turnos, el patrón movido con la imagen (desplazamiento s: girado s puntos), como el `u4` del 48K y de la compilación turbo (movidos al dibujarlos): igual en las tres compilaciones. |
| `rl_masks` | `start` | `rl_dots` (el punto de un reloj), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | Los 64 caracteres del panel (`pn_font`) de 12 puntos de ancho en `pn_wfont` (banco 3). |
| `dk_gen` | `start` | Las filas desplazadas de las decoraciones en el banco 1 (`dk_tab`: según anchura y sitio del primer punto): para cada anchura y 4 desplazamientos (primer punto en 0, 4, 8, 12 de la palabra) se calculan la máscara y la imagen de cada fila, luego se guarda como 5 filas de palabras, cada una sobre su patrón (`dg_pats`: $FF, 0, los patrones de la orilla $DD, $77, $AA; el patrón AND la máscara, OR la imagen): 14 620 bytes. |
| `tk_make` | `start` | Los fotogramas del tanque desde las filas de `pl` con una máscara (sus puntos y los de al lado, una fila más arriba y abajo), movidos, en el banco 4: 4 bytes por fila (`TK_ROW` 8, `TK_N` 77 filas), el primero el byte a su izquierda (solo la máscara: el punto a la izquierda de un punto en el bit 7, como en el 48K y la compilación turbo). |
| `zz_make` | `start`, después de `tk_make` | Las líneas impares de las imágenes al revés (`o1`, `o2`, `pl`, `pl_missile`: según la dirección de la línea), para que `spr_draw` dibuje las líneas alternadas. |

## spr_draw.asm: los sprites sobre la imagen

`spr_draw` (la imagen en el banco 4, puesta en $A000 por `at_install`) recorre `spr_tab` en su
orden, por las entradas encendidas: el primer byte de su línea mediante `sd_rlo` / `sd_rhi`; la
imagen de un objeto (banco 7: el desplazamiento según el mapa + `sd_base` según tamaño, paridad y
desplazamiento); de un jugador (banco 3, o 4 para el tanque). Luego según el ancho (`SE_W` en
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
| `obj_off` | `display` | Las entradas de los slots apagadas (desenrollado). |
| `ds_obj` | `display`, por objeto (`render_late.asm`) | Su entrada en una pasada, los valores en registros: las líneas sobre el río (el byte bajo de `ds_rowp`: la línea de su imagen), el mapa por tamaño (0, 1, 2; + 4 el del ciclo impar: en uno sencillo según la paridad de X, en el depósito nunca, en el globo siempre), el ancho (3, 4, 7; 1 el del reactor por XOR), el punto de X (`sx_dot`). |
| `spr_players` | `display_done` | Las entradas de los jugadores: el avión (fotograma según `pl_trim`, `sp_seta`), la bala (8 líneas; su línea de `bl_tab`), el tanque (`sp_tank`), el misil del helicóptero, el proyectil. |
| `sp_set` | `ds_obj`, `spr_players` | El punto en la pantalla (`sx_dot` mediante DE: su byte y su desplazamiento), la paridad de un simple (+4); líneas por encima del río descartadas, por debajo no hay ninguna; la imagen de un jugador `pl_base` + 3 k; del misil `pl_missile + 4 s`; del tanque `sp_tk`. |
| `sp_seta` | `spr_players` | `sp_set` siempre con la imagen de los ciclos pares (la más gruesa). |

## panel_pn.asm: el panel, las decoraciones

| rutina | desde | qué y cómo |
|---|---|---|
| `pn_init` | `start` | El juego de caracteres del panel, como el juego lo construye en $0800 (la fuente del sistema y los caracteres del cartucho), en `pn_font`; dibujarlo todo. |
| `pn_frame` | `gf_c` | `panel_colours` (src/panel_colours.asm), `pn_reblink`; las posiciones cambiadas (`pf_dirty`), o todas 10 por fotograma (`pn_rest`; primero quitada la aguja); la aguja donde está ahora el combustible (movida: `needle_off`, `needle_put`). |
| `pn_char` | `pn_frame` | El código del carácter de una posición a `char_put` (en el 128K, `PN_GLYPH_BANK0`: el glifo aquí, 0 para el color que se apaga; en los demás en `char_put`). |
| `pn_reblink` | `pn_frame` | `panel_reblink.asm` (en el 128K en el código tardío, en la compilación turbo en el banco 3 por `panel_put.asm`, en el 48K allí también): el color que se apaga cambió (`pn_blink`): quitada la aguja, los caracteres de ese color dibujados de nuevo (apagados: no se ven). |
| `pd_init` | `start` | Para cada byte de 4 relojes de una decoración: las máscaras de sus 6 puntos, negra, de orilla y de borde (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: `src/ay_tones.asm` y `src/ay_one.asm` (un AY: POKEY 1 en A, 3 en C, 2 y 4 en B,
  2 antes que 4; `ay_out` solo los registros cambiados, `ay_shown`; `ay_resend` todos);
  `ay_noise` (`src/sound_ay_noise.asm`) en la imagen del banco 4, en $A600.
- `load_rom.asm`: el cartucho mediante TR-DOS (#3D13): unidad A, luego B; el catálogo se lee en el
  sitio de la RAM del Atari, RIVERRAI.D (en mayúsculas o minúsculas) se encuentra y se lee en
  $A000; un error del disco vuelve mediante `lr_derr` (la salida de TR-DOS al BASIC interceptada:
  `lr_hook`); sin el archivo, `lr_msg` y una tecla.
- `load_tap.asm` (`-DTAPE`, la compilación de la cinta): el cartucho desde la cinta con LD-BYTES
  de la ROM: el bloque siguiente de 8192 bytes (una cabecera antes de él se salta). Mientras tanto el mensaje sobre azul (`lr_msg`, sin esperar una tecla: `LR_NO_KEYS`), el borde azul entre las franjas; cargado, negro enseguida.
- `unpack.asm`: el descompresor de RIVERRAI.C (copiado a $6000) y los flujos comprimidos por
  `lz_pack.lua` en la compilación: banco 0, el programa, el código del banco 4.

## Los archivos propios de la build turbo

| archivo | qué |
|---|---|
| `cfg.inc` | Los módulos de la build: `PN_ONE_SCREEN` / `PN_TWO_SCREENS`, `PN_RING_C000` / `PN_RING_8000`, `PN_SPR_MOVED` / `PN_SPR_PLAIN`, `PN_DECO_MOVED`, `PN_COLOUR`; `BUILD_TURBO` elige los de la build turbo. |
| `pic_two.asm` (banco 7) | `pic_draw7`: la imagen en la pantalla no mostrada (B mientras se muestra A, si no A): `pt_hi` y `spr_draw7.scr` según la pantalla, el salto de `at_go` a `at_rows` o `at_rows_b` (los 18 bloques de las filas del color, un juego por pantalla), `at_pic`, las filas (`pd_rows`), las interrupciones apagadas todo el tiempo; en `pp_end` `spr_draw7`, `pic_show`. `pic_flip` (en el INT: `pn_copy`, la pantalla mostrada con `pn_7ffd`). `pn_copy`, `pn_char2`, `pn_cp2`: el sitio de la aguja en B entonces (`pn_bwas`) y ahora, las posiciones marcadas, cada una de A a B en dos bucles simples alrededor del final de la fila de caracteres. |
| `render.asm` (`PN_RING_8000`) | `pd_rows` (la página $8000): el banco 5 en $C000 para las filas de la pantalla A, el banco 7 se queda para las de B; `pd_end` (el del último bloque: su pila el guardián `pd_af`, banco 7, `pp_end`). |
| `spr_plain.asm` (banco 7, `SPR_DRAW_AT`) | `spr_draw7`: las entradas de `spr_tab`, las imágenes sin desplazar, las interrupciones desactivadas (`.ei`: devueltas como estaban), SP guardado en `sd_sp`. `.scr`: el primer byte de la fila en la pantalla dibujada; `.fits`: el código según el ancho y el desplazamiento, B y C las filas hasta el final del carácter y después, SP la imagen. Sencillos y jets `SP_ROW2` (`POP DE`, desplazados en E, D, A: a la derecha n < 5, a la izquierda 8 − n), dobles `SP_ROW3` (`POP DE`, `DEC SP`, `POP AF`; AF' parte del tercero), cuádruples `.w6` (3 `POP BC`, cada byte a través de `HT` con `SP_QB`), las filas con `INC H`, `DJNZ`, `.nx` (el carácter siguiente, de vuelta por `.nxj`), `.nxe` devuelve la pila. El tanque `.tk`: sus filas con `POP` (máscara m0-m2, imagen p0-p2), a la derecha (`.tkr`) o a la izquierda (`.tkl`) con las cadenas de pasos `.tsrm`, `.tsrp`, `.tslm`, `.tslp` (7 bytes por paso, una página, entradas por su byte bajo), sus finales (`.tsrmj` …) hacia las escrituras según su sitio (`.tktab`: todo en la pantalla; pasado el borde izquierdo los bytes 1-3; pasado el derecho 1-3 bytes desde la columna 31 hacia atrás); `.tkd` la fila siguiente. `.redge` un objeto pasado el borde derecho, `.rbe` el de la bala. ~26 300 ciclos por imagen (el jugador a toda velocidad desde el puente 50). |
| `spr_plain_init.asm` | Las imágenes hechas 1,5 veces más anchas en el arranque, sin desplazar: `shapes_make`, `pl_make` (en `u1`, `u2`, `u4`, `ppl`, `pmis`), `tk_make` (6 bytes por fila: su máscara y su imagen, ambas paridades, un punto a la derecha), la v de los mapas. |
| `sp_tank.asm` (banco 0) | `sp_tank`: la entrada del tanque (su fotograma en el banco 7). |
| `panel_put.asm` | `char_put` (`pc_char`), `needle_put` (`pc_needle`), `needle_off` (`pc_noff`): ambas builds; en la build turbo en el banco 3 con sus glifos, las posiciones marcadas en `pn_bits`, la aguja en `pn_any`. |
| `lm_rl.asm`, `lm_drot.asm`, `lm_runs.asm`, `lm_draw.asm`, `lm_emit.asm`, `lm_tables.asm`, `late_cq.asm`, `late_deco.asm`, `late_emit.asm` | El constructor de líneas dividido por partes, cada una incluida donde estaba en la build 128K (esa build idéntica byte a byte); la build turbo las ensambla en el banco 4 en $C000 (`lm_image`), `render_line` su entrada. |

## Los archivos propios de la build de 48K (`BUILD_48K`, en marcha)

| archivo | qué |
|---|---|
| `render48.asm` | La imagen del 48K: un anillo del código de las líneas. `render_line` (`rq_make`: color y decoración de la línea más nueva en `rq_new`; la línea 16 más vieja (`rl_line`) desde su entrada de `rq`: sus 30 bytes en `rl_buf`, su decoración con `pd_put`, luego `cl_gen`: su código desde la derecha, 15 `PUSH` y `JP (IY)`: $0000 con `PUSH AF`, $FFFF con `PUSH BC`, la primera otra palabra una vez en DE y `PUSH DE`, el resto por HL con `LD HL,nn` o `LD H,n` / `LD L,n` donde cambió un byte; la palabra en B, C, las palabras de DE y HL en sus propios `CP`, los `JR` a sus cargas cambiados una vez cargadas), `cl_make` (el código en el siguiente sitio del anillo, los trozos de `rv_regs` en unidades de 32 bytes, por `cl_tmp` donde al trozo le falta `CL_MAX`), `cl_drop` (las líneas más viejas cuyo código se sobrescribió: `cl_black`; `CL_AGE` las mantiene por debajo de 256), `pic_draw` (negra o `rv_draw`; los atributos del río desde la fila `RV_TOP`), `rv_draw` (los sprites en `CO_LST` en el orden del 128K: el de `spr_tab`, la bala, el misil, el obús y el tanque por sus claves, el avión el último; `co_sort`: ellos en `co_sq` por los pares de sus primeras filas; luego `co_run` en main48.asm: las filas del río de dos en dos desde una par (`rv_rows.two`), luego `co_mrow`: los sprites encendidos (`co_tab`, por sus sitios, $FF detrás) cada uno sus dos filas (`co_resume`), los que empiezan ahí (`co_nk`, `co_nkp`) entre ellos (`co_start`, en una pila libre de `CO_STK`); las filas sin sprites de una vez), `rv_rows` (filas de `rv_r1` a A, su bucle en los otros registros: HL' el final de la fila en la pantalla (`rv_ix`), DE' su línea en `ln_lo` (`rv_ln`), B' las filas que faltan; en cada una el código de la línea con `JP (IX)`, SP desde HL', la vuelta con `JP (IY)`; AF' guarda $0000), `sx_get`, `river_attrs`, `screen_attrs`. La INT (`int48.asm`) solo repone los 2 bytes de pantalla bajo SP; allí también `co_yield`, `co_resume`, `co_done` (BC, HL, IX, IY de un sprite en su pila); `ih_ahead`: un fotograma que m48 ejecutó antes de su INT (ese INT no ejecuta ninguno). |
| `spr_plain.asm` (`PN_48K`) | `spr_one`: una entrada dibujada (SP guardado, `.drawn`); `.ei` un NOP; las imágenes de los jugadores distinguidas de los mapas de los objetos en $80 (están en la página $8000). |
| `spr_plain_init.asm`, `sprites.asm`, `ds_obj.asm` (`PN_48K`) | `pl_make`: las líneas pares del avión y las del proyectil en `ppl`, las del tanque en la pantalla (`PL_TMP`) para `tk_make`; `sp_set`, `sp_seta`, `ds_obj` con `sx_get`. |
| `unpack.asm` (`PN_48K`) | En $6000: el flujo del banco 0, `load_rom`, el flujo del programa, `start`. |

Memoria (la build de 48K): $4000 la pantalla; $5B00 8 casillas (al arrancar `ay_fntsc`, no se
usa); $5C00 las variables (`ay_fpal` $5C8F), `spr_tab` $5E00, el código del ruido del AY
`ay_noise` $5EC0, los 128 bytes de la pila bajo $6000; $6000 la RAM del Atari (una casilla en
$60E0, `ln_lo`, `ln_hi` $6100, `rl_dots` $6300, las variables de `rq` $64C8, una casilla en
$64E0, otra en $6560, `rq` $6580, los glifos del panel `pn_wfont` $6B00, `pn_gmap` $6F00, 6
casillas en $6F40, 5 en $7040 tras los caracteres del panel, las tablas de colisiones $7100);
$8000 el programa (`render_line` $8291, `rv_draw` $87AC, `spr_draw7` $8F70) hasta $97B2, 2
casillas, `sm_map1` $9800, `INT_TABLE` $9B00, `u1` $9C01, `ppl` $A0F9, `TK_AT` $A273, 115 casillas
desde $A620 (allí el código del arranque hasta que ha corrido) hasta $B47F; $B48D los datos del
cartucho; $C000 el juego (banco 0: `ay_frame` $F780, `gf_mid` $FA22, `collide` $FCBD), 8 casillas
desde $FF00. 147 casillas en total, 146 necesarias.

## Las herramientas (`src/pentagon/tools/`)

- `pncheck.cpp`: ejecuta la build de prueba (`-DTEST`) en el Pentagon de Xpeccy+ junto al port en
  C++: el estado del juego, el generador del río y el panel después de cada fotograma; el código de
  cada línea del río se decodifica y se compara con la línea de la que se hizo, las líneas de cada
  imagen con sus líneas; el anillo nunca ocupa una línea que una imagen aún necesita. Sus opciones
  están en la cabecera del archivo.
- `mktrd.py`: el disco (TRD o SCL) con RIVERRAI.B, RIVERRAS (la prueba de velocidad), RIVERRAI.C (la
  build 128K), RIVERRAT (la build turbo) y, con la ROM, RIVERRAI.D.
- `mktap.py`: la cinta con el cargador en BASIC, "Speed", la build 128K, la build turbo y, con una
  ROM, el cartucho; `rom2tap.py`, `rom2trd.py`: tu ROM añadida a una cinta, a un disco.
- `pndetect.py`: la prueba de velocidad (un frame contado en $8000, 35 ciclos por cuenta; 3 000 o
  más: 7 MHz y más), para el disco y la cinta.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` por rutinas (`symmap.py`: dirección y
  banco en $C000 al nombre de una rutina).
- `cycles.py`: dos archivos `PNCYC` comparados: fotogramas y trabajo de los ciclos, los lentos.
- `beam.py`: las imágenes de `PNBEAM` respecto al haz: la ventana de cada una y su propio inicio.
  (contado desde el manejador del INT, 20-23 ciclos después del INT; los 17 989 del haz son la
  disposición del Pentagon en Xpeccy+). `PNMACHINE=ZX128`: los 14 365 del 128K y 228 por línea. `PNTURBO=2`: en ciclos del procesador, el doble que los del haz.
- `routes.sh`: las imágenes lentas en las semillas 1-27 del jugador inventado desde el puente 1
  (FRAMES fotogramas de juego: 8 600 llegan más o menos al puente 10, 18 500 más o menos al 20),
  por semilla, su número, la suma y la peor: la ganancia de un cambio se mide en todas, no en un
  recorrido.
- `pncheck` con la build turbo: PNMACHINE=P1024, SCORPTP, ATMTP (PNATMWAIT); las escrituras de los
  sprites comprobadas en sus sitios, el panel de B igual al de A cuando se muestra B;
  PNFRAMES (PNCOUNT), PNHEAVY con PNFRAMEPROF (PNFRAMEFROM), PNLONG, PNSHOT/PNSHOTN, PNSHOTHASH (PNHASH31).
- Las opciones de medida de `pncheck`: PNOVLO/PNOVHI (más imágenes en PNOVER), PNPHASE (sus ciclos
  por partes de la vuelta), PNSPRB, PNSND, PNSKIP (una línea por imagen: cuánto daría como mucho
  saltarse trabajo: bytes de los sprites sobre los vacíos, AY con el POKEY sin cambios, palabras
  que ya están en pantalla).
