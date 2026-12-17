# River Raid para el Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | Español | [中文](README.zh.md) | [日本語](README.ja.md)

El port para el Pentagon 128: un Z80 a 3,5 MHz, 128K, un AY, TR-DOS. Sus propios archivos,
Makefile y compilación están en `src/pentagon/`. El juego en sí (su lógica, la visualización, el
generador del río, los caracteres del panel, el driver de sonido) es el código que comparte con
los ports para el ZX Spectrum Next y TS-Conf en `src/` ([la página principal](../README.es.md)),
mostrado a la manera del Pentagon: en la pantalla normal del Spectrum, en color (con los
atributos) o en blanco y negro. 50 Hz: el fotograma de la máquina.

Un disco, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. El programa encuentra solo tu cartucho:
el archivo `RIVERRAI.D` en la unidad A o B (abajo).

Una cinta, `river_raid.tap`, para el ZX Spectrum 128K y el +2 (Tape Loader en el menú 128): el
mismo programa, que al arrancar reconoce la máquina por la longitud de su fotograma y dibuja la
imagen según su haz. El cartucho va en la cinta después del juego como un archivo CODE
(`tools/rom2tap.py` lo añade; `tools/rom2trd.py` lo pone en un disco).

Cómo está hecho y qué se descubrió, con cifras: [NOTES.es.md](NOTES.es.md). El código fuente
rutina por rutina: [CODE.es.md](CODE.es.md). Cómo funciona el juego en todas las máquinas, para
todos: [docs/HOW_IT_WORKS.es.md](../docs/HOW_IT_WORKS.es.md).

- La imagen: una pantalla (A). Los puntos son los mismos en color y en blanco y negro: la orilla
  unos pocos puntos (según su tono), el borde un punto sí y otro no, el agua vacía. En color (C
  cambia; el programa arranca en color) los atributos dan el papel: las celdas de orilla verdes,
  las que tienen agua cian, la carretera del puente blanca, la tinta negra; sin BRIGHT; las 16
  primeras líneas del río quedan negras. El río mide 240 puntos de ancho (los 160 relojes de color
  del Atari 1,5 veces más anchos: un reloj 2 puntos, el siguiente 1) y 160 líneas de alto; debajo,
  32 líneas de panel. Una imagen cada 2 fotogramas de juego, 25 por segundo, o cada 3 mientras 2 no
  bastan (16,7 por segundo): el juego mantiene la velocidad del Atari.
  Por encima de 3,5 MHz (el turbo de 7 MHz del Pentagon 1024, los 14 del ZX Evolution) una imagen cada fotograma, 50 por
  segundo, y cada 2 mientras 1 no basta.
- Sin segunda pantalla: cada imagen se dibuja directamente en la pantalla mostrada detrás del haz
  (una línea solo después de que el haz la ha leído, y antes de que la lea un fotograma después),
  con las interrupciones apagadas: primero las líneas de color, luego las líneas del río, luego
  los sprites. Ni cortes ni parpadeo.
- El río: cada línea, una vez, cuando el juego la hace, se convierte en código que escribe sus 30
  bytes (`LD DE,nn` / `PUSH DE`, el negro `PUSH BC`); está en un anillo en el banco 6. Una imagen
  son 160 de esos códigos, uno por línea de pantalla. Las líneas de color (una cada 8 líneas) son
  código del mismo tipo.
- Los objetos, el avión, su bala, el tanque y los misiles se ponen sobre el río con OR (los jets
  con XOR, el tanque con una máscara: visible sobre cualquier patrón). Sus imágenes se hacen al
  arrancar, ya ensanchadas y desplazadas a la derecha 0-7 puntos (bancos 7, 3 y 4), y se dibujan
  línea a línea, alternando de izquierda a derecha y de vuelta. El depósito de combustible y el
  avión siempre en la versión más gruesa, el globo con cuerdas finas a ambos lados, la bala
  siempre de 2 puntos de ancho, el puente tramado (más oscuro que la carretera) en vez de negro.
- Las decoraciones (casas, carreteras, montañas) están simplemente en la imagen de la línea del río.
- El panel: puntos, indicador de combustible y su aguja, vidas y puente, 3 líneas de caracteres,
  escritos cuando cambian. Sin el texto desplazable ni el logo arcoíris.
- El sonido: todo en el AY. Los tonos puros (señal de salida, motor, disparos, misiles) como en
  las otras máquinas; los ruidos del POKEY (el retumbar del motor, un choque, las explosiones, el
  estallido de un proyectil) con el ruido del AY a través de un tono grave, el misil del
  helicóptero zumba (tono y ruido). El mismo código toca el sonido de TS-Conf y del Next a 3,5 MHz.
- Controles: Q A O P, Espacio o M fuego, Enter START, G SELECT, H pausa, C color o blanco y
  negro, T el trabajo del fotograma en el borde; joystick Kempston (puerto $1F).

Velocidad en el Pentagon y el ZX Spectrum 128K de Xpeccy+, en color (fotogramas de juego por
segundo, de los 50 del Atari; imágenes por segundo, de 25; el tiempo del arranque cuenta en las
dos primeras filas; el jugador inventado no puede estrellarse):

| prueba | Pentagon: juego | imágenes | 128K: juego | imágenes |
|---|---|---|---|---|
| el modo attract, 3 000 fotogramas | 47,5 | 24,8 | 47,3 | 24,9 |
| a toda velocidad, disparando siempre, desde el arranque (`-stress`), 3 000 fotogramas | 47,5 | 24,7 | 47,3 | 24,7 |
| el jugador inventado desde el puente 1, 9 000 fotogramas | 49,1 | 24,9 | 49,0 | 24,6 |
| el jugador inventado desde el puente 5, 15 000 fotogramas | 49,4 | 24,7 | 49,3 | 24,1 |
| el jugador inventado desde el puente 80, 30 000 fotogramas | 49,6 | 23,1 | 49,5 | 21,4 |
| `-stress` desde el puente 80, 30 000 fotogramas | 49,3 | 19,5 | 49,5 | 17,6 |

Cuando el trabajo de una imagen no cabe en 2 fotogramas, los ciclos siguientes toman 3 cada uno
mientras el trabajo sigue siendo pesado: el juego mantiene la velocidad del Atari y se dibujan
menos imágenes. En 24 recorridos de los puentes 1-20 (las semillas 1-24 del jugador inventado,
18 500 fotogramas cada una): en el Pentagon 3 828 ciclos de 3 de 220 211, 173 fotogramas de juego
perdidos en total; en el 128K 13 240 y 603. Del trabajo de un ciclo el código de las líneas del
río es una cuarta parte (~37 000 ciclos), dibujar los sprites ~13 400.

A 7 MHz (el Pentagon de Xpeccy+ con el turbo encendido, `PNTURBO=2`), 3 000 fotogramas cada
prueba, imágenes por segundo de 50: el modo attract 50,0; el jugador inventado desde el puente 1
49,8, desde el puente 20 49,3; `-stress` desde el puente 20 49,2, desde el puente 50 47,8; el
juego en todas 48,6 (contado el tiempo del arranque). A 14 MHz (`PNTURBO=4`) 50,0 en todas
ellas, también `-stress` desde el puente 50 (con el jugador inventado 49,8-49,9: un fotograma en
cada reinicio para medir la velocidad); el juego 49,1-49,3. Cada imagen detrás del haz, también
en el 128K. La velocidad del procesador se mide en el arranque, otra vez una vez en cada
reinicio (un choque, una partida nueva), cuando los ciclos de 2 (a 14 MHz de 1) siguen llegando
tarde, y a 7 MHz cuando un ciclo de 1 dura más que su fotograma: el turbo bajado o pasado de 7 a
14 se ve en pocos fotogramas, el encendido desde 3,5 MHz en el próximo choque. En el Scorpion ZS
256 Turbo+ de Xpeccy+ a 7 MHz (`PNMACHINE=SCORPTP`) 49,4-50,0 en todas ellas.

Memoria: $4000 la pantalla A, las variables y la pila; $6000 la RAM del Atari ($0000-$1FFF) con
las tablas del port en sus huecos; $8000 el programa (banco 2; el código que el arranque no
necesita se copia al final del arranque sobre el código del arranque, el dibujo de los sprites en
$A000, el cartucho en $A000-$BFFF, sus datos usados desde $B48D); en $C000 el juego (banco 0), el
código de las líneas del río y de color (banco 6), las imágenes de los sprites (bancos 7 y 3), los
fotogramas del tanque y el código copiado al arrancar (banco 4), las decoraciones (banco 1).

Estos comandos se ejecutan en `src/pentagon/` (desde arriba: `make -C src/pentagon …`; `make
deps` en la raíz):

    make            build/river_raid.scl: el juego en una imagen de disco TR-DOS
                    (RUN "RIVERRAI"), sin el cartucho
    make trd-rom    build/river_raid_rom.trd: lo mismo con tu ROM en el disco (RIVERRAI.D):
                    solo tuya, no la distribuyas
    make check      ejecuta la build de prueba en el Pentagon en Xpeccy+ y la compara con el
                    port en C++ después de cada fotograma (FRAMES=... cuántos, por defecto
                    3000), luego arranca el disco con tu ROM (ROM del Pentagon de Xpeccy+ y
                    TR-DOS 5.04T)
    make tap        build/river_raid.tap: el juego en cinta (ZX Spectrum 128K, +2), sin
                    cartucho
    make tap-rom    build/river_raid_rom.tap: lo mismo con tu ROM: solo para ti
    make check128   la compilación de prueba en el ZX Spectrum 128K de Xpeccy+ contra el port
                    en C++, luego la cinta con tu ROM reproducida allí (sus ROM 128K)

El .scl se compila también en GitHub (workflow `build`: su artefacto). El cartucho: pon
River_Raid.rom (8192 bytes) en el disco de la unidad A o B como archivo `RIVERRAI.D` (nombre y
tipo en mayúsculas o minúsculas; lo hace `make trd-rom`). Sin él, un mensaje ("Put the cartridge
file River_Raid.rom onto disk A or B as RIVERRAI.D"), y tras una tecla se vuelven a buscar las
unidades. Hasta la primera imagen la pantalla está negra.

`build/tools/pncheck` también juega: `-bot N` (el jugador inventado), `-stress`, `-start N`;
PNBRIDGE=n (cada partida desde el puente n), PNGHOST=1 (el avión no se estrella), NXGAME=n; PNPROF,
PNSLOW, PNOVER=file (adónde va el tiempo: `tools/slow.py`, `tools/over.py`), PNCYC=file (fotogramas
y trabajo de cada ciclo: `tools/cycles.py` compara dos builds ciclo a ciclo), PNBEAM=file (las
escrituras de cada imagen respecto al haz: `tools/beam.py`), PNCOLOUR=n (color y blanco y negro
alternados cada n fotogramas), PNLINES=file, PNWAV/PNWAVCPP=file (el sonido del AY y del port en
C++, para escucharlo), PNSPR (las entradas de los sprites al final). `pncheck -trd disk build
frames out.ppm` arranca un disco. `PNMACHINE=ZX128` lo ejecuta todo en el 128K; `pncheck -tap cinta
build fotogramas out.ppm` reproduce allí una cinta.

PNTURBO=2: el turbo encendido (el procesador el doble de rápido, el fotograma el mismo);
PNTURBOAT=f:m: cambiado a m en el fotograma de juego f, la velocidad y los ciclos tal como los
ve el programa impresos cuando cambian. PNMACHINE=P1024 o SCORPTP: el Pentagon 1024 SL o el
Scorpion ZS 256 Turbo+ de Xpeccy+, el turbo el de la placa (puesto tras el reinicio).

PNOVLO/PNOVHI (más imágenes en PNOVER), PNPHASE=1 (los ciclos de PNOVER también por partes de la
vuelta), PNSPRB=1, PNSND=1, PNSKIP=1 (cuánto daría como mucho saltarse trabajo: bytes de los
sprites sobre los vacíos, AY con el POKEY sin cambios, palabras que ya están en pantalla);
`tools/routes.sh` (FRAMES=n) juega las semillas 1-27 del jugador inventado desde el puente 1 y
cuenta las imágenes lentas en todas.
