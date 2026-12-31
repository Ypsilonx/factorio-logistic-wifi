# Vývoj

## Prostředí

Factorio 2.1 (stable), Git Bash, PowerShell 7, Lua 5.3 pro jednotkové testy. Cestu ke hře mění `FACTORIO_EXE`.

## Příkazy

| Co | Příkaz |
|---|---|
| Propojit mod do hry | `bash tools/link-mod.sh` |
| Jednotkové testy | `bash tools/run-unit.sh` |
| Integrační testy | `bash tools/run-tests.sh vanilla` / `space-age` (mohou běžet souběžně) |
| Kompatibilita s jinými mody | `bash tools/run-tests.sh mods <mod>…` (kontroly v `cases/compat.lua`; různé sady mohou běžet souběžně) |
| Výkon | `bash tools/run-perf.sh` (asi 40 s, nic jiného přitom nespouštět) |
| Sestavit zip | `bash tools/package.sh` |
| Sprity vysílače | `blender -b --factory-startup --python blender/build_sprites.py -- --draft` (náhled ~20 s, `blender/renders/preview.png`), `--entity` (jen budova), `--charger` (nabíječka, ~35 s), bez přepínače vše (~3,5 min) |
| Ikony signálů a tlačítka mapy | `uv run --no-project --with pillow python tools/signal_icons.py` |
| Obrázky a GIF pro mod portál | `bash tools/portal-shots.sh` → `docs/portal/` (scény v `tools/portal-shots/control.lua`) |
| Vydat | `bash tools/publish.sh [--new] [--details] [--dry-run]` |

## Kde ladit hodnoty

| Hodnota | Kde |
|---|---|
| Výchozí a nejvyšší počet sítí | `logistic-wifi/settings.lua`, `logiNetChannelLimit` |
| Výchozí, nejkratší a nejdelší strana oblasti | `logistic-wifi/scripts/area.lua`, `DEFAULT_SIDE`, `MIN_SIDE`, `MAX_SIDE` |
| Největší obsah oblasti | `logistic-wifi/settings.lua`, `logistic-wifi-max-area` |
| Barvy a tvar ikon signálů (pak spustit skript) | `tools/signal_icons.py`, `ARROW`, `AREA`, `OLD_AREA`, `BUILD`, `DECONSTRUCT` |
| Barva obrysu neplatné oblasti | `logistic-wifi/scripts/colors.lua`, `INVALID` |
| Cena výzkumu vysílače | `logistic-wifi/prototypes/transmitter.lua`, `RESEARCH_COUNT_FACTOR` |
| Kolik balíků jednoho předmětu se objedná najednou | `logistic-wifi/scripts/supply.lua`, `MAX_STACKS` |
| Velikost popisků a obrys oblastí na mapě | `logistic-wifi/scripts/map_view.lua`, `TEXT_SCALE`, `OUTLINE_WIDTH` |
| Šířka pole se jménem Wi-Fi | `logistic-wifi/scripts/area_gui.lua`, `NAME_WIDTH` |
| Velikost a barvy čísel u budov | `logistic-wifi/scripts/badges.lua`, `SCALE_PER_TILE`, `COLOR*` |
| Barvy Wi-Fi a průhlednost výplně | `logistic-wifi/scripts/colors.lua`, `PALETTE`, `FILL` |
| Tvar a cena nabíječky | `blender/lw_charger.py`, `logistic-wifi/prototypes/charger.lua` |
| Kolik robotů se přesune za sekundu, jak často se čte signál | `logistic-wifi/scripts/robots.lua`, `MAX_PER_STEP`; `commands.lua`, `STEP`, `SLOTS` |
| Rychlost pulzování světla | `logistic-wifi/prototypes/transmitter.lua`, `PULSE_SECONDS` |
| Síla pulzu a zpoždění oblouků (pak nový render, asi 3,5 min) | `blender/build_sprites.py`, `PULSE_LOW`, `IDLE_GLOW`, `PULSE_LAG` |
| Poloha poklopu, náklon a délka antény | `blender/lw_model.py`, `HATCH`, `TILT_DEG`, `MAST_LENGTH` |
| Barva a velikost Wi-Fi znaku | `blender/lw_model.py`, `GLOW`, `ARC_RADII` |
| Bonusy přenášené do sítí | `logistic-wifi/control.lua`, `logistics_effects` |
| Štítky na portálu | `tools/publish.sh`, `TAGS` |

## Výkon

Factorio 2.1.28, pole 10 × 10 roboportů, 29 míst po 10 přijímacích truhlách, 3 600 ticků (2026-12-31):

| Režim | ms/tick | skripty ms | nejdelší tick skriptů |
|---|---|---|---|
| bedny v poli, bez vysílačů | 0,13 | 0,003 | 0,3 |
| 29 Wi-Fi s půjčenými roboty a doplňováním | 0,45 | 0,20 | 2–3 |
| 29 Wi-Fi, v poli nejsou volní roboti | 0,39 | 0,20 | 3 |

Práce vysílačů se rozkládá do deseti skupin podle `zone.slot`, ne podle `unit_number` (stejně rozestavěné vysílače by běžely
všechny v jednom ticku, špička byla 5–12 ms).

## Kompatibilita

Ověřeno 2026-12-31: Warehousing + WideChestsLogistic + aai-containers, bobplates + boblogistics + bobinserters + bobtech, pymodpack.
Předpoklady výzkumu se doplňují podle surovin receptů v `data-final-fixes.lua` (`prototypes/research.lua`).

## Ruční kontrola před vydáním

- [ ] Panel vysílače: jméno i s ikonou, tužka a změna čísla (obsazené a nula neprojdou), oblast, „Doplňovat z pole“, zavření přes E i Esc.
- [ ] Panel Wi-Fi oblast: změna rozměrů a posunu, červený obrys u neplatné oblasti, Enter i tlačítko, zavření.
- [ ] Stav v panelu: bez robotů, požadavek z okna, signál, málo robotů v poli, vypnuté doplňování.
- [ ] Oblast ze signálů: změna, neplatná hodnota a zrušení signálu při otevřeném panelu.
- [ ] Wi-Fi na mapě: oblasti a jména, tlačítko v liště zkratek, minimapa.
- [ ] Wi-Fi ovladač: klik, tažení, převzetí čísla z vysílače, pravé tlačítko, čísla nad budovami a jejich úklid po odložení.
- [ ] Kopírování nastavení mezi bednami.
- [ ] Plánovač bourání (i s Shiftem a s filtrem) na bedně s číslem, vysílači a převzatých duších; Ctrl+Z po stavbě i bourání.
- [ ] Plánovač vylepšení na bedně s číslem (tažení, Shift); výměna bedny s číslem za jiný typ.
- [ ] Snížení limitu sítí v nastavení mapy: zrušené Wi-Fi přejdou do pole, mapa i čísla sedí.
- [ ] Spojování beden modu Wide Chests Logistic na bednách s číslem.
- [ ] Tipy a triky česky i anglicky.
- [ ] `docs/mod-portal.md` popisuje jen to, co mod opravdu umí.

## Proklikání ve hře

`bash tools/ui-check/run.sh <scéna.lua> '<kroky>'` otevře vlastní okno hry se scénou, prokliká ho skutečnou myší a uloží snímky
do `.test-run/ui/`. Příkazy pro kroky (`Set-Mouse`, `Invoke-Click`, `Invoke-Drag`, `Send-Key`, `Shot`) jsou v `ui.ps1`.
