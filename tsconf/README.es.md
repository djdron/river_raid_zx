# River Raid para TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | Español | [中文](README.zh.md) | [日本語](README.ja.md)

El port a TS-Conf (ZX Evolution / Pentevo): sus propios archivos, Makefile y compilación
en `src/tsconf/`, el juego en sí (la lógica, la visualización, el generador del río, los
caracteres del panel, el driver de sonido) el código que comparte con el port para ZX Spectrum
Next en `src/` ([next/README.es.md](../next/README.es.md); ambos: [la página principal](../README.es.md)), mostrado a la
manera de TS-Conf. Solo 50 Hz (PAL): el fotograma de la placa.

Un solo programa, `river_raid.spg`, para Wild Commander (SPG 1.0). Los tonos puros en los AY del
TurboSound; los ruidos en una General Sound (la tarjeta original o una NeoGS), si el arranque
encuentra una: 14, 7 o 3,5 MHz (CAPS + 3). Sin ella, los ruidos en el Covox (puerto $FB), las
muestras las hace la CPU principal: 14 o 7 MHz (a 3,5 todo el sonido en el primer AY, como en el Pentagon).

Cómo funciona en las dos máquinas, para todos: [docs/HOW_IT_WORKS.es.md](../docs/HOW_IT_WORKS.es.md).

Cómo está hecho en esta placa y qué se descubrió, con cifras: [NOTES.es.md](NOTES.es.md).

El código fuente rutina a rutina, qué cambió en el código compartido con el Next y una tabla de en qué se diferencian las dos máquinas: [CODE.es.md](CODE.es.md).

- El río: el modo de 16 colores, 320x240, una línea de imagen de 256 bytes (160 al principio),
  512 líneas en anillo desplazadas por el hardware (GYOFFS); una línea nueva del río se escribe
  directamente en su fila (`render.asm`), sin copias.
- El color de la orilla por línea: una paleta (PALSEL 0) guarda los colores de la orilla, los
  dos verdes y los de la carretera del puente (entradas 1 y 9-15, puestas una vez al arrancar),
  con 2 y 3 el borde y el agua; los puntos de orilla de cada línea nueva se dibujan en la
  entrada de su color (`line_bank`, calculado solo en un puente; por línea no se conmuta nada), así el color va
  con la línea: ninguna INT por cambio, nada que poner mientras se muestra la imagen.
- Los objetos, el avión, su bala, el tanque, los misiles y las decoraciones (casas, carreteras,
  montañas en las orillas): sprites (`sprites.asm`), cada uno con su propia entrada del SFILE,
  escrita cada fotograma y copiada por el DMA; sus imágenes hechas al arrancar desde las formas
  del cartucho, cada objeto con 16, 32 y 64 puntos de ancho (los sprites no tienen escala),
  cada decoración como dos sprites (64 puntos y el resto).
- El panel y la línea que se desplaza (`panel_ts.asm`): las filas 184-239 son la capa de tiles
  1, como el tilemap del Next: cada carácter dos tiles, dibujados una vez al arrancar (la
  primera fila y la línea que se desplaza también como tiles dibujados 4 y 1 puntos más abajo,
  así que el desplazamiento Y de la capa nunca cambia); el juego solo escribe el mapa, los bits
  de color como la paleta de los tiles. La línea que se desplaza es un anillo de 32 caracteres
  a lo largo de los 512 puntos del mapa, mostrado desde T1XOFFS, que la INT del fotograma pone
  en su fila; la capa de tiles 0 el gris bajo los caracteres (allí tapa los sprites del río);
  la aguja y el logo sprites encima. Los caracteres del jugador parpadean mientras el avión espera o el río se llena, como en el Atari (sus colores se ponen en cada fotograma).
- La capa de tiles 0 también es el negro por encima del río.
- Los controles: Q A O P, Espacio o M para disparar, Enter START, G SELECT, H pausa, T el trabajo del fotograma en el borde (un color por parte, como en la Next), CAPS + 3 la velocidad de la CPU: 14, 7, 3,5 MHz por turno (en el Covox a 3,5 todo el sonido en el primer AY); Kempston. C los colores NTSC o PAL, V el modelo de color Altirra o atari800 (como en el port en C++; al arrancar PAL y Altirra).
- El sonido: los tonos puros en los dos AY del TurboSound, como en el Next (`sound_ay.asm`; el
  código AY compartido con el Next, `src/ay_tones.asm`); el resto (ruido, explosiones, el misil) en
  una General Sound (la tarjeta original o una NeoGS), si la hay: el propio Z80 de la tarjeta lo
  reproduce como lo hace el DAC del Next (`src/tsconf/gs/`, el `pokey_frame` del Next y sus pulsos,
  los bits del contador de 17 bits los hace la tarjeta a partir de su recurrencia), en mono (las
  mismas muestras a los cuatro canales: 1 y 2 a la izquierda, 3 y 4 a la derecha), a 15 820
  muestras por segundo (su INT, 37 500 por segundo, toma 108 de 256). El arranque pone el programa
  en la tarjeta mediante su firmware (`gs_load.asm`; ejecutado de nuevo, encuentra el programa
  todavía allí); luego el apply envía los registros del POKEY una vez por fotograma
  (`sound_gs.asm`) y la tarjeta hace las muestras de ese fotograma, 2 fotogramas por delante de su
  INT; justo después del apply los AY reciben los tonos del fotograma. Sin tarjeta: el Covox
  (abajo); una tarjeta que deja de responder: sin sonido. En Xpeccy: encender la General Sound.
- Sin General Sound (`covox_init` al arrancar): la CPU principal ejecuta el código de la tarjeta
  (`src/pokey_ring.asm`, el mismo que el programa de la tarjeta) justo después del apply hacia un
  anillo en $F800, 2 fotogramas por delante, los tonos en los AY como con la tarjeta; la INT de
  línea de la placa, en cada línea (320 por fotograma), saca la muestra siguiente al puerto $FB: 15
  812 por segundo. La INT ocupa ~16% de un fotograma a 14 MHz y ~31% a 7: ambos caben, ninguno tarde
  ni siquiera a toda velocidad desde el puente 80; a 3,5 MHz ocuparía ~60%, así que ahí las muestras
  se detienen y todo el sonido suena en el primer AY, como en el Pentagon: los ruidos a través de
  un tono grave (`ay_frame35` en `sound_covox.asm`, `src/ay_one.asm`, `src/sound_ay_noise.asm`). El anillo lo llena el DMA de la
  placa. En Xpeccy: encender el Covox (el Covox de Xpeccy+ sonaba a un cuarto de lo debido junto a
  los AY: su issue 24, corregida). Los impulsos de un canal por fotograma salen de una tabla de cocientes (páginas 48-79, hecha al arrancar: ~0,3 s), sin división.

A 14 MHz el trabajo de un fotograma (desde el apply hasta que el siguiente está hecho, todo menos la
espera) ocupa de media ~36 500 ciclos en el modo de demostración (~50 300 como mucho), ~58 800 a
toda velocidad disparando siempre desde el puente 80 (-stress), ~77 900 como mucho, de ~287 000; a 7
MHz -stress desde el puente 80 ~47 600 / ~66 400 de ~143 400; a 3,5 MHz (CAPS + 3) ~47 200 / ~65 800
de ~71 700. A ninguna velocidad llega tarde un fotograma, ni siquiera a toda velocidad desde el
puente 80 con todos los huecos ocupados. En el Covox, sus INT incluidas: a 14 MHz ~53 500 / ~69 800
en el modo de demostración, ~101 000 / ~131 500 a toda velocidad desde el puente 80; a 7 MHz ~101
700 / ~135 400 de ~143 400; a 3,5 MHz (sin muestras) ~46 400 / ~60 200. Ninguno tarde.

Memoria (ventanas de 16K): $0000 la RAM del Atari (página 1; el trabajo del arranque, página 3,
mientras corre), $4000 búferes, la fuente del SO en $7D00 (página 5; `render_line` pone allí
una página de la imagen mientras dibuja), $8000 el programa y el cartucho en $A000 (página 2),
$C000 el programa, búferes y la pila (página 6); la imagen del río desde la página 32, el mapa
de tiles en la página 7, los puntos de los tiles en la página 8, los de los sprites desde la
24.

Estos comandos se ejecutan en `src/tsconf/` (desde la raíz: `make -C src/tsconf …`; `make deps` en la raíz):

    make            build/river_raid.spg: el programa para Wild Commander (SPG 1.0); encuentra
                    por sí mismo River_Raid.rom en la tarjeta SD (abajo)
    make sna        build/river_raid.sna: un snapshot de 128K con tu ROM dentro (rom/River_Raid.rom)
    make check      ejecuta la versión de prueba en el núcleo TSConf de Xpeccy+ y la compara con el
                    port a C++ fotograma a fotograma: el estado y la imagen de cada fotograma
                    (FRAMES=... cuántos, 3000 por defecto); dos veces: con una General Sound (la de
                    Xpeccy+, firmware gs105b.rom: los registros que recibe la tarjeta) y sin ella
                    (el Covox: sus muestras, tantas como toma la INT, su volumen frente al POKEY
                    del port a C++); y el desempaquetado del .spg
    make palette    vuelve a escribir palette_ts.inc, palettes_ts.inc (los colores del port a C++ en los niveles de la placa)

`build/tools/tscheck` también juega: `-bot N` (el jugador inventado de nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME como en nxcheck; TSSPEED=1 a 7 MHz, 0 a 3,5; TSTRACE=n el tick y el PC de cada instrucción en los fotogramas n − 1 y n y las transferencias del DMA (la línea de tiempo de un fotograma, a TSTRACEOUT o /tmp/tstrace.txt); TSBORDER=1 T encendido (TSFULL=1 con TSSHOT=k: los fotogramas con el borde); TSGS=neo una NeoGS,
TSGS=0 sin tarjeta (el Covox: sus muestras); TSWAV=archivo, TSWAVCPP=archivo las
muestras de la tarjeta y el POKEY del port a C++ a esa frecuencia (WAV para escuchar).

El .spg se compila también en GitHub (el workflow `build`: su artefacto). Pon River_Raid.rom
(la imagen del cartucho, 8192 bytes) en cualquier lugar de la tarjeta SD: el programa la busca
al arrancar (`load_rom.asm`: su primera partición o la tarjeta entera, FAT16 o FAT32, primero
la raíz, luego sus carpetas, hasta 8 niveles; el nombre largo con cualquier combinación de
mayúsculas o el corto RIVER_~1.ROM). Sin ella: un mensaje en el centro de la pantalla hasta
pulsar una tecla, luego se vuelve a buscar en la tarjeta. Mientras trabaja el arranque la
pantalla está negra (`screen_black`: toda la CRAM negra de golpe, sea cual sea el modo que dejó
Wild Commander: su pantalla ZX en la página 5 es justo donde el arranque pone sus búferes).

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd carpeta` ejecuta el .spg con una
carpeta del anfitrión como tarjeta SD (`-img archivo`: la imagen de una tarjeta); `-sna
build/river_raid.sna 600 out.ppm` la instantánea.
