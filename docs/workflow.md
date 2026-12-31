# Jak se s Wi-Fi hraje

Popis cílového chování z pohledu hráče. Technické řešení je v `docs/specs/2026-12-30-wifi-zony-design.md`,
co z toho už existuje, říká `STATUS.md`.

## Základní pravidla

1. Běžné roboporty tvoří jedno velké **pole**. V něm jsou společní roboti a společný sklad.
2. **Wi-Fi** vznikne postavením vysílače uvnitř pole. Wi-Fi může být víc a mohou se překrývat.
   Tvar oblasti si hráč nastaví, třeba 5 × 20 podél výrobní linky; omezený je jen celkový obsah.
3. Bedna i robot patří vždy **právě jedné síti**: poli, nebo jedné Wi-Fi. **Nerozhoduje, kde bedna stojí, ale které
   síti patří.** Pole má vždy číslo 0, vysílače od 1 výš. Nová bedna patří poli, do Wi-Fi ji hráč přiřadí číslem.
4. **Co má být pro všechny, nech v poli. Do Wi-Fi přepni jen to, co má být pouze pro ni.**

![Jedno pole a tři Wi-Fi](img/wifi-prehled.jpg)

## Bedny

| Bedna | Patří | Kdo ji obsluhuje |
|---|---|---|
| nabízející, skladová (výchozí) | poli | roboti pole; přes vysílače zásobuje i Wi-Fi se zapnutým doplňováním |
| nabízející přepnutá do Wi-Fi | té Wi-Fi | jen její roboti, pole ji nevidí |
| poptávková (výchozí) | poli | roboti pole |
| poptávková přepnutá do Wi-Fi | té Wi-Fi | jen její roboti |

Každá Wi-Fi má podle čísla svou barvu. Po najetí myší na vysílač nebo jeho bednu se vybarví celá oblast a všechny budovy
té Wi-Fi dostanou barevný rámeček s číslem vlevo dole.

## Přiřazování Wi-Fi ovladačem

Ovladač je v liště zkratek. S ním v ruce jsou vidět všechny oblasti a čísla všech budov, i nuly.

- **Klik na bednu nebo tažení přes víc beden** otevře kalkulačku; číslo se potvrdí Enterem. Neexistující Wi-Fi nejde zadat.
- **Klik na vysílač** převezme jeho číslo, další bedny stačí jen klikat. Platí do odložení ovladače.
- **Pravé tlačítko** vrátí bednu poli. **Shift + klik** otevře kalkulačku i s převzatým číslem.
- Číslo vysílače se mění v jeho okně po kliknutí na tužku a jeho bedny a nabíječky se přečíslují s ním. Nula ani cizí
  číslo nejde zadat.
- **Ručně přestavěný vysílač** dostane nejspíš nové číslo. Stačí mu vrátit původní a bedny se připojí samy, nebo je
  přiřadit znovu ovladačem. U blueprintu s bednami není potřeba nic.
- Wi-Fi jde v okně vysílače **pojmenovat** (třeba „Zpracování oceli“, i s ikonou). Jméno je jen popisek a ukazuje se
  u vysílače a v hláškách ovladače.
- Bedna mimo oblast svého vysílače čeká; vysílač ukáže, kolik jich je.

## Oblast řízená signály

Oblast se nastavuje v okně vysílače, nebo ji řídí obvodová síť čtyřmi signály: **šířka, výška, posun doprava, posun dolů**
(záporný posun = doleva a nahoru). Vysílač je čte jednou za sekundu.

- Signál má přednost před ručním číslem, a to pro každý rozměr zvlášť. Po jeho zrušení se vrátí ruční hodnota.
- Hodnota 0 je totéž co žádný signál. Kdo chce signálem vracet posun na nulu, nechá ruční posun na 0.
- Když signály zadají neplatnou oblast (moc velkou nebo malou), platí dál ta předchozí a okno vysílače to ohlásí.
- Blueprint si pamatuje ruční nastavení, ne hodnoty ze signálů.

## Wi-Fi na mapě

Mapa ukazuje oblast každé Wi-Fi v její barvě s číslem a jménem. Zapíná a vypíná se tlačítkem **Wi-Fi na mapě** v liště
zkratek, každý hráč zvlášť; na začátku je zapnutá. Bedny se na mapě nekreslí.

## Blueprinty

- Vložený vysílač dostane **nové volné číslo** a bedny a nabíječky ze stejného blueprintu ho převezmou. Přenese se
  i jméno, oblast a volba „Doplňovat z pole“. Otočený nebo převrácený blueprint otočí i oblast (pozná se podle beden s číslem).
- Bedna zkopírovaná bez vysílače si číslo nechá, jen když ji vložíš do oblasti téhož vysílače. Jinde patří poli.
- Budova zničená nepřítelem si po přestavbě roboty číslo nechá.

## Suroviny z pole do Wi-Fi

![Dvě cesty surovin](img/wifi-detail.jpg)

Wi-Fi je ve výchozím stavu **uzavřená**: její bedny si vyměňují zboží jen mezi sebou.

- **Automaticky přes vysílač (1 → 2):** po zapnutí volby „Doplňovat z pole“ v okně vysílače vysílač zjistí, co bednám jeho Wi-Fi chybí, objedná to z pole a roboti Wi-Fi
  to rozvezou.
- **Vlastní přechod (A → B):** poptávková bedna pole → překladač → nabízející bedna Wi-Fi. Hodí se, když chce hráč
  mít zásobu Wi-Fi pod kontrolou.

## Z Wi-Fi zpět do pole

- Výrobky pro všechny dávej do nabízející bedny, která patří **poli**, i když stojí uprostřed Wi-Fi.
- Zboží z bedny Wi-Fi vrátí obrácený přechod: bedna Wi-Fi → překladač → nabízející bedna pole.

## Roboti

- Parkují v roboportech pole. Wi-Fi si řekne o počet (např. `stavební robot = 50`), volní roboti přiletí a začnou
  pracovat. Po zrušení požadavku dokončí práci a odletí zpět nebo do jiné Wi-Fi.
- Roboti, které hráč vloží do vysílače ručně, jsou **stálí** a nevracejí se. Do požadovaného počtu se počítají.
- Když roboti nestačí, dostane je dřív Wi-Fi s vyšší prioritou.
- Nabíjejí se ve vysílači a ve Wi-Fi nabíječkách, ne v roboportech pole.
- Signály „Stavět“ a „Bourat“ s prioritou určí, která Wi-Fi staví a bourá.

## Příklad: výroba ozubených kol

1. V poli je sklad železa v běžných nabízejících bednách.
2. Hráč postaví vysílač „Výroba“ a pošle mu signál `logistický robot = 20`.
3. U továrny postaví poptávkovou bednu na 300 železa, přiřadí jí číslo „Výroby“ a u vysílače zapne „Doplňovat z pole“.
4. Vysílač železo objedná z pole a roboti „Výroby“ ho dovezou k továrně.
5. Hotová kola dá překladač do nabízející bedny, která zůstala v poli. Jsou k dispozici všem.

## Příklad: oprava zdi při poplachu

1. „Zeď“ má normálně 0 robotů.
2. Poplach pošle na vysílač `stavební robot = 50` a `Stavět = 10`.
3. Roboti přiletí, opraví zeď a po skončení poplachu odletí zpět do pole.

## K dořešení jednotlivě

- Vlaky: vykládka a nakládka ve Wi-Fi, komu patří bedny ve stanici.
- Další situace doplňovat sem, jakmile se k nim dostaneme.
