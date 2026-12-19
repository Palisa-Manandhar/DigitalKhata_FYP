import { defaultsFor } from "../src/services/shop.service.js";
import { create } from "../src/services/product.service.js";
import type { ProductUnit } from "../src/generated/prisma/client.js";
// Opt in with a specific demo store ID. Never seed a shop by display name alone.
async function seedProducts(storeId: string) {
  const s = await prisma.store.findUniqueOrThrow({ where: { id: storeId } });
  await defaultsFor(s.ownerId);
  const categories = await prisma.category.findMany({ where: { storeId } });
  const rows: [string, string, ProductUnit, number, number, number, number][] =
    [
      ["Rice", "Rice & Grains", "KG", 9500, 8000, 32, 10],
      ["Dal", "Pulses & Dal", "KG", 16500, 14000, 2.5, 5],
      ["Oil", "Oil & Ghee", "BOTTLE", 32000, 28000, 0, 6],
      ["Noodles", "Snacks & Noodles", "PACKET", 2500, 2000, 33, 12],
      ["Sugar", "Other", "KG", 11000, 9500, 1.5, 5],
      ["Tea", "Beverages", "PACKET", 15000, 12000, 15, 4],
      ["Biscuits", "Biscuits", "PACKET", 3000, 2400, 8, 10],
      ["Butter", "Dairy", "PACKET", 21000, 18000, 14, 5],
    ];
  for (const [
    name,
    category,
    unit,
    sellingPricePaisa,
    costPricePaisa,
    openingStock,
    lowStockLevel,
  ] of rows) {
    if (
      await prisma.product.findFirst({
        where: { storeId, nameNormalised: name.toLowerCase(), unit },
      })
    )
      continue;
    await create(s.ownerId, {
      name,
      unit,
      sellingPricePaisa,
      costPricePaisa,
      openingStock,
      lowStockLevel,
      categoryId: categories.find((c) => c.name === category)!.id,
    });
  }
}
import { seedAdmin } from "../src/services/auth.service.js";
import { prisma } from "../src/lib/prisma.js";
try {
  if (process.env.DEMO_STORE_ID) {
    await seedProducts(process.env.DEMO_STORE_ID);
  } else console.log(await seedAdmin());
} catch (error) {
  console.error(
    error instanceof Error &&
      error.message === "Admin phone belongs to a non-admin user"
      ? error.message
      : "Seed failed",
  );
  process.exitCode = 1;
} finally {
  await prisma.$disconnect();
}
