# River Raid para TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | Español | [中文](README.zh.md) | [日本語](README.ja.md)

El port a TS-Conf (ZX Evolution / Pentevo): sus propios archivos, Makefile y compilación
aquí en `src/tsconf/`, el juego en sí (la lógica, la visualización, el generador del río, los
caracteres del panel, el driver de sonido) el código que comparte con el port para ZX Spectrum
Next en `src/` ([src/next/README.es.md](../next/README.es.md); ambos: [la página principal](../../README.es.md)), mostrado a la
manera de TS-Conf. Solo 50 Hz (PAL): el fotograma de la placa.

Dos versiones, ambas para Wild Commander (SPG 1.0):

- `river_raid_gs.spg`: el sonido en una General Sound (la tarjeta original o una NeoGS); sin
  ella, los tonos puros en los AY de TurboSound. 14, 7 o 3,5 MHz (CAPS + 3).
- `river_raid_covox.spg`: el sonido en un Covox (puerto $FB) y los AY, sin General Sound.
  Siempre 14 MHz.

Cómo funciona en las dos máquinas, para todos: [docs/HOW_IT_WORKS.es.md](../../docs/HOW_IT_WORKS.es.md).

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
  la aguja y el logo sprites encima.
- La capa de tiles 0 también es el negro por encima del río.
- Los controles: Q A O P, Espacio o M para disparar, Enter START, G SELECT, H pausa, T el trabajo del fotograma en el borde (un color por parte, como en la Next), CAPS + 3 (la versión para General Sound) la velocidad de la CPU: 14, 7, 3,5 MHz por turno; Kempston.
- El sonido: todo en una General Sound (la tarjeta original o una NeoGS), si la hay: el propio
  Z80 de la tarjeta toca el POKEY como lo hace el DAC del Next (`gs/`, el `pokey_frame` del Next
  y sus pulsos, los bits del contador de 17 bits los genera la propia tarjeta a partir de su
  recurrencia), en mono (las mismas muestras a los cuatro canales: 1 y 2 izquierdo, 3 y 4 derecho), a
  15 820 muestras por segundo (su INT, 37 500 por segundo, toma 108 de cada 256). El arranque
  carga el programa en la tarjeta mediante su firmware (`gs_load.asm`; ejecutado otra vez,
  encuentra el programa todavía allí); después el apply envía los registros del POKEY una vez
  por fotograma (`sound_gs.asm`). Sin tarjeta (o si no responde): solo los tonos puros (el
  motor, los pitidos, el disparo, la bonificación, el silbido del proyectil) en los dos AY del
  TurboSound, como los toca el Next (`sound_ay.asm`): los canales 1 y 2 del POKEY en A y B del
  segundo chip, 3 y 4 en B y C del primero. En Xpeccy: activa la General Sound (y el TurboSound
  NedoPC para los AY).
- La versión Covox: la CPU principal ejecuta una vez por fotograma el código de la tarjeta
  (`../pokey_ring.asm`, el mismo que el programa de la tarjeta) hacia un anillo en $F800, y la
  INT de línea de la placa, en cada línea (320 por fotograma), saca la muestra siguiente al puerto
  $FB: 15 812 por segundo, duplicadas para sonar igual de fuerte junto a los AY (limitadas a
  255). Los tonos puros siguen en los AY de TurboSound (`sound_ay.asm`). La INT toma ~20% de un
  fotograma a 14 MHz, por eso esta versión no tiene CAPS + 3 (`sound_covox.asm`). En Xpeccy:
  activar el Covox (y TurboSound NedoPC para los AY).

A 14 MHz el trabajo de un fotograma lleva de media ~30 000 ticks en el modo de demostración
(~43 000 como máximo), ~56 000 a toda velocidad disparando siempre desde el puente 80
(-stress), ~78 000 como máximo, de ~287 000; a 7 MHz -stress desde el puente 80 ~46 000 / ~61
000 de ~143 400; a 3,5 MHz (CAPS + 3) ~46 000 / ~66 000 de ~71 700. A ninguna velocidad llega
tarde ningún fotograma, ni siquiera a toda velocidad desde el puente 80 con todos los slots
ocupados. La versión Covox a 14 MHz, con sus INT: ~72 000 / ~92 000 en el attract mode, ~127 000 / ~175 000 a toda velocidad desde el puente 80.

Memoria (ventanas de 16K): $0000 la RAM del Atari (página 1; el trabajo del arranque, página 3,
mientras corre), $4000 búferes, la fuente del SO en $7D00 (página 5; `render_line` pone allí
una página de la imagen mientras dibuja), $8000 el programa y el cartucho en $A000 (página 2),
$C000 el programa, búferes y la pila (página 6); la imagen del río desde la página 32, el mapa
de tiles en la página 7, los puntos de los tiles en la página 8, los de los sprites desde la
24.

Estos comandos se ejecutan aquí, en `src/tsconf/` (desde la raíz: `make -C src/tsconf …`; `make deps` en la raíz):

    make            build/river_raid_gs.spg y build/river_raid_covox.spg: los programas para
                    Wild Commander (SPG 1.0); encuentran por sí mismos River_Raid.rom en la tarjeta SD (abajo)
    make sna        build/river_raid.sna: un snapshot de 128K con tu ROM dentro (../../rom/River_Raid.rom)
    make check      ejecuta la versión de prueba en el núcleo TSConf de Xpeccy+ y la compara con el
                    port a C++ fotograma a fotograma: el estado y la imagen de cada fotograma
                    (FRAMES=... cuántos, 3000 por defecto), y con una General Sound (la de Xpeccy+,
                    su firmware gs105b.rom) los registros que recibe la tarjeta; el desempaquetado
                    de los dos .spg
    make check-covox  las páginas de prueba de la versión Covox igual, y sus muestras: tantas como
                    toma la INT, y su volumen frente al POKEY del port a C++ sin los tonos
    make palette    vuelve a escribir palette_ts.inc (los colores del port a C++ en los niveles de la placa)

`build/tools/tscheck` también juega: `-bot N` (el jugador inventado de nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME como en nxcheck; TSSPEED=1 a 7 MHz; TSBORDER=1 T encendido (TSFULL=1 con TSSHOT=k: los fotogramas con el borde); TSGS=neo una NeoGS,
TSGS=0 sin tarjeta (se comprueban los tonos del AY); TSWAV=archivo, TSWAVCPP=archivo las
muestras de la tarjeta y el POKEY del port a C++ a esa frecuencia (WAV para escuchar). TSCOVOX=1 con `build/covox`: la versión Covox (sus muestras; TSWAV y TSWAVCPP también para ellas).

Los dos .spg se compilan también en GitHub (el workflow `build`: sus artefactos). Pon River_Raid.rom
(la imagen del cartucho, 8192 bytes) en cualquier lugar de la tarjeta SD: el programa la busca
al arrancar (`load_rom.asm`: su primera partición o la tarjeta entera, FAT16 o FAT32, primero
la raíz, luego sus carpetas, hasta 8 niveles; el nombre largo con cualquier combinación de
mayúsculas o el corto RIVER_~1.ROM). Sin ella: un mensaje en el centro de la pantalla hasta
pulsar una tecla, luego se vuelve a buscar en la tarjeta. Mientras trabaja el arranque la
pantalla está negra (`screen_black`: toda la CRAM negra de golpe, sea cual sea el modo que dejó
Wild Commander: su pantalla ZX en la página 5 es justo donde el arranque pone sus búferes).

`build/tools/tscheck -spg build/river_raid_gs.spg 600 out.ppm -sd carpeta` ejecuta el .spg con una
carpeta del anfitrión como tarjeta SD (`-img archivo`: la imagen de una tarjeta); `-sna
build/river_raid.sna 600 out.ppm` la instantánea.
