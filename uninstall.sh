#!/bin/bash
# Fjerner alt fjernstyrings-oppsettet fra Mac-en. Spør før hvert steg som sletter noe.
set -uo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
source "$DIR/scripts/common.sh"

ask() { read -r -p "$1 [j/N] " a; [ "$a" = "j" ] || [ "$a" = "J" ]; }

echo "Dette fjerner fjernstyringsoppsettet fra Mac-en."
ask "Fortsette?" || exit 0

# 1. Logg Mac-en ut av tailnettet (krever at tailscaled kjører et øyeblikk)
if [ -f "$TS_STATE/tailscaled.state" ] && [ -x "$TAILSCALED" ]; then
  if ! is_running tailscaled; then
    XDG_DATA_HOME="$TS_STATE/xdg" TS_LOGS_DIR="$TS_STATE/logs" "$TAILSCALED" --no-logs-no-support \
      --tun=userspace-networking --statedir="$TS_STATE" --socket="$TS_SOCK" >/dev/null 2>&1 &
    echo $! >"$RUN/tailscaled.pid"
    for _ in $(seq 1 20); do ts status --json >/dev/null 2>&1 && break; sleep 0.5; done
  fi
  ts serve reset >/dev/null 2>&1 || true
  ts logout >/dev/null 2>&1 && echo "Mac-en er logget ut av Tailscale."
fi

# 2. Stopp alt
"$DIR/stop.sh"

# 3. Programmer
if brew list tailscale >/dev/null 2>&1 && ask "Avinstallere tailscale (Homebrew)?"; then
  brew uninstall tailscale && brew cleanup tailscale >/dev/null 2>&1
fi
load_nvm
if nvm ls "$NODE_VERSION" >/dev/null 2>&1 && ask "Avinstallere Node $NODE_VERSION (nvm)? Svar nei hvis du bruker den til annet."; then
  nvm deactivate >/dev/null 2>&1 || true
  nvm uninstall "$NODE_VERSION"
fi

# 4. Data i prosjektmappen
if ask "Slette app/, data/, state/, logs/ og run/ i $DIR (inkl. logger)?"; then
  rm -rf "$DIR/app" "$DIR/data" "$DIR/state" "$DIR/logs" "$DIR/run"
  echo "Slettet."
fi

# 5. Sporsøk
echo
echo "== Sporsøk (skal være tomt) =="
find ~/Library/LaunchAgents /Library/LaunchDaemons ~/.local ~/.config ~/Library/Caches ~/Library/Application\ Support \
  -maxdepth 3 \( -iname '*tailscale*' -o -iname '*WsScrcpyWeb*' \) 2>/dev/null
launchctl list 2>/dev/null | grep -i tailscale
echo "(ferdig)"

cat <<'EOF'

== Gjør dette manuelt ==
1. https://login.tailscale.com/admin/machines → fjern Mac-en (og evt. mobilen din).
2. Admin → Access controls: fjern regelen for Mac-en, eller slett hele tailnettet
   (Settings → General → Delete tailnet) om du ikke bruker Tailscale til annet.
3. På mobilen din: avinstaller Tailscale-appen om du ikke vil ha den.
4. Valgfritt: trekk tilbake USB-feilsøking på de styrte mobilene
   (Utvikleralternativer → Tilbakekall USB-feilsøkingsautorisasjoner).
5. Til slutt kan hele prosjektmappen slettes (rm -rf på mappen du kjørte skriptene fra).
EOF
