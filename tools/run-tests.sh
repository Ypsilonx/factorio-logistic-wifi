#!/usr/bin/env bash
# Spustí integrační testy v headless Factoriu: vytvoří mapu s modem a testovacím modem,
# odsimuluje ticky a vyhodnotí řádky LW-TEST z logu.
# Použití: tools/run-tests.sh [vanilla|space-age]   (cestu k Factoriu lze změnit proměnnou FACTORIO_EXE)
#          tools/run-tests.sh mods <mod> [<mod>…]   kompatibilita s jinými mody (např. pymodpack, boblogistics):
#            mody i jejich povinné závislosti se vezmou v nejvyšší verzi ze složky MODS_SOURCE
#            (výchozí %APPDATA%/Factorio/mods) a spustí se jen obecné kontroly z cases/compat.lua.
# Varianty vanilla/space-age běží dvoufázově: 1) headless server (jen 127.0.0.1) do uložení hry v ticku
# runner.SAVE_TICK, 2) --benchmark uložené pozice – testy tak přejdou přes skutečné uložení a načtení.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FACTORIO="${FACTORIO_EXE:-C:/STEAM/steamapps/common/Factorio/bin/x64/factorio.exe}"
VARIANT="${1:-vanilla}"
shift || true
RUN="$ROOT/.test-run/$VARIANT"
# Každá sada cizích modů má vlastní složku, ať mohou běžet souběžně.
[ "$VARIANT" = "mods" ] && RUN="$RUN-${1:-}"
# Vlastní port pro každou variantu, ať mohou běžet souběžně.
PORT=34297
[ "$VARIANT" = "space-age" ] && PORT=34298
RUN_W="$(cygpath -m "$RUN")"
MODS_SOURCE="${MODS_SOURCE:-$APPDATA/Factorio/mods}"

rm -rf "$RUN"
mkdir -p "$RUN/mods" "$RUN/write-data"
cp -r "$ROOT/logistic-wifi" "$RUN/mods/logistic-wifi"
cp -r "$ROOT/tests/logistic-wifi-tests" "$RUN/mods/logistic-wifi-tests"

declare -A BUILTIN=([base]=true [elevated-rails]=false [quality]=false [recycler]=false [space-age]=false)
EXTRA=()
[ "$VARIANT" = "space-age" ] && BUILTIN=([base]=true [elevated-rails]=true [quality]=true [recycler]=true [space-age]=true)

# Zkopíruje nejvyšší verzi modu ze složky MODS_SOURCE a rekurzivně jeho povinné závislosti.
declare -A SEEN=()
add_mod() {
  local name="$1"
  [ -n "${SEEN[$name]:-}" ] && return 0
  SEEN[$name]=1
  if [ -n "${BUILTIN[$name]:-}" ]; then
    BUILTIN[$name]=true
    [ "$name" = "space-age" ] && BUILTIN[quality]=true && BUILTIN[elevated-rails]=true && BUILTIN[recycler]=true
    return 0
  fi
  [ "$name" = "core" ] && return 0
  local zip
  zip="$(ls "$MODS_SOURCE"/"${name}"_*.zip 2>/dev/null | grep -E "/${name}_[0-9.]+\.zip$" | sort -V | tail -1 || true)"
  if [ -z "$zip" ]; then echo "Mod $name není v $MODS_SOURCE"; exit 1; fi
  cp "$zip" "$RUN/mods/"
  EXTRA+=("$name")
  # Povinné závislosti: bez prefixu ?, (?), ! – ~ je povinný (jen nemění pořadí načítání), + (2.1) je volitelný,
  # ale hráč ho má ve výchozím stavu zapnutý, proto se načítá taky.
  local dep
  # info.json může být i na jednom řádku – proto spojit řádky a vzít jen obsah pole "dependencies".
  for dep in $(/c/Windows/System32/tar.exe -xOf "$(cygpath -w "$zip")" '*/info.json' | tr -d '\r\n' | grep -o '"dependencies"[^]]*' \
      | grep -o '"[^"]*"' | tr -d '"' | grep -v '^dependencies$' \
      | grep -vE '^(\?|\(\?\)|!)' | sed -E 's/^[~+] ?//; s/^ *//; s/[ <>=].*$//'); do
    add_mod "$dep"
  done
}

if [ "$VARIANT" = "mods" ]; then
  [ $# -eq 0 ] && { echo "Zadej aspoň jeden mod: tools/run-tests.sh mods <mod>…"; exit 1; }
  for mod in "$@"; do add_mod "$mod"; done
  echo "Mody: ${EXTRA[*]:-} | vestavěné: $(for k in "${!BUILTIN[@]}"; do [ "${BUILTIN[$k]}" = true ] && printf '%s ' "$k"; done)"
  # Herní testy počítají s vanilla prototypy (bedny, rozvodny), overhaul mody je mění – jen obecné kontroly.
  sed -i '/runner.register/{/cases.compat/!d}' "$RUN/mods/logistic-wifi-tests/control.lua"
fi

{
  echo '{"mods":['
  for name in base elevated-rails quality recycler space-age; do echo "  {\"name\":\"$name\",\"enabled\":${BUILTIN[$name]}},"; done
  for name in "${EXTRA[@]}"; do echo "  {\"name\":\"$name\",\"enabled\":true},"; done
  echo '  {"name":"logistic-wifi","enabled":true},'
  echo '  {"name":"logistic-wifi-tests","enabled":true}'
  echo ']}'
} > "$RUN/mods/mod-list.json"
# Oddělená write-data složka, aby testy nepřepisovaly log a konfiguraci hráče.
cat > "$RUN/config.ini" <<INI
[path]
read-data=__PATH__executable__/../../data
write-data=$RUN_W/write-data
INI

ARGS=(--config "$RUN_W/config.ini" --mod-directory "$RUN_W/mods")
"$FACTORIO" "${ARGS[@]}" --create "$RUN_W/test.zip" > "$RUN/create.log" 2>&1 || true
if [ ! -f "$RUN/test.zip" ]; then
  echo "Vytvoření mapy selhalo:"
  grep -A12 -E "Error|error" "$RUN/create.log" | head -40
  exit 1
fi
BENCH_SAVE="$RUN_W/test.zip"
: > "$RUN/server.log"
if [ "$VARIANT" != "mods" ]; then
  # Fáze 1: server bez hráčů (auto_pause vypnuté) dojede do uložení, pak se ukončí.
  sed -e 's/"auto_pause": true/"auto_pause": false/' -e 's/"public": true/"public": false/' \
      -e 's/"lan": true/"lan": false/' -e 's/"require_user_verification": true/"require_user_verification": false/' \
      -e 's/"autosave_interval": [0-9]*/"autosave_interval": 0/' \
      "$(dirname "$FACTORIO")/../../data/server-settings.example.json" > "$RUN/server-settings.json"
  "$FACTORIO" "${ARGS[@]}" --start-server "$RUN_W/test.zip" --server-settings "$RUN_W/server-settings.json" \
    --bind 127.0.0.1:$PORT > "$RUN/server.log" 2>&1 &
  SERVER=$!
  for _ in $(seq 1 240); do
    grep -q "Saving finished" "$RUN/server.log" && break
    kill -0 "$SERVER" 2>/dev/null || break
    sleep 0.5
  done
  kill "$SERVER" 2>/dev/null || true
  wait "$SERVER" 2>/dev/null || true
  if ! grep -q "Saving finished" "$RUN/server.log"; then
    echo "Fáze 1 (server) hru neuložila:"
    grep -E "LW-TEST|Error" "$RUN/server.log" | head -20
    exit 1
  fi
  BENCH_SAVE="$RUN_W/write-data/saves/_autosave-lw-saved.zip"
fi
"$FACTORIO" "${ARGS[@]}" --benchmark "$BENCH_SAVE" --benchmark-ticks 4000 --disable-audio > "$RUN/bench.log" 2>&1 || true
cat "$RUN/server.log" "$RUN/bench.log" | grep -E "LW-TEST|Error" | sed 's/.*LW-TEST/LW-TEST/'
# Souhrn může být už v server.log – testy kratší než runner.SAVE_TICK doběhnou ve fázi 1.
cat "$RUN/server.log" "$RUN/bench.log" | grep -q "LW-TEST DONE pass=[0-9]* fail=0 "
