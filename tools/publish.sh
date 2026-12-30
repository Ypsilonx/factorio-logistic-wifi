#!/usr/bin/env bash
# Nahraje mod na mods.factorio.com přes API (zip sestaví tools/package.sh).
# Mod na portálu je → nahraje novou verzi (Mod upload API). Mod na portálu ještě není → první publikace
# (Mod publish API) s popisem, kategorií a licencí, ale jen s --new (jméno modu je pak neměnné).
# Použití: tools/publish.sh [--new] [--details | --details-only] [--dry-run]
#   --dry-run       vše ověří a sestaví zip, vypíše, co by se odeslalo, ale na portál nic nepošle
#   --new           povolí první publikaci
#   --details       navíc aktualizuje na portálu popis z docs/mod-portal.md, krátký popis z info.json a štítky
#   --details-only  jen aktualizuje popis a štítky (bez nahrání verze)
# API klíč (https://factorio.com/profile → API keys) s oprávněními „ModPortal: Publish Mods“ (první
# publikace), „ModPortal: Upload Mods“ (nové verze) a „ModPortal: Edit Mods“ (--details):
# proměnná FACTORIO_API_KEY, jinak soubor FACTORIO_API_KEY_FILE (výchozí
# ~/.factorio-api-key/all_api_key.txt – klíče leží ve složce ~/.factorio-api-key/). Nikdy ne do repozitáře.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
API="https://mods.factorio.com/api"
MOD="logistic-wifi"
# Údaje portálu (laditelné): kategorie, licence a štítky – hodnoty viz https://wiki.factorio.com/Mod_details_API
CATEGORY="content"
LICENSE="default_mit"
TAGS=(logistics logistic-network circuit-network)
DESCRIPTION="$ROOT/docs/mod-portal.md"
SOURCE_URL="https://github.com/Ypsilonx/factorio-logistic-wifi"

NEW=0
DETAILS=0
DETAILS_ONLY=0
DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --new) NEW=1 ;;
    --details) DETAILS=1 ;;
    --details-only) DETAILS_ONLY=1 ;;
    --dry-run) DRY_RUN=1 ;;
    *) echo "Neznámý přepínač: $arg"; exit 1 ;;
  esac
done

KEY_FILE="${FACTORIO_API_KEY_FILE:-$HOME/.factorio-api-key/all_api_key.txt}"
KEY="${FACTORIO_API_KEY:-$(cat "$KEY_FILE" 2>/dev/null || true)}"
KEY="$(printf '%s' "$KEY" | tr -d '\r\n ')"
[ -z "$KEY" ] && { echo "Chybí API klíč: FACTORIO_API_KEY nebo soubor $KEY_FILE"; exit 1; }

# Aktualizuje na portálu krátký popis (z info.json), popis (docs/mod-portal.md), kategorii, zdroj a štítky.
update_details() {
  # Krátký popis jde do curl ze souboru – curl.exe dostane argumenty v kódové stránce Windows
  # a znaky mimo ASCII (pomlčku –) rozbije.
  local summary_file result
  summary_file="$(mktemp)"
  grep -oE '"description" *: *"[^"]*"' "$ROOT/$MOD/info.json" | sed -E 's/^"description" *: *"(.*)"$/\1/' \
    | tr -d '\r\n' > "$summary_file"
  local tag_args=()
  for tag in "${TAGS[@]}"; do tag_args+=(-F "tags=$tag"); done
  result="$(curl -sS -H "Authorization: Bearer $KEY" -F "mod=$MOD" -F "summary=<$(cygpath -m "$summary_file")" \
    -F "description=<$(cygpath -m "$DESCRIPTION")" -F "category=$CATEGORY" -F "source_url=$SOURCE_URL" \
    "${tag_args[@]}" "$API/v2/mods/edit_details")"
  rm -f "$summary_file"
  printf '%s' "$result" | grep -q '"success" *: *true' || { echo "Úprava popisu selhala: $result"; exit 1; }
  echo "Popis a štítky na portálu aktualizovány."
}

if [ "$DETAILS_ONLY" = 1 ]; then
  [ "$DRY_RUN" = 1 ] && { echo "[dry-run] edit_details $MOD: kategorie $CATEGORY, štítky: ${TAGS[*]:-žádné}"; exit 0; }
  update_details
  exit 0
fi

VERSION=$(grep -oE '"version"[^"]*"[^"]+"' "$ROOT/$MOD/info.json" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')
grep -q "^Version: $VERSION$" "$ROOT/$MOD/changelog.txt" || { echo "changelog.txt nemá sekci $VERSION"; exit 1; }
STATUS="$(curl -sS -o /dev/null -w '%{http_code}' "$API/mods/$MOD")"
if [ "$STATUS" = "200" ] && curl -sS "$API/mods/$MOD" | grep -q "\"version\":\"$VERSION\""; then
  echo "Verze $VERSION už na portálu je – zvyš version v info.json."
  exit 1
fi
if [ "$STATUS" = "404" ] && [ "$NEW" = 0 ]; then
  echo "Mod $MOD na portálu ještě není. První publikace jen s --new (jméno modu je pak neměnné)."
  exit 1
fi
[ -n "$(git -C "$ROOT" status --porcelain -- "$MOD")" ] && echo "Pozor: $MOD má necommitnuté změny, nahrávají se tak, jak jsou."

ZIP="$(bash "$ROOT/tools/package.sh" | tail -1)"
FILE="$(cygpath -m "$ZIP")"
if [ "$DRY_RUN" = 1 ]; then
  if [ "$STATUS" = "404" ]; then echo "[dry-run] PRVNÍ publikace $MOD $VERSION – jméno bude neměnné; licence $LICENSE, kategorie $CATEGORY, zdroj $SOURCE_URL"
  else echo "[dry-run] nová verze $MOD $VERSION"; fi
  echo "[dry-run] zip: $ZIP"
  [ "$DETAILS" = 1 ] && echo "[dry-run] + edit_details (štítky: ${TAGS[*]:-žádné})"
  exit 0
fi
if [ "$STATUS" = "404" ]; then
  echo "První publikace $MOD $VERSION ($ZIP)"
  INIT="$(curl -sS -H "Authorization: Bearer $KEY" -F "mod=$MOD" "$API/v2/mods/init_publish")"
  EXTRA=(-F "description=<$(cygpath -m "$DESCRIPTION")" -F "category=$CATEGORY" -F "license=$LICENSE"
    -F "source_url=$SOURCE_URL")
else
  echo "Nahrávám verzi $VERSION ($ZIP)"
  INIT="$(curl -sS -H "Authorization: Bearer $KEY" -F "mod=$MOD" "$API/v2/mods/releases/init_upload")"
  EXTRA=()
fi
URL="$(printf '%s' "$INIT" | grep -oE '"upload_url" *: *"[^"]+"' | sed -E 's/.*"(https[^"]+)"/\1/' || true)"
[ -z "$URL" ] && { echo "Inicializace selhala: $INIT"; exit 1; }
RESULT="$(curl -sS -F "file=@$FILE" "${EXTRA[@]}" "$URL")"
printf '%s' "$RESULT" | grep -q '"success" *: *true' || { echo "Nahrání selhalo: $RESULT"; exit 1; }
echo "Hotovo: https://mods.factorio.com/mod/$MOD"

[ "$DETAILS" = 1 ] && update_details
exit 0
