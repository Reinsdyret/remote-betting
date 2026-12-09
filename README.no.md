# Fjernstyring av Android-mobiler (fase 1: Mac)

> English documentation: [README.md](README.md). Denne norske versjonen er den opprinnelige bruksanvisningen.

Mobilene (USB) ← adb ← **ws-scrcpy-web** (127.0.0.1:8000) ← **logg-proxy** (127.0.0.1:8080) ← **tailscale serve** (HTTPS, kun ditt tailnet) ← mobilen din.

Ingen autostart, ingen åpne porter, ingen Funnel. Alt ligger i denne mappen.

| Kommando | Hva |
|---|---|
| `./start.sh` | Starter alt og viser URL-en du åpner på mobilen din |
| `./start.sh --local` | Bare lokalt på Mac-en (oppsett og test), ingen Tailscale |
| `./stop.sh` | Stopper alt og sjekker at ingenting kjører |
| `./status.sh` | Prosesser, porter, Tailscale, mobiler, hvem som har koblet til |
| `./setup.sh` | Installerer og bygger (kjør på nytt etter at du har endret `WSW_VERSION`) |
| `./uninstall.sh` | Fjerner alt (spør først) |

## Første gang (i denne rekkefølgen)

1. **Lag innlogging i appen (før noe eksponeres):**
   `./start.sh --local` → åpne http://127.0.0.1:8080/?classic=1 på Mac-en → **Settings → Users**:
   trykk **manage users**, lag en admin-bruker med sterkt passord (fra passordbehandler), og trykk **enable login**.
   Koble til mobilene og gi hver et navn (device label). Deretter `./stop.sh`.
   `./start.sh` nekter å koble til Tailscale før innlogging er på.
2. **Tailscale-konto:** lag en gratis konto (Personal) på tailscale.com. Logg inn med en konto som har
   tofaktor (se sjekklisten). Admin → **DNS**: slå på **MagicDNS** og **HTTPS Certificates**.
3. **`./start.sh`**: første gang vises en innloggingslenke. Åpne den og godkjenn Mac-en.
4. **Mobilen din:** installer Tailscale-appen og logg inn med samme konto.
5. **Fyll inn `config.env`:** `EXPECTED_LOGIN` (Tailscale-brukernavnet ditt) og `EXPECTED_PHONE_IP`
   (mobilens 100.x-adresse). Da varsles du om alle andre tilkoblinger.
6. **Tilgangsregler:** fyll inn IP-ene i `policy/tailscale-policy.hujson` og lim inn alt i
   admin → Access controls. Lagringen nektes hvis testene feiler.
7. `./stop.sh && ./start.sh`, og åpne URL-en på mobilen med wifi av (bare mobildata).

## Panelet
`/` åpner eget panel (`panel/`), og innloggingen skjer i panelet.
- **PC:** listen til venstre. Klikk en enhet for å åpne den som flis; du kan åpne flere samtidig.
  S/M/L øverst endrer størrelsen. Tastaturet ditt går bare til den aktive flisen, den med blå ramme
  og merket «tastatur». Klikk på en flis for å gjøre den aktiv.
- **Mobil:** listen, og én enhet om gangen i fullskjerm med Tilbake/Hjem/Apper nederst.
- Under **⋯** på hver enhet: volum, av/på, skjerm av/på, skjermbilde, koble til på nytt,
  «Vis alle kontroller» (appens egen verktøylinje) og «Gi nytt navn».
- Tannhjulet åpner innstillingene. Den gamle siden ligger under System → Avansert (`/?classic=1`).
- Skal du ta opp en demo? Innstillinger → «Skjul sensitiv info» skjuler serienumre, brukernavn, IP-er og Tailscale-innlogginger i panelet. Mobilskjermene og den gamle siden vises som de er.
- Demo uten innlogging og uten mobiler: `/panel/?demo` (5 falske enheter) eller `/panel/?demo=20` (opptil 60). Ingenting sendes til ekte mobiler.
- Testversjon for utvikling (egen database, uten innlogging, kun lokalt, uten Tailscale):
  `scripts/test-instance.sh start` gir http://127.0.0.1:8180/panel/, og `stop` sletter den igjen.

## Viktig å vite
- Logg-proxyen sperrer disse knappene i appen (de gir feilmelding): **installere som tjeneste**
  (det ville gitt autostart), **oppdatere appen**, **oppdatere adb/Node** (appen ville lastet ned
  Linux-versjoner), **lokal HTTPS** (den installerer mkcert og et rotsertifikat; Tailscale gir
  allerede HTTPS) og **restart av serveren**. Velkomstveiviseren er slått av i `start.sh`.
- Ikke bruk appens egen oppdaterer. Oppdater ved å endre `WSW_VERSION` i `config.env` og
  kjøre `./setup.sh`. Den avbryter hvis patchen som låser appen til 127.0.0.1 ikke lenger passer.
- Appen skriver ved oppstart at den kan nås på `http://192.168.x.x:8000`. Det stemmer ikke:
  den lytter bare på 127.0.0.1 (se `./status.sh`).
- Fjern-terminalen (adb shell i nettleseren) er av med vilje. Filbrowseren kan ikke slås av.
  Den er beskyttet av innlogging og tilgangsregler.
- Gjennom `tailscale serve` ser all trafikk ut som om den kommer fra Mac-en selv. Derfor sperrer
  logg-proxyen endepunkter appen bare stoler på for lokal bruk (shutdown, whoami, embed).
- Mac-en holdes våken mens appen kjører (`caffeinate`). Hvis du lukker lokket, sover den likevel.
- Bruk ikke desktop-scrcpy samtidig med appen.

## Logger
- `logs/access.log`: hver tilgang (tid, Tailscale-bruker, IP, sti, start og slutt for strømmer)
- `logs/alerts.log` + macOS-varsel: tilgang fra ukjent bruker eller IP
- `data/logs/ws-scrcpy-web.log`: appens egen logg
- `logs/tailscaled.log`: Tailscale

## Sikkerhetssjekkliste
- [ ] Kontoen du logger inn i Tailscale med (Google/Apple/GitHub/Microsoft) har tofaktor med
      passkey eller autentiseringsapp, ikke SMS. Gjenopprettingskodene er lagret trygt.
- [ ] Gå gjennom aktive økter og tilkoblede apper hos den kontoen.
- [ ] Tailscale admin → Users: bare deg. Ingen aktive invitasjoner.
- [ ] Admin → Settings → Device management: slå på **Device approval** hvis den finnes for planen din.
- [ ] Key expiry er på for alle enheter (ikke "Disable key expiry").
- [ ] Tilgangsreglene fra `policy/` er lagt inn, og testene passerer.
- [ ] Bruk aldri `tailscale funnel`. Reglene gjør det umulig, og `start.sh` stopper hvis det skjer.
- [ ] Innlogging er på i ws-scrcpy-web, med et unikt passord.
- [ ] Mobilen din har skjermlås (PIN/biometri). Passordet ligger i passordbehandler, ikke i nettleseren.
- [ ] De styrte mobilene har ingen VPN eller Tailscale, USB-tethering av og egen wifi/mobildata.
- [ ] Ingen autostart: `launchctl list | grep -i tailscale` gir ingenting.

## Hvis du mister mobilen din
1. Fra en hvilken som helst nettleser: https://login.tailscale.com/admin/machines → mobilen → **Remove**.
   Da er den ute av tailnettet med en gang. Lagre lenken som bokmerke nå.
2. Bytt passordet i ws-scrcpy-web. Logg ut økter og bytt passord hos kontoen du bruker til Tailscale.
3. `./stop.sh` når du er ved Mac-en.
4. En ny mobil får ny 100.x-adresse. Oppdater `policy/` og `config.env`.

## Test at det virker
1. `./start.sh` → `./status.sh`: 8000 og 8080 viser bare `127.0.0.1`, funnel er av og mobilene er listet.
2. Fra en annen maskin på hjemmenettet: `curl http://<mac-ip>:8000` skal gi "connection refused".
3. Mobilen din på mobildata: åpne URL-en, så vises innloggingssiden. Feil passord skal avvises.
   Riktig passord gir mobilene med navn. Bilde og berøring skal virke.
4. `logs/access.log` har en linje med deg og din 100.x-IP. Sett `EXPECTED_PHONE_IP` til en feil
   verdi og start på nytt, så skal du få et varsel.
5. En annen enhet i tailnettet (om du har en) skal ikke nå URL-en.
6. `./stop.sh`: URL-en svarer ikke lenger, og Mac-en vises som offline i admin.

## Fase 2 (skisse)
En egen boks som alltid er på: helst en N100 mini-PC (x86; appens Docker-image og AppImage er for x86),
eller en Raspberry Pi 5. Bruk en USB-hub med egen strømforsyning og eventuelt en liten UPS. Installer
Debian/Ubuntu med diskkryptering og `ufw default deny incoming`. tailscaled og appen kjører som
systemd-tjenester med samme 127.0.0.1-patch, logg-proxy og `tailscale serve`. Boksen får `tag:phonehost`
i tilgangsreglene. På mobilene slår du på "Disable adb authorization timeout", "Stay awake" og en
ladegrense på 80 %.
