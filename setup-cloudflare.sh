#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Cloudflare Tunnel Setup ==="

# 1. Prüfen ob .env existiert und laden
if [ ! -f "$SCRIPT_DIR/.env" ]; then
    echo "Fehler: .env Datei nicht gefunden. Bitte anlegen und CLOUDFLARE_TUNNEL_TOKEN setzen."
    exit 1
fi

set -a; source "$SCRIPT_DIR/.env"; set +a

if [ -z "${CLOUDFLARE_TUNNEL_TOKEN:-}" ] || [ "${CLOUDFLARE_TUNNEL_TOKEN}" = "dein-cloudflare-token-hier" ]; then
    echo "Dein Cloudflare Tunnel Token fehlt in der .env Datei."
    echo "Im Cloudflare Zero Trust Dashboard:"
    echo "1. Networking -> Tunnels -> Create Tunnel -> Tunnelname vergeben -> Create Tunnel"
    echo "2. Wähle als OS 'Debian' und scrolle zu 'Copy or run manual'"
    echo ""
    echo "Bitte kopiere nun exakt den angezeigten Befehl"
    echo "(z. B.: cloudflared service install eyJ...) und füge ihn hier ein (Enter drücken):"
    read -r CF_INPUT
    
    # Extrahiere den Token (startet immer mit 'eyJh')
    EXTRACTED_TOKEN=$(echo "$CF_INPUT" | grep -o 'eyJh[a-zA-Z0-9_-]*' | head -1)
    
    if [ -z "$EXTRACTED_TOKEN" ]; then
        echo "Fehler: Konnte keinen gültigen Cloudflare-Token in der Eingabe finden."
        exit 1
    fi
    
    # Hänge den Token an die .env an
    echo "CLOUDFLARE_TUNNEL_TOKEN=\"$EXTRACTED_TOKEN\"" >> "$SCRIPT_DIR/.env"
    export CLOUDFLARE_TUNNEL_TOKEN="$EXTRACTED_TOKEN"
    echo "=> Token erfolgreich extrahiert und in .env gespeichert!"
fi

# 2. cloudflared installieren (falls noch nicht vorhanden)
if ! command -v cloudflared >/dev/null 2>&1; then
    echo "Installiere cloudflared..."
    curl -L --output cloudflared.deb https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb
    sudo dpkg -i cloudflared.deb
    rm cloudflared.deb
else
    echo "cloudflared ist bereits installiert."
fi

# 3. Tunnel als Systemdienst registrieren (Remotely Managed)
echo "Registriere Tunnel-Dienst via Cloudflare Native Install..."
# cloudflared service install liefert einen Fehler, falls der Service schon existiert, deshalb || true
sudo cloudflared service install "${CLOUDFLARE_TUNNEL_TOKEN}" || true

echo "=== Status: cloudflared ==="
sudo systemctl status cloudflared --no-pager

echo "=== Setup abgeschlossen ==="
echo "Bitte stelle sicher, dass im Cloudflare Zero Trust Dashboard die Route konfiguriert ist:"
echo "Public Hostname -> http://localhost:8000"
