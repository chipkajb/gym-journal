#!/usr/bin/env bash
# Is Gym Journal reachable from the PUBLIC internet? A health check run on this host, where
# MagicDNS resolves the Funnel name to the tailnet IP, so it stays green even when Funnel has no public DNS
# record (the symptom: "Safari can't find the server", or the service worker's "FetchEvent.respondWith received
# an error: no-response", for anyone outside the tailnet). This asks a public resolver instead, then fetches
# /api/health through the public address it returned, so the request takes the Funnel ingress path.
# Usage: deploy/funnel-check.sh [NEXTAUTH_URL]   (default: NEXTAUTH_URL from .env). funnel-watch.sh runs it on a timer.
set -euo pipefail
cd "$(dirname "$0")/.."
url="${1:-$(grep -E '^NEXTAUTH_URL=' .env 2>/dev/null | cut -d= -f2- || true)}"
[ -n "$url" ] || { echo "no NEXTAUTH_URL (pass it as an argument)"; exit 2; }
host="${url#*://}"; host="${host%%[:/]*}"
port="${url#*://"$host"}"; port="${port#:}"; port="${port%%/*}"; port="${port:-443}"

# Ask by IP, not by name: the host's own resolver blips often enough that "could not resolve cloudflare-dns.com"
# read as an outage and restarted a healthy sidecar six times in a day (2026-11-01). If neither resolver answers we
# know nothing about the public record, so exit 3 (inconclusive) and let the watcher try again next run.
answer=""
for doh in 1.1.1.1 1.0.0.1; do
  answer="$(curl -fsS -m 10 -H 'accept: application/dns-json' \
    "https://${doh}/dns-query?name=${host}&type=A" 2>/dev/null)" && break
  answer=""
done
[ -n "$answer" ] || { echo "UNKNOWN: could not reach a public DNS-over-HTTPS resolver from this host."; exit 3; }
ip="$(grep -o '"data":"[0-9.]*"' <<<"$answer" | head -1 | cut -d'"' -f4 || true)"
if [ -z "$ip" ]; then
  cat <<MSG
FAIL: no public DNS record for ${host}.
Tailscale has dropped this node's Funnel name, so people outside the tailnet cannot find the server.
Fix: docker restart gymjournal-tailscale   (re-announces Funnel; funnel-watch.sh does this itself)
then re-run this script (DNS can take a few minutes).
MSG
  exit 1
fi
if ! curl -fsS -m 30 -o /dev/null --resolve "${host}:${port}:${ip}" "${url%/}/api/health"; then
  echo "FAIL: ${host} resolves publicly (${ip}) but /api/health does not answer through it."
  exit 1
fi
echo "OK: ${host} resolves publicly and /api/health answers through ${ip}."
