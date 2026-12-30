import { beforeAll, afterAll } from "@jest/globals";
import request from "supertest";
import dotenv from "dotenv";
import { execFileSync } from "node:child_process";
dotenv.config({ path: ".env.test", override: true, quiet: true });
const url = new URL(process.env.DATABASE_URL);
if (
  url.hostname !== "localhost" ||
  url.pathname !== "/digital_khata_test" ||
  url.search
)
  throw Error("Tests require a separate local test database");
execFileSync(
  process.execPath,
  ["node_modules/prisma/build/index.js", "migrate", "deploy"],
  { env: { ...process.env } },
);
const { app } = await import("../dist/app.js");
const { prisma } = await import("../dist/lib/prisma.js");
export const api = request(app);
export { prisma };
beforeAll(async () => {
  const [db] = await prisma.$queryRaw`SELECT current_database() AS name`;
  if (db.name !== "digital_khata_test") throw Error("Unsafe test connection");
  await prisma.auditLog.deleteMany();
  await prisma.supplierProduct.deleteMany();
  await prisma.stockMovement.deleteMany();
  await prisma.sale.deleteMany();
  await prisma.purchase.deleteMany();
  await prisma.supplier.deleteMany();
  await prisma.product.deleteMany();
  await prisma.brand.deleteMany();
  await prisma.category.deleteMany();
  await prisma.customer.deleteMany();
  await prisma.store.deleteMany();
  await prisma.user.deleteMany();
});
afterAll(async () => {
  await prisma.$disconnect();
});
