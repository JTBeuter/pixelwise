#!/bin/bash
# measure.sh - Reproduzierbare Messung der API-Performance für die Projektarbeit

if [ "$#" -ne 2 ]; then
    echo "Verwendung: $0 <prod-ip> <cloudflare-domain>"
    echo "Beispiel:   $0 192.168.56.11 pixelwise.deinedomain.de"
    exit 1
fi

PROD_IP=$1
CF_DOMAIN=$2
ENDPOINT="/api/health"

echo "=========================================================="
echo " 1. Baseline: Direkt auf prod-VM (HTTP Port 8000)"
echo "=========================================================="
echo "Warmup..."
curl -s "http://${PROD_IP}:8000${ENDPOINT}" > /dev/null

echo "Messe TTFB & Total Time (10 Durchläufe)..."
for i in {1..10}; do
    curl -o /dev/null -s -w "Run $i: TTFB = %{time_starttransfer}s | Total = %{time_total}s\n" "http://${PROD_IP}:8000${ENDPOINT}"
done

echo ""
echo "=========================================================="
echo " 2. Nachher: Über Cloudflare Tunnel (HTTPS)"
echo "=========================================================="
echo "Warmup..."
curl -s "https://${CF_DOMAIN}${ENDPOINT}" > /dev/null

echo "Messe TLS Handshake, TTFB & Total Time (10 Durchläufe)..."
for i in {1..10}; do
    curl -o /dev/null -s -w "Run $i: TLS = %{time_appconnect}s | TTFB = %{time_starttransfer}s | Total = %{time_total}s\n" "https://${CF_DOMAIN}${ENDPOINT}"
done

echo ""
echo "=> Cloudflare Cache Header Check (Frontend):"
curl -I -s "https://${CF_DOMAIN}/" | grep -iE "CF-Cache-Status|Server"

echo ""
echo "=========================================================="
echo " 3. Security Baseline (nmap Portscan)"
echo "=========================================================="
echo "Scanne Ports auf ${PROD_IP}..."
nmap -p 80,443,8000 "${PROD_IP}"
