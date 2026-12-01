# River Raid na TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | Polski | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Port na TS-Conf (ZX Evolution / Pentevo): własne pliki, Makefile i budowanie tutaj, w
`src/tsconf/`, a sama gra (logika, wyświetlanie, generator rzeki, znaki panelu, sterownik
dźwięku) to kod wspólny z portem na ZX Spectrum Next, w `src/` ([src/next/README.pl.md](../next/README.pl.md);
oba: [strona główna](../../README.pl.md)), pokazany po TS-Confowemu. Tylko 50 Hz (PAL): klatka płyty.

Dwie wersje, obie dla Wild Commandera (SPG 1.0):

- `river_raid_gs.spg`: dźwięk na General Sound (oryginalnej karcie lub NeoGS); bez niej czyste
  tony na AY TurboSound. 14, 7 lub 3,5 MHz (CAPS + 3).
- `river_raid_covox.spg`: dźwięk na Covox (port $FB) i AY, bez General Sound. Zawsze 14 MHz.

Jak to działa na obu maszynach, dla wszystkich: [docs/HOW_IT_WORKS.pl.md](../../docs/HOW_IT_WORKS.pl.md).

Jak to zrobiono na tej płycie i co się okazało, z liczbami: [NOTES.pl.md](NOTES.pl.md).

Kod źródłowy procedura po procedurze, co zmieniono we wspólnym kodzie Next, i tabela różnic obu maszyn: [CODE.pl.md](CODE.pl.md).

- Rzeka: tryb 16 kolorów, 320x240, linia obrazu ma 256 bajtów (160 na jej początku), 512 linii
  w pierścieniu przewijanym sprzętowo (GYOFFS); nowa linia rzeki jest pisana od razu w swój
  wiersz (`render.asm`), bez kopiowania.
- Kolor brzegu linia po linii: jedna paleta (PALSEL 0) trzyma kolory brzegu, dwie zielenie
  i kolory drogi przy moście (pozycje 1 i 9-15, ustawiane raz na starcie), a 2 i 3 to
  krawędź i woda; punkty brzegu każdej nowej linii są rysowane w pozycji jej koloru
  (`line_bank`, liczony tylko przy moście; na linię nic się nie przełącza), więc kolor jedzie z linią: żadnego
  przerwania na zmianę, nic do ustawiania, gdy obraz jest pokazywany.
- Obiekty, samolot, jego pocisk, czołg, rakiety i dekoracje (domy, drogi, góry na brzegach):
  sprite'y (`sprites.asm`), każdy z własnym wpisem w SFILE, pisanym co klatkę i kopiowanym
  przez DMA; ich obrazy zrobione przy starcie z kształtów kartridża, każdy obiekt o szerokości
  16, 32 i 64 punktów (sprite'y nie mają skalowania), każda dekoracja jako dwa sprite'y (64
  punkty i reszta).
- Panel i przewijany napis (`panel_ts.asm`): wiersze 184-239 to warstwa kafelków 1, jak tilemap
  Nexta: każdy znak to dwa kafelki, narysowane raz przy starcie (pierwszy wiersz i przewijany
  napis także jako kafelki narysowane 4 i 1 punkt niżej, więc przesunięcie warstwy w Y nigdy
  się nie zmienia); gra pisze tylko mapę, bity koloru jako paletę kafelków. Przewijany napis to
  pierścień 32 znaków na 512 punktach mapy, pokazywany od T1XOFFS, które INT klatki ustawia na
  jego wierszu; warstwa kafelków 0 to szarość pod znakami (zakrywa tam sprite'y rzeki);
  wskazówka i logo to sprite'y nad nią.
- Warstwa kafelków 0 jest też czarna nad rzeką.
- Sterowanie: Q A O P, Spacja lub M ogień, Enter START, G SELECT, H pauza, T praca klatki na ramce (każda część w swoim kolorze, jak na Next), CAPS + 3 (wersja na General Sound) taktowanie procesora: 14, 7, 3,5 MHz po kolei; Kempston.
- Dźwięk: cały na General Sound (oryginalnej karcie lub NeoGS), jeśli jest: własny Z80 karty
  gra POKEY tak jak DAC na Next (`gs/`: `pokey_frame` z Next i jego impulsy, bity 17-bitowego
  licznika karta tworzy sama z ich rekurencji), mono (te same próbki do wszystkich czterech kanałów: 1 i 2 lewy, 3 i 4 prawy), 15 820 próbek na sekundę (jej przerwanie, 37 500 na sekundę, bierze 108 z 256).
  Start wgrywa program do karty przez jej firmware (`gs_load.asm`; uruchomiony ponownie, znajduje
  program już tam); potem apply raz na klatkę wysyła rejestry POKEY (`sound_gs.asm`). Bez karty
  (albo gdy nie odpowiada): tylko czyste tony (silnik, sygnały, strzał, premia, gwizd pocisku)
  na dwóch AY TurboSound, tak jak gra je Next (`sound_ay.asm`): kanały POKEY 1 i 2 na A i B
  drugiego układu, 3 i 4 na B i C pierwszego. W Xpeccy: włącz General Sound (i TurboSound
  NedoPC dla AY).
- Wersja z Covox: główny procesor raz na klatkę uruchamia kod karty (`../pokey_ring.asm`, ten sam
  co w programie karty) do pierścienia pod $F800, a przerwanie liniowe płyty, w każdej linii
  (320 na klatkę), wysyła następną próbkę do portu $FB: 15 812 na sekundę, podwojone, by obok AY
  brzmiały równie głośno (obcięte do 255). Czyste tony zostają na AY TurboSound
  (`sound_ay.asm`). Przerwanie zajmuje ~20% klatki przy 14 MHz, dlatego ta wersja nie ma
  CAPS + 3 (`sound_covox.asm`). W Xpeccy: włącz Covox (i TurboSound NedoPC dla AY).

Przy 14 MHz praca klatki zajmuje ~30 000 taktów średnio w trybie pokazowym (~43 000 najwyżej),
~56 000 przy pełnej prędkości i ciągłym ogniu od mostu 80 (-stress), ~78 000 najwyżej, z ~287
000; przy 7 MHz -stress od mostu 80 ~46 000 / ~61 000 z ~143 400; przy 3,5 MHz (CAPS + 3) ~46
000 / ~66 000 z ~71 700. Przy żadnej prędkości żadna klatka się nie spóźnia, nawet przy pełnej
prędkości od mostu 80 ze wszystkimi slotami zajętymi. Wersja z Covox przy 14 MHz, z jej przerwaniami: ~72 000 / ~92 000 w demie, ~127 000 / ~175 000 przy pełnej prędkości od mostu 80.

Pamięć (okna po 16K): $0000 RAM Atari (strona 1; praca startu, strona 3, póki trwa), $4000
bufory, czcionka OS pod $7D00 (strona 5; `render_line` wstawia tam stronę obrazu, gdy rysuje),
$8000 program i kartridż pod $A000 (strona 2), $C000 program, bufory i stos (strona 6); obraz
rzeki od strony 32, mapa kafelków w stronie 7, punkty kafelków w stronie 8, sprite'ów od 24.

Te polecenia wykonuje się tutaj, w `src/tsconf/` (z katalogu głównego: `make -C src/tsconf …`; `make deps` w katalogu głównym):

    make            build/river_raid_gs.spg i build/river_raid_covox.spg: programy dla
                    Wild Commandera (SPG 1.0); same znajdują River_Raid.rom na karcie SD (niżej)
    make sna        build/river_raid.sna: zrzut 128K z twoim ROM-em w środku (../../rom/River_Raid.rom)
    make check      uruchamia wersję testową na rdzeniu TSConf z Xpeccy+ i porównuje ją z portem
                    C++ klatka po klatce: stan i obraz każdej klatki (FRAMES=... ile, domyślnie
                    3000), a z General Sound (z Xpeccy+, firmware gs105b.rom) rejestry, które
                    dostaje karta; rozpakowywanie obu .spg
    make check-covox  strony testowe wersji z Covox tak samo, i jej próbki: tyle, ile bierze
                    przerwanie, i ich głośność względem POKEY portu C++ bez tonów
    make palette    zapisuje na nowo palette_ts.inc (kolory portu C++ w poziomach płyty)

`build/tools/tscheck` umie też grać: `-bot N` (wymyślony gracz z nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME jak w nxcheck; TSSPEED=1 przy 7 MHz; TSBORDER=1 T włączone (TSFULL=1 z TSSHOT=k: klatki z ramką); TSGS=neo NeoGS,
TSGS=0 bez karty (sprawdzane są tony AY); TSWAV=plik, TSWAVCPP=plik próbki karty i POKEY portu
C++ z tą samą częstotliwością (pliki WAV do posłuchania). TSCOVOX=1 z `build/covox`: wersja z Covox (jej próbki; TSWAV i TSWAVCPP także dla nich).

Oba .spg są też budowane na GitHubie (workflow `build`: jego artefakty). Połóż River_Raid.rom (obraz
kartridża, 8192 bajty) gdziekolwiek na karcie SD: program przy starcie przeszukuje kartę
(`load_rom.asm`: jej pierwszą partycję albo całą kartę, FAT16 lub FAT32, najpierw katalog
główny, potem jego foldery, do 8 poziomów; długa nazwa w dowolnej wielkości liter lub krótka
RIVER_~1.ROM). Bez niego: komunikat na środku ekranu do naciśnięcia klawisza, potem karta jest
przeszukiwana ponownie. Dopóki trwa start, ekran jest czarny (`screen_black`: cała CRAM od razu
czarna, niezależnie od trybu, który zostawił Wild Commander: jego ekran ZX w stronie 5 jest
akurat tam, gdzie start pisze swoje bufory).

`build/tools/tscheck -spg build/river_raid_gs.spg 600 out.ppm -sd folder` uruchamia .spg z folderem
hosta zamiast karty SD (`-img plik`: obraz karty); `-sna build/river_raid.sna 600 out.ppm` —
snapshot.
