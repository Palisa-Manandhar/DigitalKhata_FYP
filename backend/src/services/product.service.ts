import { brandSelect, productLabel } from "./brand.service.js";
import { supplierView } from "./supplier.service.js";
import {
  Prisma,
  type Product,
  type StockReason,
  type Store,
} from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { AppError } from "../utils/app-error.js";
import { profile, audit } from "./shop.service.js";
import type {
  Create,
  Edit,
  Adjustment,
  Query,
} from "../validators/product.validator.js";
type Tx = Prisma.TransactionClient;
const include = {
  brand: { select: brandSelect },
  category: { select: { id: true, name: true } },
} as const;
const missing = () => new AppError(404, "NOT_FOUND", "Product not found");
function view(p: Product) {
  const stockQuantity = p.stockQuantity.toNumber(),
    lowStockLevel = p.lowStockLevel.toNumber();
  return {
    ...p,
    packSize: p.packSize?.toNumber() ?? null,
    stockQuantity,
    lowStockLevel,
    stockStatus:
      stockQuantity === 0
        ? "OUT"
        : stockQuantity <= lowStockLevel
          ? "LOW"
          : "IN_STOCK",
  };
}
export async function list(owner: string, q: Query) {
  const { id: storeId } = await profile(owner);
  const threshold = prisma.product.fields.lowStockLevel;
  const search = q.search?.replace(/[\\%_]/g, "\\$&");
  const where: Prisma.ProductWhereInput = {
    storeId,
    categoryId: q.categoryId,
    brandId: q.brandId === "UNBRANDED" ? null : q.brandId,
    isActive: q.status === "ALL" ? undefined : q.status === "ACTIVE",
    stockQuantity:
      q.stockStatus === "OUT"
        ? 0
        : q.stockStatus === "LOW"
          ? { gt: 0, lte: threshold }
          : q.stockStatus === "IN_STOCK"
            ? { gt: threshold }
            : undefined,
    OR: search
      ? [
          { nameNormalised: { contains: search.toLowerCase() } },
          { sku: { contains: search, mode: "insensitive" } },
          { variant: { contains: search, mode: "insensitive" } },
          { category: { normalizedName: { contains: search.toLowerCase() } } },
          { brand: { nameNormalised: { contains: search.toLowerCase() } } },
        ]
      : undefined,
  };
  const order: Prisma.ProductOrderByWithRelationInput =
    q.sort === "NEWEST"
      ? { createdAt: "desc" }
      : q.sort === "PRICE"
        ? { sellingPricePaisa: "asc" }
        : q.sort === "STOCK_LOW_FIRST"
          ? { stockQuantity: "asc" }
          : { nameNormalised: "asc" };
  const [rows, total] = await prisma.$transaction([
    prisma.product.findMany({
      where,
      include,
      orderBy: [order, { id: "asc" }],
      skip: (q.page - 1) * q.pageSize,
      take: q.pageSize,
    }),
    prisma.product.count({ where }),
  ]);
  return { items: rows.map(view), total, page: q.page };
}
export async function summary(owner: string) {
  const { id } = await profile(owner);
  const [s] = await prisma.$queryRaw<
    {
      totalActive: number;
      lowCount: number;
      outCount: number;
      value: Prisma.Decimal;
    }[]
  >`
 SELECT count(*)::int AS "totalActive",
 (count(*) FILTER (WHERE "stockQuantity">0 AND "stockQuantity"<="lowStockLevel"))::int AS "lowCount",
 (count(*) FILTER (WHERE "stockQuantity"=0))::int AS "outCount",
 round(coalesce(sum("stockQuantity"*"costPricePaisa"),0)) AS value
 FROM "Product" WHERE "storeId"=${id}::uuid AND "isActive"`;
  const { value, ...counts } = s!;
  return { ...counts, stockValuePaisa: value.toNumber() };
}
export async function detail(owner: string, id: string) {
  const { id: storeId } = await profile(owner);
  const p = await prisma.product.findUnique({
    where: { id, storeId },
    include: {
      ...include,
      suppliers: {
        where: { isPreferred: true, supplier: { isActive: true } },
        include: { supplier: true },
        take: 1,
      },
      movements: {
        include: {
          purchase: {
            select: {
              purchaseNumber: true,
              supplier: { select: { name: true } },
            },
          },
        },
        take: 20,
        orderBy: { createdAt: "desc" },
      },
    },
  });
  if (!p) throw missing();
  return {
    ...view(p),
    suppliers: undefined,
    preferredSupplier: p.suppliers[0] ? supplierView(p.suppliers[0]) : null,
    movements: p.movements.map((m) => ({
      ...m,
      change: m.change.toNumber(),
      balanceAfter: m.balanceAfter.toNumber(),
    })),
  };
}
export function check(unit: string, ...values: number[]) {
  if (
    !["KG", "GRAM", "LITRE", "ML"].includes(unit) &&
    !values.every(Number.isInteger)
  )
    throw new AppError(400, "WHOLE_ONLY", "Use whole numbers for this unit");
}
async function fields(
  tx: Tx,
  s: Store,
  data: Edit,
  currentBrand?: string | null,
) {
  if (data.brandId && data.brandId !== currentBrand) {
    // Hold the active assignment check through commit, including concurrent hides.
    const rows = await tx.$queryRaw<{ id: string }[]>`SELECT id FROM "Brand"
      WHERE id=${data.brandId}::uuid AND "storeId"=${s.id}::uuid AND "isActive" FOR SHARE`;
    if (!rows.length)
      throw new AppError(400, "BRAND", "Choose an active brand from your shop");
  }
  if (
    data.categoryId &&
    !(await tx.category.findUnique({
      where: { id: data.categoryId, storeId: s.id },
    }))
  )
    throw new AppError(400, "CATEGORY", "Choose a category from your shop");
  return { ...data, nameNormalised: data.name?.toLowerCase() };
}
async function write<T>(owner: string, fn: (tx: Tx, s: Store) => Promise<T>) {
  try {
    return await prisma.$transaction(async (tx) =>
      fn(tx, await profile(owner, tx)),
    );
  } catch (e) {
    if (e instanceof Prisma.PrismaClientKnownRequestError) {
      if (e.code === "P2002")
        throw new AppError(
          409,
          "DUPLICATE",
          "This product combination or code is already used",
        );
      if (e.code === "P2003")
        throw new AppError(
          409,
          "CATEGORY",
          "This category is no longer available",
        );
    }
    throw e;
  }
}
function record(
  tx: Tx,
  s: Store,
  p: Prisma.ProductGetPayload<{ include: typeof include }>,
  change: number,
  reason: StockReason,
  note?: string | null,
) {
  return tx.stockMovement.create({
    data: {
      storeId: s.id,
      productId: p.id,
      productSnapshot: productLabel(p),
      createdById: s.ownerId,
      change,
      balanceAfter: p.stockQuantity,
      reason,
      note,
    },
  });
}
export function create(owner: string, { openingStock, ...data }: Create) {
  return write(owner, async (tx, s) => {
    check(data.unit, openingStock, data.lowStockLevel ?? 0);
    const p = await tx.product.create({
      data: {
        ...(await fields(tx, s, data)),
        ...data,
        nameNormalised: data.name.toLowerCase(),
        storeId: s.id,
        stockQuantity: openingStock,
      },
      include,
    });
    await record(tx, s, p, openingStock, "OPENING");
    await audit(tx, s, "CREATE", "Product", p.id, {
      name: p.name,
      openingStock,
    });
    return view(p);
  });
}
type Action =
  | { kind: "UPDATE"; data: Edit }
  | { kind: "ADJUST"; data: Adjustment }
  | { kind: "DELETE" | "DEACTIVATE" | "REACTIVATE" };
export function change(owner: string, id: string, a: Action) {
  return write(owner, async (tx, s) => {
    // Serialize unit edits, history checks and adjustments for this product only.
    await tx.$queryRaw`SELECT id FROM "Product" WHERE id=${id}::uuid AND "storeId"=${s.id}::uuid FOR UPDATE`;
    const where = { id, storeId: s.id };
    const old = await tx.product.findUnique({ where });
    if (!old) throw missing();
    let p;
    const changingUnit =
      a.kind === "UPDATE" &&
      a.data.unit !== undefined &&
      a.data.unit !== old.unit;
    if (a.kind === "DELETE" || changingUnit) {
      const historyMessage = changingUnit
        ? "Keep the selling unit for products with history. Create a separate product for a new selling unit."
        : "This product has history, so it can only be deactivated.";
      if (await tx.purchaseItem.findFirst({ where: { productId: id } }))
        throw new AppError(409, "HISTORY", historyMessage);
      if (
        await tx.stockMovement.findFirst({
          where: { productId: id, reason: { not: "OPENING" } },
        })
      )
        throw new AppError(409, "HISTORY", historyMessage);
    }
    if (a.kind === "DELETE") {
      p = await tx.product.delete({ where, include });
    } else if (a.kind === "ADJUST") {
      const { quantity, type, note, reason } = a.data;
      check(old.unit, quantity);
      const delta = type === "ADD" ? quantity : -quantity;
      const result = await tx.product.updateMany({
        where: {
          ...where,
          stockQuantity:
            delta < 0
              ? { gte: quantity }
              : { lte: new Prisma.Decimal("999999999.999").minus(quantity) },
        },
        data: { stockQuantity: { increment: delta } },
      });
      if (!result.count)
        throw new AppError(
          409,
          "STOCK",
          delta < 0
            ? "Only " + old.stockQuantity + " left"
            : "Stock limit exceeded",
        );
      p = await tx.product.findUniqueOrThrow({ where, include });
      await record(
        tx,
        s,
        p,
        delta,
        reason === "OTHER"
          ? delta > 0
            ? "ADJUSTMENT_ADD"
            : "ADJUSTMENT_REMOVE"
          : reason,
        note,
      );
    } else {
      if (a.kind === "UPDATE")
        check(
          a.data.unit ?? old.unit,
          old.stockQuantity.toNumber(),
          a.data.lowStockLevel ?? old.lowStockLevel.toNumber(),
        );
      p = await tx.product.update({
        where,
        data:
          a.kind === "UPDATE"
            ? await fields(tx, s, a.data, old.brandId)
            : { isActive: a.kind === "REACTIVATE" },
        include,
      });
    }
    await audit(
      tx,
      s,
      a.kind,
      "Product",
      id,
      "data" in a ? a.data : { name: p.name },
    );
    return view(p);
  });
}
