# River Raid para los ZX Spectrum modernos

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | Español | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, de Carol Shaw) en las máquinas ZX Spectrum de hoy:
el **ZX Spectrum Next** y **TS-Conf** (ZX Evolution / Pentevo), y en el **Pentagon 128** y en el **ZX Spectrum 128K** y **48K**. Todos
los ports se basan en el
port a C++ de [djdron/river_raid](https://github.com/djdron/river_raid), que averigua cómo lo
hace todo el original y está contrastado con él fotograma a fotograma. La lógica del juego es
la del original, fotograma a fotograma, en la misma RAM y en las mismas direcciones; cada
máquina la muestra con su propio hardware.

Un proyecto de aficionados no oficial con fines educativos, sin relación con Activision ni con
Microsoft. El juego no está incluido: el programa lee en tiempo de ejecución tu propia imagen
del cartucho.

## Los ports

| | [ZX Spectrum Next](next/README.es.md) | [TS-Conf](tsconf/README.es.md) (ZX Evolution / Pentevo) | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.es.md) | [ZX Spectrum 48K](pentagon/README.es.md) (en marcha) |
|---|---|---|---|---|
| Archivo | `river_raid.nex` (se abre en el Browser) | `river_raid.spg` (se arranca desde Wild Commander) | `river_raid.scl`, un disco TR-DOS (`RUN "RIVERRAI"`); `river_raid.tap` en el 128K (Tape Loader); ambos llevan la build 128K y la build turbo, elige una prueba de velocidad | `river_raid48.tap` (`LOAD ""`) |
| La ROM | `River_Raid.rom` en la misma carpeta que el .nex | `River_Raid.rom` en cualquier lugar de la tarjeta SD (FAT16/32) | `RIVERRAI.D` en el disco de la unidad A o B; en la cinta, un archivo CODE tras el juego | en la cinta, un archivo CODE tras el juego |
| El río | Layer 2, los puntos de la orilla de cada línea dibujados con la entrada de su color (una paleta) | el modo de 16 colores con desplazamiento por hardware, los puntos de la orilla de cada línea dibujados con la entrada de su color (una paleta) | la pantalla del Spectrum, en color con los atributos (o en blanco y negro, C): cada línea convertida una vez en código que la escribe; una imagen cada 2 fotogramas (3 mientras 2 no bastan), dibujada detrás del haz; en la build turbo en cada frame, en la pantalla no mostrada | la pantalla del Spectrum, en blanco y negro: cada línea convertida una vez en código que la escribe (más corto que el del 128K), cada imagen dibujada de nuevo tras el haz, las filas de cada sprite de dos en dos justo después de las del río |
| Enemigos, avión, misiles | sprites | sprites | dibujados sobre el río (sus imágenes hechas al arrancar; la build 128K las hace ya desplazadas, la build turbo las desplaza al dibujar) | dibujados sobre el río, movidos al dibujarlos (como en la compilación turbo) |
| Panel, texto desplazable | el tilemap | la capa de tiles 1 (como el tilemap del Next), sprites | los caracteres del panel; sin texto desplazable ni logotipo | los caracteres del panel |
| El sonido | POKEY emulado por el programa hacia el DAC (zxnDMA), los tonos puros en el AY | los tonos puros en los AY, el resto (ruido, explosiones, el misil) en una General Sound, si la hay (POKEY emulado por el propio Z80 de la tarjeta), si no, en el Covox (por la CPU principal, como en la tarjeta); mono | todo en el AY: los tonos puros, los ruidos con el ruido del AY a través de un tono grave | todo en el AY, como el 128K (donde lo hay) |
| CPU | 28 MHz (cabe también en 14, casi en 7; a 3,5 todo el sonido en el primer AY, como el del Pentagon) | 14 MHz (en el Covox cabe también en 7, con una General Sound en 3,5; en el Covox a 3,5 todo el sonido en el primer AY, como el del Pentagon) | 3,5 MHz: 25 imágenes por segundo, 21–24 en los sitios más cargados (desde el puente 80); la build turbo a 7 o 14 MHz (Pentagon 1024 SL, Scorpion ZS 256 Turbo+, ZX Evolution): dos pantallas, 50 imágenes por segundo | 3,5 MHz: 12-20 imágenes por segundo, el juego a la velocidad del Atari |
| TV | PAL 50 Hz o NTSC 60 Hz (CAPS + 1) | PAL 50 Hz | PAL 50 Hz | PAL 50 Hz |
| Detalles | [next/README.es.md](next/README.es.md) | [tsconf/README.es.md](tsconf/README.es.md) | [pentagon/README.es.md](pentagon/README.es.md) | [pentagon/README.es.md](pentagon/README.es.md) |

El juego está completo en los tres: el modo attract, las partidas 1-8 (salida en el puente 1,
5, 20 o 50; un jugador o dos por turnos), el avión, el combustible y los depósitos, los
enemigos, los tanques, los misiles de los helicópteros, los puentes, la puntuación, las vidas,
el récord, la pausa, el panel; en el Next y TS-Conf también el texto desplazable con el
logotipo arcoíris. Los tres están en color y tocan todos los sonidos. Ninguno se ha ejecutado aún en hardware real:
todos se comprueban en el emulador [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (sus
núcleos Next, TSConf y Pentagon). La compilación 48K (en el port de Pentagon, en marcha) es en blanco y negro.

## Dónde conseguirlo

Los programas se compilan en GitHub en cada push:
[Actions](https://github.com/djdron/river_raid_zx/actions), el workflow `build`, sus cuatro artefactos: `river_raid.nex`,
`river_raid.spg`, `river_raid.scl` y `river_raid.tap`. Necesitas tu propio `River_Raid.rom`: la imagen
del cartucho, 8192 bytes, sin cabecera (como la usa el port a C++). Sin ella un mensaje la
pide, y tras una tecla el programa la busca de nuevo.

## Controles

| | Teclado | Joystick |
|---|---|---|
| volar | Q A O P | Kempston |
| disparar | Espacio o M | disparo |
| START | Enter | (Next: START en un mando Mega Drive) |
| SELECT (la partida, 1-8) | G | (Next: A en un mando Mega Drive) |
| pausa | H | |

El Next tiene algunas teclas más (PAL/NTSC, el sonido, la velocidad de la CPU, el tiempo del
fotograma en el borde): [next/README.es.md](next/README.es.md). En TS-Conf y en el Pentagon la T
muestra el trabajo del fotograma en el borde; en TS-Conf CAPS + 3 la velocidad de la CPU; en el
Pentagon C color o blanco y negro.
En el Next y en TS-Conf C cambia entre los colores NTSC y PAL y V entre los modelos de color Altirra y atari800, como en el port en C++.

## Cómo se comprueba

Todo lo que cambia lo que hace el juego se hace primero en el port a C++, luego en el código
que comparten los ports (`src/`). Cada port tiene una comprobación que ejecuta el programa
en el núcleo de Xpeccy+ sin ventana, junto al port a C++ con la misma entrada y el mismo
contador de POKEY, y los compara tras cada fotograma: el estado del juego, el generador del río,
el panel y la imagen píxel a píxel (`make check` para todos, o `make -C src/next check`,
`make -C src/tsconf check`, `make -C src/pentagon check`; un jugador inventado juega cientos de miles de fotogramas). El
programa para el Next se compara además con el propio cartucho original, ejecutado en
libatari800 (`make -C src/next check-original`).

## Compilación

```
make deps          # sjasmplus, el port a C++ y Xpeccy+ en deps/ (git, un compilador C/C++, make, cmake, zlib)
make               # todos: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg, src/pentagon/build/river_raid.scl, river_raid.tap
make -C src/next   # solo el del Next (make -C src/tsconf, make -C src/pentagon: solo el suyo)
```

Para compilar solo hace falta sjasmplus; las comprobaciones necesitan el resto y tu ROM en `rom/River_Raid.rom`.

## El repositorio

| Ruta | Qué |
|---|---|
| `src/` | el código que comparten los ports: la lógica del juego, el generador del río, la colocación de los objetos y las colisiones, los caracteres del panel, el driver de sonido y la emulación de POKEY (lo que difiere entre las máquinas bajo `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`) |
| `src/next/` | el código propio del ZX Spectrum Next, su Makefile, herramientas y comprobaciones ([next/README.es.md](next/README.es.md)) |
| `src/tsconf/` | el código propio de TS-Conf, su Makefile, herramientas y comprobaciones, el programa para la General Sound en `gs/` ([tsconf/README.es.md](tsconf/README.es.md)) |
| `src/pentagon/` | el código propio del Pentagon, su Makefile, herramientas y comprobaciones ([pentagon/README.es.md](pentagon/README.es.md)) |
| `Makefile`, `tools/` | `make` y `make check` para todos los ports, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | la compilación en GitHub: el .nex, el .spg, el .scl, el .tap y el .tap de 48K |
| [docs/HOW_IT_WORKS.es.md](docs/HOW_IT_WORKS.es.md) | cómo se hacen la imagen, las colisiones y el sonido del Atari en el Next, en TS-Conf y en el Pentagon, para todos |
| [next/NOTES.es.md](next/NOTES.es.md) | cómo está hecho el programa para el Next y qué se averiguó, con cifras |
| [tsconf/NOTES.es.md](tsconf/NOTES.es.md) | lo propio del port para TS-Conf: la placa, la INT, la General Sound y el Covox, el arranque, con cifras |
| [pentagon/NOTES.es.md](pentagon/NOTES.es.md) | lo propio del port para el Pentagon: la imagen detrás del haz, el código de las líneas del río, los sprites, el disco, con cifras |
| [CODE.es.md](CODE.es.md) | el código que comparten los ports, rutina a rutina: el juego, el río, las colisiones, el sonido |
| [next/CODE.es.md](next/CODE.es.md) | los archivos propios del Next rutina a rutina, con las cifras medidas en él |
| [tsconf/CODE.es.md](tsconf/CODE.es.md) | el código fuente en ensamblador del port para TS-Conf rutina por rutina, y en qué se diferencian las dos máquinas |
| [pentagon/CODE.es.md](pentagon/CODE.es.md) | el código fuente en ensamblador del port para el Pentagon rutina por rutina |
| [HANDOFF.es.md](HANDOFF.es.md) | el estado del proyecto, para retomar el trabajo |

## Licencia

El código y la documentación propios del proyecto están bajo la licencia MIT, véase
[LICENSE](LICENSE). `src/next/palette.inc`, `palettes.inc` y `src/tsconf/palette_ts.inc`, `palettes_ts.inc` se generan a partir
del modelo de paleta del port a C++ (MIT). `src/font.inc` es la fuente de AltirraOS
(Copyright (C) 2008-2018 Avery Lee; libre de copiar y distribuir con su aviso, que el archivo
conserva), como la tiene el port a C++: la ROM del sistema operativo de Atari no forma parte
del cartucho. Las comprobaciones usan [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) y el ensamblador [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); ninguno está
incluido, `make deps` los descarga. River Raid en sí (la ROM, su código, gráficos y sonido)
pertenece a sus titulares de derechos y no está cubierto por esta licencia.
