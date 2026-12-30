# Vývoj

## Prostředí

Factorio 2.1 (stable), Git Bash, PowerShell 7, Lua 5.3 pro jednotkové testy. Cestu ke hře mění `FACTORIO_EXE`.

## Příkazy

| Co | Příkaz |
|---|---|
| Propojit mod do hry | `bash tools/link-mod.sh` |
| Jednotkové testy | `bash tools/run-unit.sh` |
| Integrační testy | `bash tools/run-tests.sh vanilla` / `space-age` (mohou běžet souběžně) |
| Kompatibilita s jinými mody | `bash tools/run-tests.sh mods <mod>…` (potřebuje `cases/compat.lua`, zatím chybí) |
| Sestavit zip | `bash tools/package.sh` |
| Sprity vysílače | `blender -b --factory-startup --python blender/build_sprites.py -- --draft` (náhled ~20 s, `blender/renders/preview.png`), `--entity` (jen budova), bez přepínače vše (~1,5 min) |
| Vydat | `bash tools/publish.sh [--new] [--details] [--dry-run]` |

## Kde ladit hodnoty

| Hodnota | Kde |
|---|---|
| Výchozí a nejvyšší počet sítí | `logistic-wifi/settings.lua`, `logiNetChannelLimit` |
| Dosah vysílače, cena výzkumu | `logistic-wifi/prototypes/transmitter.lua`, `LOGISTICS_RADIUS`, `CONSTRUCTION_RADIUS`, `RESEARCH_COUNT_FACTOR` |
| Barva a velikost Wi-Fi znaku | `blender/lw_model.py`, `GLOW`, `ARC_RADII` |
| Bonusy přenášené do sítí | `logistic-wifi/control.lua`, `logistics_effects` |
| Štítky na portálu | `tools/publish.sh`, `TAGS` |

## Ruční kontrola před vydáním

- [ ] Okno kanálu u roboportu a bedny: změna, popisek, zavření přes E i Esc.
- [ ] Přepínač kanálů: označení oblasti, čísla nad entitami, úklid po odložení.
- [ ] Kopírování nastavení mezi bednami.
- [ ] Tipy a triky česky i anglicky.
- [ ] `docs/mod-portal.md` popisuje jen to, co mod opravdu umí.
