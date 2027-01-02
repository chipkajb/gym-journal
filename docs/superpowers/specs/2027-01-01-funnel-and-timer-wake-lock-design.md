# Public access through Tailscale Funnel, and keep-awake while the timer runs

**Status:** approved 2027-01-01

**Why:** the phone is often on a work tailnet, so `http://<tailnet-ip>:3001` is unreachable. The screen also locks
mid-workout: the keep-awake code existed, but `navigator.wakeLock` is only exposed over HTTPS.

## Approaches

- **Sidecar Tailscale node (picked), same as Berean:** own name on port 443, no change to the host's Tailscale.
  Needs a one-time auth key.
- **Funnel on the host node:** no key, but shares the host's name, whose public DNS record has gone missing before.

## Design

- Compose service `tailscale` (profile `ts`) proxies `https://gym-journal.<tailnet>.ts.net` to `app:3001`.
  The app port is published on loopback only.
- `deploy/funnel-check.sh` tests the public path; `deploy/funnel-watch.sh` runs it from a systemd timer and restarts
  the sidecar when it fails, at most once an hour.
- Registration closes once an account exists (production only). Google sign-in follows the same rule.
- Ten login attempts per client IP per 15 minutes; a successful login clears the count.
- `/api/exercises` requires a session.
- The screen wake lock is held only while the timer runs, including its get-ready countdown.

## Limits

- Login counts live in memory, so an app restart clears them.
- iOS supports the wake lock in Home Screen apps from 18.4.
