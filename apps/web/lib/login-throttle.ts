const MAX_ATTEMPTS = 10;
const WINDOW_MS = 15 * 60_000;

// ponytail: in-memory, so a restart clears it; move to Postgres if the app ever runs more than one instance.
const attempts = new Map<string, { count: number; resetAt: number }>();

/** Counts the attempt up front, so parallel requests cannot slip past the limit. */
export function allowLoginAttempt(ip: string, now = Date.now()): boolean {
  for (const [key, entry] of attempts) {
    if (entry.resetAt <= now) attempts.delete(key);
  }
  const entry = attempts.get(ip) ?? { count: 0, resetAt: now + WINDOW_MS };
  entry.count += 1;
  attempts.set(ip, entry);
  return entry.count <= MAX_ATTEMPTS;
}

export function clearLoginAttempts(ip: string): void {
  attempts.delete(ip);
}
