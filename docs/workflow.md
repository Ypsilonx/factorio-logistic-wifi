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

## Stavění a bourání podle priority

Signály **„Wi-Fi: stavět“** a **„Wi-Fi: bourat“** s kladnou hodnotou řeknou vysílači, aby si ve své oblasti převzal duchy, nebo
věci označené k bourání. Hodnota je priorita.

- V překryvu pracuje Wi-Fi s vyšší prioritou, i když zrovna nemá roboty. Při shodě ta, která si práci vzala první.
- Převzatou práci pole nedělá. Na čem už robot pole pracuje, to dokončí. Bez signálu nebo bez proudu se práce vrátí poli.
- Materiál na duchy objedná vysílač z pole vždy, i když je „Doplňovat z pole“ vypnuté. Wi-Fi na to stačí stavební roboti.
- Zbourané věci skončí ve skladové bedně té Wi-Fi. Když žádnou nemá, vysílač je pošle do pole; po tu dobu do pole odcházejí
  i věci z jejích aktivně nabízejících beden.
- Hotová budova patří hráči. Roboporty, vysílače a nabíječky bourá vždy pole.
- Plánovač bourání funguje i na bedny s číslem a na převzatou práci. Po zrušení bourání se bedně vrátí její číslo.
- Bourání převzaté Wi-Fi má na budově stejný červený křížek jako bourání v poli.
- Plánovač vylepšení funguje i na bedny s číslem. Vylepší je stavební roboti jejich Wi-Fi, novou bednu si vysílač objedná
  z pole a starou tam vrátí. Číslo, požadavky i obsah zůstanou. Když Wi-Fi nemá stavební roboty, panel vysílače to napíše.
  Bedny se značí už během tažení; zmenšení plochy, Shift nebo zrušení výběru označení vrátí. Vysílač a nabíječka se nevylepšují.
- Opravy poškozených budov a vylepšování všeho ostatního dělá dál jen pole.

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

## Čtení zásob na drát

- Roboport pole čte jen zásoby pole, vysílač jen zásoby své Wi-Fi. Rozhoduje číslo bedny, ne její místo.
- Na společném drátu se obě čísla sečtou. Kdo je chce rozlišit, vede je zvlášť, třeba červeným a zeleným drátem.
- Čtení je ve vysílači po postavení vypnuté, zapne se v jeho okně. Obsah pak jde na stejné dráty, ze kterých vysílač čte
  příkazy: roboti ležící v bednách té Wi-Fi by se brali jako požadavek na půjčení robotů.

## Z Wi-Fi zpět do pole

- Výrobky pro všechny dávej do nabízející bedny, která patří **poli**, i když stojí uprostřed Wi-Fi.
- Zboží z bedny Wi-Fi vrátí obrácený přechod: bedna Wi-Fi → překladač → nabízející bedna pole.

## Roboti

- Parkují v roboportech pole. Wi-Fi si řekne o počet v okně vysílače („Požadovat roboty“) nebo signálem na drátu (např.
  `stavební robot = 50`); přijde-li obojí, platí pro daný druh robota signál. Volní roboti přiletí a začnou pracovat.
- Požadavek v bedně sám roboty nepřivolá. Panel vysílače ukazuje počty robotů, přijaté signály a důvod, proč se nic neděje.
- Po snížení nebo zrušení požadavku se přebyteční do pár vteřin vrátí. Kdo něco nese, nejdřív to doručí.
- Roboti, které hráč vloží do vysílače ručně, jsou **stálí** a nevracejí se. Do požadovaného počtu se počítají.
- Když roboti nestačí, dostane je ta Wi-Fi, která si o ně řekla dřív.
- Nabíjejí se ve vysílači a ve Wi-Fi nabíječkách, ne v roboportech pole.

## Příklad: výroba ozubených kol

1. V poli je sklad železa v běžných nabízejících bednách.
2. Hráč postaví vysílač „Výroba“ a pošle mu signál `logistický robot = 20`.
3. U továrny postaví poptávkovou bednu na 300 železa, přiřadí jí číslo „Výroby“ a u vysílače zapne „Doplňovat z pole“.
4. Vysílač železo objedná z pole a roboti „Výroby“ ho dovezou k továrně.
5. Hotová kola dá překladač do nabízející bedny, která zůstala v poli. Jsou k dispozici všem.

## Příklad: oprava zdi při poplachu

1. „Zeď“ má normálně 0 robotů.
2. Poplach pošle na vysílač `stavební robot = 50` a `Wi-Fi: stavět = 10`.
3. Roboti přiletí, postaví zničené části zdi a po skončení poplachu odletí zpět do pole.

## K dořešení jednotlivě

- Priorita mezi Wi-Fi, když v poli není dost robotů pro všechny.
- Vlaky: vykládka a nakládka ve Wi-Fi, komu patří bedny ve stanici.
- Další situace doplňovat sem, jakmile se k nim dostaneme.
