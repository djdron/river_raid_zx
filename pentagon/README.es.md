# River Raid para el Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | Español | [中文](README.zh.md) | [日本語](README.ja.md)

El port para el Pentagon 128: un Z80 a 3,5 MHz, 128K, un AY, TR-DOS. Sus propios archivos,
Makefile y compilación están en `src/pentagon/`. El juego en sí (su lógica, la visualización, el
generador del río, los caracteres del panel, el driver de sonido) es el código que comparte con
los ports para el ZX Spectrum Next y TS-Conf en `src/` ([la página principal](../README.es.md)),
mostrado a la manera del Pentagon: en la pantalla normal del Spectrum, en color (con los
atributos) o en blanco y negro. 50 Hz: el fotograma de la máquina.

Hay dos compilaciones: la de 128K (3,5 MHz: el Pentagon 128, el ZX Spectrum 128K y el +2) dibuja
su imagen en la única pantalla detrás del haz; la turbo (7 o 14 MHz: el Pentagon 1024 SL, el
Scorpion ZS 256 Turbo+, el ZX Evolution) dibuja en la pantalla no mostrada y la muestra desde la
siguiente INT, una imagen cada fotograma (abajo). Ambas están en el disco y en la cinta: una
prueba de velocidad al arrancar carga la que encaja. Enciende el turbo antes de cargar.

Un disco, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. El BASIC carga `RIVERRAS`, la prueba de
velocidad (un fotograma contado en $8000), y luego a 7 MHz o más `RIVERRAT` (la compilación
turbo), si no `RIVERRAI` (la de 128K). El programa encuentra solo tu cartucho: el archivo
`RIVERRAI.D` en la unidad A o B (abajo).

Una cinta, `river_raid.tap`, para el ZX Spectrum 128K y el +2 (Tape Loader en el menú 128) y las
máquinas turbo: primero la prueba de velocidad, luego la compilación de 128K, luego la turbo,
cargada encima a 7 MHz o más (la carga rápida de un emulador, o una placa que carga con su turbo
encendido); a 3,5 MHz la de 128K se salta el bloque de la turbo (en un 128K real unos 100 s más
de cinta). La compilación de 128K al arrancar reconoce la máquina por la longitud de su fotograma
y dibuja la imagen según su haz. El cartucho va en la cinta después del juego como un archivo
CODE (`tools/rom2tap.py` lo añade; `tools/rom2trd.py` lo pone en un disco).

Una tercera compilación, para el ZX Spectrum 48K, está en marcha: `river_raid48.tap`
(`make tap48`), en color (por los atributos; C en blanco y negro), con el sonido del AY donde lo
hay. `LOAD ""` la carga, y pide el cartucho en la cinta detrás de ella, como la del 128K. Sin
paginación y con una sola pantalla dibuja cada imagen de nuevo desde un anillo del código de las
líneas del río (cada línea convertida una vez en código que la escribe, más corto que el del
128K: las palabras más frecuentes en registros), tras el haz, de dos en dos filas, las dos filas
de cada sprite justo después de las del río (cada sprite en su propia pila pequeña), así que un
sprite nunca parpadea a trozos: el haz puede pillar como mucho dos de sus filas sin él
(alrededor de una fila por imagen, durante un fotograma). Las 16 filas de arriba del río quedan
negras (como en color en el 128K), cada línea se hace cuando llega a la fila 16. Una imagen dura
más que un fotograma, así que las filas de abajo a veces se muestran un fotograma tarde; el
juego mantiene casi la velocidad del Atari: 49,5-49,6 de sus fotogramas por segundo, 20,4, 16,5,
14,9 y 12,5 imágenes (el arranque, el jugador inventado desde los puentes 1, 20 y 50;
[NOTES.es.md](NOTES.es.md), *La compilación para el ZX Spectrum 48K*).

Cómo está hecho y qué se descubrió, con cifras: [NOTES.es.md](NOTES.es.md). El código fuente
rutina por rutina: [CODE.es.md](CODE.es.md). Cómo funciona el juego en todas las máquinas, para
todos: [docs/HOW_IT_WORKS.es.md](../docs/HOW_IT_WORKS.es.md).

- La imagen: los puntos son los mismos en color y en blanco y negro: la orilla unos pocos puntos
  (según su tono), el borde un punto sí y otro no, el agua vacía. En color (C cambia; el programa
  arranca en color) los atributos dan el papel: las celdas de orilla verdes, las que tienen agua
  cian, la carretera del puente blanca, la tinta negra; sin BRIGHT; las 16 primeras líneas del
  río quedan negras. El río mide 240 puntos de ancho (los 160 relojes de color del Atari 1,5 veces
  más anchos: un reloj 2 puntos, el siguiente 1) y 160 líneas de alto; debajo, 32 líneas de
  panel. Una imagen cada 2 fotogramas de juego, 25 por segundo, o cada 3 mientras 2 no bastan
  (16,7 por segundo): el juego mantiene la velocidad del Atari. La compilación turbo: una imagen
  cada fotograma, 50 por segundo (una tardía mostrada un fotograma después, la siguiente no
  dibujada).
- La compilación de 128K no tiene segunda pantalla: cada imagen se dibuja directamente en la
  pantalla mostrada detrás del haz (una línea solo después de que el haz la ha leído, y antes de
  que la lea un fotograma después), con las interrupciones apagadas: primero las líneas de color,
  luego las líneas del río, luego los sprites. Ni cortes ni parpadeo.
- La turbo tiene dos: la imagen va a la no mostrada (la pantalla B, banco 7, mientras se muestra
  A, luego A), en el mismo orden, la primera del ciclo, justo tras la INT, con las interrupciones
  apagadas, y se muestra desde la siguiente INT; sin esperar al haz. El
  panel se dibuja en A y se copia a B por los caracteres que cambiaron.
- El río: cada línea, una vez, cuando el juego la hace, se convierte en código que escribe sus 30
  bytes (`LD DE,nn` / `PUSH DE`, el negro `PUSH BC`); está en un anillo (en el banco 6; en la
  turbo en la página $8000, visible sea cual sea la pantalla en $C000). Una imagen son 160 de esos
  códigos, uno por línea de pantalla. Las líneas de color (una cada 8 líneas) son código del mismo
  tipo.
- Los objetos, el avión, su bala, el tanque y los misiles se ponen sobre el río con OR (los jets
  con XOR, el tanque con una máscara: visible sobre cualquier patrón). Sus imágenes se hacen
  ensanchadas al arrancar; la compilación de 128K las hace también desplazadas a la derecha 0-7
  puntos (bancos 7, 3 y 4) y las dibuja línea a línea, alternando de izquierda a derecha y de
  vuelta; la turbo las guarda sin desplazar junto a la pantalla B en el banco 7 y desplaza cada
  línea mientras la dibuja (en registros, leída con `POP`), nada más allá de los bordes de la
  pantalla. El depósito de combustible y el avión siempre en la versión más gruesa, el globo con
  cuerdas finas a ambos lados, la bala siempre de 2 puntos de ancho, el puente tramado (más oscuro
  que la carretera) en vez de negro. El patrón del puente se mueve con su imagen, igual en las tres compilaciones.
- Las decoraciones (casas, carreteras, montañas) están simplemente en la imagen de la línea del río.
- El panel: puntos, indicador de combustible y su aguja, vidas y puente, 3 líneas de caracteres,
  escritos cuando cambian. Sin el texto desplazable ni el logo arcoíris. Los caracteres del jugador se omiten mientras en el Atari parpadean (mientras el avión espera o el río se llena).
- El sonido: todo en el AY. Los tonos puros (señal de salida, motor, disparos, misiles) como en
  las otras máquinas; los ruidos del POKEY (el retumbar del motor, un choque, las explosiones, el
  estallido de un proyectil) con el ruido del AY a través de un tono grave, el misil del
  helicóptero zumba (tono y ruido). El mismo código toca el sonido de TS-Conf y del Next a 3,5 MHz.
- Controles: Q A O P, Espacio o M fuego, Enter START, G SELECT, H pausa, C color o blanco y
  negro, T el trabajo del fotograma en el borde (blanco el INT y la preparación, verde el panel,
  cian el sonido y los sprites sobre la imagen, rojo la visualización, amarillo la imagen, azul la
  lógica, magenta una línea del río, negro las esperas); joystick Kempston (puerto $1F).

Velocidad de la compilación de 128K en el Pentagon y el ZX Spectrum 128K de Xpeccy+, en color
(fotogramas de juego por segundo, de los 50 del Atari; imágenes por segundo, de 25; el tiempo del
arranque cuenta en las dos primeras filas; el jugador inventado no puede estrellarse):

| prueba | Pentagon: juego | imágenes | 128K: juego | imágenes |
|---|---|---|---|---|
| el modo de demostración, 3 000 fotogramas | 47,5 | 24,8 | 47,3 | 24,9 |
| a toda velocidad, disparando siempre, desde el arranque (`-stress`), 3 000 fotogramas | 47,4 | 24,7 | 47,1 | 24,1 |
| el jugador inventado desde el puente 1, 9 000 fotogramas | 49,1 | 24,8 | 49,0 | 24,6 |
| el jugador inventado desde el puente 5, 15 000 fotogramas | 49,4 | 24,7 | 49,3 | 23,9 |
| el jugador inventado desde el puente 80, 30 000 fotogramas | 49,6 | 23,1 | 49,5 | 21,1 |
| `-stress` desde el puente 80, 30 000 fotogramas | 49,3 | 19,5 | 49,5 | 17,6 |

Cuando el trabajo de una imagen no cabe en 2 fotogramas, los ciclos siguientes duran 3
fotogramas cada uno mientras el trabajo sigue pesado: el juego mantiene la velocidad del Atari, y
se dibujan menos imágenes. Sobre 24 recorridos de los puentes 1-20 (las semillas 1-24 del
jugador inventado, 18 500 fotogramas cada una): en el Pentagon 3 828 ciclos de 3 de 220 211, 173
fotogramas de juego perdidos en total; en el 128K 13 240 y 603. Del trabajo de un ciclo el código
de las líneas del río es un cuarto (~37 000 ciclos), el dibujo de los sprites ~13 400.

La compilación turbo (imágenes por segundo, de 50; el jugador inventado no puede estrellarse;
3 000 fotogramas cada una, el juego con el tiempo del arranque 49,1–49,5; desde el puente 80
20 000 fotogramas):

| prueba | Pentagon 1024 SL, 7 MHz | a 14 MHz | Scorpion ZS 256 Turbo+, 7 MHz |
|---|---|---|---|
| el modo de demostración | 50,0 | 50,0 | 50,0 |
| el jugador inventado desde el puente 1 | 50,0 | 50,0 | 50,0 |
| el jugador inventado desde el puente 20 | 50,0 | 50,0 | 50,0 |
| `-stress` desde el puente 20 | 50,0 | 50,0 | 50,0 |
| `-stress` desde el puente 50 | 50,0 | 50,0 | 48,1 |
| el jugador inventado desde el puente 80 | 50,0 | 50,0 | 49,0 |

En el Pentagon 1024 SL a 7 MHz ningún ciclo llega tarde: el trabajo de un fotograma es de media
~82 000–107 000 ciclos de 143 360, el más pesado de 60 000 fotogramas a toda velocidad desde el
puente 80 (hasta el puente 136) 139 700. El turbo del Scorpion espera en cada acceso a la RAM
mientras el haz está en la pantalla (su PLD: abajo), así que allí el trabajo es un ~12% mayor y
sus fotogramas más pesados no caben: 157 ciclos de 1 tardíos en 20 000 fotogramas desde el puente
80. La imagen de un ciclo tardío se muestra un fotograma después y el ciclo siguiente no dibuja
ninguna, así que el juego mantiene su velocidad: 49,8 fotogramas de juego por segundo desde el
puente 80, 48,9 con `-stress` desde el puente 50 (contado el tiempo del arranque; antes 44,6,
cuando la INT tardía llegaba durante el dibujo de los sprites y se perdía).

La build de 48K (en marcha) en el ZX Spectrum 48K de Xpeccy+, con sonido (el jugador inventado
no puede estrellarse desde los puentes 50 y 80; imágenes cortadas: las líneas de abajo mostradas
un fotograma después):

| ejecución | juego | imágenes | cortadas | desde la línea (de media) |
|---|---|---|---|---|
| el modo attract, 3 000 fotogramas | 42,8 | 16,0 | 39% | 141 |
| el jugador inventado desde el arranque, 9 000 fotogramas | 43,2 | 17,8 | 59% | 141 |
| `-stress` desde el arranque, 20 000 fotogramas | 43,3 | 17,7 | 48% | 140 |
| el jugador inventado desde el puente 80, 20 000 fotogramas | 35,0 | 14,8 | 99% | 130 |
| `-stress` desde el puente 50, 20 000 fotogramas | 35,1 | 12,9 | 98% | 130 |

Una imagen allí dura de media ~93 000-111 000 ciclos, hasta ~131 000 (las 144 líneas del río ~556
cada una, los sprites el resto), el fotograma 69 888: se dibuja con las interrupciones apagadas,
así que los INT dentro de ella se pierden y el juego es más lento que el del Atari. Con los
tiempos del Pentagon la misma build desde el puente 80: 15,2 imágenes por segundo, el juego 35,2.

La velocidad del procesador se mide al arrancar, otra vez en cada reinicio (un choque, una nueva
partida) y cuando los ciclos de 2 (a 14 MHz de 1) siguen llegando tarde: el turbo bajado o pasado
de 7 a 14 se ve en pocos fotogramas, el encendido desde 3,5 MHz en el siguiente choque. La
compilación turbo se queda en ciclos de 1: la imagen de uno tardío se muestra en la siguiente INT,
y 3 tardíos seguidos miden otra vez la velocidad.

«7 MHz» no es lo mismo en todas las máquinas: el Pentagon 1024 SL (como lo tiene Xpeccy+) va en
turbo sin esperas; el Scorpion ZS 256 Turbo+ (su PLD `turbo.jed`, 15.3) mantiene WAIT en un acceso
a la RAM hasta que el vídeo libera la memoria: un punto de cada cuatro en las líneas de la
pantalla, uno de cada dos en el borde; el ATM Turbo 2+ (según el esquema v7.10) espera al
siguiente ciclo de su memoria (cada 2 puntos), cuántos ciclos lo deciden los retardos de las
puertas (`PNMACHINE=ATMTP`, abajo); su fotograma es además el más corto, 69 888 ciclos a 3,5 MHz.
Los fotogramas: el Pentagon 71 680, el Scorpion Turbo+ 70 784 (316 líneas).

Memoria (la compilación de 128K): $4000 la pantalla A, las variables y la pila; $6000 la RAM del
Atari ($0000-$1FFF) con las tablas del port en sus huecos; $8000 el programa (banco 2; el código
que el arranque no necesita se copia sobre el del arranque al final de este, el dibujo de los
sprites en $A000, el cartucho en $A000-$BFFF, sus datos usados desde $B48D); en $C000 el juego
(banco 0), el código de las líneas del río y de color (banco 6), las imágenes de los sprites
(bancos 7 y 3), los fotogramas del tanque y el código copiado al arrancar (banco 4), las
decoraciones (banco 1). La turbo: la tabla IM 2 en $5B00; el anillo de las líneas del río en la
página $8000 ($8A77-$B3FF) junto al programa; el banco 7 la pantalla B, las imágenes de los
sprites y sus mapas, los fotogramas del tanque, el dibujo de los sprites, el código de color (los
bloques de sus líneas dos veces, un juego por pantalla); el
banco 4 el constructor de líneas, el banco 3 el código y los caracteres del panel, el banco 1 las
decoraciones.
La compilación de 48K: sin cambio de bancos (los bancos 5, 2, 0 en $4000, $8000, $C000); el programa
en la página $8000 y en el banco 0; las imágenes de las líneas del río en 172 casillas de 32 bytes
donde hay sitio (la página $8000 hasta los datos del cartucho en $B48D, sobre el código del
arranque; el final del banco 0; $5B00; $6F40 en la RAM del Atari); el código 6502 del cartucho en
$A000-$B48C sin usar, el programa encima.

Estos comandos se ejecutan en `src/pentagon/` (desde arriba: `make -C src/pentagon …`;
`make deps` en la raíz):

    make            build/river_raid.scl: el juego en una imagen de disco TR-DOS
                    (RUN "RIVERRAI"), ambas compilaciones y la prueba de velocidad, sin
                    cartucho; y la cinta de make tap
    make trd-rom    build/river_raid_rom.trd: lo mismo con tu ROM en el disco (RIVERRAI.D):
                    solo tuya, no la compartas
    make check      ejecuta la compilación de prueba en el Pentagon de Xpeccy+ y la compara con
                    el port C++ tras cada fotograma (FRAMES=... cuántos, 3000 por defecto), luego
                    arranca el disco con tu ROM (las ROM del Pentagon de Xpeccy+ y TR-DOS
                    5.04T), en el Pentagon y en el Pentagon 1024 SL a 7 MHz (la turbo)
    make tap        build/river_raid.tap: el juego en cinta (ZX Spectrum 128K, +2 y las
                    máquinas turbo), sin cartucho
    make tap-rom    build/river_raid_rom.tap: lo mismo con tu ROM: solo para ti
    make check128   la compilación de prueba en el ZX Spectrum 128K de Xpeccy+ contra el port
                    C++, luego la cinta con tu ROM reproducida allí (sus ROM de 128K), luego
                    cargada rápido a 7 MHz (la turbo)
    make turbo      solo la compilación turbo y su compilación de prueba (build/turbo/build)
    make check-turbo  su prueba en el Pentagon 1024 SL y el Scorpion ZS 256 Turbo+ de Xpeccy+ a 7 MHz
                    sus imágenes contra las del 128K en las mismas pasadas (el arranque, el puente 2)
    make tap48      build/river_raid48.tap: la compilación de 48K en cinta (LOAD ""), sin cartucho
    make tap48-rom  build/river_raid48_rom.tap: lo mismo con tu ROM: solo para ti
    make z48        la compilación de prueba de la de 48K (build/z48/build)
    make check48    su ejecución en el ZX Spectrum 48K de Xpeccy+ contra el port en C++, luego la
                    cinta de 48K con tu ROM reproducida allí (LOAD "" tecleado)
                    sus imágenes contra las del 128K en las mismas pasadas (el arranque, el puente 2)

El .scl también se compila en GitHub (el workflow `build`: su artefacto). El cartucho: pon
River_Raid.rom (8192 bytes) en el disco de la unidad A o B como el archivo `RIVERRAI.D` (nombre y
tipo en cualquier mayúscula; lo hace `make trd-rom`). Sin él: un mensaje ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), y tras una tecla se vuelven a mirar las
unidades. Hasta la primera imagen la pantalla está negra.

`build/tools/pncheck` también juega: `-bot N` (el jugador inventado), `-stress`, `-start N`;
PNBRIDGE=n (cada partida desde el puente n), PNGHOST=1 (el avión no puede estrellarse), NXGAME=n;
PNPROF, PNSLOW, PNOVER=file (adónde va el tiempo: `tools/slow.py`, `tools/over.py`; PNLONG=n: los
ciclos de más de n fotogramas, 1 para la turbo), PNCYC=file (fotogramas y trabajo de cada ciclo:
`tools/cycles.py` compara dos compilaciones ciclo a ciclo), PNBEAM=file (las escrituras de cada
imagen frente al haz: `tools/beam.py`), PNCOLOUR=n (color y blanco y negro alternados cada n
fotogramas), PNLINES=file, PNWAV/PNWAVCPP=file (el sonido del AY y del port C++, para
escucharlo), PNSPR (las entradas de los sprites al final). `pncheck -trd disk build frames
out.ppm` arranca un disco. `PNMACHINE=ZX128` lo ejecuta todo en el 128K; `pncheck -tap cinta
build fotogramas out.ppm` reproduce allí una cinta (PNTAPEFLASH=1: cargada al instante, el turbo
encendido desde el principio).

PNTURBO=2: el turbo encendido (el procesador el doble de rápido, el fotograma el mismo; 4: 14
MHz); PNTURBOAT=f:m: cambiado a m en el fotograma de juego f, la velocidad y los ciclos tal como
los ve el programa impresos cuando cambian. PNMACHINE=P1024 o SCORPTP: el Pentagon 1024 SL o el
Scorpion ZS 256 Turbo+ de Xpeccy+, su turbo el de la placa (puesto tras el reinicio);
PNMACHINE=ATMTP: el fotograma y las esperas del turbo del ATM Turbo 2+ sobre el núcleo del
Pentagon (PNATMWAIT=bv: b 0 o 1 esperas más por acceso, v 1: el vídeo guarda un ciclo de cada
cuatro en las líneas de la pantalla; n ninguna). Con la compilación turbo pncheck comprueba
también que cada escritura de un sprite está en su sitio y que el panel de la pantalla B es el de
A cuando se muestra.

El trabajo de cada fotograma: PNFRAMES=file (una línea por fotograma: el trabajo, los ciclos del
código de las líneas del río, imágenes, ciclos; PNCOUNT=nombre@banco,...: también las llamadas de
cada uno), PNHEAVY=n con PNFRAMEPROF=file (los ciclos en cada dirección en los fotogramas de n o
más aparte del resto; PNFRAMEFROM=n desde el fotograma n). Las pantallas: PNSHOT=prefijo (la
pantalla mostrada cada PNSHOTN fotogramas), PNSHOTHASH=file (su hash cada fotograma; PNHASH31=1:
sin la columna 31, bajo el negro), PNTAPSHOT=prefijo (mientras carga una cinta).

PNOVLO/PNOVHI (más imágenes en PNOVER), PNPHASE=1 (los ciclos de PNOVER también por parte del
ciclo), PNSPRB=1, PNSND=1, PNSKIP=1 (lo que dejar fuera trabajo podría ahorrar como mucho: los
bytes de los sprites sobre vacíos, el AY cuando POKEY está como antes, las palabras ya en
pantalla); `tools/routes.sh` (FRAMES=n) juega las semillas 1-27 del jugador inventado desde el
puente 1 y cuenta las imágenes lentas de todas.

La compilación de 48K: `PNMACHINE=ZX48` (el núcleo ZX Spectrum 48K de Xpeccy+: su disposición,
$4000-$7FFF con contención, sin cambio de bancos; `-tap` con él reproduce la cinta de 48K, tecleando
`LOAD ""`); pncheck comprueba la casilla de cada línea y cada línea de cada imagen contra su línea
por las franjas de la imagen, y el haz por líneas (las imágenes cortadas, la línea del corte).
PNSPAN=a,b (los ciclos desde la INT a la etiqueta a y de a a la etiqueta b), PNSPR=1 (el tiempo de
los sprites por tipo, su preparación y sus líneas), PNSHOTTANK=1 (PNSHOT solo donde el tanque toca
un objeto), PNBMDBG=1 (los tiempos de la primera línea cortada), PNWATCH=hex (los cambios de un byte
y el PC), PNROWS=1 (las líneas erróneas y los sprites encima), PNDUMP=file (los 64K al final). PNSTART=1 (el comienzo de la primera línea del río tras el INT, por miles). Cualquier build:
PNFREE=a-b,c-d (hex; esos bytes llenos de ruido en el fotograma 30, al final los tramos nunca
escritos: memoria que el juego no usa, si la ejecución sigue siendo la misma), PNSPLOW=1 (el
punto más bajo de la pila por encima de $5C00), PNBORDER=file (T encendido, cada cambio de color
del borde y cada INT, por ciclo).
