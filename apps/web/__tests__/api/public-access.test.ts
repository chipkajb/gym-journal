import { POST } from "@/app/api/auth/register/route";
import { GET } from "@/app/api/exercises/route";
import { prisma } from "@/lib/prisma";

jest.mock("next-auth", () => ({ getServerSession: jest.fn().mockResolvedValue(null) }));
jest.mock("@/lib/auth", () => ({ authOptions: {} }));
jest.mock("@/lib/prisma", () => ({
  prisma: {
    user: { count: jest.fn(), create: jest.fn(), findUnique: jest.fn() },
    profile: { create: jest.fn() },
    exercise: { findMany: jest.fn() },
  },
}));

const mocked = prisma as unknown as {
  user: { count: jest.Mock; create: jest.Mock; findUnique: jest.Mock };
  exercise: { findMany: jest.Mock };
};

const register = () =>
  POST(
    new Request("http://localhost/api/auth/register", {
      method: "POST",
      body: JSON.stringify({ name: "A", email: "a@example.com", password: "longenough" }),
    })
  );

describe("public surface", () => {
  const env = process.env as Record<string, string | undefined>;
  const original = env.NODE_ENV;
  beforeEach(() => {
    env.NODE_ENV = "production";
  });
  afterEach(() => {
    env.NODE_ENV = original;
    jest.clearAllMocks();
  });

  it("rejects registration once an account exists", async () => {
    mocked.user.count.mockResolvedValue(1);
    expect((await register()).status).toBe(403);
    expect(mocked.user.create).not.toHaveBeenCalled();
  });

  it("allows the first account", async () => {
    mocked.user.count.mockResolvedValue(0);
    mocked.user.findUnique.mockResolvedValue(null);
    mocked.user.create.mockResolvedValue({ id: "1", email: "a@example.com", name: "A" });
    expect((await register()).status).toBe(200);
  });

  it("requires a session for the exercise list", async () => {
    expect((await GET()).status).toBe(401);
    expect(mocked.exercise.findMany).not.toHaveBeenCalled();
  });
});
