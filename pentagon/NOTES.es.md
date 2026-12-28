# River Raid en el Pentagon 128 — notas

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | Español | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Cómo está hecho el port para el Pentagon y qué se descubrió por el camino, con cifras. El juego
(su lógica, el generador del río, la colocación de los objetos y las colisiones, el driver de
sonido) es código común a todos los ports, en `src/`: lo que se aprendió de él está en
[next/NOTES.es.md](../next/NOTES.es.md), en el Next. Aquí lo propio del Pentagon
(`src/pentagon/`). Las rutinas una por una: [CODE.es.md](CODE.es.md).

## La máquina tal como se usa
- **CPU**: Z80 a 3,5 MHz, 71 680 ciclos por fotograma (320 líneas de 224). El Pentagon no tiene
  ralentización: cualquier banco es tan rápido como los demás. Sin instrucciones Z80N. El ZX
  Spectrum 128K (+2) ejecuta el mismo programa: 70 908 ciclos por fotograma (311 líneas de 228),
  los bancos 1, 3, 5, 7 y $4000-$7FFF frenados mientras el haz dibuja la pantalla (contention).
- **Memoria**: $4000-$7FFF siempre el banco 5 (la pantalla A, luego variables, pila y la RAM del
  Atari en $6000), $8000-$BFFF siempre el banco 2 (el programa, el cartucho en $A000); solo cambia
  $C000-$FFFF: banco 0 (el juego), 6 (el código de las líneas del río y de color), 7 (las imágenes
  de los objetos y sus mapas), 3 (las imágenes de los jugadores, los caracteres del panel), 4 (los
  fotogramas del tanque, código copiado al arrancar), 1 (las decoraciones). Un banco se enciende
  escribiendo en el sitio todo el valor de $7FFD (`BANK n`: ROM 48K, pantalla A, banco n): qué
  banco está encendido no se guarda en ninguna parte.
- **Pantalla**: la compilación de 128K solo la pantalla A: la pantalla B (banco 7) nunca se
  muestra, en su memoria están los sprites. La turbo ambas (*La compilación turbo*, abajo).
- **Interrupciones**: IM 2 (tabla en $9C00, la de la compilación turbo en $5B00; un JP en $5C5C). Apagadas salvo en el `EI` / `HALT` que
  empieza cada ciclo y desde la lógica del segundo fotograma hasta el final del ciclo, donde `irq`
  las cuenta (`ints`, para `gf_mode`). La tabla (257 bytes de $5C) se pone tras el arranque, sobre
  su código (`int_init`); hasta entonces I queda como lo dejó el BASIC (las interrupciones están
  apagadas): un I de $40-$7F hace la nieve de la ULA en el 128K.

## El ciclo (`main_frame`)
Una imagen cada 2 fotogramas del juego, o cada 3 mientras 2 no alcanzan:

1. `EI`, `HALT`: el INT que empieza el ciclo.
2. El resto del fotograma de la última imagen (`gf_c`: `vbi`, `pn_frame` el panel, `ay_frame`
   el sonido).
3. El comienzo del fotograma siguiente (`gf_a`: `read_input`, `prepare`) y solo sus colisiones
   (`collide`: sin imagen de ese fotograma).
4. Una espera (abajo), luego `pic_draw`: la imagen del fotograma anterior en la pantalla A, las
   interrupciones apagadas. Termina pasado el INT siguiente, que no se toma.
5. El resto de ese fotograma (`gf_b`: `main_loop`; `gf_c`).
6. En un ciclo de 3 (`gf_three`): otro fotograma sin imagen (`gf_extra`).
7. El fotograma de la imagen siguiente (`gf_a`; `display`: las colisiones y las entradas de los
   sprites en un solo bucle; `display_done`; `gf_b`), luego `pic_start`: la imagen está lista.

Desde la lógica del segundo fotograma las interrupciones están encendidas y se cuentan (`irq`,
`ints`). Cuando un ciclo de 2 ha pasado su segundo INT (trabajo para más de 2 fotogramas: vuelo
rápido en los puentes lejanos, 4 líneas nuevas por ciclo de ~5 300 ciclos cada una), los ciclos
siguientes son de 3 fotogramas (`gf_mode`, `GF_THREE`): el juego mantiene la velocidad del
Atari, las imágenes son 16,7 por segundo en vez de 25 mientras pesa. Siguen de 3 mientras el
fotograma del medio termina después del segundo INT, luego 16 ciclos más; un ciclo de 3
terminado antes de su segundo INT lo espera. Antes, un ciclo que no cabía tomaba 3 fotogramas
para 2 del juego: el juego más lento (27 rutas desde el puente 50: 48,6 de sus fotogramas por
segundo, ahora 49,8; imágenes 24,3 por segundo, ahora 23,0).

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

En un Spectrum nada da la hora, así que la espera antes de dibujar se calcula con lo que vino
antes: (`PIC_AT` 24 000 − `PIC_BASE` 8 440 − `PIC_SPRITE` 1 100 por sprite de la imagen) ciclos, 26
por paso, ninguna en 0 o menos (una cuenta de exactamente 0 hizo una vez 65 536 pasos, ~24
fotogramas); una imagen toda negra 2 500 más (sus líneas son más rápidas que el haz, decide la
última). En el fotograma de un reinicio no se cuentan sprites. El trabajo antes de la imagen varía
con los mismos sprites, así que la fórmula es un compromiso: en una imagen empezada demasiado
pronto las líneas de arriba se escriben antes de que el haz las haya leído (una costura: lo alto
del río un fotograma antes), o la línea de un sprite se lee con el río nuevo y el sprite aún sin
dibujar (en ese fotograma el sprite falta: los objetos parpadean); una empezada tarde alarga el
ciclo. Solo el trabajo tras el comienzo de la imagen acorta el ciclo; lo ahorrado antes va a la
espera. 27 rutas desde el puente 50: 423 imágenes con costura, 292 con un sprite que falta, de
~110 000; en los puentes 1-10 ninguna. Lo miden `PNBEAM` y `tools/beam.py`, la cuarta columna de
`PNCYC` es la espera de cada ciclo. Una imagen toda negra no tiene sprites, y tras ella un bucle la
alarga más de un fotograma (`PIC_BLACK_PAD`), para que pase el INT siguiente como las demás (el
juego no más rápido mientras la pantalla está negra). En el 128K el haz llega ~3 600 ciclos antes y
una línea dura 228 ciclos, así que allí `PIC_AT` es 19 000 (`PIC_AT_128`): al arrancar `int_init`
cuenta de una INT a la siguiente (18 ciclos por cuenta: un Pentagon ~3 982, un 128K ~3 939) y por
debajo de 3 960 pone la espera del 128K.

Medido, el trabajo antes de la imagen es ~7 300 + 1 000-1 150 ciclos por sprite, y con los
mismos sprites varía en ±5 000: la fórmula es demasiado larga para pocos sprites (2 500-4 000 se
esperan para nada; esas imágenes son rápidas de todos modos) y desde 8 sprites no da espera. Una
imagen lenta empieza tarde por su trabajo previo (`gf_c`, `gf_a`: sobre todo `display`), no por
la espera, que en casi todas es la mínima (842 ciclos: contar los sprites). La espera no puede
saber cuánto duró ese trabajo: algunas imágenes empiezan demasiado pronto, sus líneas de arriba
escritas antes de que el haz las lea (desde el puente 80 sin poder estrellarse, 407 de 15 000, por
~470 ciclos, como mucho ~2 400, 10 líneas; en los puentes 1-10, 133 de 4 500). La cuarta columna
de `PNCYC` es la espera de cada ciclo.

## El ZX Spectrum 128K
El mismo programa funciona en el ZX Spectrum 128K y el +2, desde cinta (`river_raid.tap`). Medido
en el 128K de Xpeccy+ (`PNMACHINE=ZX128`: su disposición ULA.128, su contention), 27 recorridos
desde el puente 50:

- Con los tiempos del Pentagon: 8 020 costuras (en el Pentagon 423). Allí el haz lee la línea r
  14 365 + 228 r ciclos después de la INT; la imagen, frenada, tardaba en mediana 73 000 ciclos
  (en el Pentagon 61 300).
- Lo que más frenaba era el código de las líneas ejecutado desde el banco 3: movido al banco 6
  (las imágenes de los jugadores al banco 3, leídas mucho menos), con `PIC_AT` 19 000: 2 879
  costuras; `pp_rows` movidos de $6B00 al banco del anillo: 2 124. El resto son las escrituras
  en la pantalla, frenadas en cualquier 128K.
- Ahora: el juego 49,8 fotogramas por segundo, 21,2 imágenes por segundo (en el Pentagon 23,0),
  2 081 costuras, 288 sprites que faltan.
- La nieve de la ULA: con la tabla IM 2 en $5B00 (I $5B) cada refresco leía la memoria frenada,
  8,2 millones en una partida; con la tabla en $9C00 ninguno.

## Por encima de 3,5 MHz
En las máquinas turbo el disco y la cinta cargan la compilación turbo (*La compilación turbo*,
abajo); la de 128K aun así se sostiene cuando el turbo se enciende bajo ella, como cuenta esta
sección.
El Pentagon 1024 de Xpeccy+ tiene un turbo de 7 MHz (Alt+T): el procesador el doble de rápido,
el fotograma y el haz los mismos. Antes el programa no lo sabía: un ciclo de 2 fotogramas
terminaba antes del primer INT, el HALT tomaba ese, y el juego iba hasta 95 de sus fotogramas
por segundo.

Una imagen cada fotograma no cabe en el orden viejo (la imagen, luego el trabajo del fotograma):
detrás del haz la última fila del río solo se puede escribir después de que el haz la lea, ~107
000 de los 143 360 ciclos del procesador tras el INT, así que la imagen termina hacia ~130 000 y
el trabajo (20 000-55 000) pasa el siguiente INT. Por eso en un ciclo de 1 el trabajo va primero
y la imagen después: su inicio es entonces el tiempo del trabajo más la espera. El trabajo se
midió por partes (`PNLSEG`, `PNLSYM`): crece con los sprites (2 250 por sprite: `PIC1_SPRITE`) y
con cada línea nueva del río (0-2 por fotograma, 6 000 cada una: `PIC1_LINE`); lo que queda
varía ~2 600 ciclos (solo por los sprites ~3 300-4 000), repartido por las decoraciones del río.
`PIC1_AT` (77 000) y estos se ajustaron con `PNBEAM` (puentes 1, 20 y 50, `-stress` y el jugador
inventado: cada imagen en su ventana con ~1 800 ciclos de margen, los menos tardíos). Antes,
solo por los sprites, con el jugador inventado desde el puente 50 97 imágenes de 2 790 empezaban
antes de su ventana (rotas); ahora ninguna. Tras un ciclo de 1 tardío sigue `GF_TWO` (1) ciclo
de 2 (con 2: 47,0 imágenes por segundo con `-stress` desde el puente 50, con 4: 45,6; sin
ninguno: el juego se frenaba a 45 de sus fotogramas por segundo y la velocidad se medía otra
vez).

Donde los ciclos de 1 llegan tarde una y otra vez (el Scorpion ZS 256 Turbo+ del usuario a 7 MHz: 41 en cerca de pantalla y media), una imagen alternando cada fotograma y uno de cada dos tironea más que a 3,5 MHz. Por eso los ciclos de 2 tras uno tardío se duplican cada vez (hasta `GF_BACK`, 64) mientras desde la última serie llegaron a tiempo menos de `GF_OK` (32) ciclos de 1, y después vuelve `GF_TWO`. Pentagon 1024 a 7 MHz, el jugador simulado desde el puente 50: antes 97 tardíos, 196 cambios de ciclo, 48,4 imágenes por segundo; ahora 30, 88, 45,3. El Scorpion con su trabajo 6 000 ciclos más pesado, `-stress` desde el puente 50: antes 248, 498, 45,8; ahora 38, 133, 34,5.

Luego el inicio se adelantó 2 000 ciclos (`PIC1_AT` 77 000; en el Scorpion 1 000: `PIC1_AT` menos 19 200). Lo que queda de la dispersión del trabajo tras los sprites y las líneas nuevas se reparte entre muchas rutinas (las cifras de la puntuación, las decoraciones del río, las colisiones, las orillas), ninguna con una décima parte, así que unos pocos contadores no dan una mejor estimación del trabajo; con tan pocas imágenes rotas (0,2%) el inicio no puede adelantarse más. Ciclos de 1 tardíos a 7 MHz, el jugador simulado desde el puente 50 (3 000 fotogramas): Pentagon 1024 30 → 17, Scorpion 19 → 14.

La velocidad no se ve en los ciclos de reloj de un ciclo: un ciclo de 2 a 3,5 MHz y uno de 1 a 7
tienen los mismos ciclos hasta su INT, y el primer INT de un ciclo de 2 se pierde en la imagen
(interrupciones desactivadas). Así que se mide: un fotograma contado de un INT al siguiente, en
el arranque (`int_init`), una vez en cada reinicio (se pierde un fotograma, la pantalla entonces
negra) y tras `GF_LATE` (3) ciclos de 2 tardíos seguidos (el turbo apagado: se ve en ~10
fotogramas, `PNTURBOAT=500:1`). El turbo encendido a mitad de partida se ve en el próximo choque
(`PNTURBOAT=500:2`: en el choque 526 fotogramas después).

A 14 MHz (`PNTURBO=4`, el turbo del ZX Evolution) el haz pasa la última fila del río solo ~214
000 de los 286 720 ciclos del fotograma tras el INT, pero el trabajo del fotograma y la imagen
(juntos menos de 130 000) caben después con margen: solo ciclos de 1, `PIC4_AT` ajustado como
arriba (cada imagen en su ventana con ~8 800 ciclos de margen, la última termina ~11 000 antes
del siguiente INT), ninguno tardío en ninguna prueba medida. Dos cosas salieron solo allí: el
pulso del INT dura más que el manejador de `int_init` y el HALT de la medición, así que el mismo
INT se tomaba dos veces y la cuenta salía ~0 (ahora por debajo de 256 pasos no se toma); y al
pasar de 7 a 14 MHz un ciclo de 1 salía "tardío" (su cuenta más de 2 200) y los ciclos de 2 iban
luego a 2 fotogramas en 1, hasta que una cuenta de más de 4 400 a 7 MHz se volvió la señal de un
turbo más rápido.

El Scorpion ZS 256 Turbo+ (`PNMACHINE=SCORPTP`): 316 líneas por fotograma, su haz en pantalla
14 404 ciclos después de la INT, como el del 128K (su cuenta de INT a INT es la de un 128K: valen
esas esperas). Su turbo espera en cada acceso a la RAM mientras el haz está en la pantalla (*Las
esperas de memoria*, abajo), así que el trabajo es más largo: un ajuste propio (`PIC1_128`:
`PIC1_AT` menos 19 200; 2 500 por sprite, 7 000 por línea), 49,4–50,0 imágenes por segundo a
7 MHz, antes 35,9–45,5. Su turbo encendido antes de que empiece una partida se ve en el reinicio
de esa partida.

## La compilación turbo (dos pantallas)
Detrás del haz, con una imagen cada fotograma a 7 MHz, la última línea del río solo puede
escribirse ~107 000 de los 143 360 ciclos del fotograma después de la INT, y el comienzo de la
imagen hay que adivinarlo por el trabajo anterior. La compilación turbo (`BUILD_TURBO`, `cfg.inc`:
`PN_TWO_SCREENS`, `PN_RING_8000`, `PN_SPR_PLAIN`) dibuja en la pantalla no mostrada (la pantalla B,
banco 7 en $C000, mientras se muestra A, luego A) y la muestra desde la siguiente INT (`pic_flip`,
en la espera de `gf_mid`): sin haz, sin espera, nunca cortada. La imagen se dibuja la primera
del ciclo, justo tras la INT, con las interrupciones apagadas: un fotograma entero para ella, y
ninguna INT puede llegar dentro.

- **Espacio.** La pantalla B es el banco 7, visible solo en $C000, donde la compilación de 128K
  guarda el código de las líneas (banco 6) y las imágenes de los sprites (bancos 7, 3, 4: ~27 KB, ya
  desplazadas). Así que todo lo que una imagen necesita se fue a otro sitio: el anillo de las líneas
  a la página $8000 ($8A77-$B3FF, 10 633 bytes, sobre el código del arranque; la tabla IM 2 a $5B00:
  las máquinas turbo no tienen nieve), el constructor de líneas al banco 4 (`lm_*.asm`,
  `late_*.asm`), el código del panel al banco 3 (`panel_put.asm`), el código de color
  (`colour_a.asm`, `AT_SLOTS` 32 × 65) y el dibujo de los sprites (`spr_draw7`) al banco 7 tras la
  pantalla B. Banco 7: la pantalla B $C000-$DAFF, los mapas $DB00, las imágenes sin desplazar
  (`u1`, `u2`, `u4`, `ppl`, `pmis`), los fotogramas del tanque, `spr_draw7` ($EB18), el código de
  color, ~90 bytes libres.
- **Las líneas del río** se escriben a través de $C000 para ambas pantallas: `pd_rows` (en la
  página $8000) pone el banco 5, la pantalla A, en $C000 para las líneas de A y deja el banco 7 para
  las de B; los `LD SP` de los bloques son de $C000 en adelante; el último bloque va a `pd_end`
  (otra vez el banco 7, `pp_end`). Los 18 bloques de las líneas de color están dos veces, un juego por pantalla (`at_rows`, `at_rows_b`: `at_go` salta al de la pantalla dibujada; cambiar su pila, `pt_swap`, costaba ~800 ciclos por imagen). Las interrupciones están apagadas en toda
  la imagen (antes en las líneas estaban encendidas: `irq_pic` solo metía en la pila su retorno,
  en la línea que se escribía, y el borde de las líneas de color se volvía a poner negro después;
  con la imagen la primera del ciclo no hace falta ni lo uno ni lo otro: el trabajo en el Pentagon
  1024 SL desde el puente 80 90 018 → 89 082 ciclos por fotograma).
- **Los sprites** se guardan tal cual y se desplazan al dibujarlos (`spr_plain.asm`, las
  interrupciones apagadas en él, `POP` sobre las imágenes): la línea de uno simple (2 bytes, también
  la de los jets) con `POP DE`, desplazada en E, D, A (a la derecha n < 5, si no a la izquierda
  8 − n), la de uno doble (3) con `POP DE`, `DEC SP`, `POP AF` (AF' la parte del tercero), la de uno
  cuádruple (6) con 3 `POP BC` a través de las tablas de desplazamiento (`HT`), la del tanque (máscara
  e imagen, 3 bytes cada una) con `POP`, desplazada en E, D, C, A por una cadena de pasos a la que se
  entra según el desplazamiento, AND NOT, luego OR. Las líneas bajan con `INC H` y se cuentan por
  carácter (`DJNZ`, `.nx` en su final). Nada más allá de los bordes de la pantalla: un objeto pasado
  el derecho `.redge`, el tanque solo con sus bytes en pantalla (sus escrituras empezadas y dejadas
  donde está el borde: `.tktab`), la bala `.rbe`. `spr_draw7` con el jugador a toda velocidad desde
  el puente 50: 29 400 ciclos por imagen con las tablas de desplazamiento, ahora 26 300.
- **El panel** se dibuja en la pantalla A (`panel_put.asm`, ambas compilaciones: las líneas de un
  carácter con `INC D`, los sitios de las líneas constantes); las posiciones cambiadas se marcan en
  `pn_bits` (8 bytes, un bit cada una; la aguja un bit de `pn_any`) y `pn_copy` (banco 7) las copia a
  B antes de que se muestre B (`pic_flip`). Copiar el panel entero (~24 500 ciclos) era la mayor
  parte de los ciclos tardíos.
- **El ciclo**: en la INT la imagen del ciclo anterior en la pantalla no mostrada (las
  interrupciones apagadas), luego las interrupciones encendidas y el trabajo del fotograma;
  `gf_mid` espera la siguiente INT con `HALT` y muestra la imagen (`pic_flip`). Un ciclo de 1 tardío
  (una INT llegada antes de su fin) no espera: el ciclo siguiente empieza enseguida, no dibuja
  imagen (la anterior aún no se ha mostrado) y la muestra en su INT; los ciclos de 1 siguen. 3
  tardíos seguidos (`GF_LATE`) miden otra vez la velocidad. Antes la imagen iba tras el trabajo:
  la INT de un ciclo tardío podía llegar mientras los sprites se dibujaban con las interrupciones
  apagadas y perderse, y los ciclos de 1 tardíos traían ciclos de 2 (el retroceso, tras `GF_TWOS`
  de ellos para siempre, `GF_STAY`); en el Scorpion desde el puente 80 el juego iba a 48,0
  fotogramas por segundo, ahora 49,6.
- **Los fotogramas pesados** (el jugador a toda velocidad desde el puente 80, 60 000 fotogramas;
  trabajo de 130 000 ciclos o más frente al resto): +27 000 ciclos, de ellos los sprites +10 400
  (14-16 en pantalla frente a 10, el tanque en casi todos, a menudo en el borde), las entradas y
  pruebas de los objetos +4 800, las nuevas líneas del río +3 300 (dos por fotograma, ambas con
  decoración), las líneas de color +1 500. Un tanque cuesta ~5 200 ciclos (~10 líneas en pantalla,
  ~440 cada una: sus escrituras ~270, su desplazamiento ~130); en el borde sus líneas pasaban por un
  búfer (+268 por línea), ahora solo sus bytes en pantalla: el fotograma más pesado 141 500 →
  139 700 ciclos. Los tramos de orilla de las líneas decoradas (~140 ciclos por línea en balde a
  través de `cq_bank`) y `ds_obj` (~370 por hueco) dejan ~0,2K cada uno por ganar.
- **En el Pentagon 1024 SL a 7 MHz** ningún ciclo tardío en 110 000 fotogramas desde el puente 80 a
  toda velocidad; 50,0 imágenes por segundo en cada prueba medida (README.es.md), también a 14 MHz.

## Las esperas de memoria en las máquinas turbo
«7 MHz» va tan rápido como lo deja su memoria:

- **Pentagon 1024 SL** (el de Xpeccy+): sin esperas a 7 MHz.
- **Scorpion ZS 256 Turbo+**: su memoria (41256, la pantalla incluida) se comparte con el vídeo, 4
  ciclos de memoria cada 8 puntos. El PLD de su turbo (`turbo.jed`, TURBO 15.3, en
  [romychs/Scorpion256TPlus](https://github.com/romychs/Scorpion256TPlus)) hace ir al procesador
  con el reloj de puntos de 7 MHz y mantiene WAIT en un acceso a la RAM (no a la ROM) hasta que
  `RAS_` está en su fase libre, y en las líneas de la pantalla también `H1`: un punto de cada cuatro
  allí, uno de cada dos en el borde; cada acceso de E/S también espera, y mientras INT está alta el
  turbo está apagado. A 3,5 MHz los accesos del procesador caen solos en las fases libres. Xpeccy+
  lo modela a partir de ese repositorio (`hardware/scorpion.c`, `scotp_cont`). El trabajo de la
  turbo allí es un ~12% mayor que en el Pentagon 1024 y el fotograma 70 784 × 2 ciclos: 49,0
  imágenes por segundo desde el puente 80 (157 ciclos tardíos en 20 000 fotogramas), el juego 49,8
  fotogramas por segundo.
- **ATM Turbo 2+** (el esquema v7.10): su memoria es de 16 bits de ancho (dos filas de 8 565RU7,
  `WE0`, `WE1`, sus datos retenidos en D40-D44), un ciclo cada 4 ciclos de 14 MHz (D15 desde `F1`),
  el reloj del procesador (`FZ`) del mismo registro. En turbo un acceso a la RAM (`RAMCS`, no un
  refresco) pone D69, que mantiene WAIT; la petición se toma en el límite del ciclo siguiente (D68
  con `R`), ese ciclo es del procesador (`DIS`), y `WRES` (`R` OR `DIS`) la borra; los refrescos van
  al vídeo. Así que solo espera el siguiente ciclo de su memoria, 0-1 ciclos o 1-2 (deciden los
  retardos de las puertas; una polaridad se tomó por lo que el circuito debe hacer). El fotograma
  es 69 888 × 2 ciclos. Medido sobre el núcleo del Pentagon con su fotograma y sus esperas
  (`PNMACHINE=ATMTP`, el jugador a toda velocidad desde el puente 80, 20 000 fotogramas): sin
  esperas 50,0 imágenes por segundo; 0-1 ciclos (0,34 por acceso, 8% de los ciclos) 29,7, el
  programa eligió al arrancar ciclos de 2; con el vídeo guardando además un ciclo de cada cuatro
  46,5; 1-2 ciclos (29%) ~24, la velocidad tomada por una clase más lenta y el juego demasiado rápido
  (69-73 de sus fotogramas por segundo). La medida de la velocidad no es estable con esperas de
  memoria: para más adelante. El ATM Turbo 2+ de Xpeccy+ no tiene esperas de turbo. El programa no
  enciende ningún turbo: lo hace el usuario antes de cargar.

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
  (negro): `PUSH BC` (BC = $FFFF mientras se dibuja la imagen); 0 (agua): `PUSH AF`; si no,
  `LD DE,nn` / `PUSH DE`. Luego `LD HL` con el código de la línea anterior (la siguiente línea de
  la pantalla) y `JP (IY)`. Como mucho 65 bytes.
- **El anillo**: banco 6, $C000-$EFFF; el código de cada línea tras el anterior (de nuevo desde el
  principio donde la más larga no cabría), su sitio en `ln_lo` / `ln_hi` según el número de
  línea. Una imagen necesita las 161 más nuevas; una línea nueva ocupa el sitio de una de hace
  ~256 líneas.
- **El color** (en color: `colour_on`, tecla C): un bloque de 8 líneas tiene una línea de
  atributos, calculada en su línea central (`at_make`: celdas de orilla verdes, celdas con agua
  cian, la carretera blanca) y convertida en código como una línea (`at_build`: `PUSH BC` verde,
  `PUSH AF` cian, `LD DE,nn` / `PUSH DE`), 32 sitios en $F500 del banco 6. Una imagen las ejecuta
  primero (`at_go`, `at_rows`: bloques propios); las 16 primeras líneas del río son negras.
- **Una imagen** (`pic_draw`): banco 6 encendido; su primer salto se fija cuando cambia el tipo de
  imagen (`at_kind`: en color las líneas de color, si no directamente el río); BC $FFFF, AF 0; las
  líneas 0-159 a través de un bloque (`pp_rows`, hechos al arrancar: `LD SP` con el final de la
  línea en la pantalla A, `LD IY` con el bloque siguiente, `JP (HL)`), el código de la línea la
  escribe y salta de vuelta. Luego `spr_draw`. Los bloques se hacen en $6B00 y se copian a $F000
  del banco 6, donde se ejecutan ($4000-$7FFF en el 128K está frenado).
- **Decoraciones** (`dk_gen`, al arrancar, en el banco 1): para cada anchura (3, 4, 5, 6, 8, 10
  bytes) y 4 desplazamientos (primer punto en 0, 4, 8, 12 de su palabra; un desplazamiento impar se
  toma como el par siguiente, 2 puntos más a la izquierda: `dk_find`) cada fila se guarda como
  palabras ya puestas sobre cada patrón de la orilla ($FF, 0, $DD, $77, $AA: el patrón AND la
  máscara, OR la imagen), 14 620 bytes. La decoración de una línea simple es entonces una copia
  LDI a `rl_buf` (`dk_putb`), otro patrón (el de la línea que parpadea, $55) se calcula de las
  filas $FF y 0. `dk_find` recuerda la fila de la última decoración (`dkc_*`): la fila de la línea
  siguiente es el bloque siguiente, encontrado por su sitio.
- **Líneas simples** (`cq_make`, `cq_body`): dos orillas o cuatro (una isla), las palabras de una
  decoración en un tramo de orilla (`cq_deco`, `dk_putb`; `cq_bank` las pone como
  `LD DE,nn` / `PUSH DE`, las palabras del tramo a ambos lados en su sitio, sin llamada), o sobre
  la palabra de un trozo de orilla (`dk_putbx`, `cq_bodyx`: esa palabra se sustituye en
  `cq_pieces` mientras se hace el código de la línea, `cq_fix` la devuelve; las orillas pares de
  una isla `cq_bankb`), y una isla estrecha cuyas dos orillas están en una palabra (`cq_bodyj`,
  `cq_join`: la palabra de ambas según `cr_masks`, que debe empezar al principio de una página). La
  página de los trozos según la fase de la línea (`cq_hi4`, según `rl_cache`).
- **Coste**: en una imagen lenta el código de las líneas ~38 700 ciclos y los bloques ~4 000; solo
  15 `PUSH` por línea serían ~26 400. Una línea nueva ~5 300 ciclos con su parte del juego en una
  imagen lenta (~4 100 de media): allí 4 líneas nuevas, casi siempre todas con decoración (sus
  palabras pasan por `rl_buf`: el banco de las decoraciones y el del anillo están ambos en $C000;
  cada una es un `LD DE,nn` / `PUSH DE` en el código), y de nuevo una línea de color.

## Sprites
- **Entradas** (`sprites.asm`): una por slot de objeto (`ds_obj`, desde `display`), una por
  jugador (`spr_players`: avión, su bala, tanque, misil del helicóptero, proyectil), llenadas solo
  en el fotograma de una imagen (`display`), en el orden del dibujo: primera línea, número de
  líneas, byte, desplazamiento (0-7), ancho e imagen.
- **Sus imágenes** (`shapes_make`, al arrancar): cada línea 1,5 veces más ancha y desplazada a la
  derecha 0-7 puntos, un byte más por línea. Simples: 12 puntos, según la paridad del primer reloj
  (2, 1, 2, 1… o 1, 2, 1, 2…), 3 bytes; dobles 4 bytes; cuádruples 7. Las líneas de los objetos
  por tamaño (sm_map1, sm_map2, sm_map4: línea r de las formas del cartucho a j) en el banco 7:
  168 líneas simples × 16 bloques × 3 bytes, 40 dobles × 8 × 4, 80 cuádruples × 8 × 7. Los
  fotogramas de los jugadores sin líneas vacías arriba y abajo (`pl_make`, `pl_trim`) en el banco
  3: 207 líneas × 16 × 3, el misil × 8 × 4. Los fotogramas del tanque con máscara (sus puntos y los
  vecinos) en el banco 4 (`tk_make`). La línea de la bala de 16 maneras en `bl_tab`, de 2 puntos
  de ancho con cualquier paridad.
- **Por imagen**: el depósito de combustible y el avión del jugador siempre con la imagen de los
  relojes pares (la más gruesa), el globo con una mixta (las cuerdas finas a ambos lados:
  `sp_seta`, `ds_obj`); las líneas del puente tramadas con $77 / $DD (`bd_make`), más oscuras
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
arrancar en el banco 3, `pn_widen`, cada punto por 2, 1, 2, 1…), uno impar desde la mitad de un
byte (`pn_wofont`: lo mismo desplazado 4 puntos al arrancar): cada línea suya la siguiente con `INC D`, el final del carácter en su sitio conocido
(`panel_put.asm`, `PN_CROSS`; los sitios de las líneas constantes): ~820 ciclos (~950 con la
dirección de la línea calculada, ~1 900 antes de los caracteres ensanchados).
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
- **El disco** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC), `RIVERRAS` (la prueba de velocidad,
  `tools/pndetect.py`: un fotograma contado en $8000, 35 ciclos por cuenta), `RIVERRAI.C` (la
  compilación de 128K: el programa, el banco 0 y el código del banco 4 comprimidos por
  `lz_pack.lua`), `RIVERRAT` (la turbo, comprimida igual) y con tu ROM `RIVERRAI.D`. El BASIC hace
  la prueba: una cuenta de 3 000 o más (7 MHz y más) carga `RIVERRAT`, si no `RIVERRAI.C`. `.scl`
  o `.trd`. En la cinta lo mismo: "Speed" (la prueba), la de 128K, luego la turbo (`-DTAPE
  -DBUILD_TURBO`), cargada encima a 7 MHz o más, si no saltada por la carga del cartucho de la de
  128K.
- **Descompresión** (`unpack.asm`): RIVERRAI.C se carga por debajo del final del programa; el
  descompresor se copia a $6000 y descomprime primero el banco 0, luego el programa sobre el
  archivo.
- **El cartucho** (`load_rom.asm`): mediante TR-DOS (#3D13): unidad A, luego B, lectura del
  catálogo, RIVERRAI.D (en mayúsculas o minúsculas) a $A000. Un error del disco (sin disco, sin
  formatear) vuelve sin la pregunta de TR-DOS (su salida al BASIC está interceptada). Sin el
  archivo, un mensaje, luego otra vez tras una tecla. La fuente del sistema que necesita se carga
  sobre tablas que solo se llenan cuando el río corre.
- **La cinta** (`tools/mktap.py`, compilada con `-DTAPE`): el cargador en BASIC (`CLEAR`,
  `LOAD "" CODE`, `RANDOMIZE USR`) y el programa empaquetado, como en el disco; el cartucho
  desde la cinta (`load_tap.asm`: LD-BYTES de la ROM, el bloque siguiente de 8192 bytes, una
  cabecera antes de él se salta). `tools/rom2tap.py` añade tu ROM a una cinta, `tools/rom2trd.py` Mientras el programa carga todo está negro (`BORDER 0`, `PAPER 0`, `INK 0`, `CLS`, `POKE 23624,0`: tampoco se ve el "Bytes:"); mientras espera el cartucho, un mensaje sobre azul ("Insert the cassette with the cartridge River_Raid.rom"), luego negro otra vez hasta la primera imagen (`PNTAPSHOT=prefijo` de `pncheck`: la pantalla cada 100 fotogramas).
  a un disco (TRD o SCL).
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
En color, en el Pentagon y el ZX Spectrum 128K de Xpeccy+ (`pncheck`: fotogramas de juego por
segundo de 50, imágenes por segundo de 25; el jugador inventado no puede estrellarse; el tiempo
del arranque también cuenta):

| prueba | Pentagon: juego | imágenes | ciclos de 3 | 128K: juego | imágenes | ciclos de 3 |
|---|---|---|---|---|---|---|
| el modo attract, 3 000 fotogramas | 47,5 | 24,8 | 24 de 1 482 | 47,3 | 24,9 | 17 de 1 488 |
| desde el puente 1, 9 000 fotogramas | 49,1 | 24,9 | 46 de 4 479 | 49,0 | 24,6 | 153 de 4 428 |
| desde el puente 5, 15 000 fotogramas | 49,4 | 24,7 | 157 de 7 427 | 49,3 | 24,1 | 557 de 7 235 |
| desde el puente 80, 30 000 fotogramas | 49,6 | 23,1 | 2 286 de 13 907 | 49,5 | 21,4 | 4 375 de 12 877 |
| `-stress` desde el puente 80, 30 000 fotogramas | 49,3 | 19,5 | 6 610 de 11 818 | 49,5 | 17,6 | 8 938 de 10 589 |

El juego mantiene la velocidad del Atari: lo que no cabe en 2 fotogramas va a ciclos de 3 (*El
ciclo*, arriba). Se pierden los fotogramas de los ciclos de 2 que no caben antes de pasar a
ciclos de 3. 24 recorridos de los puentes 1-20 (semillas 1-24, 18 500 fotogramas cada una), el
Pentagon: el juego 50,0 fotogramas por segundo (173 perdidos), 24,8 imágenes por segundo, 3 828
ciclos de 3 de 220 211, 30 imágenes con costura y 18 con un sprite que falta; el 128K: 49,9
(603 perdidos), 24,3, 13 240, 470 y 222. `tools/routes.sh` juega las semillas 1-27 desde el
puente 1: un cambio se mide sobre todas, no sobre un recorrido.

Un ciclo de 3 llega donde el río va a toda velocidad (4 líneas nuevas por ciclo), con
decoraciones y muchos objetos a la vez; su trabajo es ~158 700 ciclos (tres fotogramas de juego
y una imagen), un ciclo de media ~145 900 con la espera antes de la imagen. Por rutina
(`PNOVER`, `PNPROF`, el Pentagon, los mismos 24 recorridos):

| rutina | un ciclo de 3 | de media |
|---|---|---|
| el código de las líneas (el río) | 38 000 | 37 000 |
| `spr_draw` | 15 600 | 13 400 |
| `collide` | 8 300 | 3 700 |
| la espera antes de la imagen | 7 800 | 9 000 |
| `dh_pf` (los jugadores contra el río) | 6 800 | 4 500 |
| `cq_bodyp` | 5 000 | 2 200 |
| `display` | 4 400 | 3 700 |
| los bloques entre filas (`pp_rows`) | 4 000 | 4 000 |
| `move_objects` | 4 000 | 2 500 |
| `dh_lists` | 3 100 | 2 200 |
| `draw_line` | 2 600 | 1 100 |
| `ds_obj` | 2 500 | 2 000 |
| `sound_driver` | 2 200 | 1 500 |
| `scroll_objects` | 2 200 | 900 |
| `cq_make` | 2 200 | 800 |
| `rl_make` | 2 100 | 900 |

`test_ghost` de la compilación de prueba son ~340 ciclos por imagen que el juego no tiene. `PNCYC`
(fotogramas, trabajo y espera de cada vuelta) y `tools/cycles.py` comparan dos compilaciones vuelta
a vuelta en la misma partida.

[../CODE.es.md](../CODE.es.md)): la prueba del borde de un objeto guarda por slot el agua más
estrecha en sus líneas (`es_tab`: los dos huecos, su ancho), también mientras está cortado al
final del río, y se hace solo donde el juego la lee (`moveObjects`: un fotograma de cada dos del
objeto, despierto; también en el port de C++), el tanque en la carretera de la orilla guarda los
huecos de orilla en sus líneas y su resultado mientras está quieto (como su primera fila que
toca, así que también cortado al final del río), sin colisiones con explosiones (el juego no
reacciona a ninguna; también en el port de C++), las líneas del avión y del tanque contra el río
en un bucle corto propio, misiles y balas como un solo rectángulo, los objetos por encima de los
tres sprites se saltan sus pruebas de colisión (`.lmin`), las líneas de los sprites alternadas
(arriba), las líneas de color antes de las líneas del río; las filas de las decoraciones halladas
desde la anterior y puestas en las palabras de una línea simple (también sobre la palabra de una
pieza de orilla), las islas estrechas como líneas simples, los caracteres del panel desplazados
de antemano y la aguja quitada con los bytes de debajo.

Desde entonces: las filas de las decoraciones se guardan puestas sobre los patrones de la orilla y
se copian con LDI, la siguiente se encuentra por el sitio de la última, los tramos de orilla junto
a ellas sin llamada; las palabras del agua son `PUSH AF` (0); los números del panel se comparan
primero con lo que ya está en pantalla; el bucle de las líneas de color con DJNZ; los finales de
los sprites en `dh_lists` desenrollados.

## La compilación para el ZX Spectrum 48K (en marcha)
`BUILD_48K` (`cfg.inc`: `PN_48K`, `PN_ONE_SCREEN`, `PN_SPR_PLAIN`, `PN_DECO_PLAIN`; `make z48`,
`make tap48`): los sprites de la build turbo (sin desplazar, desplazados al dibujarlos) y la
única pantalla de la build de 128K, en 48K sin paginación: los bancos 5, 2 y 0 fijos, las macros
`BANK` vacías. En color como en el 128K (los atributos por bloques de 8 líneas: `colour48.asm`;
C en blanco y negro, el papel del río blanco), el sonido del AY como en el 128K.

- **Memoria.** La página $8000 guarda el programa (`render48.asm`, `panel_put.asm`,
  `spr_plain.asm`, el código tardío), los mapas de los objetos, la tabla IM 2, las imágenes de
  los sprites (`u1`, `u2`, `u4`, `ppl`, `pmis`, los fotogramas del tanque); el banco 0 el juego.
  Se fueron los datos guardados dos veces: las líneas impares del avión (siempre es par), las
  líneas del tanque (construidas en la pantalla para `tk_make`), el margen de los fotogramas del
  tanque (77 líneas), `sx_dot` (calculado desde `rl_dots`: `sx_get`), el hueco de alineación de
  la tabla IM 2. El sonido del AY (~1 000 bytes: su código ~530, `ay_fpal` 256, el código del
  ruido 168) volvió cuando el anillo necesitó 16 casillas menos (abajo): `ay_fpal` en las
  variables bajas, el código del ruido tras ellas ($5EC0, copiado allí por `start`; el sitio de
  la pila 128 bytes, 64 lo más visto: PNSPLOW, PNFREE), `ay_fntsc` (no se usa) hecha sobre las
  casillas de $5B00 antes de que existan. Libre después: 13 bytes y una casilla. Los trozos de
  la RAM del Atari nunca escritos en las ejecuciones largas (PNFREE: $60CC-$60FF, $64C6-$64FF,
  $6557-$65FF, $7040-$70FE) guardan 8 casillas, `rq` y sus variables; `start_attract` borra las
  páginas $6000, $6500 y $7000 (`clear_atari_vars`, la del panel) antes de `spans_clear`, así
  que nada de lo que esté allí puede hacer falta después (el código del ruido allí se perdía).
  El código de los colores (`colour48.asm`, con el de `main48.asm`) se copia al arrancar en los
  datos del cartucho que el juego nunca lee ($B500-$B7F3), su tabla `AK` en $B800.
- **La imagen.** Un anillo del código de las líneas, como en el 128K pero más corto (`cl_gen`,
  desde `rl_buf` tras `rl_draw` y `pd_put`): desde la derecha 15 `PUSH`, luego `JP (IY)`; $0000
  con `PUSH AF`, $FFFF con `PUSH BC` (AF, BC así mientras se dibuja la imagen), la primera otra
  palabra de la línea una vez en DE y `PUSH DE`, el resto por HL: `LD HL,nn` o `LD H,n` /
  `LD L,n` donde cambió un byte. Contado en 718 líneas en juego: 207,9 ciclos por línea contra
  225,5 en el código del 128K (`LD DE,nn` / `PUSH DE` y su `LD HL,nn` / `JP (IY)`); la ganancia
  es sobre todo el sitio. `cl_gen` ~165 ciclos por palabra (la palabra en B, C, las palabras de
  DE y HL en sus propios `CP`, los `JR` a sus cargas cambiados una vez cargadas: igual de rápido
  que con ellas en variables, 8 sitios más; un camino corto para una palabra igual a la anterior
  fue más lento: hay pocas). `cl_make` lo pone en el siguiente sitio del anillo (los trozos de
  `rv_regs`, unidades de 32 bytes: la página $8000 hasta los datos del cartucho, el `ov_exp4`
  liberado en $6600, la página de `pd_edge`, el final del banco 0, $5B00, los bits libres de la
  RAM del Atari), por `cl_tmp` donde al trozo le faltan `CL_MAX` (62) bytes; `cl_drop` convierte
  las líneas más viejas cuyo código se sobrescribió en `cl_black` (15 `PUSH BC`), y `CL_AGE`
  (240) las mantiene por debajo de 256. Las filas del río solo desde `RV_TOP` (16), las 16 de
  arriba negras; una línea convertida en código 16 líneas tarde (`RQ_LAG`), su color y su
  decoración guardados en `rq` (16 entradas de 8 bytes). `pic_draw` → `rv_draw` → `rv_rows`: su
  bucle en los otros registros (el código de las líneas no los usa): HL' el final de la fila en
  la pantalla, DE' su línea en `ln_lo`/`ln_hi`, B' las filas que faltan; cada fila el código de
  su línea con `JP (IX)`, SP desde HL', la vuelta con `JP (IY)` (AF' guarda $0000): 116 ciclos
  por paso de fila (131 con la pantalla en IX y la línea en el código del propio bucle); la INT
  (`int48.asm`) solo repone los 2 bytes de pantalla bajo SP. Las páginas desplazadas de las
  colisiones (`HT_LO`, `HT_HI`) son también las imágenes cuádruples de `spr_plain` (el puente):
  dadas una vez al anillo, dibujaban los puentes negros; no están en el anillo.
- **Los sprites** se dibujan de dos en dos filas justo después de las dos del río (`co_run` en
  main48.asm): cada sprite (`spr_one`) en su propia pila pequeña (`CO_STK`, `CO_SN` 3 a la vez,
  un cuarto espera a que se libere una), devolviendo el control antes de una fila par
  (`co_yield`, en los pasos de fila de `spr_plain.asm`; de nuevo con `co_resume`), así que el
  haz puede pillar como mucho dos de sus filas entre las del río y las suyas, nunca un trozo. Su
  orden es el del 128K (`rv_draw` los lista en `CO_LST`: los sitios de los objetos en el orden
  de `spr_tab`, la bala, el misil y el obús antes del primer objeto no por encima de ellos, el
  tanque tras el último no por debajo de él, el avión el último), y cada par de filas dibuja los
  encendidos en ese orden (`co_tab`, por sus sitios), los que empiezan ahí entre ellos, así que
  donde se solapan queda encima el mismo (las imágenes del 128K: 0 distintas). `co_sort` los
  pone en `co_sq` por los pares de sus primeras filas una vez por imagen (`co_scan`, que buscaba
  el siguiente en cada inicio: 2 600 ciclos por imagen, ahora 1 200). Fila a fila:
  15,0/12,3/11,2/9,4 imágenes por segundo (el arranque, los puentes 1, 20, 50), de dos en dos
  18,6/15,3/13,9/11,6, ahora 20,4/16,5/14,9/12,5; cada sprite tras las filas del río hasta su
  última (faltaba un trozo entero si el haz pasaba entre ellos: 3,9 filas por imagen en el
  puente 20) 25,0/22,1/19,9/17,1. Ahora falta ~1 fila por imagen durante un fotograma (1,9-2,3%
  de las filas de los sprites). En el puente 20 el trabajo de la lista ~14 000 ciclos por imagen
  (el siguiente en empezar 1 700, el recorrido 4 000, los inicios 2 600, los finales 900,
  `co_run` 3 500, `co_sort` 1 200), los cambios de pila ~3 700.
- **El haz.** La imagen empieza tras la parte de juego del fotograma (la espera de la build de
  128K, acortada por los sprites, `PIC_TOPW` (16 líneas) después), su primera línea ~16 700-35 700
  ciclos tras el INT; el haz lee la línea r en 14 340 + 224 r (la línea 16 en 17 924). Una línea
  debe escribirse después de que el haz la lea y antes de que la vuelva a leer: el final de la
  imagen como mucho ~119 600 ciclos tras el INT. Una imagen dura de media ~93 000-111 000 ciclos,
  hasta ~131 000 (el río ~80 000, los sprites el resto: ~2 400 cada uno, ~730 de ellos antes de la
  primera línea; el orden de `rv_draw` ~2 600), así que el haz alcanza las pesadas abajo, que se
  muestra un fotograma después (cortada): 39-59% de las imágenes en los primeros puentes, 98-99%
  desde los puentes 50-80, de media desde la línea ~130-141 (con el río desde la línea 0: 74-99%).
  Con las interrupciones apagadas en la imagen los INT dentro de ella se pierden: el juego ~35-43
  de sus fotogramas por segundo. El sonido (`ay_frame`, antes de la imagen) la hace empezar ~1 000
  ciclos después: ~7% más imágenes cortadas. Todo esto con los huecos de las líneas, antes del código de las líneas; con el código de las líneas el juego 49,1-49,6 de sus fotogramas por segundo, 25,7-27,1 imágenes (el arranque, los puentes 1 y 20).
- **Sin espera tras una imagen.** Los datos de una imagen (`spr_tab`, `rd_top`: una copia para
  dibujar, hecha por `display`; los fotogramas durante la imagen solo ejecutan `collide`) los
  hace el fotograma del juego tras ella (`PIC_NEED`): una sola copia, leída mientras se dibuja
  la imagen. Los fotogramas solo venían de las INT, así que cuando el fotograma de la última INT
  ya había pasado m48 esperaba a la siguiente (~6 000 ciclos por imagen). Ahora m48 ejecuta ese
  fotograma enseguida (ninguno pendiente, ninguno adelantado) y la INT siguiente no ejecuta
  ninguno (`ih_ahead`): el juego como mucho un fotograma por delante de sus INT, tantos
  fotogramas como INT (582 imágenes en 1 500 fotogramas en el puente 20, ahora 594). En las
  pasadas cortas el juego parece más lento (48,3 en 1 500 fotogramas): la inicialización del
  arranque, ~54 fotogramas, va con las interrupciones apagadas (PNMISS).
- **Mirado, no tomado** (puente 20, ciclos por imagen). Los fotogramas del juego ~50 000 (por
  tiempo: 49,6 por segundo sean cuantas sean las imágenes), repartidos: las colisiones ~15 000
  (el bucle por slots de `collide` ~5 800, `dh_lists`, `dh_pf`, `dh_sprites`, `dh_obj`), ninguna
  instrucción por encima de ~250; el puntero de la forma (`ds_rowp`) hecho solo donde se lee
  ahorró ~150 (y costó un sitio del anillo). Los colores (`ak_batch`, en cada bloque movido,
  entonces ~15 000): 4 800 con los trozos directos a `ak_wfill` por `JP (IY)` (6 100 con una
  llamada y saltos automodificados por trozo); los `PUSH` reducirían a la mitad solo los 330
  ciclos de las celdas de ~900 de una fila (el resto los 5 trozos), un código por bloque como en
  el 128K 1-2K bytes. Un cambio de sprite (~200 ciclos) guarda BC, HL, IX, IY: los cuatro vivos
  después, salvo IX en la bala. Ninguna línea hecha es toda tierra (las filas en `cl_black`: el
  relleno del río tras un choque y al arrancar). El margen del anillo (PNRING, 3 000
  fotogramas): la línea más vieja dibujada de hace 158 líneas, la más joven sobrescrita
  176/176/162 desde los puentes 1/20/50: 4 líneas de margen.
- **Comprobada contra las imágenes del 128K** (`check48`): la pasada del 128K escribe las 144
  filas de cada imagen (el color de cada punto tal como se ve: la tinta donde un punto está
  encendido, el papel donde está apagado, ninguno en una celda cuya tinta es su papel) y su
  fotograma (`PNPICROWS`), la pasada del 48K compara los mismos fotogramas (`PNPICCMP`;
  `PNPICALL`, `PNPICDIFF`, `PNPICAT`: los fotogramas distintos, sus imágenes); la de la compilación
  turbo también (`check-turbo`). Encontró el patrón del puente: el del 128K era el de la pantalla,
  el del 48K y la compilación turbo se movía con la imagen (2 puntos de diferencia en los puentes
  en un ciclo de color impar: ahora lo mueve `bd_make`), y la máscara del tanque: la del 128K
  acababa en sus 3 bytes, el punto a la izquierda del bit 7 sin borrar (ahora 4 bytes, el primero
  el byte a su izquierda). Ahora 0 fotogramas distintos.
- **Probado antes:** el río guardado en la pantalla y desplazado allí (las 8 líneas más nuevas en
  `rcl`, los fondos de los sprites guardados y repuestos): ~545 ciclos por línea leyendo y
  escribiendo la pantalla, ~10 imágenes por segundo, cortes a media pantalla; las líneas
  empaquetadas en el anillo (series de palabras de orilla y agua): hasta 3 278 bytes para 161
  líneas, sin sitio con el AY. Una imagen primero, a un tiempo fijo tras la INT: el corte ~10 líneas
  más abajo, pero un 5-8% menos de imágenes (la espera en vano).
  La imagen empezada 1 000 o 2 000 ciclos antes (`PIC_TOPW` menor): 2 911 o 2 684 cortadas de
  7 300 en vez de 3 286, pero 86 o 1 377 empezaron antes de que el haz pasara la línea 16 (la
  estimación de la espera falla hasta ~5 000). El avión justo después de sus líneas, como el
  tanque: igual de cortadas. Las líneas que ya están en la pantalla (una imagen frente a la
  anterior): solo el 12%.
- **Contado, no construido:** la casilla de la línea siguiente en los 2 bytes libres de la casilla
  en vez de buscarla: 506 ciclos por línea, no 502 (su puntero guardado y cargado por memoria); el
  bucle de líneas desenrollado por carácter (solo `INC IXH`, `INC IYH`): ~19 ciclos por línea,
  ~2 500 por imagen, pero ~500 bytes de código; la preparación de los sprites y el orden de
  `rv_draw` más cortos: ~1 000 por imagen. La tabla IM 2 en la ROM ($FF desde $386E, I $39, un JR
  en $FFFF): 257 bytes, pero no en las ROM de los clones.
- **La cinta** (la parte de 48K de `unpack.asm`): el BASIC carga el archivo en $6000; primero se
  desempaqueta el flujo del banco 0, luego `load_rom` carga el cartucho en $A000, luego el flujo del
  programa (bajo $8000 en el archivo, su propia salida nunca lo alcanza) se desempaqueta sobre el
  código 6502 del cartucho.

## Probado y descartado
- **Dos pantallas** (dibujar en B mientras se muestra A, cambio en el INT): así era antes el port.
  Desde el puente 5: 23,1 imágenes y 45,9 fotogramas de juego por segundo; una pantalla entonces:
  23,2 y 46,1. Eso era a 3,5 MHz; la
  compilación turbo tiene dos pantallas (arriba): a 7 MHz cuesta más el haz.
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
- **Las filas de las decoraciones como código** (`LD DE,nn` / `PUSH DE` hechos, copiados con LDI al
  código de la línea en vez de construirlos): del banco 1 al anillo del banco 6 no se puede copiar
  directamente, así que el anillo se movió a la página $8000 (abajo). Solo la anchura 10 (una
  montaña): la imagen más lenta de un recorrido en los puentes 1-10 con exceso 2 012 → 1 718; todas
  las anchuras (como datos solo las filas $FF y 0: 14 620 → 5 848 bytes): en el ruido. En las
  imágenes lentas la decoración suele tener anchura 3, 2 palabras por línea: su copia costaba
  poco.
- **Una decoración lista para cada uno de los 3 patrones de la orilla** (sus palabras o su
  código): 18 000 o 36 000 bytes en lugar de los 12 000 de máscaras y dibujos de ahora (en el
  banco 1 quedan ~4 300 libres).
- **La respuesta de `cq_deco` guardada para la línea siguiente**: ~230 ciclos por línea, y su
  clave (las palabras de la decoración y de las orillas) igual solo en el 44%: las orillas de la
  isla van en diagonal.
- **`ds_edge_test` probando primero el hueco donde estuvo el objeto la última vez**, el agua más
  estrecha de cada hueco calculada solo cuando hace falta: las líneas del hueco 1 se quedaban
  atrás, y el caso cortado al final del río (que cuenta con ellas) se perdía: más lento.
- **El anillo de líneas en la página $8000** (la fábrica de líneas, sus tablas y el código del color
  en el banco 6, el código del panel en el banco 3, `spr_draw` en los bancos 4, 3 y 7 en la misma
  dirección): los cambios de banco y el camino a las tablas del banco 0 cuestan 200-300 ciclos por
  línea nueva; en 27 recorridos de los puentes 1-10 33 imágenes lentas frente a 27, exceso total
  100 100 ciclos frente a 83 400. Deshecho.
- **La fila de una decoración directamente del banco 1** al código de la línea: la copia a
  `rl_buf` cuesta 32 ciclos por palabra; los cambios de banco y el cálculo del sitio por línea
  cuestan más.
- **La respuesta de `cq_make` para la línea siguiente**: en las imágenes más pesadas de los puentes
  1-10 ninguna de 71 líneas repitió los números de la anterior (las orillas van en diagonal).
- **Acelerar `cq_body`** (desenrollar los tramos, escribir el patrón y la página de los trozos en el
  código una vez por línea, tablas en vez de aritmética): en las imágenes lentas sus tramos tienen
  0-1 palabras (la decoración ocupa la orilla), y lo que gana una línea lo cuesta la preparación.
- **LDI en `cq_bank`** (el código de las palabras dispuesto de antemano): ~300-450 ciclos en la
  imagen más pesada, y la palabra de un trozo de orilla bajo una decoración mueve los límites de
  las palabras por línea.
- **Escribir los bytes de los sprites sobre los vacíos en vez de OR**: son el 77%, pero del todo
  sobre bytes vacíos solo hay 3,3 sprites de 8,3 en una imagen lenta: ~1 100 ciclos en el mejor
  caso, sin la comprobación.
- **Calcular los registros AY solo cuando cambia el POKEY**: cambia en el 96% de los fotogramas de
  las imágenes lentas.
- **Trabajo del primero de los dos fotogramas solo para la imagen**: no lo hay: las entradas de los
  sprites se hacen solo en el segundo, display del primer fotograma son solo colisiones, la línea
  de color se hace una vez por bloque.
- **Colisiones** (`display`, `dh_pf`, `dh_obj`, `dh_lists`: un cuarto de una imagen lenta) y
  **`ds_edge_test`**: código parejo, tiempo según el número de objetos y de sus líneas (+4 200 en
  una imagen: un objeto junto a la orilla, sus huecos más estrechos se recalculan con las líneas
  nuevas, luego cada línea según los números de la línea): nada que recortar.
- **No sacar las palabras que ya están en pantalla** (un segundo código por línea: las palabras
  distintas de la línea de 4 antes): el 67% de las palabras de una imagen lenta ya está en su sitio
  (13 700 ciclos en el mejor caso), pero un salto cuesta 27 ciclos
  (`LD HL,-n` / `ADD HL,SP` / `LD SP,HL`: el código de una línea no conoce su sitio), las líneas
  que tocan los sprites (la mitad) van enteras (quedan 5 100), y el segundo código, marcar las
  líneas de los sprites y la elección cuestan ~4 600-6 600: no queda nada, y para sus 4-7K no hay
  sitio.
- **Una imagen cada 3 fotogramas donde no llega, el juego no espera**: el juego se adelantaría a la
  imagen, y esta no lo alcanzaría.
