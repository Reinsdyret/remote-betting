#!/bin/bash
# Stopper alt: tailscale serve, logg-proxy, app, adb-server, tailscaled.
set -uo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
source "$DIR/scripts/common.sh"

if is_running tailscaled; then
  ts serve reset >/dev/null 2>&1 && echo "tailscale serve av"
fi

stop_pid proxy
stop_pid caffeinate
stop_pid app

# adb-serveren appen startet (samme adb som Homebrew)
"$BREW_PREFIX/bin/adb" kill-server >/dev/null 2>&1 || true

if is_running tailscaled; then
  ts down >/dev/null 2>&1 || true
fi
stop_pid tailscaled

# Kontroll
LEFT="$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk -v a=":$APP_PORT\$" -v b=":$LOG_PORT\$" '$9 ~ a || $9 ~ b')"
PROCS="$(pgrep -fl "$DIR/(app|proxy)|$TS_SOCK" || true)"
if [ -z "$LEFT" ] && [ -z "$PROCS" ]; then
  echo "Alt stoppet."
else
  echo "ADVARSEL: noe kjører fortsatt:"; echo "$LEFT"; echo "$PROCS"
  exit 1
fi
