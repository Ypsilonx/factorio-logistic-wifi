# Wi-Fi zóny uvnitř roboportího pole – návrh v0.1

Stav: směr schválen 2026-12-30, detaily se řeší jednotlivě. Pohled hráče: `docs/workflow.md`.

## Cíl

Hráč postaví běžné roboporty (jedno hlavní pole) a dovnitř umístí **Wi-Fi vysílače**. Každý vysílač tvoří zónu
s vlastními roboty. Zóny se mohou překrývat a řídí se signály z obvodové sítě.

**Hotovo =** ve dvou překrytých zónách jednoho pole změna signálu na vysílači přesune roboty z hlavního pole do zóny
a zpět a zapne nebo vypne stavění a bourání jen v té zóně.

## Co hráč dostane

- **Wi-Fi vysílač** – budova odvozená od roboportu s menším dosahem. Roboti zóny se v něm nabíjejí a parkují.
- **Nastavitelná oblast** – hráč zadá šířku × výšku (např. 5 × 20) a posun vůči vysílači. Omezuje ji největší obsah
  (návrh: 1024 polí, tj. 32 × 32 nebo 10 × 100) a nejdelší strana 100. Stavební oblast je stejná jako logistická.
- **Roboti jsou společná zásoba** – parkují v běžných roboportech, zóna si je půjčuje podle požadavku a po jeho zrušení
  odletí zpět nebo do jiné zóny. Roboti vložení do vysílače ručně jsou stálí a zůstanou v zóně natrvalo.
- **Zóna** – má jméno a barvu; víc vysílačů může patřit do stejné zóny. Pole jedné zóny se spojí, když se dotýkají.
- **Bedny** – nová bedna patří hlavnímu poli a nabízející bedny pole zásobují všechny zóny. Nástrojem na přepínání lze
  poptávkovou i nabízející bednu zařadit do zóny, pak ji obsluhují jen její roboti.
- **Zásobování přes vysílač** – vysílač si z pole vyžádá, co zóně chybí (poptávkové bedny, materiál na duchy); roboti
  pole to přivezou k němu a roboti zóny rozvezou dál.
- **Nabíjení** – ve vysílači a v levné Wi-Fi nabíječce, kterou lze postavit kamkoli do zóny (i vedle roboportu).

## Příkazy signálem (na drátu vysílače)

| Signál | Účinek |
|---|---|
| logistický / stavební robot = N | v zóně má být N robotů (nejméně počet stálých); volní přiletí z hlavního pole, nečinní nad počet odletí |
| šířka, výška, posun doprava, posun dolů = N | přepíše daný rozměr oblasti; bez signálu (i při 0) platí ruční hodnota, neplatná kombinace nechá poslední platnou oblast |
| „Stavět“ = priorita (> 0) | zóna převezme duchy ve svém dosahu; v překryvu vyhrává vyšší priorita |
| „Bourat“ = priorita (> 0) | totéž pro označené bourání |

Zásobování řídí vanilla: poptávková bedna v zóně umí nastavit požadavky z obvodové sítě sama.

## Klíčová rozhodnutí

| Rozhodnutí | Důvod a cena |
|---|---|
| Zóna = skrytá force `<force>.channel.<N>` | jediný způsob, jak mít překryté sítě; nejvýš asi 50 zón |
| Roboty řídí engine, mod mění jen počty a přiřazení práce | nízký dopad na UPS; nelze říct „ty leť sem“ |
| Zboží z pole jde do zóny přes skrytou dvojici beden ve vysílači (poptávka pole → nabídka zóny) | bedna smí být jen v jedné síti, `linked-container` a `proxy-container` logistiku neumí; cena: zajížďka přes vysílač |
| Roboti zóny se v roboportech hlavního pole nenabíjejí | nabíjí jen buňka vlastní sítě; řeší to nabíječka zóny |
| Obdélník se skládá z neviditelných čtvercových dílků (roboport bez slotů, nabíjení a spotřeby) o straně = kratší strana obdélníku | engine umí jen čtvercovou oblast danou prototypem; dílky se smí překrývat, takže pokryjí každý rozměr |
| Postavená budova se vrátí force hráče | jinak by nepatřila hráči; při bourání se force dočasně změní |
| Signály se čtou jednou za ~60 ticků, vysílače rozložené v čase | UPS |

## Ověřeno sondou (2.1.28)

- Dvě překryté zóny uvnitř hlavního pole = tři samostatné sítě.
- Vysílač zóny přečte signál z drátu hráče.
- Zaparkovaní roboti jdou přesunout mezi inventáři (20/10 → 15/15); letící robot změnou `force`.
- Roboti vypuštění z roboportu s force zóny do ní sami doletí (60 polí), pracují tam a po stažení odletí zpět (10/10).
- Zásobování: nabízející bedna pole → vysílač → poptávková bedna zóny doručilo všech 300 kusů.
- Nabíječka s nulovým vlastním dosahem se připojí jen k zóně a nabíjí až 4 roboty najednou.
- Oblast 20 × 5 ze čtyř dílků je jedna síť: bednu a ducha uvnitř obslouží, těsně za hranou ne. Zmenšení za běhu funguje,
  roboti zůstanou.
- Vysílač bez proudu ztratí síť (`logistic_network` je nil) – počítat s tím všude; dílky oblasti ji drží dál.
- Duch hráče přepsaný na force zóny se postaví a budovu lze vrátit hráči.
- Bourat jde jen po změně force entity; `order_deconstruction` cizí force vrátí false.
- Změna force přenese i označení k bourání a dráty sloupů zůstanou. Strom může bourat víc force, přeznačuje se proto příkazem.
- Plánovač hráče na entity cizí force nedosáhne, výběr se pro ně opakuje skriptem (`scripts/planner.lua`).
- Bez skladové bedny v síti nemá robot kam odložit zbourané věci, vysílač proto při práci přidá skrytou (`salvage`).
- „Požadovat roboty“ v okně roboportu shání roboty jen ve vlastní síti. Mod ho čte přes `get_logistic_sections()`
  (`get_logistic_point` ho nevrací) a roboty přivádí z pole.
- `LuaEntity.active` je v 2.1 jen ke čtení → zóna se „vypne“ stažením robotů.

## Moduly

- `prototypes/` – vysílač, signály, recept a výzkum
- `scripts/zones.lua` – zóny, jména, barvy, force; `scripts/robots.lua` – přesuny robotů
- `scripts/jobs.lua` – duchové a bourání, `scripts/planner.lua` – plánovač hráče; `scripts/commands.lua` – čtení signálů a plánovač
- převzaté `control/` se do nich postupně rozpustí

## Mimo rozsah v0.1

Osobní logistika v zónách, vesmírné platformy, příkazy jednotlivým robotům.

## Rizika

- Po zmenšení oblasti zůstanou bedny za hranou bez sítě – okno na to musí upozornit.
- Dílky musí zmizet s vysílačem a nesmí jít vybrat, vytěžit ani dostat do blueprintu.
- Vysílač nesmí objednávat donekonečna: požadavek = chybějící množství mínus zboží ve vysílači a na cestě.
- Zbytky ve vysílači po zrušení požadavku se musí vrátit do pole.
- Napůl hotová práce při přepnutí priority: přesouvat jen duchy a bourání, na kterých ještě nikdo nepracuje.
- Mody hledající entity podle force hráče dočasně neuvidí převzaté duchy a bourané budovy.

## Otevřené otázky

1. Stačí uvedené příkazy? (doporučeno: ano)
