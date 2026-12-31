# Návod k Logistic Wi-Fi

[English version](user-guide.en.md). Stručnou podobu najdeš ve hře v **Tipech a tricích**, skupina Logistic Wi-Fi.

![Vysílač](portal/transmitter-day.png)

## O co jde

Běžné roboporty tvoří jedno **hlavní pole**: každý robot obsluhuje každou bednu. **Wi-Fi vysílač** uvnitř pole vytvoří
samostatnou síť s vlastními bednami a roboty. Sítí může být víc a mohou se překrývat.

- Hlavní pole má vždy číslo **0**, vysílače mají čísla od **1**.
- Bedna i robot patří vždy **jedné** síti. Rozhoduje číslo, ne místo.
- Co má být pro všechny, nech v poli. Do Wi-Fi přepni jen to, co má být jen pro ni.

## První Wi-Fi

1. Vyzkoumej **Logistic Wi-Fi** a postav vysílač do oblasti roboportů. Potřebuje proud.
2. V okně vysílače si v části **Požadovat roboty** řekni třeba o 10 logistických robotů. Přiletí z roboportů pole.
3. V panelu vedle okna zapni **Doplňovat z pole**.
4. Postav poblíž přijímací truhlu a nastav v ní požadavek.
5. Vezmi z lišty zkratek **Wi-Fi ovladač**, klikni na vysílač a pak na truhlu.

Roboti Wi-Fi teď truhlu plní zbožím z hlavního pole.

## Něco nefunguje

Důvod bývá napsaný v panelu vysílače.

| Co vidíš | Co s tím |
|---|---|
| Wi-Fi nemá roboty | Nastav ve vysílači požadavek na roboty. Požadavek v bedně sám roboty nepřivolá. |
| V poli nejsou volní roboti | Přidej roboty do roboportů pole, nebo sniž požadavek jiné Wi-Fi. |
| Bednám chybí zboží | Zapni „Doplňovat z pole“, nebo dej zboží do poskytovací bedny s číslem této Wi-Fi. |
| Bedny mimo oblast | Zvětši nebo posuň oblast, nebo bednu přesuň. |
| V bednách čeká vylepšení | Přivolej do Wi-Fi stavební roboty. |

## Wi-Fi ovladač

S ovladačem v ruce jsou vidět všechny oblasti a čísla.

| Akce | Co udělá |
|---|---|
| Klik na bednu, tažení přes víc beden | otevře kalkulačku na číslo |
| Klik na vysílač | převezme jeho číslo, bedny pak stačí klikat |
| Pravé tlačítko | vrátí bedny do pole |
| Shift + klik | kalkulačka i s převzatým číslem |

Jméno a číslo Wi-Fi se mění v okně vysílače. Číslo odemkne tužka a bedny i nabíječky se přečíslují s ním.

## Oblast

Šířku, výšku a posun nastavíš v panelu vysílače, třeba 5 × 20 podél výrobní linky. Nejvyšší obsah je v nastavení mapy.

![Různé tvary oblasti](portal/area-shapes.png)

Totéž umí čtyři signály: šířka, výška, posun doprava a posun dolů (záporný doleva a nahoru).

- Signál má přednost před ručním číslem, každý rozměr zvlášť.
- **Hodnota 0 je totéž co žádný signál**, platí tedy ruční číslo.
- Neplatná kombinace nic nezmění a panel ji ohlásí.

## Roboti

O roboty si řekneš požadavkem v okně vysílače, nebo signálem na drátu (předmět robota s počtem). Přijde-li obojí, platí signál.
Po snížení požadavku se přebyteční vrátí do pole. Roboti vložení do vysílače ručně v něm zůstanou natrvalo.

Nabíjejí se jen ve své Wi-Fi. Když vysílač nestačí, postav do jeho oblasti **Wi-Fi nabíječky**.

![Nabíječka](portal/charger.png)

## Zboží

Nová Wi-Fi je **uzavřená**, její bedny si vyměňují zboží jen mezi sebou. Zboží z pole dostane dvěma způsoby:

- **Doplňovat z pole:** vysílač sám objedná, co jeho bednám chybí, a přebytek vrátí.
- **Vlastní přechod:** přijímací truhla pole → překladač → poskytovací truhla Wi-Fi.

Hotové výrobky pro všechny dávej do poskytovací truhly s číslem 0, i když stojí uprostřed Wi-Fi.

## Stavění, bourání a vylepšování

Signály **Wi-Fi: stavět** a **Wi-Fi: bourat** s kladnou hodnotou řeknou vysílači, aby si práci ve své oblasti převzal.
Hodnota je priorita: v překryvu pracuje Wi-Fi s vyšší. Bez signálu pracuje pole.

- Wi-Fi potřebuje stavební roboty. Materiál objedná z pole i s vypnutým doplňováním.
- Hotové budovy patří poli.
- Plánovač bourání i plánovač vylepšení fungují také na bedny s číslem. Vylepšená bedna si nechá číslo i požadavky.
- Opravy poškozených budov dělá jen pole.

**Příklad:** poplach pošle na vysílač u zdi `stavební robot = 50` a `Wi-Fi: stavět = 10`. Roboti přiletí, zeď opraví z duchů
a po poplachu se vrátí.

## Blueprinty a přestavba

- Vysílač z blueprintu dostane nové volné číslo a jeho bedny a nabíječky ho převezmou. Přenese se i jméno, oblast a doplňování.
- Bedna zkopírovaná bez vysílače si číslo nechá, jen když ji vložíš do oblasti téže Wi-Fi.
- Vysílač přestavěný ručně dostane nejspíš jiné číslo. Původní uvidíš po najetí na jeho bednu; napiš ho ve vysílači a bedny se připojí.

## Čtení zásob na drát

Roboport čte jen zásoby pole, vysílač jen zásoby své Wi-Fi. Ve vysílači je čtení po postavení vypnuté.

- Na společném drátu se čísla sečtou. Rozlišíš je červeným a zeleným drátem.
- Vysílač čte příkazy ze stejných drátů, na které posílá zásoby. **Roboti ležící v bednách Wi-Fi by se brali jako požadavek
  na půjčení robotů.**

## Mapa

Mapa ukazuje oblasti s čísly a jmény. Zapíná je tlačítko **Wi-Fi na mapě** v liště zkratek, každému hráči zvlášť.

## Jiné mody a známá omezení

- Číslo může dostat každá logistická bedna, i velký sklad z jiného modu. Vyzkoušeno s Warehousing, AAI Containers,
  Wide Chests Logistic, Bob's Logistics a Pyanodonem. Obyčejné sklady bez logistiky roboti neobsluhují.
- Osobní logistika používá jen hlavní pole.
- Ctrl+Z nemusí vrátit vylepšení bedny s číslem.
- Vylepšit plánovačem nejde vysílač, nabíječka ani duch, kterého už převzala Wi-Fi.
