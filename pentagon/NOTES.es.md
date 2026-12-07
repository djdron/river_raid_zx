# River Raid en el Pentagon 128 — notas

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | Español | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Cómo está hecho el port para el Pentagon y qué se averiguó por el camino, con cifras. El juego (su
lógica, el generador del río, la colocación de los objetos y las colisiones, el driver de sonido)
es el código que todos los ports comparten en `src/`: lo aprendido sobre él está en
[next/NOTES.es.md](../next/NOTES.es.md) del Next. Aquí: lo propio del Pentagon (`src/pentagon/`).
Las rutinas una a una están en [CODE.es.md](CODE.es.md).

## La máquina tal como se usa
- **Procesador**: un Z80 a 3,5 MHz, 71 680 ciclos por fotograma (320 líneas de 224). Sin
  contención en el Pentagon: cualquier banco es tan rápido como otro. Sin instrucciones Z80N.
- **Memoria**: $4000-$7FFF es siempre el banco 5 (la pantalla A, luego las variables, la pila y la
  RAM del Atari en $6000), $8000-$BFFF siempre el banco 2 (el programa, el cartucho en $A000); solo
  cambia $C000-$FFFF: banco 0 (el juego), 3 (el código de las líneas del río), 7 (las imágenes de
  los objetos y sus mapas), 6 (las imágenes de los jugadores, los caracteres del panel). Un banco
  se pone escribiendo en el sitio el valor entero de $7FFD (`BANK n`: la ROM de 48K, la pantalla A,
  el banco n): nada recuerda qué banco está puesto.
- **La pantalla**: solo la pantalla A. La pantalla B (banco 7) no se muestra nunca: su memoria
  guarda sprites.
- **Interrupciones**: IM 2 (la tabla en $5B00, un JP en $5C5C). Están apagadas todo el tiempo
  salvo en el `EI` / `HALT` con que empieza el ciclo de cada imagen; la INT solo termina ese HALT
  (`irq` es un `RET`).

## El ciclo (`main_frame`)
Una imagen cada 2 fotogramas del juego:

1. `EI`, `HALT`: la INT con que empieza el ciclo.
2. El resto del fotograma de la imagen anterior (`gf_c`: `vbi`, `pn_frame` el panel, `ay_frame`
   los tonos).
3. El comienzo del fotograma siguiente (`gf_a`: `read_input`, `prepare`, `display`).
4. `pic_sort` (los sprites por sus líneas), una espera (abajo), luego `pic_draw`: la imagen del
   fotograma anterior, en la pantalla A, con las interrupciones apagadas. Acaba pasada la INT
   siguiente, que no se atiende.
5. El resto de ese fotograma (`gf_b`: `main_loop`; `gf_c`).
6. El fotograma de la imagen siguiente (`gf_a`: su `display` pone las entradas de los sprites,
   `spr_on`; `gf_b`), luego `pic_start`: la imagen está lista.

Cuando el trabajo pasa de 2 fotogramas, el HALT espera a la INT de después: la imagen tomó 3
fotogramas y el juego va así de más lento.

## Dibujar detrás del haz
En el Pentagon de Xpeccy+ el haz lee la línea de pantalla r desde 17 990 + 224 r ciclos después de
la INT, durante 128 ciclos. Una línea se puede escribir cuando el haz ya la ha leído, y debe
terminarse antes de que la vuelva a leer un fotograma después: cada línea tiene una ventana de un
fotograma. El río se dibuja de arriba abajo (~290 ciclos por línea: más lento que los 224 del haz,
así que nunca lo alcanza), luego los sprites, ordenados por su primera línea (sin ordenar, un
sprite arriba dibujado el último puede perder el plazo de su línea). `PNBEAM` anota las escrituras
de cada imagen por línea y `tools/beam.py` calcula qué momentos de inicio sirven: cada imagen de
las pruebas sirve con un inicio de ~21 100 a ~37 600 ciclos después de la INT.

En un Spectrum nada da la hora, así que la espera antes de dibujar se calcula a partir de lo
que vino antes: `display` cuesta unos 9 500 + 1 750 ciclos por sprite de la imagen (sus
sprites), y la espera completa el resto hasta `PIC_AT` (24 000 ciclos; una imagen toda negra 2
500 más: sus líneas son más rápidas que el haz, así que decide la última). En un fotograma de
reinicio no se cuentan los sprites: su visualización no hace su trabajo (las entradas de los
jugadores quedan como estaban). Una imagen toda negra no tiene sprites, y tras ella un bucle la
hace más larga que un fotograma (`PIC_BLACK_PAD`), así que pasa la INT siguiente como las
demás: los ciclos de un reinicio también duran 2 fotogramas, no 1 (el juego no se acelera
mientras la pantalla está negra). Fuera de su ventana: 0 de 1 499 imágenes en el modo attract,
0 de 7 499 desde el puente 5 y de 14 999 desde el puente 80 sin estrellarse, 1 de 7 499 desde
el puente 80 estrellándose a menudo (un fotograma pesado: su imagen 141 ciclos tarde). En las
imágenes lentas la espera es de ~2 200 ciclos de media; en las pesadas, ninguna.

## El río
- **La imagen de una línea** (`render_line`, en `push_line`): `rl_make` toma los números de la
  línea (sus huecos de agua y de orilla, spans.asm, como en TS-Conf) y sus patrones según su sitio
  (`drot`: la orilla, el borde, el agua); `rl_draw` dibuja sus 30 bytes en `rl_buf` en una pasada
  desde la izquierda, tramo a tramo (`rl_run`: los bytes enteros de un tramo y sus extremos con
  máscara); la línea de una decoración va encima (`pn_deco`, `rd_c0`-`rd_c3`).
- **Su código** (`cl_line`): desde la derecha, una palabra como la de DE: `PUSH DE`; $FFFF (negro):
  `PUSH BC` (BC vale $FFFF mientras se dibuja la imagen); si no, `LD DE,nn` / `PUSH DE`. Luego
  `LD HL` con el código de la línea anterior (la línea de pantalla siguiente) y `JP (IY)`. Como
  mucho 65 bytes.
- **El anillo**: banco 3, $C000-$FEFF (16 128 bytes); el código de cada línea tras el anterior
  (otra vez desde el principio donde no cabría el más largo), su sitio en `ln_lo` / `ln_hi` según
  su número. Una imagen necesita las 161 más nuevas; una línea nueva ocupa el sitio de una de hace
  ~256.
- **La imagen** (`pic_draw`): banco 3 puesto, BC $FFFF; la línea de arriba negra; las líneas 1-159
  un bloque cada una (`pp_rows`, hechos al arrancar: `LD SP` con el final de la línea en la
  pantalla A, `LD IY` con el bloque siguiente, `JP (HL)`), el código de la línea la empuja y salta
  de vuelta. Luego `spr_draw`.
- **Coste**: en una imagen lenta el código de las líneas ~38 600 ciclos y los bloques ~4 500; solo
  15 `PUSH` por línea serían ~26 400. `PUSH BC` para el negro bajó el código de las líneas desde
  ~40 200.

## Sprites
- **Entradas** (`sprites.asm`): una por ranura de objeto (`ds_obj`, desde `display`), una por
  jugador (`spr_players`: el avión, su bala, el tanque, el misil del helicóptero, el proyectil del
  tanque), puestas solo en el fotograma de la imagen (`spr_on`): la primera línea, las líneas, el
  byte, el desplazamiento (0-7), el ancho y la imagen.
- **Sus imágenes** (`shapes_make`, al arrancar): cada línea 1,5 veces más ancha y desplazada a la
  derecha 0-7 puntos, un byte más por línea. Tamaño simple: 12 puntos, según la paridad del primer
  ciclo (2, 1, 2, 1… o 1, 2, 1, 2…), 3 bytes; doble 4 bytes; cuádruple 7. Las líneas de los objetos
  por tamaño (sm_map1, sm_map2, sm_map4: línea r de las formas del cartucho → j) en el banco 7: 168
  líneas simples × 16 bloques × 3 bytes, 40 dobles × 8 × 4, 80 cuádruples × 8 × 7. Los fotogramas
  de los jugadores sin sus líneas vacías arriba y abajo (`pl_make`, `pl_trim`) en el banco 6: 207
  líneas × 16 × 3, el misil × 8 × 4. La única línea de la bala de 16 maneras en `bl_tab`.
- **Dibujo** (`spr_draw`, banco 2 en $9E00): sprite a sprite según sus líneas (`sd_order`): su
  banco puesto (el de un objeto, 7: su imagen según su mapa, `.place`; el de un jugador, 6), luego
  3, 4 o 7 bytes por línea por OR, o 3 por XOR; los 3 bytes de la bala desde registros. ~155
  ciclos por línea simple.
- **Antes**: los simples se desplazaban con registros (~225 ciclos por línea), los dobles y
  cuádruples con las tablas de las colisiones (HT); con dos pantallas quedaban en el banco 7 solo
  52 bytes para imágenes. Una pantalla liberó el banco 7, y desplazar antes todas las imágenes bajó
  spr_draw de ~21 400 a ~18 300 ciclos en una imagen lenta.

## El panel
`pn_frame` (tras cada fotograma del juego): las posiciones que cambió el juego (`pf_dirty`), y tras
un reinicio todas, 10 por fotograma; `char_put` pone un carácter de 12 puntos de ancho (su glifo
ensanchado al arrancar en el banco 6, `pn_widen`) en su sitio de la pantalla A, uno impar desde la
mitad de un byte; `needle_put` la aguja del combustible. En las líneas 160-191; sin texto
desplazable, sin logotipo.

## Sonido
Los tonos puros en el AY (`sound_ay.asm`, el código compartido con el Next y TS-Conf en
`src/ay_tones.asm`): el canal 1 de POKEY (el pitido del arranque, los eventos, el pitido de poco
combustible, el motor) en A, el 3 (el disparo, una vida extra) en C, el 2 (el misil del
helicóptero) y el 4 (el proyectil del tanque) en B. Tras cada fotograma del juego, enseguida
fuera. Sin ruido: las explosiones, el murmullo del río.

## El arranque y el disco
- **El disco** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: carga el archivo siguiente y lo arranca),
  `RIVERRAI.C` (el programa y el banco 0 empaquetados por `lz_pack.lua`: ~12 000 bytes), y con tu
  ROM `RIVERRAI.D`. `.scl` o `.trd`.
- **Desempaquetado** (`unpack.asm`): RIVERRAI.C se carga 4K antes del final del programa; el
  desempaquetador se copia a $6000 y desempaqueta primero el banco 0, luego el programa encima del
  archivo.
- **El cartucho** (`load_rom.asm`): a través de TR-DOS (#3D13): unidad A, luego B, el catálogo
  leído, RIVERRAI.D (en mayúsculas o minúsculas) a $A000. Un error de disco (sin disco, sin
  formatear) vuelve sin la pregunta de TR-DOS (su camino al BASIC interceptado). Sin él: un
  mensaje, luego otra vez tras una tecla.
- **La pantalla**: los atributos de la pantalla A negros desde el arranque hasta la primera imagen
  (`pic_draw`); mientras tanto se hacen las imágenes de los sprites.

## Velocidad
Ciclos de las imágenes lentas (que toman 3 fotogramas), el jugador inventado desde el puente 5, sin
poder estrellarse (`PNOVER`, `tools/over.py`): ~151 700 por imagen frente a 143 360 en 2
fotogramas.

| parte | ciclos |
|---|---|
| el código de las líneas (el río) | 38 100 |
| `spr_draw` | 18 000 |
| `dh_pf` (los jugadores frente al río) | 9 500 |
| `display` | 9 900 |
| `cl_line` + `rl_run` + `rl_make` + `rl_draw` (líneas nuevas) | 17 700 |
| `ds_edge_test` | 5 800 |
| los bloques entre líneas | 4 500 |
| `sp_set` | 4 300 |
| `pic_sort` | 2 700 |
| la espera antes de la imagen | 2 200 |

## Probado y descartado
- **Dos pantallas** (dibujar en B mientras se muestra A, intercambiadas en una INT): lo que el port
  tenía antes. Desde el puente 5: 23,1 imágenes y 45,9 fotogramas del juego por segundo; una
  pantalla con todo lo de arriba: 23,2 y 46,1.
- **Dibujar en la INT** tras una espera fija de ~25 000 ciclos: 21,8 y 43,4.
- **Hacer el código de las líneas nuevas en la espera**: una línea toma 4 000-9 500 ciclos, y nada
  dice cuántos han pasado, así que caben como mucho 2 líneas y aún se esperan ~10 000.
- **La preparación de spr_draw en la espera** (dirección, imagen y banco de cada sprite a una
  lista): 6 100 ciclos por 3 100 menos de dibujo, y las imágenes pesadas empezaban demasiado tarde:
  1 617 de 14 999 fuera de su ventana.
- **Ordenar los sprites desde la última entrada**: más caro (4 000 frente a 2 600): las ranuras
  están casi siempre en orden desde la primera.
