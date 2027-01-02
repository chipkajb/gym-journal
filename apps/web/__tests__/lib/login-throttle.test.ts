import { allowLoginAttempt, clearLoginAttempts } from "@/lib/login-throttle";

describe("login throttle", () => {
  it("blocks the 11th attempt in the window, per IP", () => {
    for (let i = 0; i < 10; i++) expect(allowLoginAttempt("1.1.1.1", 0)).toBe(true);
    expect(allowLoginAttempt("1.1.1.1", 1)).toBe(false);
    expect(allowLoginAttempt("2.2.2.2", 1)).toBe(true);
  });

  it("allows attempts again once the window has passed", () => {
    for (let i = 0; i < 11; i++) allowLoginAttempt("3.3.3.3", 0);
    expect(allowLoginAttempt("3.3.3.3", 15 * 60_000)).toBe(true);
  });

  it("clears the count after a successful login", () => {
    for (let i = 0; i < 10; i++) allowLoginAttempt("4.4.4.4", 0);
    clearLoginAttempts("4.4.4.4");
    expect(allowLoginAttempt("4.4.4.4", 1)).toBe(true);
  });
});
