# Felles oppsett for skriptene. Brukes med: source scripts/common.sh (DIR må være satt).
if [ ! -f "$DIR/config.env" ]; then
  cp "$DIR/config.example.env" "$DIR/config.env"
  echo "Laget config.env fra config.example.env (rediger den ved behov)." >&2
fi
set -a
source "$DIR/config.env"
set +a

APP_DIR="$DIR/app/ws-scrcpy-web"
export DATA_ROOT="$DIR/data"
export DEPS_PATH="$DIR/data/dependencies"
TS_STATE="$DIR/state/tailscale"
TS_SOCK="$DIR/state/tailscaled.sock"
RUN="$DIR/run"
LOGS="$DIR/logs"
BREW_PREFIX="${HOMEBREW_PREFIX:-/opt/homebrew}"
TAILSCALE="$BREW_PREFIX/bin/tailscale"
TAILSCALED="$BREW_PREFIX/opt/tailscale/bin/tailscaled"

# Alle tailscale-kommandoer går mot vår egen tailscaled (state i prosjektmappen)
ts() { "$TAILSCALE" --socket="$TS_SOCK" "$@"; }

load_nvm() {
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
  # shellcheck disable=SC1091
  set +u; . "$NVM_DIR/nvm.sh"; set -u
}

node_bin() { load_nvm; nvm which "$NODE_VERSION"; }

# PID-hjelpere
pid_of() { [ -f "$RUN/$1.pid" ] && cat "$RUN/$1.pid" || true; }
is_running() { local p; p="$(pid_of "$1")"; [ -n "$p" ] && kill -0 "$p" 2>/dev/null; }

stop_pid() {
  local name="$1" p
  p="$(pid_of "$name")"
  if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then
    kill "$p" 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do kill -0 "$p" 2>/dev/null || break; sleep 0.5; done
    kill -0 "$p" 2>/dev/null && kill -9 "$p" 2>/dev/null || true
    echo "stoppet $name ($p)"
  fi
  rm -f "$RUN/$name.pid"
}

wait_http() { # url, sekunder
  for _ in $(seq 1 "$2"); do curl -s -o /dev/null --max-time 2 "$1" && return 0; sleep 1; done
  return 1
}

# Lytter noe på APP_PORT/LOG_PORT på annet enn loopback? Da er noe galt.
exposed_ports() {
  lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk -v a=":$APP_PORT" -v b=":$LOG_PORT" \
    '$9 ~ a"$" || $9 ~ b"$" { if ($9 !~ /^127\.0\.0\.1:/ && $9 !~ /^\[::1\]:/) print }'
}
