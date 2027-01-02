import { prisma } from "@/lib/prisma";

/** The app is public and single-user: in production only the first account can be created. */
export async function isRegistrationOpen(): Promise<boolean> {
  if (process.env.NODE_ENV !== "production") return true;
  return (await prisma.user.count()) === 0;
}
