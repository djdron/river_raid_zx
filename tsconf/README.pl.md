# River Raid na TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | Polski | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Port na TS-Conf (ZX Evolution / Pentevo): własne pliki, Makefile i budowanie w
`src/tsconf/`, a sama gra (logika, wyświetlanie, generator rzeki, znaki panelu, sterownik
dźwięku) to kod wspólny z portem na ZX Spectrum Next, w `src/` ([next/README.pl.md](../next/README.pl.md);
oba: [strona główna](../README.pl.md)), pokazany po TS-Confowemu. Tylko 50 Hz (PAL): klatka płyty.

Jeden program, `river_raid.spg`, dla Wild Commander (SPG 1.0). Czyste tony na AY TurboSound;
szumy na General Sound (oryginalnej karcie albo NeoGS), jeśli start ją znajdzie: 14, 7 lub 3,5
MHz (CAPS + 3). Bez niej szumy na Covox (port $FB), próbki robi główny procesor: 14 lub 7 MHz (przy 3,5 cały dźwięk na pierwszym AY, jak na Pentagonie).

Jak to działa na obu maszynach, dla wszystkich: [docs/HOW_IT_WORKS.pl.md](../docs/HOW_IT_WORKS.pl.md).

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
  wskazówka i logo to sprite'y nad nią. Znaki gracza migają, gdy samolot czeka albo rzeka się zapełnia, jak na Atari (ich kolory ustawiane w każdej klatce).
- Warstwa kafelków 0 jest też czarna nad rzeką.
- Sterowanie: Q A O P, Spacja lub M ogień, Enter START, G SELECT, H pauza, T praca klatki na ramce (każda część w swoim kolorze, jak na Next), CAPS + 3 taktowanie procesora: 14, 7, 3,5 MHz po kolei (na Covox przy 3,5 cały dźwięk na pierwszym AY); Kempston. C kolory NTSC lub PAL, V model kolorów Altirra lub atari800 (jak w porcie C++; na starcie PAL i Altirra).
- Dźwięk: czyste tony na dwóch AY TurboSound, jak na Next (`sound_ay.asm`; kod AY wspólny z
  Next, `src/ay_tones.asm`); reszta (szum, wybuchy, rakieta) na General Sound (oryginalnej karcie
  albo NeoGS), jeśli jest: własny Z80 karty gra ją tak, jak DAC Next (`src/tsconf/gs/`,
  `pokey_frame` Next i jego impulsy, bity 17-bitowego licznika karta robi z ich rekurencji), w
  mono (te same próbki do wszystkich czterech kanałów: 1 i 2 z lewej, 3 i 4 z prawej), 15 820
  próbek na sekundę (jej INT, 37 500 na sekundę, bierze 108 z 256). Start wkłada program do karty
  przez jej firmware (`gs_load.asm`; uruchomiony znowu, zastaje program na miejscu); potem apply
  raz na klatkę wysyła rejestry POKEY (`sound_gs.asm`), a karta robi próbki tej klatki, 2 klatki
  przed swoim INT; zaraz po apply AY dostają tony klatki. Bez karty: Covox (niżej); karta, która
  przestała odpowiadać: brak dźwięku. W Xpeccy: włączyć General Sound.
- Bez General Sound (`covox_init` na starcie): główny procesor wykonuje kod karty
  (`src/pokey_ring.asm`, ten sam co w programie karty) zaraz po apply do pierścienia pod $F800, 2
  klatki naprzód, tony na AY jak z kartą; liniowe INT płyty, w każdej linii (320 na klatkę), wysyła
  następną próbkę do portu $FB: 15 812 na sekundę. INT zajmuje ~16% klatki przy 14 MHz i ~31% przy
  7: obie się mieszczą, bez spóźnień nawet na pełnej prędkości od mostu 80; przy 3,5 MHz zająłby
  ~60%, więc tam próbki stają i cały dźwięk gra na pierwszym AY, jak na Pentagonie: szumy przez
  niski ton (`ay_frame35` w `sound_covox.asm`, `src/ay_one.asm`, `src/sound_ay_noise.asm`). Pierścień wypełnia DMA
  płyty. W Xpeccy: włączyć Covox (Covox w Xpeccy+ był obok AY cztery razy cichszy, niż powinien:
  jego issue 24, naprawione). Liczba impulsów kanału na klatkę pochodzi z tablicy ilorazów (strony 48-79, budowanej przy starcie: ~0,3 s), bez dzielenia.

Przy 14 MHz praca klatki (od apply do zbudowania następnej, wszystko oprócz czekania) zajmuje
średnio ~36 500 taktów w trybie pokazowym (~50 300 najwyżej), ~58 800 na pełnej prędkości z ciągłym
ogniem od mostu 80 (-stress), ~77 900 najwyżej, z ~287 000; przy 7 MHz -stress od mostu 80 ~47 600 /
~66 400 z ~143 400; przy 3,5 MHz (CAPS + 3) ~47 200 / ~65 800 z ~71 700. Przy żadnej prędkości żadna
klatka się nie spóźnia, nawet na pełnej prędkości od mostu 80 ze wszystkimi miejscami zajętymi. Na
Covox, z jego INT: przy 14 MHz ~53 500 / ~69 800 w trybie pokazowym, ~101 000 / ~131 500 na pełnej
prędkości od mostu 80; przy 7 MHz ~101 700 / ~135 400 z ~143 400; przy 3,5 MHz (bez próbek) ~46 400
/ ~60 200. Bez spóźnień.

Pamięć (okna po 16K): $0000 RAM Atari (strona 1; praca startu, strona 3, póki trwa), $4000
bufory, czcionka OS pod $7D00 (strona 5; `render_line` wstawia tam stronę obrazu, gdy rysuje),
$8000 program i kartridż pod $A000 (strona 2), $C000 program, bufory i stos (strona 6); obraz
rzeki od strony 32, mapa kafelków w stronie 7, punkty kafelków w stronie 8, sprite'ów od 24.

Te polecenia wykonuje się w `src/tsconf/` (z katalogu głównego: `make -C src/tsconf …`; `make deps` w katalogu głównym):

    make            build/river_raid.spg: program dla Wild Commandera (SPG 1.0); sam znajduje
                    River_Raid.rom na karcie SD (niżej)
    make sna        build/river_raid.sna: zrzut 128K z twoim ROM-em w środku (rom/River_Raid.rom)
    make check      uruchamia wersję testową na rdzeniu TSConf z Xpeccy+ i porównuje ją z portem
                    C++ klatka po klatce: stan i obraz każdej klatki (FRAMES=... ile, domyślnie
                    3000); dwa razy: z General Sound (z Xpeccy+, firmware gs105b.rom: rejestry,
                    które dostaje karta) i bez niej (Covox: jego próbki, tyle, ile bierze
                    przerwanie, ich głośność względem POKEY portu C++); i rozpakowywanie .spg
    make palette    zapisuje na nowo palette_ts.inc, palettes_ts.inc (kolory portu C++ w poziomach płyty)

`build/tools/tscheck` umie też grać: `-bot N` (wymyślony gracz z nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME jak w nxcheck; TSSPEED=1 przy 7 MHz, 0 przy 3,5; TSTRACE=n takt i PC każdego rozkazu w klatkach n − 1 i n oraz transfery DMA (oś czasu klatki, do TSTRACEOUT albo /tmp/tstrace.txt); TSBORDER=1 T włączone (TSFULL=1 z TSSHOT=k: klatki z ramką); TSGS=neo NeoGS,
TSGS=0 bez karty (Covox: jego próbki); TSWAV=plik, TSWAVCPP=plik próbki karty i POKEY portu
C++ z tą samą częstotliwością (pliki WAV do posłuchania).

.spg jest też budowany na GitHubie (workflow `build`: jego artefakt). Połóż River_Raid.rom (obraz
kartridża, 8192 bajty) gdziekolwiek na karcie SD: program przy starcie przeszukuje kartę
(`load_rom.asm`: jej pierwszą partycję albo całą kartę, FAT16 lub FAT32, najpierw katalog
główny, potem jego foldery, do 8 poziomów; długa nazwa w dowolnej wielkości liter lub krótka
RIVER_~1.ROM). Bez niego: komunikat na środku ekranu do naciśnięcia klawisza, potem karta jest
przeszukiwana ponownie. Dopóki trwa start, ekran jest czarny (`screen_black`: cała CRAM od razu
czarna, niezależnie od trybu, który zostawił Wild Commander: jego ekran ZX w stronie 5 jest
akurat tam, gdzie start pisze swoje bufory).

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd folder` uruchamia .spg z folderem
hosta zamiast karty SD (`-img plik`: obraz karty); `-sna build/river_raid.sna 600 out.ppm` —
snapshot.
