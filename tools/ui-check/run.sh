#!/usr/bin/env bash
# Prokliká mod ve vlastním okně hry: bash tools/ui-check/run.sh <scéna.lua> '<kroky PowerShellu>'
# Scéna je control.lua pomocného modu; až je připravená, zapíše log("UI PRIPRAVENO"). Snímky a záznam jsou v .test-run/ui/.
# Jazyk hry: UI_LOCALE=en (výchozí cs), nejdelší běh kroků: UI_TIMEOUT v sekundách. Na pár vteřin převezme myš, proto nejde spustit, když Factorio už běží.
set -euo pipefail
ROOT="$(cygpath -m "$(cd "$(dirname "$0")/../.." && pwd)")"
GAME="C:/STEAM/steamapps/common/Factorio"
EXE="${FACTORIO_EXE:-$GAME/bin/x64/factorio.exe}"
R="$ROOT/.test-run/ui"
export SteamAppId=427520
if tasklist 2>/dev/null | grep -aqi "factorio.exe"; then echo "Factorio běží, končím."; exit 1; fi
rm -rf "${R:?}"; mkdir -p "$R/mods/lw-ui" "$R/write"
cp -r "$ROOT/logistic-wifi" "$R/mods/"; cp "$1" "$R/mods/lw-ui/control.lua"
echo '{"name":"lw-ui","version":"0.0.1","title":"ui","author":"test","factorio_version":"2.1","dependencies":["base","logistic-wifi"]}' > "$R/mods/lw-ui/info.json"
printf '[path]\nread-data=%s\nwrite-data=%s\n[general]\nlocale=%s\n[graphics]\nfull-screen=false\n' "$GAME/data" "$R/write" "${UI_LOCALE:-cs}" > "$R/config.ini"
echo '{"mods":[{"name":"base","enabled":true},{"name":"space-age","enabled":false},{"name":"quality","enabled":false},{"name":"elevated-rails","enabled":false},{"name":"recycler","enabled":false},{"name":"logistic-wifi","enabled":true},{"name":"lw-ui","enabled":true}]}' > "$R/mods/mod-list.json"
C=(--config "$R/config.ini" --mod-directory "$R/mods")
"$EXE" "${C[@]}" --create "$R/s.zip" > "$R/create.log" 2>&1 || { grep -A5 Error "$R/create.log"; exit 1; }
"$EXE" "${C[@]}" --load-game "$R/s.zip" --disable-audio --window-size 1200x900 > "$R/run.log" 2>&1 & P=$!
for _ in $(seq 1 45); do grep -aq "UI PRIPRAVENO\|Error while" "$R/run.log" && break; sleep 1; done; sleep 1
timeout "${UI_TIMEOUT:-40}" pwsh -NoProfile -File "$ROOT/tools/ui-check/ui.ps1" -Id "$(cat /proc/$P/winpid)" -Out "$R" -Steps "$2" 2>&1 | tail -3 || true
sleep 1; kill $P 2>/dev/null || true
grep -ha -A4 "UI \|Error" "$R/run.log" | sed 's/.*lua:[0-9]*: UI/UI/' | grep -v websocket | cut -c1-600
