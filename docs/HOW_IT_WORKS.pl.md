# Jak River Raid działa na współczesnych ZX Spectrum

[English](HOW_IT_WORKS.md) | [Русский](HOW_IT_WORKS.ru.md) | [Українська](HOW_IT_WORKS.uk.md) | [Deutsch](HOW_IT_WORKS.de.md) | Polski | [Italiano](HOW_IT_WORKS.it.md) | [Español](HOW_IT_WORKS.es.md) | [中文](HOW_IT_WORKS.zh.md) | [日本語](HOW_IT_WORKS.ja.md)

To dla wszystkich ciekawych, nie trzeba umieć programować. Jak działa sama gra (rzeka, wrogowie, mosty, dlaczego robi się trudniej), opisano w [docs/HOW_IT_WORKS.pl.md](https://github.com/djdron/river_raid/blob/main/docs/HOW_IT_WORKS.pl.md) portu C++. Tutaj: jak obraz Atari, jego kolizje i dźwięk powstają na dwóch innych komputerach, ZX Spectrum Next i płycie ZX Evolution z konfiguracją TS-Conf. Większość jest na obu taka sama; tam, gdzie się różnią, każdy ma swoją część (**Na Next**, **Na TS-Conf**). Od tamtej pory dołączył trzeci: Pentagon 128, zwykły Spectrum 128K bez sprite'ów, bez Coppera i bez DAC; jego części to **Na Pentagonie**.

## Cztery różne maszyny

Atari 800 z 1979 roku ma procesor 6502 taktowany 1,79 MHz. Next ma Z80 do 28 MHz, TS-Conf — Z80 do 14 MHz. Wszystkie trzy to komputery 8-bitowe, ale ich układy wideo działają zupełnie inaczej. Pentagon ma własny Z80 Spectrum o częstotliwości 3,5 MHz.

**Atari** rysuje ekran linia po linii, tak jak biegnie promień telewizora. Do ruchomych rzeczy ma tylko osiem „sprite'ów”: czterech **graczy** (po 8 punktów szerokości) i cztery **pociski** (po 2 punkty). Osiem to o wiele za mało na samolot, odrzutowce, helikoptery, statki, czołgi, balony, stacje paliw i mosty River Raid, więc gra oszukuje: używa jednego gracza dla każdego wroga w dół ekranu. Gdy promień rysuje ekran, mały kawałek kodu (*przerwanie listy wyświetlania*, DLI) budzi się przed każdym obiektem, przenosi gracza 3 na miejsce obiektu, daje mu kształt i kolor obiektu wiersz po wierszu, a gdy obiekt się kończy, przenosi tego samego gracza niżej, do następnego. Dziesięć obiektów na ekranie to w rzeczywistości jeden gracz, przestawiony dziesięć razy w trakcie jednego obrazu.

Czym jest DLI? *Przerwanie* to sprzęt klepiący procesor w ramię: procesor odkłada to, co robił, wykonuje krótki kawałek kodu i wraca. Układ wideo Atari postępuje według *listy wyświetlania*, małego programu, który mówi, co pokazuje każdy pas ekranu. Każda jej linia może nieść znacznik; gdy promień dochodzi do oznaczonej linii, procesor zostaje przerwany: to przerwanie listy wyświetlania. Główne DLI River Raid zaczyna się tuż nad rzeką i trzyma procesor aż do jej dołu. W każdej linii czeka na promień (układ potrafi wstrzymać procesor do początku następnej linii) i zmienia gracza 3 dokładnie na czas. Dopiero potem procesor wraca do gry.

**Next** ma znacznie hojniejszy układ wideo: pełnokolorową warstwę tła (*Layer 2*), do 128 sprzętowych sprite'ów 16×16 punktów, które można narysować dwa lub cztery razy szerzej, warstwę kafelków na tekst i pomocnika zwanego *Copper*, który potrafi zmieniać kolory w dowolnej linii ekranu.

**TS-Conf** to konfiguracja układu wideo płyty ZX Evolution (Pentevo): obraz tła w 16 lub 256 kolorach, który sprzęt umie przewijać, dwie warstwy kafelków, do 85 sprite'ów dowolnego rozmiaru do 64×64 punktów (ale żadnego nie da się rozciągnąć), własny DMA do szybkiego kopiowania pamięci i przerwanie, które można ustawić na dowolną linię ekranu. Coppera nie ma. Jej dźwięk to zwykle *General Sound*: karta z własnym Z80 i czterema 8-bitowymi przetwornikami DAC. Albo *Covox*: zwykły 8-bitowy DAC na porcie, który główny procesor musi karmić sam, liczba po liczbie.

**Pentagon 128** to klon Spectrum 128, do którego nic nie dodano: jeden ekran 256×192 punktów, każdy punkt jeden bit, biały albo czarny (kolor tylko w kwadratach 8×8), bez sprite'ów, bez przewijania, bez Coppera, bez DMA, i jeden układ dźwiękowy AY. Wszystko, co potrafi, to pozwolić procesorowi pisać do pamięci ekranu tak szybko, jak procesor zdoła. Nic nie spowalnia procesora, gdy sięga do pamięci ekranu, więc każdy takt kosztuje tyle samo.

Żadna z nich nie umie tego, co robi Atari — ponownie używać sprite'a, gdy rysuje się obraz. Ale też nie musi: po prostu ma dość sprite'ów. Dlatego porty nie kopiują tego, co robią układy Atari. Kopiują **to, co Atari pokazuje**, i budują ten sam obraz z części każdej z maszyn. Pentagon nie ma sprite'ów wcale, więc tam program sam rysuje w obrazie wszystko, co się porusza.

## Co klatkę najpierw praca Atari

Pięćdziesiąt razy na sekundę (na Next także sześćdziesiąt, jak na amerykańskiej maszynie NTSC; klatka TS-Conf to 50) program wykonuje dokładnie tę pracę, którą Atari wykonywało w tej klatce: przesuwa rzekę, wrogów, samolot, pocisk, czyta joystick, liczy paliwo i punkty. Trzyma to wszystko w tej samej pamięci, w tych samych miejscach co Atari. To właśnie pozwala to sprawdzać: kopię pamięci Atari można po każdej klatce porównać bajt po bajcie z prawdziwym Atari (jego emulatorem) i z portem C++. Pentagon nie ma czasu rysować obrazu co klatkę, więc na każdy obraz wykonuje pracę Atari z dwóch klatek: 25 obrazów na sekundę, a sama gra nadal 50.

Ta część to na obu maszynach ten sam program: oba porty są budowane z tych samych plików źródłowych dla gry, generatora rzeki, rozmieszczania wrogów i kolizji. Własne każdej maszyny są tylko obraz i dźwięk. Port na Pentagona jest budowany z tych samych plików.

## Rzeka

Rzeka, jej brzegi, wyspy, drogi i domy to **pole gry** Atari: tło. Na Atari każda linia rzeki to 48 bajtów pamięci ekranu, cztery punkty na bajt, każdy punkt w jednym z czterech kolorów: tło (czarne), brzeg (zielony lub szary), krawędź brzegu, woda (niebieska).

Każdy nowy wiersz rzeki, który robi gra, staje się jednym wierszem obrazu tła, każdy punkt Atari dwoma punktami obok siebie (punkty Atari są szerokie). Atari trzyma każdy wiersz jako bajty, punkt po punkcie; porty trzymają na wiersz tylko kilka liczb: gdzie zaczyna się i kończy jego woda (dwa odcinki, gdy jest wyspa), które generator rzeki wylicza, robiąc wiersz. Wiersz rysuje się według tych liczb: kolor brzegu na całą szerokość, potem woda, potem krawędzie między nimi. Kolory nie są zapisane jako kolory, lecz jako „kolor 1, 2 lub 3”, a paleta mówi, jakie to są; tak cała rzeka może zrobić się czerwona, gdy most zostanie trafiony: zmienia się jeden wpis palety. Rzeka przewija się w dół: Atari robi to, kierując wyświetlanie na inną pamięć, porty, każąc tłu pokazywać od innego wiersza. Na wiersz rzeki pisze się tylko jeden nowy wiersz obrazu; nic nie jest przekopiowywane.

Domy, drogi i góry na brzegach (dekoracje) Atari rysuje w swoje wiersze. Porty pokazują je zamiast tego jako sprite'y: obraz każdej dekoracji robi się przy starcie, a gdy generator zaczyna nową, jej sprite'y stawia się na brzegu i odtąd tylko jadą w dół razem z rzeką. Przy moście kolor brzegu zmienia się z wiersza na wiersz (droga); brzeg każdego wiersza rysuje się we wpisie palety własnego koloru, więc kolor idzie z wierszem i nic nie trzeba przełączać, gdy obraz jest pokazywany.

**Na Nexcie** rzeka jest w Layer 2, obrazie 320×256 w 256 kolorach. Layer 2 jest zapisany kolumnami, więc nowy wiersz pisze się w dół 320 kolumn. Kolory brzegu (dwie zielenie i kolory drogi) to wpisy 1 i od 4 do 10 palety Layer 2. Dekoracja to sześć sprite'ów 16×16 o podwójnej szerokości, które sprzęt przesuwa jak jeden: co klatkę zmienia się tylko wysokość pierwszego.

**Na TS-Conf** rzeka to 16-kolorowy obraz 320×240, dwa punkty w bajcie, więc nowy wiersz to 160 bajtów pisanych prosto wzdłuż jego wiersza, większość wypełnia DMA. Kolory brzegu to wpisy palety rzeki, jak na Nexcie. Dekoracja to dwa sprite'y (sprite'y TS-Conf mają do 64 punktów szerokości).

**Na Pentagonie** rzeka jest czarno-biała: brzeg czarny, jego krawędź co drugi punkt, woda biała. 160 taktów koloru Atari staje się 240 punktami (takt dwa punkty, następny jeden, na zmianę), 30 bajtów na linię. Rysowanie tych bajtów po jednym byłoby o wiele za wolne, więc gdy gra tworzy nową linię, program raz zamienia ją w mały kawałek kodu, który pisze jej 30 bajtów najszybszą sztuczką Z80: ustawia stos na koniec linii na ekranie i robi PUSH po dwa bajty naraz. Około 256 takich kawałków trzymanych jest w pierścieniu; obraz po prostu wykonuje 160 najnowszych, po jednym na linię ekranu, z góry na dół. Dekoracje są rysowane w linię, zanim stanie się kodem, więc nic więcej nie kosztują.

## Wrogowie: z jednego gracza wiele sprite'ów

Porty nie odtwarzają już DLI Atari, nawet jego rozkładu. Każdy wróg po prostu stoi na wysokości, jaką daje mu jego slot, przycięty tam, gdzie rzeka zaczyna się i kończy. (DLI Atari mogło w zasadzie dotrzeć do obiektu kilka linii za późno, gdy ten jest zbyt blisko pod poprzednim; zmierzone na stu tysiącach klatek, nigdy się to nie zdarzyło, więc prosta reguła daje ten sam obraz.)

Potem każdy obiekt staje się gotowym sprite'em. Atari zmienia kolor gracza 3 w każdej linii (tak wrogowie mają paski); sprite'y portów mogą mieć własny kolor w każdym punkcie, więc paski są po prostu w nich narysowane. Każdy punkt Atari staje się dwoma punktami sprite'a.

Obrazy wszystkich wrogów (każdego rodzaju, każdej klatki animacji, każdego wybuchu, także odbite) robi się raz przy starcie programu: około sześćdziesięciu, i dekoracji też. Każdy sprite ma własne stałe miejsce na liście sprzętu; każda klatka mówi tylko, jaki obraz każdy pokazuje i gdzie, i wyłącza niepokazywane. Podczas gry nic się nie rysuje.

Samolot, jego pocisk, czołgi na brzegach, pocisk czołgu i rakieta helikoptera to inni gracze i pociski Atari, które mają po jednym kolorze i stoją w jednym miejscu przez cały ekran. Gra stawia każdy w znanej linii (samolot zawsze na tej samej wysokości, pocisk czołgu tam, gdzie czołg go wystrzelił…), więc każdy to jeden sprite, którego obrazek też powstaje przy starcie.

**Na Next** sprite ma 16×16 punktów, więc obiekt wyższy niż 16 linii to dwa sprite'y. Podwójna lub poczwórna szerokość to sprite narysowany przez sprzęt dwa lub cztery razy szerzej. Obiekt wjeżdżający od góry jest rysowany w całości, a część nad rzeką odcina okno przycinania sprite'ów.

**Na TS-Conf** sprite może mieć do 64×64 punktów, więc każdy obiekt to jeden sprite, ale sprzęt nie umie go rozciągnąć: każdy obrazek powstaje przy starcie trzy razy, szeroki na 16, 32 i 64 punkty. To, co leży poza rzeką, chowa się pod warstwą kafelków, czarną nad rzeką i szarą pod panelem.

**Na Pentagonie** nie ma sprite'ów, więc program sam wstawia każdy obiekt do obrazu, nad rzeką: jego punkty są nakładane przez OR (odrzutowce i czołg przez XOR, żeby na czarnym brzegu były białe). Do tego każdy obraz każdego obiektu musi być 1,5 raza szerszy niż u Atari i przesunięty o dowolny z 8 punktów w bajcie; wszystkie powstają przy starcie, gotowe przesunięte, i zajmują dwie strony pamięci maszyny. Samolot, jego pocisk, czołg, rakieta i pocisk czołgu są rysowane tak samo.

## Kolizje: kto czego dotknął

Na Atari gra nigdy sama nie liczy kolizji. Robi to układ wideo: podczas rysowania, za każdym razem gdy punkt gracza trafi na kolorowy punkt pola gry albo na punkt innego gracza, ustawia bit w rejestrze kolizji („gracz 2 dotknął koloru 1”, „pocisk 2 dotknął gracza 3”). DLI czyta te rejestry po każdym obiekcie: tak gra wie, że pocisk trafił ten statek, że samolot wleciał w brzeg, że odrzutowiec doleciał do krawędzi i musi zawrócić.

Te bity układ tylko ustawia, nigdy nie kasuje: zostają, aż program skasuje je wszystkie naraz (zapisem do rejestru HITCLR). A gracz 3 to po kolei każdy wróg. Odczytane raz na końcu klatki, rejestry powiedziałyby tylko „gracz 3 czegoś dotknął”, a nie którego statku. Dlatego po każdym obiekcie DLI kopiuje rejestry do pamięci gry, obok tego obiektu („pocisk trafił obiekt w slocie 5”), kasuje je i przenosi gracza 3 do następnego obiektu. Gra zagląda tam później.

Ani układ wideo Next, ani TS-Conf nie ma niczego takiego, więc program liczy to sam, i tylko to, co gra czyta: samolot z brzegiem, pocisk z brzegiem i z obiektami, obiekty z krawędzią brzegu, czołg z krawędzią, rakietę helikoptera z samolotem i brzegiem, pocisk czołgu z samolotem i obiektami. (Next ma jedną sprzętową flagę tego rodzaju, „dwa sprite'y się nałożyły”, ale nie mówi ani które sprite'y, ani nic o rzece, i przychodzi o klatkę za późno.) Pentagon nie ma takiego układu wcale.

Wszystko, co się rusza, stoi tam, gdzie postawiła to gra, więc każda kolizja to pytanie o kilka linii. Dla sprite'a: czy na jego liniach jego punkty dotykają brzegu (albo krawędzi)? Dla dwóch sprite'ów: czy na liniach, na których są oba, ich punkty się spotykają? Praca idzie „najpierw tanio, dokładnie tylko gdy trzeba”: najpierw, czy ich prostokąty w ogóle się spotykają; dopiero potem punkty, linia po linii: punkty każdej linii wyrównane z punktami drugiego i porównane wszystkie naraz (kształty mają dziury, przez które przeleci pocisk). Dla helikoptera, balonu czy statku wobec krawędzi brzegu wystarczą końce każdej jego linii: krawędź między nimi liczy się jako dotknięcie. Na brzeg patrzy się bez domów i dróg: wtedy każda linia rzeki to tylko brzeg, krawędź, woda, krawędź, brzeg (dwa razy z wyspą), garść liczb zapamiętanych przy tworzeniu linii. A woda w River Raid nigdy nie jest kolizją. Większość odpada przy pytaniu „czy to w ogóle blisko?”: każda linia rzeki pamięta, gdzie zaczyna się i kończy jej woda, więc sprite czy wróg głęboko w wodzie jest pomijany po dwóch porównaniach.

Tutaj porty nie trzymają się już synchronizacji Atari. DLI Atari czyta rejestry układu zaraz po każdym obiekcie i je kasuje, więc widzi dotknięcie tylko w oknie linii; pocisk dotykający na przykład tylko ostatniego wiersza obiektu wpada między dwa okna i jest liczony klatkę później, gdy pocisk jest już głębiej. Porty liczą dotknięcie, gdziekolwiek ono nastąpi. W mniej więcej jednej klatce na tysiąc (jednej na czterysta przy dalekich mostach, gdzie wszystkie sloty wrogów są zajęte) rozstrzyga to inaczej: zawsze trafienie albo rozbicie o klatkę wcześniej niż na Atari. Nikt grający by tego nie zauważył, ale gra nie odtwarza już oryginału klatka w klatkę. To cena szybkości: rozkład i jego odczyty zajmowały ponad połowę pracy najbardziej obciążonych klatek.

**Na obu maszynach** wyrównanie punktów nic teraz nie kosztuje: punkty każdego sprite'a biorą się już przesunięte z tablic robionych raz przy starcie, a porównanie linii to cztery odczyty z tablic i dwa AND. Na Next rozmieszczanie wrogów i wszystkie kolizje zajmują około 56 000 jego taktów w najbardziej zajętej klatce, około 10% pięćdziesiątej części sekundy; na TS-Conf nawet przy 3,5 MHz, ćwierci jego najwyższej szybkości, nie spóźnia się żadna klatka, nawet w najcięższych scenach.

**Na Pentagonie**, przy 3,5 MHz, robi to ten sam kod: kolizje i krawędzie wrogów zajmują około jednej dziewiątej pracy obrazu.

## Panel i przewijany napis

Pod rzeką Atari pokazuje panel dużymi literami (punkty, numer gry, wskaźnik paliwa, rekord, most) i linię, w której przewijają się napisy, z tęczowym logo Activision. Oba porty przy starcie budują własne litery Atari (te, które gra robi z czcionki komputera i swoich symboli), a litera panelu jest pisana tylko wtedy, gdy się zmienia (cyfra punktów, życie). Wskazówka paliwa i tęczowe logo to sprite'y.

**Na Next** litery to *kafelki*: małe obrazki 8×8 ułożone w siatkę, jak litery na stronie, każda litera Atari to dwa kafelki. Przewijany napis to pierścień: cały wiersz kafelków przesuwa się w bok o dwa punkty na klatkę, i tylko litera wjeżdżająca z prawej jest pisana do kolumny, która właśnie wyjechała z lewej. Ponieważ warstwa kafelków jest dokładnie tak szeroka jak ekran, tę kolumnę widać też przy prawej krawędzi; tam jest ukryta, a wjeżdżającą literę pokazuje jeden sprite. Szare tło panelu to warstwa samej rzeki, której cztery kolory Copper na liniach panelu zmienia na szare; wskazówka paliwa pojawia się nad szarością, ale pod literami, jak na Atari.

**Na TS-Conf** panel to też warstwa kafelków, jak na Nexcie: jego litery rysuje się raz jako kafelki przy starcie programu, a gra pisze tylko, który kafelek gdzie stoi. Jego pierwszy wiersz i przewijany napis leżą kilka punktów niżej niż wiersz kafelków, więc mają własne kafelki narysowane o tyle niżej: warstwy nigdy nie trzeba przesuwać w górę ani w dół. Przewijany napis to pierścień 32 liter na mapie szerokiej na 512 punktów; przerwanie ustawia, skąd go pokazywać, więc pisze się tylko wchodzącą literę. Druga warstwa kafelków daje szarość pod literami (i czerń nad rzeką), a wskazówka i logo to sprite'y nad nią.

**Na Pentagonie** panel to trzy wiersze liter pod rzeką, każda litera szeroka na 12 punktów, zrobiona przy starcie z litery Atari; litera jest pisana na ekran tylko wtedy, gdy się zmienia, kilka na klatkę, a wskazówka paliwa jest rysowana na wskaźniku. Nie ma przewijanego napisu ani logo: kosztowałyby więcej czasu, niż Pentagon ma.

Obrazy mają 320 punktów szerokości: wszystko, co maszyny umieją narysować, jest w środku, a wokół tylko jeden kolor (ramka). Obraz Atari jest trochę szerszy: rzeka i panel o 8 jego pikseli z lewej, przewijany napis o mniej więcej 3 jego litery. Dlatego w trybie demonstracyjnym przewijany tekst jest obcięty na brzegach.

## Dźwięk

Układ dźwiękowy Atari, POKEY, ma cztery kanały. Każdy odlicza szybki zegar (64 000 tyknięć na sekundę) w dół od liczby, którą ustawia gra, i za każdym razem, gdy licznik się wyczerpie, daje impuls; co robi impuls, zależy od innego ustawienia: przełączyć wyjście kanału (czysty ton, tym wyższy, im mniejsza liczba) albo wziąć bit z jednego z rejestrów przesuwnych POKEY, które dają długi, losowo wyglądający strumień bitów (szum: silnik, wybuchy). Każdy kanał ma też głośność. Sama gra ustawia te liczby tylko raz na klatkę: wysokość silnika z prędkości, opadający gwizd pocisku czołgu, syk wybuchu.

Żadna z maszyn nie ma POKEY, ale obie potrafią grać strumień liczb przez DAC (port, w którym liczba staje się napięciem, więc strumień liczb to fala dźwiękowa). Dlatego wyjście POKEY liczy program, około 15 800–15 900 liczb na sekundę, około 320 na klatkę, i zostawia je w pierścieniu pamięci, który potem sprzęt sam gra w kółko.

Liczenie fali tyknięcie po tyknięciu byłoby o wiele za wolne. Zamiast tego każdy kanał skacze od impulsu do impulsu: wie, ile próbek dalej jest jego następny impuls, a między impulsami jego wyjście się nie zmienia. Tam, gdzie wyjście się włącza lub wyłącza, pisze do pierścienia „+ głośność” albo „− głośność”; na końcu jedno przejście sumuje to w falę. Pierścień jest utrzymywany dwie klatki przed miejscem, w którym jest grany: liczby klatki powstają zaraz, gdy jej obraz pojawia się na ekranie, więc szumy brzmią mniej więcej klatkę (pięćdziesiątą część sekundy) po obrazie. DAC przyjmuje jeden bajt, od 0 do 255: cztery kanały na pełnej głośności by go przekroczyły, więc liczby są skalowane, żeby się zmieściły (gdy dwa wybuchy spotykają się z szumem silnika, najgłośniejsze momenty gry).

**Na Next** program sam liczy falę, a gra ją jego DMA (urządzenie, które samo kopiuje bajt z pamięci do DAC co 1/15 909 sekundy). Czyste tony (sygnały, tankowanie, strzały, gwizd pocisku) omijają to wszystko: Next ma też układy dźwiękowe AY, które same robią dokładnie taką prostokątną falę, więc te kanały POKEY są po prostu oddawane AY z przeliczoną wysokością i głośnością. Do DAC idą tylko szumy (silnik, wybuchy, rakieta helikoptera). To kosztuje około 22 000 taktów procesora na klatkę, 4% pięćdziesiątej części sekundy; najbardziej zajęte (silnik, wybuch, strzały i rakieta naraz) mniej więcej dwa razy tyle. DMA czyta pamięć przez te same okna co procesor: gdy kod na chwilę wstawiał do okna pierścienia inny kawałek pamięci, DMA grał właśnie jego, trzask co klatkę, więc gdy dźwięk gra, nic nie może tam trafić.

**Na TS-Conf** czyste tony idą na jej dwa układy AY, jak na Next, a reszta działa na karcie General Sound. Gdy gra startuje, wkłada do karty mały program (ten sam kod robiący falę co na Next), a potem tylko wysyła karcie osiem liczb POKEY raz na klatkę; własny Z80 karty robi falę szumów, a jej własne przerwanie gra ją, 15 820 liczb na sekundę, do jej DAC. Główny procesor wydaje na dźwięk około 5 000 taktów na klatkę, głównie czekając, aż karta odbierze każdą liczbę. Bez karty gra Covox (niżej).

**Na TS-Conf z Covox** (gdy start nie znajduje General Sound) nie ma drugiego procesora, więc pracę karty robi główny: raz na klatkę uruchamia ten sam kod robiący falę do pierścienia w swojej pamięci, jak karta, a czyste tony idą na AY, jak z kartą. Żeby to grać, na port Covox trzeba dawać liczbę 15 800 razy na sekundę, więc przerwanie płyty jest ustawione, by przychodziło w każdej linii ekranu, 320 razy na klatkę, i za każdym razem wysyła następną liczbę. To około szóstej części czasu procesora przy 14 MHz i jedna trzecia przy 7, gdzie gra jeszcze nadąża; przy 3,5 MHz byłyby to prawie dwie trzecie, więc tam Covox milczy i grają tylko tony AY. DMA płyty co klatkę czyści nową część pierścienia, więc procesor tylko liczy falę. Tak wszystkie trzy sposoby działają jednakowo: zaraz gdy obraz pojawia się na ekranie, jego tony idą na AY i powstają jego liczby, dwie klatki przed graniem.

**Na Pentagonie** nie ma DAC ani czasu na robienie fali, więc grają tylko czyste tony, na jego jedynym AY: piski startu, silnik, strzały, rakiety. Szumy (wybuchy, szum rzeki) milczą.

## Przerwania

**Na Nexcie** nie używa się ich wcale. To, co robił DLI Atari, wylicza się z góry, gdy jeszcze widać poprzedni obraz. To, co musi się zmienić na danym wierszu prawdziwego ekranu (kolory panelu i wiersze jego liter), pisze się do listy Coppera, a Copper, który nigdy nie pomija wiersza, to robi. Procesor musi tylko patrzeć, na którym wierszu jest promień, by przełączyć się na nową klatkę pod przewijanym napisem, gdzie na ekranie nic się nie zmienia. Dźwięk też ich nie potrzebuje: gra go DMA bez procesora.

**Na TS-Conf**, bez Coppera, przerwanie robi to niewiele, co musi się stać na danym wierszu: przychodzi raz przy przewijanym napisie, by ustawić, skąd go pokazywać, i raz na końcu klatki, by powiedzieć programowi, że klatka się skończyła. Zmiana działa na końcu wiersza, więc nie ma znaczenia, jak długo przerwanie idzie.

**Na Pentagonie** przerwanie tylko zaznacza początek klatki; nic się w nim nie robi. Jego ekran nie ma drugiej strony, na której można by rysować, gdy pokazywana jest druga, więc obraz jest rysowany wprost na pokazywany ekran, za wiązką: każda linia ekranu jest pisana dopiero po tym, jak wiązka ją minęła, i skończona, zanim wiązka wróci do niej klatkę później. Program zaczyna obraz w chwili wyliczonej z pracy, która była przed nim (na Spectrum nic nie podaje czasu), z wyłączonymi przerwaniami, żeby nic go nie zatrzymało po drodze. Dlatego obraz nigdy się nie rwie ani nie migocze.

## Start

**Na Next** program wczytuje obraz kartridża, River_Raid.rom, z własnego folderu przez DOS Next.

**Na TS-Conf** program uruchamia się z Wild Commandera, który nie daje mu ani folderu, ani DOS, więc sam czyta kartę SD (FAT16 lub FAT32) i szuka na niej River_Raid.rom, najpierw w katalogu głównym, potem w każdym folderze. Gdy pracuje, ekran pozostaje czarny. Bez pliku mówi o tym na środku ekranu, czcionką i kolorami Atari, i po naciśnięciu klawisza szuka ponownie.

**Na Pentagonie** gra to dyskietka TR-DOS: program ładuje się sam, potem szuka na stacjach A i B obrazu kartridża jako pliku RIVERRAI.D i prosi o niego, jeśli go tam nie ma.

## Czas

Wszystko to musi się zmieścić w pięćdziesiątej części sekundy.

**Na Nexcie** przy 28 MHz, mniej więcej szesnaście razy szybciej niż Atari, przeciętna klatka zajmuje teraz około 12% czasu, jaki może; najcięższa, jaką da się wymusić na programie (każdy slot wroga zajęty, lot z pełną prędkością i ciągłe strzelanie, od mostu 80), około 29% (32% w NTSC). Więc działa też przy 14 MHz, najcięższe klatki tam około 54%. Najwięcej czasu w najcięższych klatkach idzie na dźwięk, rozmieszczanie wrogów i kolizje. Program sam przełącza Nexta na 28 MHz; prawdziwy Next przy 28 MHz co jakiś czas każe procesorowi czekać na pamięć, co rdzeń emulatora powinien uwzględniać, ale na prawdziwym sprzęcie tego nie sprawdzono.

**Na TS-Conf** przy 14 MHz przeciętna klatka zajmuje około 13% swojego czasu, najcięższe sceny około 21% średnio i 27% najwyżej. Przy 7 MHz najcięższe zajmują najwyżej 46%, a przy 3,5 MHz nadąża nawet lot z pełną prędkością od mostu 80, ze wszystkimi slotami zajętymi: najwyżej około 92% klatki, bez spóźnień. Z Covox, razem z jego przerwaniem, najcięższe zajmują najwyżej 46% przy 14 MHz, a przy 7 MHz w locie od mostu 80 do 169 do 97%: i wciąż bez spóźnień.

**Na Pentagonie** przy 3,5 MHz praca obrazu, dwie klatki gry, musi zmieścić się w dwóch pięćdziesiątych sekundy. W trybie attract niemal zawsze się mieści: 25 obrazów na sekundę, gra 48,7 klatki z 50. Od mostu 80, przy wszystkich slotach zajętych, około 22 obrazów i 44 klatek gry na sekundę: gdy praca obrazu się nie mieści, zajmuje po prostu trzy klatki, a gra idzie o tyle wolniej. Ćwierć pracy wolnego obrazu idzie na wykonanie linii rzeki, jedna ósma na rysowanie obiektów.

Nie zawsze było tak szybko. Odgrywanie DLI Atari takt po takcie, z rejestrami kolizji emulowanymi wiersz po wierszu, zajmowało średnio około 60% klatki Nexta i do 88%; przy zatłoczonych mostach klatka często się spóźniała. Potem krok po kroku, najpierw w porcie C++ i za każdym razem sprawdzane z oryginałem: takty porzucono poza kilkoma regułami; wrogowie stali się gotowymi wielokolorowymi sprite'ami; pozostałe sprite'y brano stamtąd, gdzie postawiła je gra, zamiast ich szukać; kolizje liczono z wierszy sprite'ów; pętla DLI stała się rozkładem; wszystkie obrazy sprite'ów robiono przy starcie; panel i przewijany napis pisano tylko tam, gdzie się zmieniają; DLI odszedł całkiem, kolizje to zwykła geometria z „czy to w ogóle blisko?” najpierw; i wreszcie wiersze rzeki stały się kilkoma liczbami zamiast bajtów, dekoracje sprite'ami, a każdy sprite dostał stałe miejsce. Dopiero gdy DLI odszedł, powstał port na TS-Conf, na tym samym kodzie. Spóźniona klatka jest po prostu pokazywana dwa razy: od procesora zależy tylko szybkość, nie to, co dzieje się w grze.

## Skąd wiemy, że to jest dobrze

Każdą zmianę tego, co robi gra, robi się najpierw w porcie C++ i tam porównuje z oryginalną grą w emulatorze Atari: po każdej klatce cała pamięć Atari (najnowszy wiersz rzeki, każdy obiekt, wynik, paliwo, kolizje), oraz rzeka tak, jak jest narysowana, wobec ekranu oryginału, punkt w punkt.

Potem porty, każdy w emulatorze swojej maszyny (rdzenie Nexta i TS-Conf z Xpeccy+, ten TS-Conf z jego General Sound): po każdej klatce kopia pamięci Atari jest porównywana z portem C++, a także kolory każdego wiersza rzeki, kolor brzegu wiersz po wierszu i liczby karty dźwiękowej; i cały obraz każdej klatki, punkt w punkt. Setki tysięcy klatek gier prostego gracza-robota, od pierwszego mostu do mostu 200 (robotowi można zabronić rozbijania się, po obu stronach, by doszedł tak daleko), są zgodne. TS-Conf sprawdzono na razie tylko w emulatorze, nie na prawdziwej płycie. Port na Pentagona jest sprawdzany tak samo, w rdzeniu Pentagon z Xpeccy+; tam kod każdej linii rzeki jest dodatkowo odczytywany z powrotem i porównywany z linią, z której powstał. Jego też dotąd uruchamiano tylko w emulatorze.

Jedna różnica wobec oryginału jest znana i wybrana: kolizje (wyżej, trafienie lub rozbicie o klatkę wcześniej mniej więcej w jednej klatce na tysiąc). Własny sposób Atari zachowano na gałęzi portu C++, który wciąż można sprawdzać z oryginałem.
