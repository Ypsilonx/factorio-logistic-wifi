#!/usr/bin/env bash
# Výkonové srovnání: rozvoz v poli bez vysílačů (field), přes Wi-Fi (wifi) a Wi-Fi, pro které v poli nejsou roboti (starved).
# Vypíše čas ticku, z toho skripty všech modů, nejpomalejší tick skriptů a počet dovezených kusů. Počet Wi-Fi: PERF_N (výchozí 29).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FACTORIO="${FACTORIO_EXE:-C:/STEAM/steamapps/common/Factorio/bin/x64/factorio.exe}"
N="${PERF_N:-29}"
TICKS="${PERF_TICKS:-3600}"

printf "%-8s | %8s | %12s | %11s | %s\n" "režim" "ms/tick" "skripty ms" "skripty max" "dovezeno"
for MODE in ${PERF_MODES:-field wifi starved}; do
  RUN="$ROOT/.test-run/perf-$MODE"
  RUN_W="$(cygpath -m "$RUN")"
  rm -rf "$RUN"
  mkdir -p "$RUN/mods" "$RUN/write-data"
  cp -r "$ROOT/logistic-wifi" "$ROOT/tests/perf/lw-perf" "$RUN/mods/"
  echo "return \"$MODE\"" > "$RUN/mods/lw-perf/mode.lua"
  echo "return $N" > "$RUN/mods/lw-perf/count.lua"
  echo '{"mods":[{"name":"base","enabled":true},{"name":"elevated-rails","enabled":false},{"name":"quality","enabled":false},{"name":"space-age","enabled":false},{"name":"recycler","enabled":false},{"name":"logistic-wifi","enabled":true},{"name":"lw-perf","enabled":true}]}' > "$RUN/mods/mod-list.json"
  printf '[path]\nread-data=__PATH__executable__/../../data\nwrite-data=%s\n' "$RUN_W/write-data" > "$RUN/config.ini"
  ARGS=(--config "$RUN_W/config.ini" --mod-directory "$RUN_W/mods")
  "$FACTORIO" "${ARGS[@]}" --create "$RUN_W/perf.zip" > "$RUN/create.log" 2>&1 || true
  if [ ! -f "$RUN/perf.zip" ]; then
    echo "Vytvoření mapy ($MODE) selhalo"
    grep -A12 Error "$RUN/create.log"
    exit 1
  fi
  "$FACTORIO" "${ARGS[@]}" --benchmark "$RUN_W/perf.zip" --benchmark-ticks "$TICKS" --benchmark-verbose wholeUpdate,scriptUpdate \
    --disable-audio > "$RUN/bench.log" 2>&1 || true
  MOVED=$(grep -oE "LW-PERF delivered=[0-9]+" "$RUN/bench.log" | tail -1 | grep -oE "[0-9]+$" || echo "?")
  # Sloupce podle hlavičky (pořadí se mezi verzemi hry mění), hodnoty jsou v nanosekundách; první vteřina se nepočítá.
  tr -d '\r' < "$RUN/bench.log" | awk -F, -v mode="$MODE" -v moved="$MOVED" '
    /^tick,/ { for (i = 1; i <= NF; i++) { if ($i == "wholeUpdate") w = i; if ($i == "scriptUpdate") s = i } next }
    /^t[0-9]+,/ { if (++row <= 60) next; n++; ws += $w; ss += $s; if ($s > max) max = $s }
    END { if (!n) { print mode ": chybí data"; exit 1 }
      printf "%-8s | %8.3f | %12.4f | %11.3f | %s\n", mode, ws / n / 1e6, ss / n / 1e6, max / 1e6, moved }'
done
