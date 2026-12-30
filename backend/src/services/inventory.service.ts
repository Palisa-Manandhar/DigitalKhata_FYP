import { brandSelect, productLabel } from "./brand.service.js";
import { Prisma } from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { profile } from "./shop.service.js";
import type { LowFilters } from "../validators/product.validator.js";
import { effectiveLeadTime } from "./leadTime.js";
// Phase 10 will replace this temporary rule with the reorder point calculation.
export function suggestedQuantity(
  level: Prisma.Decimal,
  stock: Prisma.Decimal,
  onOrder: Prisma.Decimal,
) {
  return Prisma.Decimal.max(
    level.times(2).minus(stock).minus(onOrder),
    0,
  ).toNumber();
}
export async function lowRows(
  db: Prisma.TransactionClient,
  storeId: string,
  ids?: string[],
  filter: LowFilters = {},
) {
  const products = await db.product.findMany({
    where: {
      storeId,
      isActive: true,
      categoryId: filter.categoryId,
      brandId: filter.brandId === "UNBRANDED" ? null : filter.brandId,
      id: ids ? { in: ids } : undefined,
      stockQuantity:
        filter.stockStatus === "OUT"
          ? 0
          : {
              gt: filter.stockStatus === "LOW" ? 0 : undefined,
              lte: db.product.fields.lowStockLevel,
            },
    },
    include: {
      brand: { select: brandSelect },
      category: { select: { id: true, name: true } },
      suppliers: {
        where: { isPreferred: true, supplier: { isActive: true, storeId } },
        include: { supplier: true },
      },
      purchaseItems: {
        where: { purchase: { storeId, status: "ORDERED" } },
        select: { orderedQuantity: true },
      },
    },
    orderBy: [{ stockQuantity: "asc" }, { nameNormalised: "asc" }],
  });
  return products.map((p) => {
    const link = p.suppliers[0],
      s = link?.supplier;
    const incoming = p.purchaseItems.reduce(
      (sum, i) => sum.plus(i.orderedQuantity),
      new Prisma.Decimal(0),
    );
    return {
      productId: p.id,
      ...productLabel(p),
      categoryId: p.categoryId,
      category: p.category,
      stockQuantity: p.stockQuantity.toNumber(),
      lowStockLevel: p.lowStockLevel.toNumber(),
      onOrder: incoming.toNumber(),
      suggestedQuantity: suggestedQuantity(
        p.lowStockLevel,
        p.stockQuantity,
        incoming,
      ),
      unitCostPaisa: link?.lastCostPaisa ?? p.costPricePaisa ?? 0,
      supplierId: s?.id ?? null,
      supplierName: s?.name ?? null,
      effectiveLeadTimeDays: s
        ? effectiveLeadTime(link.leadTimeDays, s.defaultLeadTimeDays)
        : null,
    };
  });
}
export async function lowStock(owner: string, filter: LowFilters) {
  const s = await profile(owner);
  const rows = await lowRows(prisma, s.id, undefined, filter);
  const groups = new Map<string | null, typeof rows>();
  for (const row of rows) {
    if (!groups.has(row.supplierId)) groups.set(row.supplierId, []);
    groups.get(row.supplierId)!.push(row);
  }
  return {
    groups: Array.from(groups.values(), (items) => ({
      supplierId: items[0].supplierId,
      supplierName: items[0].supplierName,
      effectiveLeadTimeDays: items[0].supplierId
        ? Math.max(...items.map((i) => i.effectiveLeadTimeDays!))
        : null,
      items,
    })),
  };
}
export async function summary(owner: string) {
  const { id: storeId } = await profile(owner);
  const [rows, incoming] = await prisma.$transaction([
    prisma.product.findMany({
      where: { storeId, isActive: true },
      select: {
        stockQuantity: true,
        lowStockLevel: true,
        costPricePaisa: true,
      },
    }),
    prisma.purchase.findMany({
      where: { storeId, status: "ORDERED" },
      select: { id: true, purchaseNumber: true, expectedAt: true },
      orderBy: { expectedAt: "asc" },
    }),
  ]);
  const units = {
    OUT: new Prisma.Decimal(0),
    LOW: new Prisma.Decimal(0),
    IN_STOCK: new Prisma.Decimal(0),
  };
  let value = new Prisma.Decimal(0),
    lowCount = 0,
    outCount = 0;
  for (const p of rows) {
    const status = p.stockQuantity.isZero()
      ? "OUT"
      : p.stockQuantity.lte(p.lowStockLevel)
        ? "LOW"
        : "IN_STOCK";
    if (status === "OUT") outCount++;
    if (status === "LOW") lowCount++;
    units[status] = units[status].plus(p.stockQuantity);
    value = value.plus(p.stockQuantity.times(p.costPricePaisa ?? 0));
  }
  return {
    activeProducts: rows.length,
    totalUnitsByStatus: Object.fromEntries(
      Object.entries(units).map(([k, v]) => [k, v.toNumber()]),
    ),
    lowCount,
    outCount,
    stockValueAtCostPaisa: value.round().toNumber(),
    incomingPurchases: { count: incoming.length, orders: incoming },
  };
}
