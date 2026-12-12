import { seedAdmin } from "../src/services/auth.service.js";
import { prisma } from "../src/lib/prisma.js";
try {
  console.log(await seedAdmin());
} catch (error) {
  console.error(
    error instanceof Error &&
      error.message === "Admin phone belongs to a non-admin user"
      ? error.message
      : "Admin seed failed",
  );
  process.exitCode = 1;
} finally {
  await prisma.$disconnect();
}
