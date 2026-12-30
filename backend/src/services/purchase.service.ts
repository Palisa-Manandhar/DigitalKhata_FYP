import {
  productLabelSelect,
  productLabel,
  brandSelect,
} from "./brand.service.js";
import { Prisma, type Store } from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { AppError } from "../utils/app-error.js";
import { profile, audit } from "./shop.service.js";
import { check } from "./product.service.js";
import { effectiveLeadTime, dayMs } from "./leadTime.js";
import { lowRows } from "./inventory.service.js";
import type {
  Create,
  Edit,
  Receive,
  Query,
} from "../validators/purchase.validator.js";
type Tx = Prisma.TransactionClient;
const include = {
  supplier: { select: { name: true, id: true, defaultLeadTimeDays: true } },
  items: {
    include: { product: { select: productLabelSelect } },
    orderBy: { product: { nameNormalised: "asc" } },
  },
} as const;
type Full = Prisma.PurchaseGetPayload<{ include: typeof include }>;
const missing = () => new AppError(404, "NOT_FOUND", "Purchase not found");
const invalid = (message: string) =>
  new AppError(400, "INVALID_PURCHASE", message);
const conflict = (message: string) =>
  new AppError(409, "PURCHASE_STATE", message);
const closed = () => conflict("This purchase can no longer be changed");
function view(p: Full) {
  return {
    ...p,
    totalPaisa: Number(p.totalPaisa),
    items: p.items.map((i) => ({
      ...i,
      // Historical lines without a snapshot still have their original live relation.
      product: i.productSnapshot ?? productLabel(i.product),
      hasProductSnapshot: i.productSnapshot !== null,
      productSnapshot: undefined,
      orderedQuantity: i.orderedQuantity.toNumber(),
      receivedQuantity: i.receivedQuantity?.toNumber() ?? null,
      lineTotalPaisa: Number(i.lineTotalPaisa),
    })),
  };
}
async function find(tx: Tx, storeId: string, id: string) {
  const p = await tx.purchase.findUnique({ where: { storeId, id }, include });
  if (!p) throw missing();
  return p;
}
export async function detail(owner: string, id: string) {
  return view(await find(prisma, (await profile(owner)).id, id));
}
export async function list(owner: string, q: Query) {
  const { id: storeId } = await profile(owner);
  const bound = (v: string, end: boolean) =>
    new Date(
      v.length === 10
        ? v + (end ? "T23:59:59.999+05:45" : "T00:00:00+05:45")
        : v,
    );
  const where: Prisma.PurchaseWhereInput = {
    storeId,
    status: q.status,
    supplierId: q.supplierId,
  };
  if (q.from || q.to)
    where[q.dateField] = {
      gte: q.from ? bound(q.from, false) : undefined,
      lte: q.to ? bound(q.to, true) : undefined,
    };
  const [rows, total] = await prisma.$transaction([
    prisma.purchase.findMany({
      where,
      orderBy: [{ createdAt: "desc" }, { id: "desc" }],
      take: q.pageSize,
      skip: (q.page - 1) * q.pageSize,
      include,
    }),
    prisma.purchase.count({ where }),
  ]);
  return { items: rows.map(view), total, page: q.page };
}
function write<T>(owner: string, fn: (tx: Tx, s: Store) => Promise<T>) {
  return prisma.$transaction(
    async (tx) => {
      // Same lock order as supplier edits. Also coordinates per-shop numbering.
      await tx.$queryRaw`SELECT id FROM "Store" WHERE "ownerId"=${owner}::uuid FOR UPDATE`;
      return fn(tx, await profile(owner, tx));
    },
    { timeout: 20000 },
  );
}
function money(qty: number, cost: number) {
  // Round each line once to the nearest paisa, with halves rounded up.
  const amount = new Prisma.Decimal(qty).times(cost).round();
  if (amount.gt(Number.MAX_SAFE_INTEGER))
    throw invalid("Line total is too large");
  return BigInt(amount.toFixed(0));
}
function total(items: { lineTotalPaisa: bigint }[]) {
  const sum = items.reduce((v, l) => v + l.lineTotalPaisa, 0n);
  if (sum > BigInt(Number.MAX_SAFE_INTEGER))
    throw invalid("Purchase total is too large");
  return sum;
}
async function prepare(
  tx: Tx,
  s: Store,
  supplierId: string,
  items: Create["items"],
) {
  const supplier = await tx.supplier.findUnique({
    where: { id: supplierId, storeId: s.id, isActive: true },
  });
  if (!supplier) throw invalid("Choose an active supplier from your shop");
  const ids = items.map((i) => i.productId);
  await tx.$queryRaw`SELECT id FROM "Product" WHERE "storeId"=${s.id}::uuid AND id IN (${Prisma.join(ids.map((id) => Prisma.sql`${id}::uuid`))}) ORDER BY id FOR UPDATE`;
  const products = await tx.product.findMany({
    where: { storeId: s.id, id: { in: ids }, isActive: true },
    include: {
      brand: { select: brandSelect },
      suppliers: { where: { supplierId } },
    },
  });
  if (products.length !== items.length)
    throw invalid("Choose active products from your shop, once each");
  const byId = new Map(products.map((p) => [p.id, p]));
  let days = 0;
  const lines = items.map(({ productId, quantity, unitCostPaisa }) => {
    const p = byId.get(productId)!;
    check(p.unit, quantity);
    days = Math.max(
      days,
      effectiveLeadTime(
        p.suppliers[0]?.leadTimeDays,
        supplier.defaultLeadTimeDays,
      ),
    );
    return {
      productId,
      productSnapshot: productLabel(p),
      orderedQuantity: quantity,
      unitCostPaisa,
      lineTotalPaisa: money(quantity, unitCostPaisa),
    };
  });
  return { lines, days, totalPaisa: total(lines) };
}
const expected = (date: Date, days: number) =>
  new Date(date.getTime() + days * dayMs);
async function insert(tx: Tx, s: Store, input: Create) {
  const { supplierId, items, markAsOrdered, ...fields } = input;
  const { days, lines, totalPaisa } = await prepare(tx, s, supplierId, items);
  const { purchaseSequence } = await tx.store.update({
    where: { id: s.id },
    data: { purchaseSequence: { increment: 1 } },
  });
  const purchaseNumber = "PUR-" + String(purchaseSequence).padStart(4, "0");
  const orderedAt = markAsOrdered ? new Date() : null;
  const p = await tx.purchase.create({
    data: {
      ...fields,
      storeId: s.id,
      supplierId,
      purchaseNumber,
      createdById: s.ownerId,
      totalPaisa,
      status: orderedAt ? "ORDERED" : "DRAFT",
      orderedAt,
      expectedAt: orderedAt ? expected(orderedAt, days) : null,
      items: { create: lines },
    },
    include,
  });
  await audit(tx, s, "CREATE", "Purchase", p.id, { purchaseNumber });
  if (orderedAt)
    await audit(tx, s, "ORDER", "Purchase", p.id, { purchaseNumber });
  return view(p);
}
export function create(owner: string, data: Create) {
  return write(owner, (tx, s) => insert(tx, s, data));
}
export function fromLow(owner: string, ids: string[]) {
  return write(owner, async (tx, s) => {
    const rows = await lowRows(tx, s.id, ids);
    if (rows.length !== new Set(ids).size)
      throw conflict("Stock has changed. Refresh your list.");
    const grouped = new Map<string, Create["items"]>();
    const needsSupplier = [];
    for (const row of rows) {
      if (!row.supplierId) {
        needsSupplier.push(row);
        continue;
      }
      if (row.suggestedQuantity === 0) continue;
      if (row.suggestedQuantity > 999999999.999)
        throw invalid("Suggested quantity exceeds the stock limit");
      if (!grouped.has(row.supplierId)) grouped.set(row.supplierId, []);
      grouped.get(row.supplierId)!.push({
        productId: row.productId,
        quantity: row.suggestedQuantity,
        unitCostPaisa: row.unitCostPaisa,
      });
    }
    const purchases = [];
    for (const [supplierId, items] of grouped)
      purchases.push(await insert(tx, s, { supplierId, items }));
    return { purchases, needsSupplier };
  });
}
function original(p: Full) {
  return p.items.map((i) => ({
    productId: i.productId,
    quantity: i.orderedQuantity.toNumber(),
    unitCostPaisa: i.unitCostPaisa,
  }));
}
export function change(
  owner: string,
  id: string,
  action: "UPDATE" | "ORDER" | "DELETE" | "CANCEL",
  edit: Edit = {},
) {
  return write(owner, async (tx, s) => {
    const where = { id, storeId: s.id };
    const p = await find(tx, s.id, id);
    if (
      p.status !== "DRAFT" &&
      (p.status !== "ORDERED" || action === "DELETE" || action === "ORDER")
    )
      throw closed();
    await audit(tx, s, action, "Purchase", id, {
      purchaseNumber: p.purchaseNumber,
    });
    if (action === "DELETE") {
      await tx.purchase.delete({ where });
      return null;
    }
    if (action === "CANCEL")
      return view(
        await tx.purchase.update({
          where,
          data: { status: "CANCELLED" },
          include,
        }),
      );
    const supplierId = edit.supplierId ?? p.supplierId;
    const { lines, days, totalPaisa } = await prepare(
      tx,
      s,
      supplierId,
      edit.items ?? original(p),
    );
    const orderedAt = action === "ORDER" ? new Date() : p.orderedAt;
    return view(
      await tx.purchase.update({
        where,
        data: {
          supplierId,
          supplierBillNo: edit.supplierBillNo,
          note: edit.note,
          totalPaisa,
          items: edit.items ? { deleteMany: {}, create: lines } : undefined,
          status: orderedAt ? "ORDERED" : "DRAFT",
          orderedAt,
          expectedAt: orderedAt ? expected(orderedAt, days) : null,
        },
        include,
      }),
    );
  });
}
export function receive(owner: string, id: string, input: Receive) {
  return write(owner, async (tx, s) => {
    const p = await find(tx, s.id, id);
    const receivedAt = input.receivedAt ?? new Date();
    const claimed = await tx.purchase.updateMany({
      where: { id, storeId: s.id, status: { in: ["DRAFT", "ORDERED"] } },
      data: {
        status: "RECEIVED",
        receivedAt,
        receivedById: owner,
        supplierBillNo: input.supplierBillNo,
      },
    });
    if (!claimed.count)
      throw p.status === "RECEIVED"
        ? conflict("This purchase was already received")
        : closed();
    if (p.orderedAt && receivedAt < p.orderedAt)
      throw invalid("Receipt cannot be before the order");
    const entries = new Map(input.items.map((i) => [i.itemId, i]));
    if (entries.size !== p.items.length || entries.size !== input.items.length)
      throw invalid("Include each purchase item exactly once");
    await prepare(tx, s, p.supplierId, original(p));
    const lines = [];
    for (const item of p.items) {
      const entry = entries.get(item.id);
      if (!entry) throw invalid("Unknown purchase item");
      const { productId } = item;
      const q = entry.receivedQuantity,
        cost = entry.unitCostPaisa ?? item.unitCostPaisa;
      check(item.product.unit, q);
      if (item.orderedQuantity.times(2).lt(q))
        throw invalid("Receive up to twice the ordered quantity");
      const lineTotalPaisa = money(q, cost);
      lines.push({ lineTotalPaisa });
      await tx.purchaseItem.update({
        where: { id: item.id },
        data: { receivedQuantity: q, unitCostPaisa: cost, lineTotalPaisa },
      });
      if (!q) continue;
      const updated = await tx.product.updateMany({
        where: {
          id: productId,
          storeId: s.id,
          stockQuantity: { lte: new Prisma.Decimal("999999999.999").minus(q) },
        },
        data: { stockQuantity: { increment: q }, costPricePaisa: cost },
      });
      if (!updated.count) throw conflict("Stock limit exceeded");
      const product = await tx.product.findUniqueOrThrow({
        where: { id: productId, storeId: s.id },
        include: { brand: { select: brandSelect } },
      });
      await tx.stockMovement.create({
        data: {
          productId,
          storeId: s.id,
          purchaseId: id,
          productSnapshot: productLabel(product),
          createdById: owner,
          reason: "PURCHASE",
          change: q,
          balanceAfter: product.stockQuantity,
        },
      });
      const pair = { supplierId: p.supplierId, productId };
      await tx.supplierProduct.upsert({
        where: { supplierId_productId: pair },
        create: { ...pair, lastCostPaisa: cost },
        update: { lastCostPaisa: cost },
      });
    }
    const actualLeadTimeDays = p.orderedAt
      ? Math.round((receivedAt.getTime() - p.orderedAt.getTime()) / dayMs)
      : null;
    const result = await tx.purchase.update({
      where: { id, storeId: s.id },
      data: { actualLeadTimeDays, totalPaisa: total(lines) },
      include,
    });
    await audit(tx, s, "RECEIVE", "Purchase", id, {
      purchaseNumber: p.purchaseNumber,
      totalPaisa: Number(result.totalPaisa),
    });
    return view(result);
  });
}
