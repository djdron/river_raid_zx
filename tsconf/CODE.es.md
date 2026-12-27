# El código fuente en ensamblador del port para TS-Conf, archivo por archivo

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | Español | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Para programadores de Z80 que quieran leer el código del port a TS-Conf o hacerlo más rápido. El juego en sí (la lógica, el generador del río, la colocación de los objetos y las colisiones, el driver de sonido) es el código que comparten los dos ports en `src/`; [../CODE.es.md](../CODE.es.md) describe esas rutinas, y este documento solo dice qué es distinto aquí. Lo propio de TS-Conf, en `src/tsconf/` (la imagen, el color de la orilla por línea, los sprites, el panel, el sonido en una General Sound o un Covox, el arranque desde una tarjeta SD), se describe aquí rutina a rutina, con lo que cuesta. La visión general está en [README.es.md](README.es.md).

## Las dos máquinas comparadas

El mismo juego, dos formas de mostrarlo. Qué difiere y dónde se ve en el código:

| | ZX Spectrum Next | TS-Conf (ZX Evolution) |
|---|---|---|
| Procesador | Z80N a 28 MHz (3,5 / 7 / 14 / 28), interrupciones desactivadas: el fotograma consultando la línea del raster | Z80 a 14 MHz (3,5 / 7 / 14), caché activada; la interrupción del fotograma, IM 2, desplazada por el fotograma de un evento al siguiente |
| Instrucciones Z80N | `nextreg`, `mul`, `outinb`… | ninguna: un registro es `ld bc,puerto / out (c),a`; `mul` no hace falta |
| Memoria | slots de 8K (MMU, NR $50–$57) | ventanas de 16K (PAGE0–PAGE3); la ventana 0 es RAM escribible (MEMCONFIG), así que la RAM del Atari está en $0000 |
| El río | Layer 2, 320×256, 8 bits, por columnas: una línea son 320 escrituras columna abajo, 10 páginas por turno | 16 colores, 320×240, una línea de la imagen de 256 bytes (2 puntos por byte): una línea son 160 bytes a lo largo de la línea, una página, rellenada sobre todo por el DMA |
| Desplazamiento | NR $17, un anillo de 256 líneas | GYOFFS, un anillo de 512 líneas (`scroll` de 9 bits) |
| El color de la orilla por línea | las entradas 1 y 4–10 del Layer 2, fijadas una vez; los puntos de la orilla de una línea con la entrada de su color (`line_bank`) | las entradas 1 y 9–15 de una paleta (PALSEL 0, CRAM), fijadas una vez; los puntos de la orilla de una línea con la entrada de su color (`line_bank`) |
| Sprites | 128 patrones de 16×16, 4 u 8 bits, escala ×2 ×4; un objeto es un sprite por cada 16 líneas, una decoración 6 sprites; los puestos de la lista fijos | una única memoria de imágenes de 512×512 a 4 bits (SGPAGE), cualquier tamaño hasta 64×64, sin escala: cada imagen se guarda con 16, 32 y 64 puntos de ancho; un objeto es un sprite, una decoración dos; las entradas del SFILE fijas |
| Colores | NR $41 etc., 9 bits | la CRAM a través de la ventana FM en $E000 (`CRAM_SHADOW`): los colores y la lista de sprites (SFILE) en $E200 son simples escrituras en memoria |
| El panel y el rótulo desplazable | el tilemap sobre todo, su desplazamiento Y y X desde el Copper; el rótulo un anillo de tiles + un sprite en la unión | la capa de tiles 1: los caracteres como tiles dibujados una vez (un carácter dos tiles), el juego escribe solo el mapa; su Y no cambia nunca (T1YOFFS 6), su X la del panel, desde la fila del rótulo la del rótulo (T1XOFFS por la interrupción del fotograma); el rótulo un anillo de 32 caracteres sobre los 512 puntos del mapa; la capa de tiles 0 el gris bajo los caracteres y el negro sobre el río y debajo |
| Sonido | los ruidos del POKEY en un anillo, el zxnDMA al DAC (`pokey_frame` en la CPU principal justo después de `apply`, ~22 000–34 000 de sus ciclos a 28 MHz por fotograma); tonos puros en 3 AY | tonos puros en 2 AY (el mismo código, `src/ay_tones.asm`); el resto en el propio Z80 de una General Sound (`src/tsconf/gs/`): la CPU principal envía 8 bytes por fotograma (~5 000 con el controlador y los AY). Sin tarjeta, en el Covox: la CPU principal ejecuta `pokey_frame` hacia un anillo, la INT de línea lo saca al puerto $FB (~48 000 ciclos por fotograma la INT; el anillo lo llena el DMA). |
| El cartucho | esxDOS: River_Raid.rom desde la carpeta del programa | código propio para SD y FAT16/FAT32: se recorre la tarjeta (Wild Commander no da carpeta) |
| TV | 50 o 60 Hz (CAPS + 1) | solo 50 Hz: el fotograma de la placa |
| Limpiar la imagen | PUSH, dos páginas del Layer 2 por fotograma | el relleno del DMA, media imagen por fotograma |
| Herramientas | `nxcheck` (núcleo del Next), `NXHISTALL` + `tools/prof.py` | `tscheck` (núcleo TSConf), `TSHISTALL` + `src/next/tools/prof.py` |

## Las cifras

Los tiempos son ciclos del núcleo TSConf a 14 MHz (el reloj de la CPU), un fotograma tiene
~286 800. Del histograma de tscheck (`TSHISTALL=archivo`, luego `python3 src/next/tools/prof.py
build/test.sym archivo 60`, dividido entre los fotogramas), en la compilación de la
verificación (`-DTEST`: el código del juego; la memoria de pantalla no existe en ninguna de las
dos). Con un General Sound, así que los ruidos no le cuestan nada a la CPU principal. Dos
pasadas:

- **A**: bot 1, 3 000 fotogramas desde el inicio: el trabajo ~35 900 por fotograma de media,
  ~54 500 como máximo;
- **B**: `-stress` desde el puente 80, 6 000 fotogramas (`TSBRIDGE=80 TSGHOST=1 NXGAME=1 … -bot
  1 -stress`: todos los slots ocupados, velocidad máxima, disparando siempre): ~58 800 de
  media, ~77 900 como máximo.

El trabajo va desde el inicio de `apply` (tras `wait_frame`) hasta `frame_done`: todo menos la espera de la INT del fotograma. Las partes de abajo salen del histograma, que cuenta cada instrucción: también `apply` y las INT.

Por partes (A / B):

| parte | A | B |
|---|---|---|
| la visualización: colocación de objetos y colisiones, los sprites de los objetos (`display`, `ds_*`, `dh_*`, `hit_*`, `obj_off`) | 15 000 | 29 400 |
| líneas nuevas del río (`river_gen`, `render_line`, `line_done`, `push_line`) | 4 200 | 9 800 |
| los demás sprites (`build_sprites`, `pl_*`, `deco_*`, `sfile_put`) | 2 600 | 3 400 |
| `apply`, el panel y las interrupciones (`apply`, `panel_frame`, `panel_draw`, `irq`, la impresión del panel) | 5 100 | 5 200 |
| sonido (`sound_driver`, `snd_*`, `gs_*`, `ay_*`) | 4 900 | 5 200 |
| la lógica del juego y el resto (`move_objects`, `main_loop`, `random_step`, `vbi`, …) | 5 600 | 7 200 |

Las rutinas más costosas (A / B):

| rutina | A | B | archivo |
|---|---|---|---|
| `display` (código propio) | 4 400 | 8 600 | display_simple |
| `ds_obj` | 2 400 | 5 700 | display_objs |
| `ds_edge_test` | 1 700 | 5 400 | display_simple |
| `dh_pf` | 2 100 | 4 500 | dh_pf |
| `render_line` | 1 600 | 3 800 | render |
| `move_objects` | 1 100 | 2 100 | game |
| `gs_send` + `gs_wait_c` + `gs_wait_d` | 2 200 | 2 100 | sound_gs |
| `panel_frame` | 1 600 | 1 600 | panel_ts |
| `dh_lists` | 1 400 | 1 400 | display_hits |
| `scroll_objects` | 500 | 1 100 | river_gen |
| `ay_out` | 1 300 | 1 300 | sound_ay |
| `draw_line` | 500 | 1 200 | river_gen |
| `build_sprites` | 900 | 1 000 | sprites |
| `apply` (código propio) | 1 000 | 1 000 | river_raid |
| `pl_sprite` | 500 | 1 000 | sprites |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `dh_obj` | 300 | 800 | display_hits |
| `irq` | 800 | 800 | river_raid |
| `deco_frame` | 600 | 800 | sprites |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 800 | ay_tones |
| `obj_off` | 400 | 400 | sprites |
| `hit_setup` | 100 | 300 | display_hits |
| `sfile_put` | 300 | 300 | river_raid |
| `panel_draw` | 200 | 200 | panel_ts |

A 7 MHz (`TSSPEED=1`, ~143 400 ciclos por fotograma) el trabajo son las mismas instrucciones:
`-stress` desde el puente 80 ~47 600 de media, ~66 400 como máximo, ninguno tarde; a 3,5 MHz
(`TSSPEED=0`, ~71 700 por fotograma) bot 1 ~28 000 / ~43 100 y `-stress` desde el inicio
~27 200 / ~42 500, ninguno de 3 000 tarde; `-stress` desde el puente 80 ~47 200 / ~65 800 en
6 000 fotogramas, tampoco ninguno tarde.

(`prof.py` toma el nombre de una rutina de la etiqueta global más cercana por debajo de la
dirección. Las direcciones por debajo de $4000 son el trabajo del arranque en INIT_PAGE: déjalas
fuera.)

## La memoria mientras se ejecuta el código

Ventanas de 16K y las páginas que contienen (las páginas de 16K de la placa):

| ventana | dirección | normalmente | remapeada por |
|---|---|---|---|
| 0 | $0000–$3FFF | 1 (`ATARI_PAGE`): la RAM del Atari en las direcciones del original | al arrancar: 3 (`INIT_PAGE`: allí se ejecutan `sprite_pics.asm`, `gs_load.asm`, `load_rom.asm`) |
| 1 | $4000–$7FFF | 5 (`WORK_PAGE`): $4000 libre (`SPANS`: el búfer de sectores de load_rom al inicio), búferes desde $6000 (`ov_exp2/4`, `eg_*`, `bg_*`, `edge_lo/hi`, `edge2_*`, `rnd_tab`), la fuente del SO en $7D00 | `render_line`: una página de la imagen del río (32–47); `panel_draw`: el mapa de tiles (7); al inicio también los tiles (8) y las imágenes de los sprites (24–31); siempre vuelve a 5 |
| 2 | $8000–$BFFF | 2 (`CODE_PAGE`): código hasta ~$9C35, el cartucho en $A000 | — |
| 3 | $C000–$FFFF | 6 (`HIGH_PAGE`): código hasta ~$DFF5, luego en $E000 la ventana FM (`CRAM_SHADOW`: CRAM $E000–$E1FF, el SFILE $E200–$E3FF; las escrituras van también a la RAM de debajo), tablas y variables hasta ~$F59A, luego `spans.asm` (por debajo de $E000 ya no cabe código), la pila, los vectores IM 2 en $FE00 | — |

Las imágenes: el río desde la página 32 (`VID_PAGE`, 16 páginas: 512 líneas de 512 bytes, de
cada una se ven 320 puntos), el mapa de tiles (las dos capas) en la página 7, los puntos de los
tiles (los de la capa 0 y los caracteres del panel) desde la página 8, los 512×512 puntos de
los sprites en las páginas 24–31 (`SGPAGE`), los cocientes de `pk_channel` en el Covox en las páginas 48–79 (`DIV_PAGE`). El código de INIT_PAGE acaba en ~$0D68, los
búferes de la página de trabajo en $7600. La ventana FM está encendida para siempre: nada más
puede usar $E000–$E3FF, y $E400–$E4FF son sus registros (`palette_lo` está allí, solo leída).

## El fotograma

`main_frame` (river_raid.asm), en cada fotograma:

1. Una instantánea de lo que muestra la imagen de este fotograma (`scroll`, los colores del borde y del agua, el jugador), `read_input`.
2. Normalmente: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Durante un reinicio (`busy`): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` en el último) → `vbi`.
3. `wait_frame`: HALT hasta que haya llegado la interrupción del fotograma (`frame_flag`), en `FRAME_LINE`, debajo del panel.
4. `apply`: todo lo construido entra en vigor (el desplazamiento, el sonido, los colores, el
   SFILE y el evento de la interrupción para el fotograma que viene).
5. `panel_draw`: los caracteres del panel que cambiaron y los nuevos del rótulo, en el mapa de
   la capa de tiles 1, justo después de `apply`: el mapa es el que se muestra y la INT del
   fotograma llega justo encima del panel, así que hay que escribirlos antes de que llegue el haz
   (a 3,5 MHz las muestras del Covox, hechas primero, lo dejaban pasar).
6. `snd_frame`: el sonido del fotograma ahora mostrado, como el `pokey_frame` del Next justo después de su `apply`: los tonos de los AY enviados enseguida; en el Covox también sus muestras (`cvx_frame`); una tarjeta hace las suyas cuando `apply` le envía los registros.

Mientras se dibuja la imagen la interrupción llega dos veces, en los eventos de la lista que
armó `apply` (`ev_panel`): EV_T1X en la fila del rótulo (la X de la capa de tiles 1, T1XOFFS),
luego la del fotograma (EV_END) bajo el panel. Cada una llega en el borde derecho de la línea
anterior (HSINT = 208), y T1XOFFS se toma desde la línea siguiente a la próxima, así que el
rótulo está en su sitio a cualquier velocidad de la CPU y esté donde esté el trabajo. El panel
no necesita otra interrupción: la Y de la capa de tiles 1 no cambia nunca y su X desde arriba
del fotograma es la del panel (`river_regs`). Los colores de la orilla tampoco: los puntos de
cada línea están en la entrada de su color de la única paleta.

### Sonido e INT en el fotograma

El orden común del fotograma está en «El orden en el fotograma» en [../CODE.es.md](../CODE.es.md). Lo propio de TS-Conf:

- Todo el tiempo, por encima del código del fotograma, llega la INT en los eventos: el texto que se desplaza (EV_T1X), luego la del fotograma (EV_END) bajo el panel. Con el Covox además `line_int`: ~320 veces por fotograma saca la siguiente muestra del anillo (apagado a 3,5 MHz).
- `apply`, justo después de `wait_frame`: `river_regs` (desplazamiento y colores del fotograma), `panel_frame` (números del panel, texto que se desplaza), `sfile_put` (los sprites al SFILE por DMA); con el General Sound además `snd_out` (los registros de la tarjeta).
- `panel_draw`: los caracteres cambiados al mapa que se muestra, antes de que llegue el haz.
- `snd_frame`. Con el General Sound solo los tonos AY. Con el Covox `cvx_frame` → `pokey_frame`: los canales POKEY (`pk_channel`, luego `pk_noise` o `pk_g4`) ponen sus saltos en el anillo; el DMA borra un trozo del anillo mientras se calculan los tonos AY (`ay_frame`); `snd_sum` convierte los saltos en niveles.

---

## Los archivos comunes (`src/`)

El código del juego, un solo archivo para las dos máquinas; lo que difiere va bajo `ifdef NEXTBUILD` (el Next) o `ifndef NEXTBUILD`:

- `river_gen.asm`, `panel.asm`, `display.asm`, `display_simple.asm`, `display_hits.asm`, `dh_pf.asm`, `spans.asm`, `vars.inc`, `font.inc`, `random.inc`, `poly.inc`: iguales para ambas.
- `game.asm`: `tm_colour` escribe aquí BORDER (una entrada de CRAM: `TM_*` son las entradas libres del grupo 11 desde la 2, sus colores los pone `tm_cram`), y `TM_COLOUR` lo llama solo mientras T está activo; `push_line` mueve `scroll` en un anillo de 512 líneas (9 bits) y dibuja en la línea de la imagen `scroll + RIVER_TOP`.
- `play.asm`: `clear_layer2_page` cada máquina tiene el suyo (aquí en river_raid.asm, el DMA); `read_input` aquí sin CAPS + 1 (no hay 60 Hz), CAPS + 2 (sonido apagado), el segundo Kempston y el mando de Mega Drive; su CAPS + 3 pasa por turno tres velocidades (14, 7, 3,5 MHz), también en el Covox (`cpu_spd`: a 3,5 `cvx_frame` no hace muestras, todo el sonido en el primer AY).
- `sound.asm`: aquí solo `sound_driver` y `sound_random`; el `pokey_frame` del Next y el DMA van bajo `ifdef NEXTBUILD`.
- `sound_pulses.asm`, `sound_handlers.asm`, `pokey_ring.asm`: las muestras de POKEY en otro procesador: el programa de la General Sound (`src/tsconf/gs/gs_pokey.asm`, `-DGSBUILD`) y el sonido en el Covox (`sound_covox.asm`) incluyen ambos `pokey_ring.asm`; sin `mul` (sumas), y el puntero del contador de 17 bits da la vuelta en $C0 en la tarjeta (sus 16K en $C000), en $0000 en los demás casos.
- `display_objs.asm`, `render.asm`, `sprites.asm`, `load_rom.asm`, `unpack.asm`, `river_raid.asm`: cada máquina tiene los suyos (aquí en `src/tsconf/`, abajo), con los nombres del Next donde hacen el mismo trabajo; `ds_obj` escribe la única entrada SFILE de su slot (`spr_obj`) desde `obj_pic` (el del Next, los dos sprites del slot).
- `vars_shared.asm`, `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm`, `lr_msg.asm`, `dh_tables.asm`, `game_frame.asm`, `pics.asm`, `vars_pics.asm`, `pl_sprites.asm`, `line_bank.asm`, `char_sets.asm`, `ds_obj.inc`, `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc`: lo que Next y TS-Conf (parte también el Pentagon) hacían igual, un archivo por cosa, aquí en cualquier página con sitio ([../CODE.es.md](../CODE.es.md), *El código de máquina que comparten los ports*).

Las rutinas comunes se describen en [../CODE.es.md](../CODE.es.md); sus costes aquí están en la tabla de arriba.

## river_raid.asm: el fotograma, el arranque, la interrupción, los colores

El archivo principal: los puertos de la placa, la memoria, las páginas, los `include`, el
fotograma, la interrupción, `apply`, las paletas del río, variables y búferes.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `start` | al cargar | 14 MHz y la caché (SYSCONFIG $06), ventana 0 RAM (MEMCONFIG $0E), las páginas, `screen_black`, `load_rom` (compilaciones SPG), `init_tables`, `init_video`, las imágenes de los sprites (`obj_pics`, `pl_pics`, `panel_pics`, `deco_pics`), `gs_load`, luego la RAM del Atari en la ventana 0, `panel_init`, `ay_off`, `ay_tables`, la semilla de RANDOM, IM 2 (vectores en $FE00), `restart`. | una vez |
| `restart` | `start` | `tv_setup`, la imagen borrada (las dos mitades con el DMA, esperado), la interrupción del fotograma en `FRAME_LINE`, `deco_clear`, `start_attract`, el panel dibujado entero, cae en `main_frame`. | una vez |
| `main_frame` | cada fotograma | Ver *El fotograma*. | 630 / 630 |
| `wait_frame` | `main_frame` | HALT hasta la siguiente INT del fotograma (`frame_flag` puesto a cero antes: una llegada durante el trabajo es tarde para `apply`; una justo antes del HALT lo devuelve a la prueba, `irq.frame`): ocio, no trabajo. | — |
| `irq` | la interrupción | El evento en `ev_ptr`: EV_T1X T1XOFFS (la X del rótulo); el del fotograma (EV_END) `frame_flag`. En el evento del fotograma vuelve a poner también los registros y los eventos de apply (`river_regs`, `ap_pal`, `ev_go` desde `ap_list`): un fotograma tardío vuelve a mostrar el último. El registro de cada evento contiene la línea VSINT del siguiente. EV_T1X escribe primero su puerto (capturado para la línea siguiente a la próxima: a 3,5 MHz justo a tiempo), luego VSINT, EI antes de los pop. A 3,5 MHz (una línea 224 ciclos) nada se pierde ni llega tarde. Dos por fotograma. | 800 / 800 |
| `vsint_set` | `irq`, `apply`, `restart` | VSINT = HL (9 bits). | 140 / 140 |
| `apply` | tras `wait_frame` | GYOFFS = `show_scroll` y la X de la capa de tiles 1 la del panel (`river_regs`); `snd_out` (el fotograma de la tarjeta); `panel_frame` (la X del rótulo en `ev_panel`); los colores del proyectil y del avión en CRAM; `sfile_put`; PALSEL `PAL_RIVER` con el borde y el agua de este fotograma en sus entradas 2 y 3 (y las de las decoraciones, `DECO_PAL`), o `PAL_BLACK` mientras se borra la imagen tras un reinicio (desde su segundo fotograma) o los colores están apagados (`show_bank` 0); la interrupción armada en el primer evento de `ev_panel` (DI alrededor). | 1 000 / 1 000 |
| `sfile_put` | `apply` | Las entradas del SFILE son siempre las mismas (`spr_list`, ver *sprites.asm*); el DMA las copia todas (DMACTRL $85, de RAM al SFILE, una ráfaga; la CPU solo lo programa). Mientras el DMA está ocupado (el borrado de un reinicio) la CPU las copia a través de la ventana FM en $E200. | 300 / 300 |
| `clear_layer2_page` | `main_frame` durante `busy`, `restart` | Media imagen del río (256 líneas × 160 bytes, 4 páginas) por fotograma con el relleno del DMA (DMACTRL $14, 80 palabras × 256 líneas desde `dma_zero`); nada en el primer fotograma del reinicio (`l2_wait`); nada mientras el DMA está ocupado. El procesador solo lo programa (~150 ciclos). | |
| `dma_wait` | `restart`, `init_video` | Hasta que el DMA esté libre (DMACTRL bit 7). | |
| `init_tables` | `start` | Como las del Next (`ov_exp2/4`, `edge_lo/hi`, `edge2_*`, `dh_init`). | una vez |
| `init_video` | `start` | El modo del río (VPAGE 32, VCONFIG $81, PALSEL 0); el mapa de tiles (página 7: las filas de la capa 0 0–23 tile 1 negro, 184 tile 3 una línea negra sobre gris, 185–223 tile 2 gris, 224–239 negro, las filas del río ninguno) y los puntos de sus tiles (página 8); T1YOFFS 6, T1XOFFS el del panel; los 128K de los sprites borrados por el DMA; TSCONFIG $E0 (capas de tiles 0 y 1 y los sprites encendidos); la ventana FM encendida para siempre, CRAM y SFILE a cero; `bank_init`; el color del tanque; HSINT, solo la interrupción del fotograma (INTMASK 1). | una vez |
| `screen_black` | lo primero en `start` | TSCONFIG 0, BORDER 0, todo el 1K de CRAM y SFILE a cero por la ventana FM: negro, sea cual sea el modo que dejó Wild Commander (su pantalla ZX en la página 5 es donde van los búferes del arranque). | una vez |
| `tv_setup` | `restart` | Solo PAL: `init_line_tables`, las columnas PAL de RANDOM, `rnd_tables`. | |
| `test_ghost` | compilaciones de prueba | TSGHOST de tscheck, como en el Next. | |


## render.asm: una línea en la imagen

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Primero `line_bank`. Los ciclos de color 20–179 de la línea en la línea de la imagen HL (0–511): página `VID_PAGE` + línea / 64 en la ventana 1, la línea en $4000 + (línea & 63) × 256. Según los números de la línea (`eg_*`, `bg_*` en `span_top`, como los escribió `draw_line`, copiados a `rl_n`): toda la línea con el valor de la orilla (la entrada de su color; en una línea que parpadea, la del borde), luego encima los huecos del agua, ambos con el relleno del DMA (DMACTRL $04 desde `rl_word`, en palabras: un byte de más por lado queda bajo un borde); luego con la CPU los bordes (4 puntos a cada lado de cada hueco de agua) y el interior de una isla pequeña. Las decoraciones son sprites. Si el DMA está ocupado (el borrado de un reinicio, el SFILE) primero espera. Al final devuelve WORK_PAGE. | 1 600 / 3 800 |
| `line_bank` | `render_line` | El `lineBankColour` del port C++, calculado solo cuando puede cambiar: pasada la carretera de un puente (`road_row` $7F) nada; en la primera línea tras ella (`road_row` $7E) el verde nuevo (`bank_colour`) una vez; en una fila de la carretera su color de la tabla en $B4E5; antes de la carretera (`road_row` negativo) `bank_colour`. Un color distinto del de la línea anterior (`rl_colour`): su entrada (1 o 9–15, por su puesto en `bank_cols`) en ambos nibbles en `rl_sub`. `road_row` se pone a $FF cuando se coloca el puente (`place_object`) o se repone (`restore_checkpoint`: $4A + altura − $5E) y avanza una línea en `scroll_objects` hasta la altura del puente. | 50 / 90 |
| `bank_init` | `init_video` | Los colores de la orilla, cada uno una vez: $D2, $D6, luego los de las 20 filas de la carretera (`bank_cols`, `bank_n`, como mucho 8); sus entradas CRAM en el grupo 0: 1, luego 9–15 (`cram_set`). | una vez |

## sprites.asm: los sprites del río

Los sprites del TS-Conf no tienen escala, así que cada imagen se guarda con 16, 32 y 64 puntos
de ancho (un píxel Atari son 2 puntos; un player 8 píxeles a tamaño ×1, ×2, ×4). Un objeto es
un único sprite de hasta 24 líneas (el Next hace dos por slot). Paletas: objetos 14 y 15
(`OBJ_PAL_A`, `OBJ_PAL_B`, los colores de las filas en los puestos 1–15), proyectil y misil 8,
tanque 9, avión y bala 10, decoraciones 13 (`DECO_PAL`: 1 negro, 2 el borde, 3 el agua). Las
entradas del SFILE (6 bytes cada una: Y con YS y ACT, X con XS y los bits de espejo, el tile y
la paleta) son siempre las mismas, en `spr_list`: las decoraciones (`spr_deco`, dos cada una,
`DECO_MAX` 6), los objetos por slot (`spr_obj`, las escribe `ds_obj`), el avión, su bala, el
tanque, el misil del helicóptero y el proyectil (`spr_pl`), una entrada final, luego la aguja y
el logo del panel (`spr_s1`); una oculta tiene ACT apagado. `apply` las copia todas.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | `deco_frame`; las entradas de los players apagadas, luego el avión, su bala, el tanque, el misil del helicóptero, el proyectil (el orden en que los dibuja `drawRiver`) mediante `pl_pattern` + `pl_sprite`. Durante un reinicio nada: las entradas se quedan como estaban. | 900 / 1 000 |
| `obj_off` | `display` (a su comienzo) | ACT de las entradas de los objetos apagado (`ds_obj` enciende las dibujadas). | 400 / 400 |
| `deco_add` | `dl_deco` (la primera fila de una decoración) | Las dos entradas siguientes (las de la más antigua, cuando las 6 están ocupadas) pasan a ser las de la decoración nueva: sus imágenes de `deco_pic` por su ancho (64 puntos, luego el resto; la segunda apagada si no hay), X desde su byte, Y el puesto de su fila de arriba sobre la línea, menos el desplazamiento que mostró el último fotograma. | ~20 |
| `deco_frame` | `build_sprites` | La Y de cada decoración avanza las líneas que se movió el río desde el último fotograma (`deco_scroll`, 9 bits: sobre el río quedan bajo la capa de tiles 0), las dos entradas; la más antigua se quita cuando está entera bajo el río (Y desde 184). | 600 / 800 |
| `deco_clear` | `restart`, el final de un reinicio | Ninguna decoración (se fueron con la imagen). | |
| `pl_pattern`, `pl_sprite` | `build_sprites` | La imagen del fotograma desde su tabla ($FF: ninguna); un sprite de 16 puntos de ancho en la línea D (ninguno bajo el río), posición E, paleta C. | ~100 por sprite |
| `cram_set` | el arranque, `init_video` | Entrada CRAM A × 16 + B = color Atari E (`palette_lo`). | |

## sprite_pics.asm (INIT_PAGE, al arrancar): las imágenes de los sprites

En la memoria de imágenes de 512×512 puntos (SGPAGE, 4 bits por punto, una fila 256 bytes) a
través de la ventana 1; los tiles de una imagen son de 8×8, numerados (fila / 8) × 64 + x / 8.

| rutina | llamada | qué y cómo |
|---|---|---|
| `gfx_alloc` | `pic_set`, `pl_pics`, `panel_pics`, `deco_pics` | Un sitio para una imagen de BC puntos de ancho, A filas (un múltiplo de 8): a lo largo de las líneas mientras quepa, luego las líneas siguientes (`gfx_cx`, `gfx_cy`, `gfx_rh`). |
| `gfx_tile` | | El número de tile de un punto. |
| `gfx_row` | | La fila C de una imagen: los puntos del byte D (bit 7 primero) en el color E en los tres anchos (2, 4, 8 puntos por bit), o solo el primero (B 1). |
| `obj_pics` | `start` | Como `obj_pics` del Next: para los tipos 7–15 las clases que pueden tener (la propia, la de `ROM_NEXT_KIND` por debajo de $0C, la de la explosión), cada una también en espejo, altura + 1 filas como las dibuja la DLI; cada imagen una vez en los tres anchos; el valor de un punto el puesto del color de su fila en la paleta 14 o 15 (creado cuando es nuevo: `cram_set`); `obj_pic` (por clase + 16 en espejo y tipo: la imagen, bit 7 la paleta) para `ds_obj`. |
| `obj_lookup` | `obj_pics` | Una imagen ya hecha, por el byte de forma de su fila de arriba ($B900 + E) y el byte de color ($B700 + D): `obj_head` (por el byte de forma) y luego su cadena en `obj_e`. |
| `pic_set` | `obj_pics` | Los tres tiles de la imagen `op_p` (en gfx_x, + 16, + 48) y su YS. |
| `pl_pics` | `start` | Los 10 fotogramas del avión, los 8 del tanque, los 7 del proyectil (desde sus tablas de punteros en la ROM, como `prepare` los copia), la bala y el misil del helicóptero: 16 puntos de ancho, color 1; una imagen por dirección, $FF para un fotograma vacío. |
| `panel_pics` | `start` | La aguja (misil 1: 2 ciclos de color, 10 filas) y el logo: player 3 en 64 puntos (datos $FC), player 2 (datos $FF) un ciclo más a la izquierda en cada fila (7 filas en 32 puntos). |
| `deco_pics` | `start` | Las imágenes de las decoraciones, una vez por cada ancho que se dibuja (3, 4, 5, 6, 8, 10 bytes): sus filas desde los mapas de bits de la ROM, como mucho 64 puntos por imagen (10 bytes: 64 + 16); un punto de la orilla ninguno (debajo el color de la orilla), del fondo 1 (negro), del borde 2, del agua 3 (`DECO_PAL`); `deco_pic` por el ancho. |

## panel_ts.asm: el panel y el rótulo desplazable

Los caracteres son la capa de tiles 1: cada carácter de 8×8 dos tiles (un píxel Atari son 2
puntos), dibujados una vez al inicio; el juego escribe solo el mapa, como en el modo de
caracteres del Atari: el código de un carácter, sus bits de color (7–6) la paleta de los tiles
(grupos CRAM 4–7: PF0–PF3 del panel, el rótulo en el grupo 4). Su Y no cambia nunca (T1YOFFS
6): la segunda y la tercera fila del panel están en la rejilla de los tiles, para la primera
fila (4 puntos más abajo en sus tiles) y el rótulo (1 más abajo) los tiles están dibujados otro
tanto más abajo, dos filas del mapa cada una. Su X desde arriba del fotograma es la del panel
(8), desde la fila del rótulo la del rótulo (EV_T1X). Debajo la capa de tiles 0: el gris en las
líneas 185–223, negro en las demás, que allí también tapa los sprites del río (S0); la aguja y
el logo son sprites por encima (S1). El rótulo es un anillo de 32 caracteres sobre los 512
puntos del mapa.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `panel_init` | `start` | Los dos juegos de caracteres del Atari en su RAM, donde el juego los construye (A0FB–A143: el del rótulo en $0600, el del panel en $0800); los colores (CRAM: los grupos 4–7 de los caracteres, el de la aguja, las filas del logo desde $B48D, el negro y el gris de los tiles); los tiles de los caracteres (`pt_set`: los del panel en la rejilla y 4 puntos más abajo, los del rótulo 1 más abajo); todo marcado para escribirse en el primer fotograma. | una vez |
| `panel_frame` | `apply` | La X del rótulo (`pf_gx` = 16 TEXT_LO + 38 − 2 FINE_SCROLL, 9 bits) para el evento EV_T1X de la interrupción; la aguja (missile 1 en combustible / 8 + $5C) y los dos sprites del logo en `spr_s1` (`.spr`). | 1 600 / 1 600 |
| `pf_colours` | `panel_frame` | Los colores del panel en este fotograma (`panel_colours`, src/panel_colours.asm): grupos de CRAM 4-6, color 1: PF0 $1E, PF1 $8E (el gris del panel $06 para el del jugador mientras parpadea), PF2 $1E ($8E para el jugador 2 marcado). | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | pal_switch.asm, en el sitio libre de la página de trabajo antes de la fuente: la paleta `pal_sel` de `pal_tables` (la página del arranque) a `palette_lo` con el DMA (de RAM a RAM, una ráfaga de 256 palabras), luego las entradas de CRAM puestas desde ella al arrancar (`.list`: las del panel, el tanque; las filas del logotipo, los objetos por `op_bankc`, la orilla por `bank_cols`). | una vez |
| `panel_draw` | tras `apply` | En el mapa (página 7 en la ventana 1): los caracteres que listó `panel_put` (`pf_dirty`, los 60 tras una copia) mediante `panel_frame.char` (dos entradas por carácter, dos filas de ellas para la primera fila); el rótulo: cuando TEXT_LO avanzó uno, su carácter 24 más allá; cuando saltó, los 25 (`panel_frame.text`: el carácter t en la columna t mod 32 del anillo). | 200 / 200 |
| `pt_set` | `panel_init` | 128 tiles (los 64 caracteres de un juego, cada uno en su mitad izquierda y derecha) en la página de los tiles desde una fila de tiles, las filas del glifo desplazadas C (ninguna fuera de 0–7), sus puntos encendidos en el color B. | una vez |

## sound.asm, sound_gs.asm, gs_load.asm y src/tsconf/gs/: el sonido en una General Sound

El `pokey_frame` del Next (sus muestras, los pulsos, el contador de 17 bits) se ejecuta en el Z80
propio de la tarjeta a 12 MHz; el procesador principal envía los registros de POKEY una vez por
fotograma. Los tonos puros los tocan los AY (`sound_ay.asm`), con tarjeta o sin ella.

| rutina | llamada | qué y cómo | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | El controlador del original (como en el Next). | 840 / 1 000 |
| `snd_frame` | `main_frame`, después de `apply` y `panel_draw` | `ay_frame` (los tonos de los AY; una tarjeta hace sus muestras ella misma); en el Covox (`cv_on`) `cvx_frame`. | |
| `snd_out` | `apply` | Con tarjeta `gs_send`; si no, nada. | |
| `ay_frame` | `snd_frame`, `cvx_frame` | `src/ay_tones.asm` ([../CODE.es.md](../CODE.es.md)): el canal 1 de POKEY el A del segundo chip, 2 su B, 3 el B del primero, 4 su C; enviados enseguida (`ay_done`: `ay_out`). | 600 / 800 |
| `ay_out` | `ay_frame` | `sound_ay.asm`: los 14 registros que usan los cuatro canales, desde `ay_regs`: del segundo chip 0–3, 7–9, del primero 2–5, 7, 9, 10 (el primero queda seleccionado). | 1 300 / 1 300 |
| `gs_send` | `snd_out` | El comando `GS_FRAME` ($A5) al puerto $BB, luego AUDF1–4 y AUDC1–4 a $B3, cada uno cuando la tarjeta ha leído el anterior (`gs_wait_c`: bit 0 de $BB a cero; `gs_wait_d`: bit 7). Un tiempo agotado (~0,2 s): se abandona la tarjeta (`gs_on` 0), desde entonces sin sonido. La mayor parte de su tiempo es esperar a la tarjeta. | 2 400 / 2 400 |
| `gs_load` | `start` (INIT_PAGE) | Comando $F0 (el estado del firmware): sin respuesta, no hay tarjeta; `GS_READY` ($5A) el programa ya está de una ejecución anterior, se sigue con él. Si no, a través del firmware: #12 página 2 en $8000, #18 la dirección, #19/#1B los bytes del programa (`gs_prog`: `build/gs_pokey.bin` con incbin), #13 un salto a `GS_ORG` ($8400), luego se espera `GS_READY` (el programa primero hace sus tablas). `gs_on` = 1. | una vez |

El programa de la tarjeta, `src/tsconf/gs/gs_pokey.asm` (se compila aparte en `build/gs_pokey.bin`; su parte de POKEY es `src/pokey_ring.asm`, que en el Covox ejecuta también la CPU principal):

| rutina | qué y cómo |
|---|---|
| `gs_start` | IM 2 (todos los vectores a `INT_AT` $4141, el manejador copiado allí), las variables a cero, $6000–$63FF cada byte su propio valor (una lectura en $6000 + 256 (n − 1) + v fija v en el DAC n), los cuatro volúmenes a 63; `poly_make`, `tables_make`, el anillo en silencio, `GS_READY` a la salida. |
| `main` | Espera un comando: $F4 (`GS_RESET`) DI, IM 1, JP 0 (otra vez el firmware); $F0 (`GS_STATE`) `GS_READY` como respuesta; cualquier otro los 8 bytes de datos en `pokey_audf`/`pokey_audc`, luego `pokey_frame`. |
| `gs_int` | La INT de la tarjeta, 37 500 por segundo: un DDA (`DDA_STEP` 108 de 256) toma una muestra del anillo 15 820 veces por segundo y la fija en los cuatro DAC (`ld a,(hl)` de $6000, $6100, $6200, $6300 + nivel): 1 y 2 a la izquierda, 3 y 4 a la derecha, cada lado la suma de sus dos. Como el `line_int` del Covox: la fracción del DDA (`.f`) y el lugar en el anillo (`.p`, `SND_RP` = `gs_int.p` + 1) son los operandos de sus LD, solo AF y HL; una vez cada 256 muestras (`.page`) la página siguiente del anillo y el plazo (`LEASE_PAGES` tras los últimos registros, luego su `jr` apagado: silencio). |
| `poly_make` | Los bits del contador de 17 bits de POKEY en $C000–$FFFF (16K), a partir de la recurrencia q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) y sus valores iniciales; el Next los hace igual (`poly_make`). |
| `tables_make` | `snd_tables`, `snd_mod15/31`, `g4_tab` (como el `sound_init7` del Next). |
| `pokey_frame`, `snd_fill`, `snd_sum` | Los del Next, sin el AY ni el zxnDMA, a 4 por paso de volumen en vez de 8 (hasta 60 × 4 = 240: a 8 cuatro canales daban la vuelta pasado 255 cuando coincidían explosiones, un siseo), los dos DAC por lado lo hacen igual de fuerte; los tonos puros siempre se dejan fuera (los tocan los AY del ZX). Además: las muestras por delante del lugar de la INT (`SND_RP`) hasta `SND_LEAD` (640, 2 fotogramas), como mucho `SND_CAP`. Con `SND_SKIP` (el Covox: 480) un fotograma que quiere más (uno tardío) hace `SND_FRAME` (320), antes el último nivel; con `SND_DMA` (el Covox) los rellenos son el `snd_dma_fill` de quien lo incluye (`fill_ring`), sin esperarlo: mientras tanto corre `SND_WHILE` (los tonos de los AY), luego `dma_wait`; las muestras en número par por fotograma; en la tarjeta los dos 0. |
| `src/sound_pulses.asm`, `src/sound_handlers.asm` | Los del Next, a través de `pokey_ring.asm`: el puntero del contador de 17 bits da aquí la vuelta en $C0 (sus 16K en $C000, `GSBUILD`), y sin `mul`. |

Su memoria: $4000 los vectores, $4141 el manejador, desde $4200 las variables, `snd_tables` en
$4300, `snd_mod15/31` en $4400/$4500, `g4_tab` que termina en $4800, la pila por debajo de $6000;
página 2 en $8000: el anillo $8000–$83FF, el programa desde $8400; $C000 los bits del contador de
17 bits.

## sound_covox.asm: el sonido en el Covox, sin tarjeta

El trabajo de la General Sound hecho por la CPU principal cuando el arranque no encuentra tarjeta: `pokey_frame` (`src/pokey_ring.asm`) una vez por fotograma hacia un anillo, que toca la INT de línea.

| rutina | llamada | qué y cómo |
|---|---|---|
| `covox_init` | `start`, si `gs_load` no encontró tarjeta | Página 4 en $0000: `poly_make` (los 16K del contador de 17 bits), `tables_make` (`snd_tables`, `snd_mod15/31`, `g4_tab` en la página 5); el anillo ($F800–$FBFF) y los canales en silencio; `snd_w` y el sitio de la INT al principio del anillo; `cv_on` 1. |
| `div_make` | `covox_init` | Los cocientes D / P de `pk_channel` para cada dividendo 0–1919 (como mucho 4 × `SND_SKIP` muestras, menos el tick del primer impulso, 0–255) y periodo 6–255 (AUDF 5–254): página 48 + P / 8 (`DIV_PAGE`) por la ventana 1, $4000 + (P & 7) × $800 + D el byte bajo del cociente (su bit 8: el byte alto de D no por debajo de P, calculado al leer). Escritos con PUSH de arriba abajo, las INT apagadas: la serie de P bytes de cada cociente, dos por PUSH (~0,34 s a 14 MHz). | |
| `line_int` | la INT de línea (vector $FD), cada línea | La muestra del anillo al puerto $FB (`ld a,(nn)`: su operando es `SND_RP`); un DDA (`DDA_STEP` 253 de 256) avanza el sitio con su acarreo (`adc a,0`, sin salto): el byte bajo del operando, el alto una vez de cada 256, por el anillo de 1K con `and $FB`. ~145 ticks, 320 por fotograma. |
| `cvx_frame` | `snd_frame` (con `cv_on`) | A 3,5 MHz (`cpu_spd` 0) `ay_frame35`, la primera vez la INT de línea apagada (INTMASK 1, `cv_live` 0); al volver de ahí primero `ay_leave35`, `cvx_start`. Si no, la página 4 en $0000, `pokey_frame` (las muestras desde `snd_w`, hasta `SND_LEAD` (640) por delante de la INT; los tonos fuera), la página del Atari de vuelta. |
| `ay_frame35`, `ay_leave35` | `cvx_frame` | A 3,5 MHz el sonido del Pentagon en el primer AY (`src/ay_one.asm`, `src/sound_ay_noise.asm` en el módulo `pn`: [../CODE.es.md](../CODE.es.md)): a la entrada `ay_off`, el periodo del ruido 31, `pn.ay_resend`; luego `pn.ay_frame`. A la salida `ay_off`. |
| `cvx_start` | `restart`, `cvx_frame` | Justo después de una INT del fotograma: el anillo, `snd_w`, `SND_RP` y el DDA desde el principio, `cv_live` 1, INTMASK 3 (también la INT de línea): las muestras quedan respecto a los fotogramas igual, dure lo que dure el arranque. | |
| `snd_dma_fill` | `pokey_frame` (su `fill_ring`, `SND_DMA`) | DE bytes de A desde HL (par) en el anillo con el relleno del DMA (modo $04, su palabra `cv_word`): en una ráfaga, dos al pasar el final del anillo (como mucho 256 palabras: `SND_SKIP` mantiene un fotograma por debajo); espera al DMA antes, no después: `pokey_frame` hace mientras tanto los tonos de los AY (`SND_WHILE`) y luego espera. El tramo de cada fotograma a cero: ~17 000 ticks por fotograma menos que el bucle de `snd_fill` (~49 por byte). |

`restart` pone INTMASK 1 (la INT del fotograma); con `cv_on`, tras la INT del fotograma siguiente (`wait_frame`), `cvx_start`; la tabla de vectores tiene siempre `line_int` en $FD. El CAPS + 3 de `read_input` pasa por 14, 7 y 3,5 MHz también en el Covox: a 3,5 la INT de línea sola ocuparía ~60% del fotograma, así que ahí `cvx_frame` la apaga y en su lugar toca todo el sonido en el primer AY. Memoria: página 4 el contador de 17 bits (en $0000 solo durante `pokey_frame`), página 5 las tablas (`g4_tab` acaba en $6200, `snd_tables`, `snd_mod15/31` tras `rnd_tab`), página 6 el anillo en $F800 con la pila encima (al menos 400 bytes, comprobados con un assert). Se comprueba con la pasada de `make check` sin tarjeta (`TSGS=0`).

## load_rom.asm (INIT_PAGE, compilación SPG): el cartucho desde la tarjeta SD

Wild Commander arranca el .spg sin carpeta y sin DOS, así que el programa lee la tarjeta por sí
mismo a través del Z-controller (puerto $77 bit 1 su /CS, puerto $57 un byte en cada sentido). El
búfer del sector es SPANS (libre después del arranque).

| rutina | qué y cómo |
|---|---|
| `load_rom` | `sd_init`, la primera partición del MBR (o la propia tarjeta sin tabla de particiones: `lr_bpb`), los valores del volumen FAT, `lr_search` desde la raíz; los clústeres del archivo leídos en $A000 (8192 bytes). Sin él, `lr_fail`: `lr_msg` (un mensaje en una pantalla ZX en la página 5, con la fuente y los colores del Atari) hasta pulsar una tecla, luego otra vez `load_rom`. |
| `sd_init`, `sd_cmd`, `sd_read` | Modo SPI (CMD0, CMD8, CMD55 + ACMD41, CMD58: direcciones por bloque SDHC, si no CMD16 512 y direcciones por byte, `lr_hc`), un sector de 512 bytes. |
| `lr_bpb` | Un sector de arranque: FAT16 o FAT32, sectores por clúster, las direcciones de la FAT, la raíz y los datos. |
| `lr_search`, `lr_get`, `lr_advance`, `lr_rewind` | Las entradas de una carpeta en orden (la raíz fija de FAT16 o una cadena de clústeres); primero los archivos, luego las carpetas, en profundidad, hasta 8 niveles (`lr_save`/`lr_restore` guardan el camino). |
| `lr_lfn`, `lr_name`, `lr_upper` | El nombre largo a partir de sus entradas LFN (13 caracteres cada una), comparado con RIVER_RAID.ROM sin distinguir mayúsculas; si no, el nombre corto RIVER_~1.ROM. |
| `lr_next`, `lr_clus_lba` | La cadena de clústeres desde la FAT (16 o 32 bits); el primer sector de un clúster. |

## Includes y herramientas

- `palette_ts.inc`: color Atari → palabra CRAM (5 bits por componente, niveles 0–24), los colores PAL del port en C++ (`make palette`: `tools/mkpalette_ts`).
- `src/vars.inc`, `src/font.inc`, `src/random.inc`: comunes.
- `src/poly.inc`: las secuencias de 4 y 5 bits de POKEY (`src/next/tools/mkpoly`).
- `src/tsconf/tools/mkspg.py`: el archivo SPG 1.0 a partir de dos bloques: la página 3 (`spg_page3.bin`, el código de la INIT_PAGE) y la página 4 (`spg_page4.bin` sin los ceros del final: `unpack.asm` y $7C00–$FFFF de las páginas 5, 2, 6 empaquetadas por `lz_pack.lua`, el del Next); la cabecera pone la página 4 en $C000 y arranca allí en `unpack`, que pone la página 4 también en $0000, desempaqueta en las ventanas 1–3 y salta a `start`.
- `src/tsconf/tools/tscheck.cpp`: el núcleo TSConf de Xpeccy+ (y su General Sound) junto al port en C++, en cada fotograma. `TSGS=0`: sin tarjeta, las muestras del Covox del anillo en la memoria principal.

## Lo que conviene saber antes de cambiar el código

- **El código común**: un cambio en el juego (lógica, generador, visualización, colisiones) va primero al port a C++, luego a `src/`, y se comprueban los dos ports; lo que solo necesita TS-Conf va allí bajo `ifndef NEXTBUILD` o en `src/tsconf/`. Un cambio en cómo lo muestra TS-Conf se queda aquí.
- **La ventana 1** es WORK_PAGE salvo mientras `render_line`, `panel_draw` o el arranque mapean otra página en ella; cada uno vuelve a poner WORK_PAGE (allí están los búferes).
- **La ventana FM** en $E000 está siempre activa: las escrituras en $E000–$E3FF van a la CRAM y al SFILE (y a la RAM de debajo, que es como `apply` las relee); no pongas nunca otra cosa ahí.
- **La lista de la interrupción** es una (`ev_panel`): `apply` escribe en ella la X del texto que desfila y la prepara bajo DI; sus interrupciones llegan después, en el fotograma mostrado.
- **Los registros que se toman al final de una línea** (GYOFFS, T1XOFFS): ponerlos en la
  interrupción de la línea anterior; la interrupción llega en HSINT 208 (el borde derecho), así
  que hay tiempo a 3,5–14 MHz.
- **El DMA** lo comparten el borrado de la imagen (`clear_layer2_page`), la copia del SFILE
  (`sfile_put`, con la CPU mientras el DMA está ocupado) y los rellenos de una línea nueva
  (`render_line`, que lo espera).
- **Las verificaciones**: `make check` (3 000 fotogramas; `FRAMES=`), y con un bot, `-stress`, TSBRIDGE, TSSPEED=1 (7 MHz) o 0 (3,5: también `cpu_spd`), TSGS=neo o 0, como en [README.es.md](README.es.md). Tras cada cambio: el estado, el color de la orilla por línea, los registros de la General Sound y la imagen de la máquina de cada fotograma, píxel a píxel.
- **Medir**: `TSHISTALL=archivo` (el tiempo de cada instrucción en la pasada, con el inicio,
  las interrupciones y la espera), luego `python3 src/next/tools/prof.py build/test.sym archivo 60`;
  la media y el máximo del trabajo están en las últimas líneas de tscheck. `TSMSHOT=k` escribe
  cada fotograma de la máquina desde el fotograma k (32: también el segundo de uno tardío);
  `TSBORDER=1` enciende T; `TSSHOT=k` con `TSFULL=1` escribe los fotogramas k.. con el borde
  (la última imagen de la pasada muestra un solo color en el borde: se detiene en
  `apply_done`). `TSTIME=N` imprime el trabajo de los fotogramas N−2..N+2. `TSVOL=1`: las sumas
  de los volúmenes de POKEY por fotograma y el nivel más alto de la tarjeta (debe quedarse en
  255 como mucho). `TSHISTMIN=n` con `TSHISTALL`: solo los fotogramas con n ciclos de trabajo o
  más (los pesados; se imprime su número). `TSHISTN=archivo` (con `TSHISTALL`): cuántas veces
  se ejecutó cada instrucción. `TSPAGES=1`: las escrituras en PAGE0–3 por fotograma y desde
  dónde. `TSTRACE=n`: el tick y el PC de cada instrucción en los fotogramas n − 1 y n y las transferencias del DMA entonces (`D inicio duración ctrl src dst len num`), los finales del fotograma (`E`), a `TSTRACEOUT` (por defecto /tmp/tstrace.txt): la línea de tiempo de un fotograma, el DMA junto a la CPU.
