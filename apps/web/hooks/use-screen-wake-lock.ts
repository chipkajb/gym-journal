import { useEffect } from "react";

/**
 * Keeps the screen on while `active`. Needs HTTPS: browsers hide `navigator.wakeLock` on plain HTTP.
 * The system drops the lock whenever the page is hidden, so it is requested again on return.
 */
export function useScreenWakeLock(active: boolean): void {
  useEffect(() => {
    if (!active || !("wakeLock" in navigator)) return;

    let cancelled = false;
    let pending = false;
    let sentinel: WakeLockSentinel | null = null;

    const acquire = async () => {
      if (pending || document.visibilityState !== "visible") return;
      if (sentinel && !sentinel.released) return;
      pending = true;
      try {
        const lock = await navigator.wakeLock.request("screen");
        if (cancelled) void lock.release();
        else sentinel = lock;
      } catch {
        /* denied (e.g. low battery); the next tap or return to the app tries again */
      } finally {
        pending = false;
      }
    };

    void acquire();
    document.addEventListener("visibilitychange", acquire);
    window.addEventListener("pointerdown", acquire, { passive: true });

    return () => {
      cancelled = true;
      document.removeEventListener("visibilitychange", acquire);
      window.removeEventListener("pointerdown", acquire);
      void sentinel?.release();
    };
  }, [active]);
}
