# Logistic Wi-Fi

Mod do Factoria 2.1, který dělí překrývající se pole roboportů na samostatné logistické sítě. Velikost: M.

Doména: factorio-mod – obecná pravidla domény jsou ve skillu, tady se neopakují.

## Spuštění a ověření

- Propojit do hry: `bash tools/link-mod.sh`
- Sestavit zip: `bash tools/package.sh`
- Ověřit po změně: `bash tools/run-unit.sh` a `bash tools/run-tests.sh vanilla` (před milníkem i `space-age`)

## Mapa projektu

- `logistic-wifi/control.lua` – převzatá runtime logika: přepínání kanálů, synchronizace bonusů, události
- `logistic-wifi/control/` – `channels` (jména forces)
- `logistic-wifi/data.lua`, `settings.lua` – výzkum, nástroj na přepínání, nastavení; `data-final-fixes.lua` + `prototypes/research.lua`
  – předpoklady výzkumu podle surovin (overhaul mody)
- `docs/user-guide.md`, `docs/user-guide.en.md`, tipy v `locale/` – nápověda pro hráče, měnit vždy v obou jazycích
- `logistic-wifi/prototypes/` – `transmitter` (vysílač), `transmitter_sprites` (generuje Blender skript, needitovat), `signals`
  (signály oblasti, ikony kreslí `tools/signal_icons.py`), `tips`
- `logistic-wifi/simulations/` – živé ukázky v tipech (jméno souboru = jméno tipu v `prototypes/tips.lua`), společné pomůcky `common.lua`
- `logistic-wifi/scripts/zones.lua` – evidence vysílačů a přidělování sítí; nová runtime logika patří do `scripts/`
- `logistic-wifi/scripts/area.lua` – výpočet oblasti (čistá logika), `area_gui.lua` – panel a obrys, `prototypes/area_cell.lua` – dílky
- `logistic-wifi/scripts/commands.lua` – čtení signálů po skupinách zón, `robots.lua` – půjčování a vracení robotů
- `logistic-wifi/scripts/jobs.lua` – stavění a bourání podle priority (dočasná změna force), `planner.lua` – plánovač bourání a vylepšení hráče,
  `crosses.lua` – červené křížky převzatého bourání, `upgrades.lua` – čekající vylepšení beden s číslem
- `logistic-wifi/scripts/blueprints.lua` – čísla v blueprintech a na duchách (tag `lw`), přidělení nového čísla po vložení
- `logistic-wifi/scripts/number_tool.lua` – Wi-Fi ovladač s kalkulačkou, `badges.lua` – barevné oblasti, rámečky a čísla; pravidla čísel jsou v `zones.lua`
- `logistic-wifi/scripts/map_view.lua` – oblasti a jména na mapě, přepínač `prototypes/map_shortcut.lua`; změny hlásí `zones.lua` (`on_changed`)
- `logistic-wifi/scripts/supply.lua` – zásobování přes skryté bedny `logistic-wifi-store-*`; pomocné entity pozná `hidden.is_hidden`
- Oblast = neviditelné dílky `logistic-wifi-cell-<strana>`; při procházení roboportů sítě je vynechat (`hidden.is_hidden`)
- `blender/` – model a render vysílače (`build_sprites.py`, tvar `lw_model.py`, kamera `camera.toml`)
- `tests/unit/`, `tests/logistic-wifi-tests/` – jednotkové a headless integrační testy; log prefix `LW`; `tests/perf/` – výkonový scénář
- `tools/ui-check/` – proklikání modu ve vlastním okně hry skutečnou myší a snímky; `tips.sh` fotí tipy a nahrává je do GIFů
- `docs/development.md` – příkazy, laditelné hodnoty, kontrola před vydáním; `docs/mod-portal.md` – text na portál
- `docs/workflow.md` – cílové chování z pohledu hráče; při změně chování ho aktualizovat

## Rozhodnutí a pravidla tohoto projektu

- Síť = skrytá spřátelená force `<force>.channel.<N>`; kanál 0 = force hráče. Formát jména neměnit, jsou na něm
  závislé uložené hry. Roboty řídí engine, žádná logika nad roboty v každém ticku.
- Prototypy a nastavení si drží původní jména (`logistic-channel*`, `logiNetChannel*`), aby fungovalo převzetí savů
  z `LogiNetChannels` a `loginetchannels-21` (`migrates_from` + `on_init`).
- Interní jméno `logistic-wifi` (2026-12-30 na portálu volné) po publikaci změnit nejde. Vydává se jako nový mod.
- Zachovat MIT licenci a uvedení autorů ceresward a enragedbaldrick.
- Povedené snímky a GIFy ze hry patří do `docs/portal/` (podklady pro mod portál), při úklidu je nemazat.
  Znovu nafotit: `bash tools/portal-shots.sh`, ukázky z tipů
  `bash tools/ui-check/tips.sh gif overview:10 remote:12 jobs:16 start:18`.
- Převzatý kód má anglické komentáře; nový a přepisovaný kód komentovat česky.

Stav práce: viz `STATUS.md`.
