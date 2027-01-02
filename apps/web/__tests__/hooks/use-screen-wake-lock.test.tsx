/**
 * @jest-environment jsdom
 */
import { act, renderHook } from "@testing-library/react";
import { useScreenWakeLock } from "@/hooks/use-screen-wake-lock";

function makeSentinel() {
  const sentinel = { released: false, release: jest.fn(async () => void (sentinel.released = true)) };
  return sentinel;
}

describe("useScreenWakeLock", () => {
  let sentinels: ReturnType<typeof makeSentinel>[];
  const request = jest.fn();

  beforeEach(() => {
    sentinels = [];
    request.mockReset().mockImplementation(async () => {
      const s = makeSentinel();
      sentinels.push(s);
      return s;
    });
    Object.defineProperty(navigator, "wakeLock", { value: { request }, configurable: true });
  });

  it("holds the lock only while active", async () => {
    const { rerender } = renderHook(({ on }) => useScreenWakeLock(on), { initialProps: { on: false } });
    expect(request).not.toHaveBeenCalled();
    await act(async () => rerender({ on: true }));
    expect(request).toHaveBeenCalledTimes(1);
    await act(async () => rerender({ on: false }));
    expect(sentinels[0].release).toHaveBeenCalled();
  });

  it("re-acquires after the system drops the lock", async () => {
    await act(async () => void renderHook(() => useScreenWakeLock(true)));
    sentinels[0].released = true;
    await act(async () => void document.dispatchEvent(new Event("visibilitychange")));
    expect(request).toHaveBeenCalledTimes(2);
  });

  it("releases a lock that arrives after the timer stopped", async () => {
    let resolve!: (s: ReturnType<typeof makeSentinel>) => void;
    request.mockReturnValue(new Promise((r) => (resolve = r)));
    const { unmount } = renderHook(() => useScreenWakeLock(true));
    unmount();
    const late = makeSentinel();
    await act(async () => resolve(late));
    expect(late.release).toHaveBeenCalled();
  });
});
