import { Prisma } from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import type { Range } from "../validators/sale.validator.js";
import { profile } from "./shop.service.js";
import { productLabel, productLabelSelect } from "./brand.service.js";

type Sold = {
  productId: string;
  productSnapshot: Prisma.JsonObject;
  quantity: Prisma.Decimal;
  revenuePaisa: Prisma.Decimal;
};

// Sale rows are created only on checkout. A credit balance affects collections,
// never demand. Keep stock separate so unsold and reclassified products are visible.
export async function performance(owner: string, { from, to }: Range) {
  const { id: storeId } = await profile(owner);
  const midnight = (day: string) => new Date(day + "T00:00:00+05:45");
  const [sales, stock] = await prisma.$transaction(
    [
      prisma.$queryRaw<Sold[]>`
 SELECT i."productId",i."productSnapshot",SUM(i.quantity) AS quantity,
 SUM(i."lineTotalPaisa") AS "revenuePaisa"
 FROM "Sale" s JOIN "SaleItem" i ON i."saleId"=s.id
 WHERE s."storeId"=${storeId}::uuid
 ${from ? Prisma.sql`AND s."createdAt">=${midnight(from)}` : Prisma.empty}
 ${to ? Prisma.sql`AND s."createdAt"<${new Date(midnight(to).getTime() + 86400000)}` : Prisma.empty}
 GROUP BY i."productId",i."productSnapshot"
 ORDER BY MAX(s."createdAt") DESC, i."productId"`,
      prisma.product.findMany({
        where: { storeId, isActive: true },
        select: {
          ...productLabelSelect,
          id: true,
          stockQuantity: true,
          categoryId: true,
          category: { select: { id: true, name: true } },
        },
      }),
    ],
    { isolationLevel: "RepeatableRead" },
  );
  // Use thousandths of the selling unit to sum fractional quantities exactly.
  return {
    sales: sales.map(
      ({ productId, productSnapshot, quantity, revenuePaisa }) => ({
        productId,
        productSnapshot,
        soldMilli: quantity.times(1000).toFixed(0),
        revenuePaisa: revenuePaisa.toFixed(0),
      }),
    ),
    stock: stock.map((p) => ({
      productId: p.id,
      product: {
        ...productLabel(p),
        categoryId: p.categoryId,
        category: p.category,
      },
      availableMilli: p.stockQuantity.times(1000).toFixed(0),
    })),
  };
}
