#!/usr/bin/env bash
# Restart the Tailscale sidecar when the public address stops working, at most once an hour.
# Run by gym-journal-funnel.timer. Tailscale sometimes drops a Funnel name from public DNS while the node
# still reports "Funnel on"; restarting the sidecar announces it again.
set -euo pipefail
cd "$(dirname "$0")/.."
rc=0
deploy/funnel-check.sh || rc=$?
[ "$rc" -eq 1 ] || exit 0 # 0 = reachable, 2/3 = nothing known about the public address

started="$(date -d "$(docker inspect -f '{{.State.StartedAt}}' gymjournal-tailscale)" +%s)"
if (($(date +%s) - started < 3600)); then
  echo "Sidecar started less than an hour ago; not restarting it again yet."
  exit 1
fi
echo "Restarting gymjournal-tailscale..."
docker restart gymjournal-tailscale
