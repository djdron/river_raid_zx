# El código fuente en ensamblador del port para el Pentagon, archivo por archivo

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | Español | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Para programadores de Z80 que quieran leer el código del port para el Pentagon o hacerlo más
rápido. El juego en sí (su lógica, el generador del río, la colocación de los objetos y las
colisiones, el driver de sonido) es el código que todos los ports comparten en `src/`;
[../CODE.es.md](../CODE.es.md) describe esas rutinas, y este documento solo dice lo que aquí
cambia. Lo propio del Pentagon, en `src/pentagon/` (la imagen detrás del haz, el código de las
líneas del río, los sprites, el panel, los tonos del AY, el arranque desde un disco TR-DOS), se
describe aquí rutina a rutina, con lo que cuesta. El resumen está en [README.es.md](README.es.md),
el porqué en [NOTES.es.md](NOTES.es.md).

## El Pentagon junto al Next y TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 a 3,5 MHz, 71 680 ciclos por fotograma, sin contención |
| El fotograma | un fotograma del juego por fotograma, la imagen activa de una vez (`apply`) | 2 fotogramas del juego por imagen: HALT, el trabajo, la imagen detrás del haz con las interrupciones apagadas (`main_frame`) |
| Memoria | ventanas de 8K o 16K en cualquier sitio | $4000 banco 5 y $8000 banco 2 fijos; solo cambia $C000 (`BANK n`: el valor de $7FFD escrito en el sitio) |
| El río | capa de color desplazada por hardware, una línea nueva escrita en su fila | la pantalla del Spectrum, en blanco y negro: cada línea convertida una vez en código que empuja sus 30 bytes (banco 3); una imagen ejecuta 160 |
| El color de la orilla por línea | una entrada de paleta por color | ninguno: negro, el borde un punto sí y otro no, el agua blanca |
| Sprites | sprites por hardware | puestos sobre el río por OR / XOR, sus imágenes ensanchadas y desplazadas al arrancar (bancos 7, 6) |
| El panel | el tilemap / la capa de tiles 1, el texto desplazable, el logotipo | las 3 filas de caracteres en las líneas de pantalla 160-191, escritas cuando cambian; sin texto desplazable ni logotipo |
| Sonido | POKEY emulado (DAC, General Sound, Covox), los tonos en el AY o los AY | solo los tonos puros en el AY |
| El cartucho | esxDOS / la tarjeta SD | TR-DOS: RIVERRAI.D en la unidad A o B |
| Herramientas | `nxcheck`, `tscheck` | `pncheck` (el núcleo Pentagon de Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/beam.py` |

## Las cifras

Ciclos a 3,5 MHz; una imagen tiene 2 fotogramas, 143 360 ciclos. `the work` de `pncheck` son los
ciclos sin HALT por fotograma: ~56 900 en el modo attract, ~58 600 para el jugador inventado desde
el puente 80, ~59 400 con `-stress` desde el puente 80. Las imágenes lentas (que toman 3
fotogramas) del jugador inventado desde el puente 5, sin poder estrellarse (`PNOVER=archivo`, luego
`tools/over.py archivo build/test.sym`): ~151 700 ciclos por imagen.

| rutina | ciclos | archivo |
|---|---|---|
| el código de las líneas (las líneas del río) | 38 100 | (banco 3) |
| `spr_draw` | 18 000 | render_init |
| `dh_pf` | 9 500 | dh_pf (compartido) |
| `display` | 9 900 | display_simple (compartido) |
| `cl_line` | 6 900 | render |
| `rl_run` | 6 800 | render |
| `ds_edge_test` | 5 800 | display_simple (compartido) |
| los bloques entre líneas (`pp_rows`) | 4 500 | (banco 5) |
| `sp_set` | 4 300 | sprites |
| `move_objects` | 3 000 | game (compartido) |
| `pic_sort` | 2 700 | render |
| `rl_make` | 2 400 | render |
| `dh_lists` | 2 200 | display_hits (compartido) |
| la espera antes de la imagen (`main_frame`) | 2 200 | river_raid |
| `ds_obj` | 1 800 | sprites |
| `rl_draw` | 1 600 | render |
| `sound_driver` | 1 500 | sound (compartido) |
| `ay_out` | 1 200 | sound_ay |

(`over.py` nombra una rutina por la etiqueta global más cercana por debajo de la dirección; el
código en el banco 3 es «the lines' code», el de los bloques «(pic_draw blocks)». El trabajo del
arranque cuenta en la primera imagen: déjalo fuera.)

## La memoria mientras corre el código

| dirección | banco | qué |
|---|---|---|
| $4000-$5AFF | 5 | la pantalla A |
| $5B00-$5C00 | 5 | la tabla IM 2 (257 bytes de $5C), el JP de la INT en $5C5C |
| $5C01-$5EEF | 5 | `rl_mask2`, `rl_mask` (en la página de `rl_buf`), `rl_buf`, las variables, `ay_fpal`, `pl_trim`, `spr_tab` (en $5E00), `bl_tab`, `sd_order`, `sd_rows` |
| $5F00-$5FFF | 5 | la pila |
| $6000-$7FFF | 5 | la RAM del Atari (su $0000-$1FFF); en sus huecos `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), `ov_exp4` ($0600), las tablas de las colisiones (HT, $0A00, $1000-$1FFF), `pp_rows` ($0B00-$0FFF) |
| $8000-$8A2B | 2 | el programa: el fotograma, la imagen, las variables; `ov_exp2` en $8800 |
| $8A2C-$9DFF | 2 | el código y las tablas del arranque (`S1_ODD`, `D3`, `S1_EVEN`): libre una vez ejecutado |
| $9E00-$9FF1 | 2 | `spr_draw`, copiado ahí al arrancar |
| $A000-$BFFF | 2 | el cartucho; sus datos usados desde $B48D |
| $C000-$FFFF | 0 | el juego (hasta $ECF6), las tablas de las líneas (`eg_*`, `bg_*`, `edge_*`, ...), las variables, `pn_font` (solo del arranque) |
| $C000-$FEFF | 3 | el código de las líneas del río (el anillo) |
| $C000-$F8FF | 7 | `sm_map1/2/4`, las imágenes de los objetos `o1`, `o2`, `o4` |
| $C000-$EAEF | 6 | `pn_wfont` (los caracteres del panel ensanchados), las imágenes de los jugadores `pl`, `pl_missile` |

Los bancos 1 y 4 están libres, igual que $F900-$FFFF del banco 7 y $EAF0-$FFFF del banco 6.

## El ciclo

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: el ciclo empieza en una INT; la INT solo termina el HALT (`irq`: `RET`, las
   interrupciones siguen apagadas).
2. `gf_c` del fotograma de la imagen anterior (tras el primer ciclo, `gf_due`): `vbi`, `pn_frame`,
   `ay_frame`, `step_done` (ahí las comprobaciones comparan el juego).
3. `gf_a` del fotograma siguiente (`spr_on` 0): `read_input`, `prepare`, `display`, `display_done`.
4. Una imagen lista (`pic_phase`): `pic_sort`, la espera, `pic_draw`. La espera: (24 000 − 9 500 −
   1 750 × los sprites) ciclos, 2 500 más para una imagen toda negra, nunca menos de 0; 26 ciclos
   por paso. En un fotograma de reinicio (`gf_busy`) no se cuentan los sprites.
5. `gf_b` (`main_loop`, o durante un reinicio `clear_layer2_page` y `finish_reset`) y `gf_c`.
6. El fotograma de la imagen siguiente (`spr_on` 1): `gf_a` (su `display` pone las entradas de los
   sprites, `display_done` la línea de arriba `rd_top` y las entradas de los jugadores), `gf_b`;
   `pic_start`.

## Los archivos compartidos (`src/`)

Iguales para todas las máquinas salvo donde lo dice `PNBUILD`:

- `river_gen.asm`: `dl_deco` llama a `pn_deco` (la línea de una decoración a la imagen de la línea).
- `spans.asm`: `spans_clear` llama a `img_clear` (el código de cada línea negro).
- `play.asm`: `read_input` como el de TS-Conf (sin CAPS + 1, CAPS + 2, segundo Kempston, mando de
  Mega Drive); su CAPS + 3 aquí no hace nada.
- `game.asm`: `tm_colour` escribe el borde (puerto $FE).
- `vars.inc`: la RAM del Atari en $6000 (`ATARI_BASE`), `TEXT_LO` movido más arriba dentro de ella.

## river_raid.asm: el arranque, el ciclo, la INT

| rutina | llamada | qué y cómo |
|---|---|---|
| `start` | RIVERRAI.C, tras `unpack` | `load_rom` (las compilaciones en disco), DI, los atributos de la pantalla A negros, el borde negro en una INT, la pila, IM 2; `init_tables`, `screens_init`, `shapes_make`, `spr_install`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `ay_tables`, `ay_off`, la semilla de RANDOM, luego `restart`. |
| `restart` | `start`, un reinicio | `tv_setup`, `img_clear`, las variables, `start_attract`; cae en `main_frame`. |
| `main_frame` | — | El ciclo de arriba. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Un fotograma del juego en tres partes (el `main_frame` del Next y TS-Conf sin sus imágenes): el inicio hasta el display, el bucle principal, el resto. `gf_busy`: el camino de reinicio del fotograma, elegido en `gf_a` y guardado para `gf_b`. |
| `irq` | la INT | `RET` (`irq_copy`, lo mismo: para las comprobaciones). |
| `clear_layer2_page` | `gf_b` durante `busy` | Los dos fotogramas de una imagen negra de TS-Conf, en cuenta atrás (`l2_clear`, `l2_wait`): `pic_start` los dibuja negros. |
| `BANK n`, `BANK_BC n` (macros) | en todas partes | El banco n en $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC conserva BC). |

## render.asm: las líneas del río, la imagen, el panel

| rutina | llamada | qué y cómo | ciclos |
|---|---|---|---|
| `display_done` | `gf_a` | En el fotograma de la imagen: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | El código de cada línea `black_code`, el anillo desde su principio. | |
| `render_line` | `push_line` | `rl_make` (banco 0 puesto: los números de la línea), luego el banco 3 para `cl_line`, otra vez el banco 0. | |
| `rl_make` | `render_line` | Los 8 números de la línea (sus huecos de agua y orilla: `eg_*`, `bg_*` en `span_top`) a `rl_n`; sus patrones según los 2 últimos bits de su sitio (`drot`: orilla, borde, agua); `rl_draw` a `rl_buf`; la línea de una decoración (`pd_on`: la puso `pn_deco`) encima mediante `rd_c0`-`rd_c3` (sus constantes puestas para la línea: lo que orilla, borde y negro cambian en el patrón del agua). | 1 200 por línea |
| `rl_draw` | `rl_make` | Los 30 bytes de la línea en una pasada desde la izquierda: la orilla, los 4 ciclos de borde a cada lado de cada hueco de agua, el agua, cada tramo hasta su final (`rl_run`). | |
| `rl_run` | `rl_draw` | Un tramo de un patrón desde el final del anterior hasta el ciclo A (`rl_dots`: su punto): el primer byte con máscara (`rl_mask`, `rl_mask2`), los bytes enteros de en medio con un salto a un relleno desenrollado (`.fill`, 2 bytes de código por byte), los puntos del último guardados para el tramo siguiente. | |
| `cl_line` | `render_line` | El código de la línea en el siguiente sitio del anillo (desde el principio donde no cabría el más largo), su sitio a `ln_lo` / `ln_hi` según su número. Desde la derecha: la palabra en DE: `PUSH DE`; $FFFF: `PUSH BC`; si no, `LD DE,nn` / `PUSH DE`; luego `LD HL` con el código de la línea anterior, `JP (IY)`. | 3 500 por línea |
| `row_addr` | el panel, `pp_make` | El primer byte del río de la línea B en la pantalla A. | |
| `pic_start` | `main_frame` | Toda negra (`pc_black`: los dos fotogramas del reinicio, los colores apagados) o no; `pc_code` el código de la línea de la segunda fila (`ln_lo` en `rd_top + 1`, o `black_code`); `PIC_READY`. | |
| `pic_sort` | `main_frame`, antes de la espera | Las entradas de sprites encendidas, por su primera línea (inserción, estable), a `sd_order`, luego $FF; sus líneas en `sd_rows` (32 más allá), cuántas en `sd_order + 31` (para la espera). | 2 700 |
| `pic_draw` | `main_frame` | Banco 3; la línea de arriba negra; BC $FFFF; la pila guardada; `JP pp_rows` (el bloque de la línea 1); en `pp_end` la pila de vuelta, `spr_draw`, banco 0. La primera imagen pone los atributos de la pantalla A (`screen_attrs`). Sin sprites sobre una imagen toda negra; tras ella un bucle hasta más de un fotograma (`PIC_BLACK_PAD`), para que también pase la INT siguiente. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: una línea negra. | |
| `char_put` | `pn_char` | El carácter de la posición A del panel, glifo L: los 12 puntos de sus líneas (`pn_wfont`, banco 6 puesto) en su byte de la pantalla A (uno impar desde la mitad de un byte), 8 líneas. | |
| `needle_put` | `pn_frame` | La aguja del combustible (3 puntos, 10 líneas) en el ciclo A por OR. | |
| `screen_attrs` | `pic_draw` | Los atributos: las columnas del río y del panel papel blanco, tinta negra, el resto negro. | |

Aquí están también los sitios de las imágenes de los sprites (`SHAPES_FROM`, `O1_N`, `O2_N`,
`O4_N`, `PL_N`, `SPR_BANK`, `PL_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pl`, `pl_missile`)
y el de `sd_list`.

## render_init.asm: el trabajo del arranque, y spr_draw

| rutina | llamada | qué y cómo |
|---|---|---|
| `screens_init` | `start` | El bitmap de la pantalla A borrado (sus atributos negros hasta la primera imagen). |
| `shapes_make` | `start` | Banco 7 puesto. Las tablas: `S1_EVEN`, `S1_ODD` (los 8 puntos de un byte como 12, según la paridad del primer ciclo), `D3` (cada punto 3). Las líneas de los objetos marcadas en `sm_map1/2/4` por tipo (sus clases, en ambos sentidos, y las de las explosiones); `.map` da a cada línea marcada su j y la hace: `.s1` (`.single`: ambas paridades, 8 desplazamientos: `o1 + 3 j` en 16 bloques de `O1_N` × 3), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`: los dos bytes de `ov_exp2`, D3 de cada uno), cada una mediante `.moved` (los bytes, luego 7 veces un punto más a la derecha). Banco 6 puesto: `pl_make`, el misil (`pl_missile`, 8 × 4 bytes), la línea de la bala (`bl_tab`, `.bl8`). |
| `stretch` | `shapes_make` | Los 8 puntos de un byte, cada uno tan ancho como dice una lista, en 24 bits. |
| `pl_make` | `shapes_make` | Los 10 fotogramas del avión, los 8 del tanque y los 7 del proyectil (los punteros de forma del cartucho): las líneas de cada fotograma desde la primera no vacía hasta la última desplazadas a `pl` (una tras otra, k desde 0, `.single`); en `pl_trim` el k de la primera, las líneas vacías encima, las líneas. |
| `pp_make` | `start` | `pp_rows`: las líneas 1-159, 8 bytes cada una: `LD SP` con el final de la línea en la pantalla A, `LD IY` con el bloque siguiente (el del último, `pp_end`), `JP (HL)`. |
| `rl_masks` | `start` | `rl_dots` (el punto de un ciclo), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | Los 64 caracteres del panel (`pn_font`) de 12 puntos de ancho a `pn_wfont` (banco 6). |
| `spr_install` | `start` | `spr_draw` a $9E00 (tras las tablas del arranque). |
| `spr_draw` | `pic_draw` | Por cada entrada de `sd_order`: la dirección de su línea en la pantalla A calculada en el sitio; sus campos (`spr_tab`, una página); la imagen de un objeto: banco 7, `.place` (el j de su mapa, luego `o1 + 3 j` por paridad y desplazamiento, `o2 + 4 j`, `o4 + 7 j` por desplazamiento: las tablas `.t1`, `.t2`, `.t4`); la de un jugador: banco 6, la imagen de su entrada. Luego según su ancho: `.w3` (3 bytes por OR), `.x3` (3 por XOR), `.w4`, `.w7`, `.b1` (la bala: sus 3 bytes de la entrada, en cada línea); una línea más abajo (`SD_ROW`). |

## sprites.asm: las entradas de los sprites

Una entrada (8 bytes, `SE_*`): su primera línea sobre el río ($FF: apagada), sus líneas, su byte,
su desplazamiento (0-7), el de la bala, su ancho (3, 4, 7; 1: simple por XOR; 2: la bala), su
imagen (la de un objeto: su línea y tamaño; la de un jugador: la dirección en el banco 6). `SPR_N`
= 16: 11 ranuras, 5 jugadores.

| rutina | llamada | qué y cómo |
|---|---|---|
| `obj_off` | `display` | En el fotograma de la imagen: las entradas de las ranuras apagadas. |
| `ds_obj` | `display`, por objeto | Su entrada: la línea (`ds_rowp`), el mapa de su tamaño (0, 1, 2), el ancho (3, 4, 7), `sp_set`; la de un reactor por XOR (`sp_xor`). |
| `spr_players` | `display_done` | Las entradas de los jugadores: el avión (su fotograma según `pl_trim`), la bala (8 líneas; su línea de `bl_tab` a la entrada), el tanque (XOR), el misil del helicóptero, el proyectil del tanque. |
| `sp_set` | `ds_obj`, `spr_players` | El punto de la pantalla (el del río: 8 + k + (k + 1) / 2, k = X − 48), su byte y desplazamiento; la paridad de uno simple (+4); las líneas sobre el río fuera, ninguna pasado él; la imagen de un jugador: `pl + (8 p + s) PL_N 3 + 3 k`; la del misil `pl_missile + 4 s`. |

## panel_pn.asm: el panel, las decoraciones

| rutina | llamada | qué y cómo |
|---|---|---|
| `pn_init` | `start` | El juego de caracteres del panel como el juego lo construye en $0800 (la fuente del OS y los símbolos del cartucho) a `pn_font`; todo el panel por dibujar. |
| `pn_frame` | `gf_c` | Las posiciones cambiadas (`pf_dirty`), o todas de 10 en 10 por fotograma (`pn_rest`); la aguja donde está ahora el combustible. |
| `pn_char` | `pn_frame` | El código de carácter de una posición a su glifo, `char_put`. |
| `pn_deco` | `dl_deco` | La línea de una decoración en la línea que se hace (su byte, ancho, bitmap) para `rl_make`. |
| `pd_init` | `start` | Por byte de los 4 ciclos de una decoración: las máscaras de negro, orilla y borde de sus 6 puntos (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: los registros del AY para `ay_tones.asm` (un chip: el 1 de POKEY en A, el 3 en
  C, el 2 y el 4 en B, el 2 antes que el 4); `ay_out` (los 10 registros usados), `ay_off`;
  `ay_fpal`, la tabla de los tonos.
- `load_rom.asm`: el cartucho por TR-DOS (#3D13): unidad A, luego B; el catálogo leído en el sitio
  de la RAM del Atari, RIVERRAI.D (en mayúsculas o minúsculas) encontrado y leído a $A000; un error
  de disco vuelve por `lr_derr` (el camino de TR-DOS al BASIC interceptado: `lr_hook`); sin él,
  `lr_msg` y una tecla.
- `unpack.asm`: el desempaquetador de RIVERRAI.C (copiado a $6000) y los flujos empaquetados por
  `lz_pack.lua` al ensamblar: el banco 0, luego el programa.

## Las herramientas (`src/pentagon/tools/`)

- `pncheck.cpp`: ejecuta la compilación de prueba (`-DTEST`) en el núcleo Pentagon de Xpeccy+ junto
  al port a C++: el estado del juego, el generador del río y el panel tras cada fotograma; el
  código de cada línea del río decodificado y comparado con la línea de la que se hizo, las líneas
  de cada imagen con sus líneas; el anillo nunca toma una línea que una imagen aún necesita. Sus
  opciones están en la cabecera del archivo.
- `mktrd.py`: el disco (TRD o SCL) con RIVERRAI.B, RIVERRAI.C y, con una ROM, RIVERRAI.D.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` por rutina (`symmap.py`: la dirección y el
  banco en $C000 al nombre de una rutina).
- `beam.py`: las imágenes de `PNBEAM` frente al haz: la ventana de cada una y su propio inicio.
