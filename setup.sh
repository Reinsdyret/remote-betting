#!/bin/bash
# Engangsinstallasjon (kan kjøres på nytt). Starter ingenting og legger ikke inn autostart.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
source "$DIR/scripts/common.sh"
mkdir -p "$LOGS"

echo "== 0/6 Forutsetninger =="
missing=0
[ "$(uname -s)" = "Darwin" ] || { echo "Bare macOS støttes foreløpig."; exit 1; }
command -v brew >/dev/null || { echo "Mangler Homebrew: https://brew.sh"; missing=1; }
command -v git >/dev/null || { echo "Mangler git: kjør xcode-select --install"; missing=1; }
[ -s "${NVM_DIR:-$HOME/.nvm}/nvm.sh" ] || { echo "Mangler nvm: https://github.com/nvm-sh/nvm#installing-and-updating"; missing=1; }
[ "$missing" = 0 ] || exit 1
if [ ! -x "$(brew --prefix)/bin/adb" ]; then
  echo "Installerer adb (Android platform-tools)"
  brew install --cask android-platform-tools
fi

echo "== 1/6 Tailscale (Homebrew, kun CLI – ingen brew services) =="
if ! command -v tailscaled >/dev/null && [ ! -x /opt/homebrew/opt/tailscale/bin/tailscaled ]; then
  brew install tailscale
fi

echo "== 2/6 Node $NODE_VERSION via nvm =="
load_nvm
nvm install "$NODE_VERSION" >/dev/null
NODE_BIN="$(nvm which "$NODE_VERSION")"
echo "Node: $NODE_BIN"

echo "== 3/6 ws-scrcpy-web $WSW_VERSION =="
if [ -d "$APP_DIR/.git" ]; then
  have="$(git -C "$APP_DIR" describe --tags --exact-match 2>/dev/null || echo ukjent)"
  if [ "$have" != "$WSW_VERSION" ]; then
    echo "Har $have, vil ha $WSW_VERSION – henter på nytt"
    rm -rf "$APP_DIR"
  fi
fi
if [ ! -d "$APP_DIR/.git" ]; then
  git clone --quiet --depth 1 --branch "$WSW_VERSION" https://github.com/bilbospocketses/ws-scrcpy-web "$APP_DIR"
fi
echo "Commit: $(git -C "$APP_DIR" rev-parse HEAD)" | tee "$DIR/logs/installed-version.txt"

echo "== 4/6 Patcher: lytt kun på 127.0.0.1, naturlig scrolling =="
"$DIR/scripts/patch-bind.sh" "$APP_DIR"
"$(nvm which "$NODE_VERSION")" "$DIR/scripts/patch-scroll.mjs" "$APP_DIR"

echo "== 5/6 Bygg =="
# Fjern-terminalen (adb shell i nettleseren) krever en node-pty-"seed" som bare
# lages av scripts/stage-seed-node-pty.mjs. Den kjører vi ALDRI, så terminalen er av.
(
  cd "$APP_DIR"
  PATH="$(dirname "$NODE_BIN"):$PATH"
  npm ci --no-audit --no-fund
  node scripts/stage-seed-scrcpy-server.mjs
  npm run build
  rm -rf seed/node-pty-pkg
)

echo "== 6/6 Avhengigheter: bruk Homebrew-adb og Node $NODE_VERSION (appen ville ellers lastet ned Linux-versjoner) =="
mkdir -p "$DEPS_PATH/adb" "$DEPS_PATH/node"
ln -sfn "$(brew --prefix)/bin/adb" "$DEPS_PATH/adb/adb"
ln -sfn "$NODE_BIN" "$DEPS_PATH/node/node"
"$DEPS_PATH/adb/adb" version | head -1

echo
echo "Ferdig. Neste steg: se README.md (første lokale kjøring: ./start.sh --local)"
