# Stav projektu

Aktualizováno: 2026-12-31

## Cíl

Verze 0.1: Wi-Fi zóny uvnitř roboportího pole řízené signály (podrobně ve specu).

## Hotovo

- Základ z forku `loginetchannels-21` 2.0.3, přejmenovaný, s češtinou.
- Ověřeno headless v 2.1.28: načtení (vanilla i Space Age), oddělení sítí, synchronizace bonusů, převzetí kanálů
  a popisků z forku a ze simulovaného `LogiNetChannels` (fork pod původním jménem, ne skutečný save z 2.0).
- Kostra jako u ostatních modů: jednotkové a integrační testy (vanilla i Space Age prochází), balení, publikace, tipy ve
  hře, remote rozhraní `logistic-wifi`, dokumentace a text na portál.
- Task 1 plánu: Wi-Fi vysílač (entita, předmět, recept, výzkum, vlastní grafika z Blenderu). Po postavení dostane volnou
  síť, po odstranění se záznam uklidí, duch po zničení patří hráči. Vzhled ověřen snímkem ze hry ve dne i v noci.
- Task 2 plánu: nastavitelná oblast vysílače (šířka × výška, posun, největší obsah v nastavení mapy), panel vedle okna
  vysílače a obrys oblasti. Ověřeno testy i klikáním ve hře.
- Task 3 plánu: půjčování robotů podle signálu (`scripts/robots.lua`, `scripts/commands.lua`), testy ve vanille i Space Age.
  Ručně vložení roboti jsou stálí. Ve hře zatím nevyzkoušel uživatel; priorita mezi zónami při nedostatku robotů chybí.
- Malý rámeček uprostřed vysílače: hra zvýrazňuje i skryté entity s nulovým výběrem. Skryté entity proto mají stejný výběr
  jako vysílač a nejnižší prioritu (`scripts/hidden.lua`). Čeká na potvrzení od uživatele ve hře.
- Task 4 plánu: zásobování z pole přes tři skryté bedny ve vysílači (`scripts/supply.lua`) a Wi-Fi nabíječka.
- Task 5 plánu: stavění a bourání podle priority ze signálů (`scripts/jobs.lua`), materiál na duchy z pole, zbourané věci do pole,
  plánovač hráče i na bedny s číslem (`scripts/planner.lua`). Ověřeno testy (vanilla i Space Age) a myší ve hře; uživatel zatím nezkoušel.
- Roboty přivolá i požadavek v okně vysílače (signál má přednost), panel ukazuje stav a překážku. Ověřeno testy a snímky okna.
- Čísla Wi-Fi: pole 0, vysílače od 1; číslo v rámečku budovy (`scripts/badges.lua`), ovladač s kalkulačkou
  (`scripts/number_tool.lua`), změna čísla v okně vysílače i s jeho bednami. Wi-Fi je ve výchozím stavu uzavřená, doplňování
  z pole se zapíná ve vysílači. Převzatá okna s posuvníkem odstraněna. Ověřeno testy i klikáním ve hře.
- Blueprinty: čísla, oblast a doplňování cestují v tagu `lw` (`scripts/blueprints.lua`), vložený vysílač dostane nové číslo
  i se svými bednami. Číslo přežije i zničení a přestavbu. Ověřeno testy i kopírováním myší.
- Barvy: každá Wi-Fi má barvu podle čísla (`scripts/colors.lua`, deset barev dokola), oblast má průhlednou výplň a její budovy
  barevný rámeček. Ověřeno snímky ze hry.
- Nový vzhled vysílače: kulatý, šikmá anténa, otevírací poklop (`door_animation_up`) a pulzující světlo (`base_animation`),
  ověřeno snímky ze hry.
- Oblast řízená signály šířka, výška, posun doprava, posun dolů (`prototypes/signals.lua`, čte `scripts/commands.lua`). Signál má
  přednost před ručním nastavením (`zone.manual`), neplatná kombinace nechá poslední platnou oblast. Panel ukazuje ikonu
  a hodnotu signálu. Ověřeno testy (vanilla i Space Age) a snímky ze hry.
- Jméno Wi-Fi (`zone.name`, i s ikonami): zadává se v panelu, ukazuje se u vysílače a v hláškách ovladače, cestuje v blueprintu.
  Číslo je v panelu zamčené, odemkne ho tužka i s vysvětlením, jak po ruční přestavbě připojit bedny. Ověřeno testy.
- Wi-Fi na mapě (`scripts/map_view.lua`): barevné oblasti s číslem a jménem, každý hráč je přepíná tlačítkem v liště zkratek.
  Ověřeno testy a snímky mapy.
- Task 6 plánu: červený křížek na bourání převzatém Wi-Fi (`scripts/crosses.lua`) a plánovač vylepšení na bednách s číslem
  (`scripts/planner.lua`, `scripts/upgrades.lua`). Ověřeno testy (vanilla i Space Age) a skutečnou myší ve hře.
- Task 7 plánu, vše kromě publikace: tipy ve hře a návod česky i anglicky, text na portál, vlastní ikona převzatého výzkumu,
  výkonový test (`docs/development.md`), testy s cizími mody (sklady, Bob, Pyanodon) a revize kódu. Opraveno: výkonové
  špičky, výzkum dřív než suroviny u overhaulů, hláška o limitu při založení hry, vysílače po snížení limitu.
- Tipů ve hře je osm i s titulním, mají živé ukázky (`logistic-wifi/simulations/`) a kratší texty česky i anglicky. Ověřeno snímky ze hry.
  Čtyři ukázky jsou i jako GIF v `docs/portal/tip-*.gif` a v `docs/mod-portal.md`; odkazují na větev main na GitHubu, proto před
  publikací nejdřív push. Ukázka odhalila chybu ovladače: pravé tlačítko vracelo do pole i skryté dílky oblasti. Opraveno, hlídá jednotkový test.
- GitHub: https://github.com/Ypsilonx/factorio-logistic-wifi (veřejný).

## Další krok

1. Uživatel projde ruční kontrolu v `docs/development.md` a schválí texty.
2. Publikace na portál (`tools/publish.sh --new`, nejdřív `--dry-run`) jen na výslovný pokyn; jméno modu je pak neměnné.
   Předtím nahrát repo na GitHub, popis na portálu odkazuje na návod.

## Otevřené otázky / slepé uličky

- V ukázkách tipů se výběr tažením uzavře až s dalším pohybem kurzoru a `game.simulation.write` do kalkulačky nepíše (klikat na tlačítka).
- Snímky a GIF pro mod portál jsou v `docs/portal/`; chybí snímek stavění podle priority a mapy.
- Výběr plochy plánovačem vylepšení hra modu neohlásí. Mod proto zapíná `send_pre_selection_events` na `upgrade-planner` a značí
  bedny průběžně při tažení; puštění tlačítka se nepozná, v multiplayeru hra tyto události nezaručuje. Ctrl+Z nejspíš nefunguje.
  Duchy převzaté Wi-Fi plánovač vylepšení nezmění.
- Bedny z jiných modů: číslo dostane vše typu `logistic-container`/`infinity-container`, i větší (zkoušena vlastní 4 × 4).
  Obyčejné bedny (`container`) v logistické síti nejsou. Se skutečnými mody ověřeno v testech;
  slučování beden ve WideChestsLogistic na bednách s číslem ne.
- Čtení zásob Wi-Fi na drát zůstává na hráči (vysílač, výchozí vypnuto), popsat v nápovědě; testem ověřeno, že vysílač i roboport čtou jen svou síť
  (do „Roboporty v síti“ se vysílači počítají i skryté dílky oblasti). Odloženo:
  čtení přes nabíječku, která příkazy nečte a stačilo by jí povolit drát.
- Zkouší uživatel ve hře: Ctrl+Z po položení duchů, které už převzala Wi-Fi, a Ctrl+X na budovách s číslem.
- `cancel_deconstruct_area` s hráčem jiné force shodí hru; testy bez hráče to nezachytí, akce hráče zkoušet přes `tools/ui-check`.
- Při stavbě vysílače se neukazuje výsledná oblast (jen po najetí myší nebo otevření). Rozhodnuto: nový vysílač
  dál začíná s oblastí 32 × 32 (`DEFAULT_SIDE` v `scripts/area.lua`), náhled se nedělá.
- Vysílač bez proudu ztratí nabíjení, ale dílky oblasti síť drží dál.
- Žluté čáry z vysílače do roboportů pole znamenají, že vysílač je v síti 0 (hlavní pole). Příčina opravena: převzatý
  panel při zavření zapisoval neaktuální číslo sítě (přechod z roboportu rovnou na vysílač), viz `on_gui_opened`.
- Čáry jdou vyfotit jen z okna hry se skutečným kurzorem; `take_screenshot` je nekreslí.
- Popisky sítí z původního modu zůstaly v uložených hrách (`storage.channel_labels`), do jmen Wi-Fi se zatím nepřevádějí.
- Na české klávesnici horní řada kláves nepíše číslice; v kalkulačce pomůže numerická klávesnice nebo tlačítka.
- Signál s hodnotou 0 hra neposílá, nulový posun signálem proto znamená „platí ruční hodnota“. Patří do nápovědy.
- Otočený blueprint bez očíslovaných beden nechá oblast neotočenou, protože otočení není z čeho poznat.
- Zkouší uživatel ve hře: návrat zbourané budovy přes Ctrl+Z a výměna bedny za jiný typ (rychlé nahrazení), číslo se může ztratit.
- Vlaky a stanice ve Wi-Fi: vyřešit samostatně.
- Robot se do jiné sítě přesune změnou `force`; samotný zápis `logistic_network` na síť cizí force skončí chybou.
- Oblasti jsou jen na mapě; po přiblížení do detailu (vzdálený pohled) je hra nekreslí, tam slouží najetí myší nebo ovladač.
- ❌ Navázat zobrazení na tlačítko mapy „Logistické sítě“ – `map_view_settings` jde jen zapisovat, stav tlačítka mod nezjistí.
  Ani přidat vlastní tlačítko do panelu mapy vpravo nahoře nejde; uživatel rozhodl nechat ho v liště zkratek dole.
- ❌ Popisky na mapě se stálou velikostí (`scale_with_zoom`) – v minimapě se slijí přes sebe.
- ❌ Jedna bedna ve více sítích přímo – engine to neumí (ani `linked-container`, `proxy-container`); řešení přes vysílač je ve specu.
- ❌ Přímé příkazy vanilla robotům – API je neumí (`robot_order_queue` je jen ke čtení).
