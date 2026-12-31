#!/usr/bin/env bash
# Tipy ve hře: bash tools/ui-check/tips.sh shots <jméno:sekundy,sekundy>…  snímky v daných časech → .test-run/ui/tips.png
#              bash tools/ui-check/tips.sh gif <jméno:sekundy>…            záznam ukázky → docs/portal/tip-<jméno>.gif
# Jména jsou podle TIPS v prototypes/tips.lua, titulní tip je „overview“. Jazyk: UI_LOCALE (snímky cs, GIF en).
set -euo pipefail
ROOT="$(cygpath -m "$(cd "$(dirname "$0")/../.." && pwd)")"
MODE="$1"; shift
mapfile -t TIPS < <(echo overview; sed -nE 's/^  \{ "([a-z-]+)", "\[.*/\1/p' "$ROOT/logistic-wifi/prototypes/tips.lua")
STEPS="Open-Tips"; TOTAL=15
for arg in "$@"; do
  name="${arg%%:*}"; times="${arg#*:}"; index=-1
  for i in "${!TIPS[@]}"; do if [ "${TIPS[$i]}" = "$name" ]; then index=$i; fi; done
  if [ "$index" -lt 0 ]; then echo "Neznámý tip: $name (jsou: ${TIPS[*]})"; exit 1; fi
  STEPS="$STEPS; Select-Tip $index ${#TIPS[@]}"; n=0
  for t in ${times//,/ }; do
    if [ "$MODE" = gif ]; then STEPS="$STEPS; Save-Scene tip-$name $t"; else STEPS="$STEPS; Start-Sleep $t; Shot tip-$name-$n"; fi
    n=$((n + 1)); TOTAL=$((TOTAL + ${t%.*} + 8))
  done
done
if [ "$MODE" = gif ]; then : "${UI_LOCALE:=en}"; else : "${UI_LOCALE:=cs}"; fi
export UI_LOCALE UI_TIMEOUT="$TOTAL"
bash "$ROOT/tools/ui-check/run.sh" "$ROOT/tools/ui-check/tips-scene.lua" "$STEPS"
uv run --no-project --with pillow python "$ROOT/tools/ui-check/tips_images.py" "$MODE" "$ROOT/.test-run/ui" "$ROOT/docs/portal"
