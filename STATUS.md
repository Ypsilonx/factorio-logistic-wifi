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
- Task 1 plánu: Wi-Fi vysílač (entita, předmět, recept, výzkum, vlastní grafika z Blenderu). Po postavení dostane volnou
  síť, po odstranění se záznam uklidí, duch po zničení patří hráči. Vzhled ověřen snímkem ze hry ve dne i v noci.
- Task 2 plánu: nastavitelná oblast vysílače (šířka × výška, posun, největší obsah v nastavení mapy), panel vedle okna
  vysílače a obrys oblasti. Panel je ověřený jen testem s napodobeným GUI, vzhled ve hře zatím nikdo neviděl.
- Task 3 plánu: půjčování robotů podle signálu (`scripts/robots.lua`, `scripts/commands.lua`), testy ve vanille i Space Age.
  Ručně vložení roboti jsou stálí. Ve hře zatím nevyzkoušel uživatel; priorita mezi zónami při nedostatku robotů chybí.
- Malý rámeček uprostřed vysílače: hra zvýrazňuje i skryté entity s nulovým výběrem. Skryté entity proto mají stejný výběr
  jako vysílač a nejnižší prioritu (`scripts/hidden.lua`). Čeká na potvrzení od uživatele ve hře.
- Task 4 plánu: zásobování z pole přes tři skryté bedny ve vysílači (`scripts/supply.lua`) a Wi-Fi nabíječka. Materiál na duchy
  zatím neobjednává, přijde s taskem 5.
- Nový vzhled vysílače: kulatý, šikmá anténa, otevírací poklop (`door_animation_up`) a pulzující světlo (`base_animation`),
  ověřeno snímky ze hry.
- GitHub: https://github.com/Ypsilonx/factorio-logistic-wifi (veřejný).

## Další krok

1. Task 5 z `docs/plans/2026-12-30-wifi-v0.1.md`: stavění a bourání podle priority, včetně objednání materiálu na duchy.
2. Ruční vyzkoušení převzatých oken a nástroje ve hře (headless ověřit nejde).

## Otevřené otázky / slepé uličky

- Před vydáním: snímky a GIF pro mod portál se sbírají v `docs/portal/`; doplnit další po taskech 3–6 a vyrobit vlastní `graphics/tech.png`.
- Vysílač zatím neukládá svou síť do blueprintu (task 6) a bourání cizí sítě plánovačem hráče není ověřené (task 5).
- Při stavbě vysílače se neukazuje výsledná oblast (jen po najetí myší nebo otevření), doladit v tasku 6.
- Vysílač bez proudu ztratí nabíjení, ale dílky oblasti síť drží dál.
- Žluté čáry z vysílače do roboportů pole znamenají, že vysílač je v síti 0 (hlavní pole). Příčina opravena: převzatý
  panel při zavření zapisoval neaktuální číslo sítě (přechod z roboportu rovnou na vysílač), viz `on_gui_opened`.
- Čáry jdou vyfotit jen z okna hry se skutečným kurzorem; `take_screenshot` je nekreslí.
- Vlaky a stanice ve Wi-Fi: vyřešit samostatně.
- Okna se kontrolují každý tick pro každého hráče (`show_hide_guis`) – nahradit událostmi.
- `on_mod_item_opened` vypisuje ladicí text do chatu (převzato).
- Robot se do jiné sítě přesune změnou `force`; samotný zápis `logistic_network` na síť cizí force skončí chybou.
- ❌ Jedna bedna ve více sítích přímo – engine to neumí (ani `linked-container`, `proxy-container`); řešení přes vysílač je ve specu.
- ❌ Přímé příkazy vanilla robotům – API je neumí (`robot_order_queue` je jen ke čtení).
