#!/bin/bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <CLOUDFLARE_DOMAIN>"
    echo "Example: $0 pixelwise.yourdomain.com"
    exit 1
fi

CF_DOMAIN=$1

# Automatische Erkennung der primären lokalen IP
PROD_IP=$(ip -4 route get 1.1.1.1 | awk '{print $7}' | head -n 1 2>/dev/null || true)
if [ -z "$PROD_IP" ]; then
    PROD_IP=$(hostname -I | awk '{print $1}')
fi

echo "=== Vorbereitung für akademischen Benchmark ==="
echo "Automatisch erkannte lokale IP-Adresse: $PROD_IP"
echo "Installiere benötigte Pakete (nmap, curl)..."
sudo apt-get update -qq
sudo apt-get install -y nmap curl >/dev/null

echo ""
echo "=== Phase 1: Vulnerable Baseline herstellen ==="
echo "Setze --host auf 0.0.0.0, um den Server nach außen zu öffnen..."
sudo sed -i 's/--host 127.0.0.1/--host 0.0.0.0/g' deploy/pixelwise.service
sudo cp deploy/pixelwise.service /etc/systemd/system/pixelwise.service
sudo systemctl daemon-reload
sudo systemctl restart pixelwise

echo "Warte kurz, bis FastAPI hochgefahren ist..."
sleep 3

echo ""
echo "=== Phase 2: Messungen starten ==="
chmod +x measure.sh
./measure.sh "$PROD_IP" "$CF_DOMAIN" | tee benchmark_results.txt

echo ""
echo "=== Phase 3: Zero Trust Architektur wiederherstellen ==="
echo "Setze --host auf 127.0.0.1, um den Port nach außen zu isolieren..."
sudo sed -i 's/--host 0.0.0.0/--host 127.0.0.1/g' deploy/pixelwise.service
sudo cp deploy/pixelwise.service /etc/systemd/system/pixelwise.service
sudo systemctl daemon-reload
sudo systemctl restart pixelwise

echo ""
echo "=== Benchmark abgeschlossen ==="
echo "-> Die Ergebnisse wurden auf dem Bildschirm ausgegeben und in 'benchmark_results.txt' gespeichert."
echo "-> Dein System ist jetzt wieder zu 100% im sicheren Zero-Trust Modus!"
