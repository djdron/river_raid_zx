# River Raid en el Pentagon 128 — notas

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | Español | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Cómo está hecho el port para el Pentagon y qué se descubrió por el camino, con cifras. El juego
(su lógica, el generador del río, la colocación de los objetos y las colisiones, el driver de
sonido) es código común a todos los ports, en `src/`: lo que se aprendió de él está en
[next/NOTES.es.md](../next/NOTES.es.md), en el Next. Aquí lo propio del Pentagon
(`src/pentagon/`). Las rutinas una por una: [CODE.es.md](CODE.es.md).

## La máquina tal como se usa
- **CPU**: Z80 a 3,5 MHz, 71 680 ciclos por fotograma (320 líneas de 224). El Pentagon no tiene
  ralentización: cualquier banco es tan rápido como los demás. Sin instrucciones Z80N.
- **Memoria**: $4000-$7FFF siempre el banco 5 (la pantalla A, luego variables, pila y la RAM del
  Atari en $6000), $8000-$BFFF siempre el banco 2 (el programa, el cartucho en $A000); solo cambia
  $C000-$FFFF: banco 0 (el juego), 3 (el código de las líneas del río y de color), 7 (las imágenes
  de los objetos y sus mapas), 6 (las imágenes de los jugadores, los caracteres del panel), 4 (los
  fotogramas del tanque, código copiado al arrancar), 1 (las decoraciones). Un banco se enciende
  escribiendo en el sitio todo el valor de $7FFD (`BANK n`: ROM 48K, pantalla A, banco n): qué
  banco está encendido no se guarda en ninguna parte.
- **Pantalla**: solo la pantalla A. La pantalla B (banco 7) nunca se muestra: en su memoria están
  los sprites.
- **Interrupciones**: IM 2 (tabla en $5B00, JP en $5C5C). Están apagadas todo el tiempo, salvo el
  `EI` / `HALT` con que empieza el ciclo de cada imagen; el INT solo termina ese HALT (`irq` es
  `RET`).

## El ciclo (`main_frame`)
Una imagen cada 2 fotogramas de juego:

1. `EI`, `HALT`: el INT con que empieza el ciclo.
2. El resto del fotograma de la imagen anterior (`gf_c`: `vbi`, `pn_frame` el panel, `ay_frame`
   el sonido).
3. El comienzo del fotograma siguiente (`gf_a`: `read_input`, `prepare`, `display`).
4. La espera (abajo), luego `pic_draw`: la imagen del fotograma anterior en la pantalla A,
   interrupciones apagadas. Termina después del INT siguiente, que no se acepta.
5. El resto de este fotograma (`gf_b`: `main_loop`; `gf_c`).
6. El fotograma de la imagen siguiente (`gf_a`: su `display` llena las entradas de los sprites,
   `spr_on`; `gf_b`), luego `pic_start`: la imagen está lista.

Cuando el trabajo no cabe en 2 fotogramas, el HALT espera al INT siguiente: la imagen ha tomado 3
fotogramas, y el juego va otro tanto más lento.

## Dibujar detrás del haz
En el Pentagon en Xpeccy+ el haz lee la línea r de la pantalla a partir de 17 990 + 224 r ciclos
después del INT, durante 128 ciclos. Una línea se puede escribir cuando el haz ya la ha leído, y
hay que terminar antes de que la lea un fotograma después: cada línea tiene una ventana de un
fotograma. En color van primero las líneas de color (su código, 18 líneas de 30 atributos), luego
el río de arriba abajo (~290 ciclos por línea: más lento que el haz con sus 224, así que nunca lo
alcanza), luego los sprites en un orden fijo, los de arriba primero (bala, misil, proyectil, los
slots de objetos de arriba abajo, tanque, avión abajo): los sprites se dibujan antes, más lejos
del haz. `PNBEAM` escribe las escrituras de cada imagen por líneas, y `tools/beam.py` calcula qué
momentos de inicio sirven: con el orden del río y de los sprites de ahora, cada imagen del modo
demo sirve para un inicio de ~20 500 a ~31 100 ciclos después del INT, las del jugador inventado
desde el puente 80, indestructible, de ~21 500 a ~22 600.
El comienzo del haz se ha comprobado con la disposición del fotograma del Pentagon en Xpeccy+
(448 × 320 puntos: el INT en la línea 287, punto 384; la pantalla desde la línea 48, punto 74:
17 989 ciclos); `beam.py` cuenta desde el manejador del INT (`INT_AT`), 20-23 ciclos después, así
que sus ventanas son otro tanto más prudentes de lo necesario.

En el Spectrum nada dice qué hora es, así que la espera antes de dibujar se calcula a partir de
lo que vino antes: `display` cuesta unos 9 500 + 1 750 ciclos por sprite de la imagen (sus
sprites), y la espera completa el resto hasta `PIC_AT` (24 000 ciclos; una imagen toda negra 2 500
más: sus líneas son más rápidas que el haz, así que decide la última línea). En el fotograma de
un reinicio los sprites no se cuentan: su display no hace su trabajo (las entradas de los
jugadores quedan como estaban). Una imagen toda negra no tiene sprites, y después el ciclo la hace
más larga que un fotograma (`PIC_BLACK_PAD`), para que pase el INT siguiente como las demás:
también los ciclos de un reinicio duran 2 fotogramas, no 1 (mientras la pantalla está negra, el
juego no va más rápido).

Medido, el trabajo antes de la imagen es ~7 300 + 1 000-1 150 ciclos por sprite, y con los
mismos sprites varía en ±5 000: la fórmula es demasiado larga para pocos sprites (2 500-4 000 se
esperan para nada; esas imágenes son rápidas de todos modos) y desde 8 sprites no da espera. Una
imagen lenta empieza tarde por su trabajo previo (`gf_c`, `gf_a`: sobre todo `display`), no por
la espera, que en casi todas es la mínima (842 ciclos: contar los sprites). La espera no puede
saber cuánto duró ese trabajo: algunas imágenes empiezan demasiado pronto, sus líneas de arriba
escritas antes de que el haz las lea (desde el puente 80 sin poder estrellarse, 407 de 15 000, por
~470 ciclos, como mucho ~2 400, 10 líneas; en los puentes 1-10, 133 de 4 500). La cuarta columna
de `PNCYC` es la espera de cada ciclo.

## El río
- **La imagen de una línea** (`render_line`, en `push_line`): `rl_make` toma los números de la
  línea (los huecos de agua y de orilla, spans.asm, como TS-Conf), sus patrones según tono y
  lugar (pocos puntos para la orilla, el borde un punto sí y otro no, el agua vacía); una línea
  simple (dos o cuatro orillas, sin decoración: `cq_make`) se convierte directamente en código a
  partir de sus orillas (`cq_body`: tramos de palabras enteras, el borde de cada orilla un trozo
  hecho, `cq_pieces`, `cq_road` según el tono de la orilla); si no, `rl_draw` dibuja sus 30 bytes
  en `rl_buf` tramo a tramo (`rl_run`), encima la línea de la decoración (`pn_deco`, `dk_put` a
  partir de las decoraciones desplazadas al arrancar en el banco 1).
- **Su código** (`cl_line`): de derecha a izquierda, una palabra como la de DE: `PUSH DE`; $FFFF
  (negro): `PUSH BC` (BC = $FFFF mientras se dibuja una imagen); $AAAA (orilla clara): `PUSH AF`;
  si no, `LD DE,nn` / `PUSH DE`. Luego `LD HL` con el código de la línea anterior (la siguiente
  línea de la pantalla) y `JP (IY)`. Como mucho 65 bytes.
- **El anillo**: banco 3, $C000-$F4FF; el código de cada línea tras el anterior (de nuevo desde el
  principio donde la más larga no cabría), su sitio en `ln_lo` / `ln_hi` según el número de
  línea. Una imagen necesita las 161 más nuevas; una línea nueva ocupa el sitio de una de hace
  ~256 líneas.
- **El color** (en color: `colour_on`, tecla C): un bloque de 8 líneas tiene una línea de
  atributos, calculada en su línea central (`at_make`: celdas de orilla verdes, celdas con agua
  cian, la carretera blanca) y convertida en código como una línea (`at_build`: `PUSH BC` verde,
  `PUSH AF` cian, `LD DE,nn` / `PUSH DE`), 32 sitios en $F500 del banco 3. Una imagen las ejecuta
  primero (`at_go`, `at_rows`: bloques propios); las 16 primeras líneas del río son negras.
- **Una imagen** (`pic_draw`): banco 3 encendido; su primer salto se fija cuando cambia el tipo de
  imagen (`at_kind`: en color las líneas de color, si no directamente el río); BC $FFFF, AF $AAAA;
  las líneas 0-159 a través de un bloque (`pp_rows`, hechos al arrancar: `LD SP` con el final de
  la línea en la pantalla A, `LD IY` con el bloque siguiente, `JP (HL)`), el código de la línea la
  escribe y salta de vuelta. Luego `spr_draw`.
- **Líneas simples** (`cq_make`, `cq_body`): dos orillas o cuatro (una isla), las palabras de la
  decoración en un tramo de orilla (`cq_deco`, `dk_putb`: el patrón de la orilla AND su máscara,
  OR su dibujo, a `rl_buf`; `cq_bank` las pone como `LD DE,nn` / `PUSH DE`), o sobre la palabra
  de una pieza de orilla (`dk_putbx`, `cq_bodyx`: esa palabra cambiada en `cq_pieces` mientras se
  hace el código de la línea, `cq_fix` la devuelve; las orillas gemelas de una isla, `cq_bankb`),
  y una isla estrecha cuyas dos orillas comparten palabra (`cq_bodyj`, `cq_join`: la palabra de
  ambas con `cr_masks`). La página de las piezas según la fase de la línea (`cq_hi4`, de
  `rl_cache`).
- **Coste**: en una imagen lenta el código de las líneas ~39 100 ciclos y los bloques ~4 000;
  solo 15 `PUSH` por línea serían ~26 400. Una línea nueva ~3 300 ciclos (una simple ~5 500 con la
  parte del juego); una imagen tiene como mucho 4 líneas nuevas. Una línea con decoración ~2 500
  más (~3 600 con una ancha, la montaña de la isla): sus palabras pasan por `rl_buf` (el banco de
  las decoraciones y el del anillo están ambos en $C000), cada palabra en el código `LD DE,nn` /
  `PUSH DE`, la línea de color de nuevo.

## Sprites
- **Entradas** (`sprites.asm`): una por slot de objeto (`ds_obj`, desde `display`), una por
  jugador (`spr_players`: avión, su bala, tanque, misil del helicóptero, proyectil), llenadas solo
  en el fotograma de una imagen (`spr_on`), en el orden del dibujo: primera línea, número de
  líneas, byte, desplazamiento (0-7), ancho e imagen.
- **Sus imágenes** (`shapes_make`, al arrancar): cada línea 1,5 veces más ancha y desplazada a la
  derecha 0-7 puntos, un byte más por línea. Simples: 12 puntos, según la paridad del primer reloj
  (2, 1, 2, 1… o 1, 2, 1, 2…), 3 bytes; dobles 4 bytes; cuádruples 7. Las líneas de los objetos
  por tamaño (sm_map1, sm_map2, sm_map4: línea r de las formas del cartucho a j) en el banco 7:
  168 líneas simples × 16 bloques × 3 bytes, 40 dobles × 8 × 4, 80 cuádruples × 8 × 7. Los
  fotogramas de los jugadores sin líneas vacías arriba y abajo (`pl_make`, `pl_trim`) en el banco
  6: 207 líneas × 16 × 3, el misil × 8 × 4. Los fotogramas del tanque con máscara (sus puntos y los
  vecinos) en el banco 4 (`tk_make`). La línea de la bala de 16 maneras en `bl_tab`, de 2 puntos
  de ancho con cualquier paridad.
- **Por imagen**: el depósito de combustible y el avión del jugador siempre con la imagen de los
  relojes pares (la más gruesa), el globo con una mixta (las cuerdas finas a ambos lados:
  `sp_seta`, `sp_setb`); las líneas del puente tramadas con $77 / $DD (`bd_make`), más oscuras
  que la carretera.
- **Dibujo** (`spr_draw`, en $A000, copiado del banco 4 al arrancar): cada entrada la dirección de
  su línea en la pantalla A mediante `sd_rlo` / `sd_rhi`, su banco encendido (un objeto 7: la
  imagen mediante el mapa y `sd_base`; un jugador 6), luego según el ancho: 3 o 4 bytes por línea
  mediante `POP` y OR, 7 con OR, los jets 3 con XOR, el tanque con la máscara (AND, luego OR), los
  3 bytes de la bala desde registros. Las líneas alternan de izquierda a derecha y de vuelta (las
  líneas impares de las imágenes guardadas al revés al arrancar, `zz_make`; la dirección de la
  primera línea según un bit de su dirección): ningún `DEC L` de vuelta al principio de la línea.
- **Antes**: las simples se desplazaban con registros (~225 ciclos por línea), las dobles y
  cuádruples con las tablas de colisión; luego todas las imágenes pasaron a estar ya desplazadas
  (~18 300 ciclos en una imagen lenta), `POP` y direcciones de las líneas de una tabla, sin ordenar
  (el orden es fijo), y las líneas alternadas: ahora ~16 500 en una imagen lenta (los ~13 200 contados antes eran el perfil nombrando parte de ello
  con las etiquetas del arranque: `tools/symmap.py` ahora las deja fuera).

## El panel
`pn_frame` (tras cada fotograma del juego): las posiciones que el juego cambió (`pf_dirty`), y
tras un reinicio todas, 10 por fotograma; `char_put` pone un carácter de 12 puntos de ancho en su
sitio de la pantalla A, 8 líneas sin bucle: uno par desde un byte (`pn_wfont`, ensanchado al
arrancar en el banco 6, `pn_widen`, cada punto por 2, 1, 2, 1…), uno impar desde la mitad de un
byte (`pn_wofont`: lo mismo desplazado 4 puntos al arrancar): ~1 000 ciclos, antes ~1 900.
`needle_put` pone la aguja del combustible con OR, guardando los 20 bytes de debajo
(`pn_under`); cuando se mueve, `needle_off` los devuelve (antes se redibujaban los caracteres de
la escala: ~1 200 ciclos menos por movimiento, ~3 400 en el borde de un carácter). La aguja se
redibuja solo cuando se ha movido y tras dibujarse todo el panel (quitada antes): los caracteres
que cambian (la puntuación, el puente) nunca están debajo. En las líneas 160-191; sin línea que
se desplaza ni logotipo.

## El sonido
Todo en el AY (`src/ay_one.asm`, `src/sound_ay_noise.asm`, comunes con el sonido de TS-Conf y del
Next a 3,5 MHz; los tonos puros mediante `src/ay_tones.asm`, como en todas las máquinas): el canal
POKEY 1 (señal de salida, eventos, aviso de poco combustible, motor) en A, 3 (disparos, vida
extra) en C, 2 (misil del helicóptero, explosiones) y 4 (proyectil del tanque) en B, 2 antes que
4. El ruido del POKEY (el contador de 17 bits: el retumbar del motor, un choque, las explosiones,
el estallido de un proyectil) es el ruido del AY (el más lento, periodo 31) a través de un tono
grave de 16 × (AUDF + 1): ruido solo mientras el tono está alto, así que retumba más o menos a la
misma altura que en el Atari. El misil (el contador de 4 bits del POKEY) es un tono de 27 × (AUDF
+ 1) con el ruido: un zumbido. Después de cada fotograma de juego solo salen los registros que
cambiaron (`ay_out`, `ay_shown`).

## Arranque y disco
- **El disco** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: carga el archivo siguiente y lo arranca),
  `RIVERRAI.C` (el programa, el banco 0 y el código del banco 4, comprimidos por `lz_pack.lua`), y
  con tu ROM `RIVERRAI.D`. `.scl` o `.trd`.
- **Descompresión** (`unpack.asm`): RIVERRAI.C se carga por debajo del final del programa; el
  descompresor se copia a $6000 y descomprime primero el banco 0, luego el programa sobre el
  archivo.
- **El cartucho** (`load_rom.asm`): mediante TR-DOS (#3D13): unidad A, luego B, lectura del
  catálogo, RIVERRAI.D (en mayúsculas o minúsculas) a $A000. Un error del disco (sin disco, sin
  formatear) vuelve sin la pregunta de TR-DOS (su salida al BASIC está interceptada). Sin el
  archivo, un mensaje, luego otra vez tras una tecla. La fuente del sistema que necesita se carga
  sobre tablas que solo se llenan cuando el río corre.
- **El trabajo del arranque**: las imágenes de los sprites, los caracteres del panel, las
  decoraciones desplazadas, los fotogramas del tanque, las líneas impares de las imágenes
  invertidas, el puente tramado; luego el código del banco 4 va a su sitio (`at_install`:
  `spr_draw`, el código del color, el ruido del AY), y por último `lt_install` copia el código que
  el arranque no necesita (`render_late.asm`: el código de las líneas simples, las decoraciones
  en una línea, `sd_base`, `pl_base`) sobre el código propio del arranque. Los atributos de la
  pantalla A son negros hasta la primera imagen.
  La primera imagen pone las líneas del panel (papel blanco); las del río las pone `at_kind`
  desde la siguiente (en color las 16 líneas sobre el río quedan negras).

## Velocidad
En color, el jugador inventado desde el puente 5, sin poder estrellarse, 15 000 fotogramas: 29
imágenes de 7 499 toman 3 fotogramas (26 en juego); su trabajo (`PNOVER`, `tools/over.py`)
~145 400 ciclos por imagen frente a 143 360 en 2 fotogramas.

| parte | ciclos |
|---|---|
| el código de las líneas (el río) | 39 100 |
| `spr_draw` | 16 500 |
| `display` | 10 700 |
| hacer líneas nuevas (`cq_body`, `cq_bank`, `cq_make`, `cl_line`, `rl_make`, `dk_putb`, `draw_line`) | 16 000 |
| `dh_pf` (los jugadores contra el río) | 5 100 |
| los bloques entre líneas | 4 000 |
| `move_objects` | 3 500 |
| `sp_set` | 3 200 |
| la espera antes de la imagen | 2 200 |
| `at_build` | 1 900 |
| `ds_edge_test` | 1 600 |
| `dh_obj` | 1 400 |

En los puentes 1-10 (el jugador inventado, sin poder estrellarse, 9 000 fotogramas) son lentas 7
imágenes de 4 500 en juego: una al acertar a un puente (+300 ciclos) y seis sobre la isla con la
montaña del puente 10 (de +600 a +5 600): sus 4 líneas nuevas por imagen todas con la decoración
ancha (cada una ~3 600 más), los slots movidos por un objeto nuevo (`scroll_objects`, ~2 700).

`PNCYC` (fotogramas, trabajo y espera de cada ciclo) y `tools/cycles.py` comparan dos versiones
ciclo a ciclo en la misma partida; así se midió cada cambio de abajo.

Lo que lo hizo más rápido desde la primera versión (las partes del código compartido en
[../CODE.es.md](../CODE.es.md)): la prueba del borde de un objeto guarda por slot el agua más
estrecha en sus líneas (`es_tab`: los dos huecos, su ancho), también mientras está cortado al
final del río, y se hace solo donde el juego la lee (`moveObjects`: un fotograma de cada dos del
objeto, despierto; también en el port de C++), el tanque en la carretera de la orilla guarda los
huecos de orilla en sus líneas y su resultado mientras está quieto (como su primera fila que
toca, así que también cortado al final del río), sin colisiones con explosiones (el juego no
reacciona a ninguna; también en el port de C++), las líneas del avión y del tanque contra el río
en un bucle corto propio, misiles y balas como un solo rectángulo, los objetos por encima de los
tres sprites se saltan sus pruebas de colisión (`ds_lmin`), las líneas de los sprites alternadas
(arriba), las líneas de color antes de las líneas del río; las filas de las decoraciones halladas
desde la anterior y puestas en las palabras de una línea simple (también sobre la palabra de una
pieza de orilla), las islas estrechas como líneas simples, los caracteres del panel desplazados
de antemano y la aguja quitada con los bytes de debajo.

## Probado y descartado
- **Dos pantallas** (dibujar en B mientras se muestra A, cambio en el INT): así era antes el port.
  Desde el puente 5: 23,1 imágenes y 45,9 fotogramas de juego por segundo; una pantalla entonces:
  23,2 y 46,1.
- **Dibujar en el INT** tras una espera fija de ~25 000 ciclos: 21,8 y 43,4.
- **Hacer el código de las líneas nuevas durante la espera**: una línea toma 4 000-9 500 ciclos, y
  nada dice cuánto ha pasado, así que caben como mucho 2 líneas, y ~10 000 se esperan igual.
- **Preparar spr_draw durante la espera** (dirección, imagen y banco de cada sprite en una lista):
  6 100 ciclos para 3 100 menos de dibujo, y las imágenes pesadas empezaban demasiado tarde.
- **Ordenar los sprites por línea**: el orden fijo (los de arriba primero) cabe igual en el haz y
  no cuesta nada.
- **Repartir el trabajo en los fotogramas siguientes** (parte de la imagen dibujada después): no
  hace falta; es el trabajo mismo lo que tiene que ser menos.
- **Reusar el código de una línea ya hecha antes**: las líneas vecinas difieren en el patrón de la
  orilla; iguales a las de 2-4 líneas antes solo en el 13-20% de los casos.
- **`PUSH` desenrollados de los tramos** (entrada con un `JR` calculado): la mayoría de los tramos
  son de 1-3 palabras, así que salió más lento.
- **Recortar las líneas vacías de los sprites** para las colisiones, por fotograma o según el
  fotograma más grande: más lento que comprobarlas.
- **Agua azul** (papel 1): los escalones de los atributos a lo largo de la orilla se notan demasiado.
- **Una fórmula de espera más ajustada**: las imágenes lentas ya tienen la espera mínima; solo
  haría menos los arranques tempranos (arriba) y más rápidas las imágenes rápidas.
- **Líneas (parte de una) en la espera**: la espera en una imagen lenta es ~3 500 de media
  (840-1 360 en la mayoría), una línea ~5 500.
- **Una decoración lista para cada uno de los 3 patrones de la orilla** (sus palabras o su
  código): 18 000 o 36 000 bytes en lugar de los 12 000 de máscaras y dibujos de ahora (en el
  banco 1 quedan ~4 300 libres).
- **La respuesta de `cq_deco` guardada para la línea siguiente**: ~230 ciclos por línea, y su
  clave (las palabras de la decoración y de las orillas) igual solo en el 44%: las orillas de la
  isla van en diagonal.
- **`ds_edge_test` probando primero el hueco donde estuvo el objeto la última vez**, el agua más
  estrecha de cada hueco calculada solo cuando hace falta: las líneas del hueco 1 se quedaban
  atrás, y el caso cortado al final del río (que cuenta con ellas) se perdía: más lento.
