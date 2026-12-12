import { updateAdmin } from "../src/services/auth.service.js";
import { prisma } from "../src/lib/prisma.js";
try {
  await updateAdmin();
  console.log("Existing admin updated");
} catch {
  console.error(
    "Update failed. Check that the admin exists and the new phone is available.",
  );
  process.exitCode = 1;
} finally {
  await prisma.$disconnect();
}
