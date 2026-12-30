#!/usr/bin/env bash
# Nafotí ve hře obrázky a animaci pro mod portál do docs/portal/ (scény: tools/portal-shots/control.lua).
# Na chvíli otevře okno Factoria. Potřebuje uv (skládání GIFu).
set -euo pipefail
ROOT="$(cygpath -m "$(cd "$(dirname "$0")/.." && pwd)")"
GAME="C:/STEAM/steamapps/common/Factorio"
EXE="${FACTORIO_EXE:-$GAME/bin/x64/factorio.exe}"
RUN="$ROOT/.test-run/portal-shots"
SHOTS="$RUN/write/script-output"
export SteamAppId=427520   # bez toho Steam hru restartuje

rm -rf "${RUN:?}"
mkdir -p "$RUN/mods" "$RUN/write" "$ROOT/docs/portal"
cp -r "$ROOT/logistic-wifi" "$RUN/mods/logistic-wifi"
mkdir "$RUN/mods/lw-photo"
cp "$ROOT/tools/portal-shots/info.json" "$ROOT/tools/portal-shots/control.lua" "$RUN/mods/lw-photo/"
printf '[path]\nread-data=%s\nwrite-data=%s\n[graphics]\nfull-screen=false\n' "$GAME/data" "$RUN/write" > "$RUN/config.ini"
echo '{"mods":[{"name":"base","enabled":true},{"name":"logistic-wifi","enabled":true},{"name":"lw-photo","enabled":true},{"name":"space-age","enabled":false},{"name":"quality","enabled":false},{"name":"elevated-rails","enabled":false},{"name":"recycler","enabled":false}]}' > "$RUN/mods/mod-list.json"

COMMON=(--config "$RUN/config.ini" --mod-directory "$RUN/mods")
"$EXE" "${COMMON[@]}" --create "$RUN/s.zip" > "$RUN/create.log" 2>&1 || { grep -A6 Error "$RUN/create.log"; exit 1; }
"$EXE" "${COMMON[@]}" --benchmark-graphics "$RUN/s.zip" --benchmark-ticks 800 --disable-audio > "$RUN/shots.log" 2>&1 \
  || { grep -A6 Error "$RUN/shots.log"; exit 1; }
uv run --no-project --with pillow python "$ROOT/tools/portal-shots/make_gif.py" "$SHOTS" "$ROOT/docs/portal/transmitter.gif"
rm "$SHOTS"/frame-*.png
cp "$SHOTS"/*.png "$ROOT/docs/portal/"
ls -la "$ROOT/docs/portal"
