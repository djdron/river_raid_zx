# River Raid para el Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | Español | [中文](README.zh.md) | [日本語](README.ja.md)

El port para el Pentagon 128: un Z80 a 3,5 MHz, 128K, un AY, TR-DOS. Sus propios archivos,
Makefile y compilación están en `src/pentagon/`. El juego en sí (su lógica, la visualización, el
generador del río, los caracteres del panel, el driver de sonido) es el código que comparte con
los ports para el ZX Spectrum Next y TS-Conf en `src/` ([la página principal](../README.es.md)),
mostrado a la manera del Pentagon: en blanco y negro, en la pantalla normal del Spectrum. 50 Hz: el
fotograma de la máquina.

Un disco, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. El programa encuentra solo tu cartucho: el
archivo `RIVERRAI.D` en la unidad A o B (abajo).

Cómo está hecho y qué se averiguó, con cifras: [NOTES.es.md](NOTES.es.md). El código fuente rutina
a rutina: [CODE.es.md](CODE.es.md). Cómo funciona el juego en todas las máquinas, para todos:
[docs/HOW_IT_WORKS.es.md](../docs/HOW_IT_WORKS.es.md).

- La imagen: una pantalla (A), en blanco y negro: la orilla negra, el borde un punto sí y otro no,
  el agua blanca. El río mide 240 puntos de ancho (los 160 ciclos de color del Atari 1,5 veces más
  anchos: un ciclo 2 puntos, luego 1) y 160 líneas de alto; debajo, las 32 líneas del panel. Una
  imagen cada 2 fotogramas del juego: 25 por segundo.
- Sin segunda pantalla: cada imagen se dibuja en la pantalla que se ve, detrás del haz (una línea
  solo después de que el haz la ha leído, y terminada antes de que la vuelva a leer un fotograma
  después), con las interrupciones apagadas. Sin cortes ni parpadeo.
- El río: cada línea se convierte una vez, cuando el juego la hace, en código que empuja sus 30
  bytes (`LD DE,nn` / `PUSH DE`, el negro con `PUSH BC`), guardado en un anillo en el banco 3. Una
  imagen ejecuta el código de 160 líneas, uno por línea de pantalla.
- Los objetos, el avión, su bala, el tanque y los misiles van sobre el río por OR (los reactores y
  el tanque por XOR: blancos sobre la orilla negra). Sus imágenes se hacen al arrancar, ya
  ensanchadas y desplazadas a la derecha 0-7 puntos (bancos 7 y 6), y se dibujan de arriba abajo
  por sus líneas.
- Las decoraciones (casas, carreteras, montañas) están en la propia imagen de la línea del río.
- El panel: la puntuación, el indicador de combustible y su aguja, las vidas y el puente, 3 filas
  de caracteres, escritas cuando cambian. Sin texto desplazable ni logotipo arcoíris.
- El sonido: los tonos puros en el AY (el pitido del arranque, el motor, los disparos, los
  misiles: un chip, tres canales). Los ruidos (las explosiones, el murmullo del río) no están.
- Los controles: Q A O P, Espacio o M para disparar, Intro START, G SELECT, H pausa, T el trabajo
  del fotograma en el borde; un joystick Kempston (puerto $1F).

Velocidad, en el Pentagon de Xpeccy+ (fotogramas del juego por segundo, de los 50 del Atari;
imágenes por segundo, de 25):

| prueba | juego | imágenes |
|---|---|---|
| el modo attract, 3 000 fotogramas | 48,7 | 25,0 |
| el jugador inventado, desde el principio | 48,3 | 24,8 |
| a toda velocidad, disparando siempre, desde el principio (`-stress`) | 47,8 | 24,6 |
| el jugador inventado desde el puente 5, sin poder estrellarse, 15 000 fotogramas | 44,9 | 22,6 |
| el jugador inventado desde el puente 80, 15 000 fotogramas | 44,5 | 22,4 |
| `-stress` desde el puente 80, 15 000 fotogramas | 43,6 | 21,9 |
| el jugador inventado desde el puente 80, sin poder estrellarse, 30 000 fotogramas (hasta el puente 106) | 36,8 | 18,4 |
| `-stress` desde el puente 80, sin poder estrellarse, 30 000 fotogramas (hasta el puente 125) | 33,7 | 16,9 |

Cuando el trabajo de una imagen pasa de 2 fotogramas, toma 3, y el juego va así de más lento. Desde el puente 80 el jugador inventado se estrella a menudo (unas 45 veces en 15 000 fotogramas), y las imágenes de un reinicio son ligeras; sin estrellarse, con todas las ranuras llenas, son las dos últimas filas.

Memoria: $4000 la pantalla A, las variables y la pila; $6000 la RAM del Atari (su $0000-$1FFF) con
las tablas del port en sus huecos; $8000 el programa (banco 2; el dibujo de los sprites en $9E00,
el cartucho en $A000, sus datos usados desde $B48D); en $C000 el juego (banco 0), el código de las
líneas del río (banco 3), las imágenes de los sprites (bancos 7 y 6). Los bancos 1 y 4 están
libres.

Estos comandos se ejecutan en `src/pentagon/` (desde la raíz: `make -C src/pentagon …`; `make deps`
en la raíz):

    make            build/river_raid.scl: el juego en una imagen de disco TR-DOS
                    (RUN "RIVERRAI"), sin cartucho
    make trd-rom    build/river_raid_rom.trd: lo mismo con tu ROM (RIVERRAI.D): solo tuyo,
                    guárdalo para ti
    make check      ejecuta la compilación de prueba en el Pentagon de Xpeccy+ y la compara con el
                    port a C++ tras cada fotograma (FRAMES=... cuántos, 3000 por defecto), luego
                    arranca el disco con tu ROM (las ROM del Pentagon de Xpeccy+ y TR-DOS 5.04T)

El .scl también se compila en GitHub (el workflow `build`: su artefacto). El cartucho: pon
River_Raid.rom (8192 bytes) en el disco de la unidad A o B como el archivo `RIVERRAI.D` (nombre y
tipo en mayúsculas o minúsculas; lo hace `make trd-rom`). Sin él: un mensaje ("Put the cartridge
file River_Raid.rom onto disk A or B as RIVERRAI.D"), y tras una tecla se vuelven a mirar las
unidades. Hasta la primera imagen la pantalla es negra.

`build/tools/pncheck` también juega: `-bot N` (el jugador inventado), `-stress`, `-start N`;
PNBRIDGE=n (cada partida desde el puente n), PNGHOST=1 (el avión no puede estrellarse), NXGAME=n;
PNPROF, PNSLOW, PNOVER=archivo (adónde va el tiempo: `tools/slow.py`, `tools/over.py`),
PNBEAM=archivo (las escrituras de cada imagen frente al haz: `tools/beam.py`), PNLINES=archivo,
PNWAV/PNWAVCPP=archivo (los tonos del AY y del port a C++, para escuchar). `pncheck -trd disco
build fotogramas out.ppm` arranca un disco.
