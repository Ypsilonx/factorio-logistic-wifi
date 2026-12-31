# Stav projektu

Aktualizováno: 2026-12-31

## Cíl

Verze 0.1: Wi-Fi zóny uvnitř roboportího pole řízené signály (podrobně ve specu).

## Hotovo

- **Verze 0.1.0 vydaná 2026-12-31:** https://mods.factorio.com/mod/logistic-wifi, zdroj https://github.com/Ypsilonx/factorio-logistic-wifi.
  Popis a štítky mění `tools/publish.sh --details-only`, galerii `tools/portal-images.sh`. GIFy v popisu se načítají z větve main
  na GitHubu, proto po jejich změně nejdřív push.
- Obsah verze (celý plán, tasky 1–7) popisuje `logistic-wifi/changelog.txt`, chování `docs/workflow.md`.
- Před vydáním prošly jednotkové testy i integrační testy (vanilla a Space Age) v 2.1.28; dříve i testy s cizími mody a výkon
  (`docs/development.md`).
- Převzetí savů ověřeno z forku `loginetchannels-21` a ze simulovaného `LogiNetChannels` (fork pod původním jménem),
  ne ze skutečného savu z 2.0.

Uživatel ve hře ještě nezkoušel:

- půjčování robotů podle signálu (priorita mezi zónami při nedostatku robotů chybí),
- stavění a bourání podle priority,
- zda zmizel malý rámeček uprostřed vysílače (oprava ve `scripts/hidden.lua`).

## Další krok

1. Uživatel projde ruční kontrolu v `docs/development.md` (před vydáním neproběhla); nálezy opravit ve verzi 0.1.1.
2. Sledovat diskusi na portálu.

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
