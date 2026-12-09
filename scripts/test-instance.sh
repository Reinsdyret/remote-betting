#!/bin/bash
# Egen testversjon for utvikling av panelet: egen database (ingen innlogging), kun 127.0.0.1,
# ingen Tailscale. Påvirker ikke den vanlige oppsettet bortsett fra at adb-serveren deles.
#   scripts/test-instance.sh start   -> http://127.0.0.1:8180/panel/
#   scripts/test-instance.sh stop    -> stopper og sletter testdataene
set -euo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$DIR/scripts/common.sh"
T="$DIR/run/test-instance"
TAPP=8100
TPROXY=8180

case "${1:-}" in
start)
  mkdir -p "$T/data" "$T/logs"
  # Som hovedinstansen: ingen velkomstveiviser
  [ -f "$T/data/config.json" ] || printf '{"installMode":"user","firstRunComplete":true}\n' >"$T/data/config.json"
  NODE="$(node_bin)"
  (
    cd "$APP_DIR"
    unset WS_SCRCPY_ALLOW_REMOTE_ADMIN
    DATA_ROOT="$T/data" DEPS_PATH="$DIR/data/dependencies" WS_SCRCPY_NO_BROWSER=1 WS_SCRCPY_WEB_PORT=$TAPP \
      nohup "$NODE" "$APP_DIR/dist/index.js" >>"$T/logs/app.log" 2>&1 &
    echo $! >"$T/app.pid"
  )
  # Ingen velkomstveiviser i testversjonen heller
  wait_http "http://127.0.0.1:$TAPP/api/config" 40 || { echo "testappen startet ikke"; exit 1; }
  APP_PORT=$TAPP LOG_PORT=$TPROXY LOG_DIR="$T/logs" nohup "$NODE" "$DIR/proxy/access-log-proxy.mjs" >>"$T/logs/proxy.log" 2>&1 &
  echo $! >"$T/proxy.pid"
  wait_http "http://127.0.0.1:$TPROXY/api/config" 10 || { echo "testproxy startet ikke"; exit 1; }
  echo "Testversjon: http://127.0.0.1:$TPROXY/panel/"
  ;;
stop)
  for p in proxy app; do
    f="$T/$p.pid"
    if [ -f "$f" ]; then kill "$(cat "$f")" 2>/dev/null || true; rm -f "$f"; fi
  done
  sleep 1
  rm -rf "$T"
  echo "Testversjon stoppet og slettet"
  ;;
*) echo "bruk: $0 start|stop"; exit 1 ;;
esac
