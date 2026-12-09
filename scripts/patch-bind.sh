#!/bin/bash
# Får ws-scrcpy-web til å lytte KUN på 127.0.0.1 (oppstrøms lytter på alle nettverkskort).
# Avbryter hvis koden ikke ser ut som forventet, slik at en oppdatering aldri
# stille kan åpne porten mot nettverket.
set -euo pipefail
FILE="$1/src/server/services/HttpServer.ts"
ORIG='server.listen(port, () => {'
PATCHED="server.listen(port, '127.0.0.1', () => {"

n_orig=$(grep -cF "$ORIG" "$FILE" || true)
n_patched=$(grep -cF "$PATCHED" "$FILE" || true)

if [ "$n_patched" = "1" ] && [ "$n_orig" = "0" ]; then
  echo "patch-bind: allerede patchet"
  exit 0
fi
if [ "$n_orig" != "1" ] || [ "$n_patched" != "0" ]; then
  echo "patch-bind: FEIL – fant '$ORIG' $n_orig ganger (forventet 1). Koden har endret seg; sjekk HttpServer.ts manuelt." >&2
  exit 1
fi
/usr/bin/sed -i '' "s|server\.listen(port, () => {|server.listen(port, '127.0.0.1', () => {|" "$FILE"
[ "$(grep -cF "$PATCHED" "$FILE")" = "1" ] || { echo "patch-bind: FEIL – patch ble ikke brukt" >&2; exit 1; }
echo "patch-bind: OK – lytter nå kun på 127.0.0.1"
