# Stav projektu

Aktualizováno: 2026-12-30

## Cíl

Verze 0.1: Wi-Fi zóny uvnitř roboportího pole řízené signály (podrobně ve specu).

## Hotovo

- Základ z forku `loginetchannels-21` 2.0.3, přejmenovaný, s češtinou.
- Ověřeno headless v 2.1.28: načtení (vanilla i Space Age), oddělení sítí, synchronizace bonusů, převzetí kanálů
  a popisků z forku a ze simulovaného `LogiNetChannels` (fork pod původním jménem, ne skutečný save z 2.0).
- Kostra jako u ostatních modů: jednotkové a integrační testy (vanilla i Space Age prochází), balení, publikace, tipy ve
  hře, remote rozhraní `logistic-wifi`, dokumentace a text na portál.

## Další krok

1. Task 1 z `docs/plans/2026-12-30-wifi-v0.1.md`: Wi-Fi vysílač.
2. Ruční vyzkoušení převzatých oken a nástroje ve hře (headless ověřit nejde).

## Otevřené otázky / slepé uličky

- Před vydáním: vlastní `thumbnail.png` a `graphics/tech.png` (zatím převzaté), GitHub repo (v `tools/publish.sh` je
  předběžně `Ypsilonx/factorio-logistic-wifi`, ještě neexistuje).
- Vlaky a stanice ve Wi-Fi: vyřešit samostatně.
- Okna se kontrolují každý tick pro každého hráče (`show_hide_guis`) – nahradit událostmi.
- `on_mod_item_opened` vypisuje ladicí text do chatu (převzato).
- Robot se do jiné sítě přesune změnou `force`; samotný zápis `logistic_network` na síť cizí force skončí chybou.
- ❌ Jedna bedna ve více sítích přímo – engine to neumí (ani `linked-container`, `proxy-container`); řešení přes vysílač je ve specu.
- ❌ Přímé příkazy vanilla robotům – API je neumí (`robot_order_queue` je jen ke čtení).
