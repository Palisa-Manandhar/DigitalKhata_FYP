import { Prisma, type Store } from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { AppError } from "../utils/app-error.js";
import { profile } from "./shop.service.js";
import { productLabel, brandSelect } from "./brand.service.js";
import { check } from "./product.service.js";
import type { Checkout, Repayment } from "../validators/sale.validator.js";

type Tx = Prisma.TransactionClient;
const invalid = (message: string) => new AppError(400, "INVALID_SALE", message);
const reused = () =>
  new AppError(
    409,
    "REQUEST_REUSED",
    "This request was already completed with different details",
  );
const include = {
  customer: {
    select: { id: true, fullName: true, phone: true, isActive: true },
  },
  items: true,
  payments: { orderBy: { createdAt: "asc" } },
} as const;
type Bill = Prisma.SaleGetPayload<{ include: typeof include }>;
function view({ payload, requestId, storeId, items, payments, ...s }: Bill) {
  return {
    ...s,
    totalPaisa: Number(s.totalPaisa),
    balancePaisa: Number(s.balancePaisa),
    dueDate: s.dueDate?.toISOString().slice(0, 10) ?? null,
    items: items.map((i) => ({
      ...i,
      quantity: i.quantity.toNumber(),
      lineTotalPaisa: Number(i.lineTotalPaisa),
    })),
    payments: payments.map(
      ({ method, amountPaisa, tenderedPaisa, createdAt, initial }) => ({
        method,
        createdAt,
        initial,
        amountPaisa: Number(amountPaisa),
        tenderedPaisa: Number(tenderedPaisa),
      }),
    ),
  };
}
// Serialize financial writes per shop, including lookup of retry keys.
function write<T>(owner: string, fn: (tx: Tx, s: Store) => Promise<T>) {
  return prisma.$transaction(
    async (tx) => {
      await tx.$queryRaw`SELECT id FROM "Store" WHERE "ownerId"=${owner}::uuid FOR UPDATE`;
      return fn(tx, await profile(owner, tx));
    },
    { timeout: 20000 },
  );
}
async function find(tx: Tx, storeId: string, id: string) {
  const sale = await tx.sale.findUnique({ where: { storeId, id }, include });
  if (!sale) throw new AppError(404, "NOT_FOUND", "Sale not found");
  return sale;
}
export function repay(owner: string, id: string, data: Repayment) {
  return write(owner, async (tx, { id: storeId }) => {
    const bill = await find(tx, storeId, id);
    const prior = bill.payments.find((p) => p.requestId === data.requestId);
    if (prior) {
      if (
        prior.initial ||
        prior.method !== data.method ||
        prior.amountPaisa !== BigInt(data.amountPaisa)
      )
        throw reused();
      return view(bill);
    }
    if (BigInt(data.amountPaisa) > bill.balancePaisa)
      throw invalid("Payment exceeds remaining balance");
    return view(
      await tx.sale.update({
        where: { id, storeId },
        data: {
          balancePaisa: { decrement: data.amountPaisa },
          payments: { create: { ...data, tenderedPaisa: data.amountPaisa } },
        },
        include,
      }),
    );
  });
}
export async function history(owner: string) {
  const store = await profile(owner);
  const bills = await prisma.sale.findMany({
    where: { storeId: store.id },
    include,
    orderBy: { createdAt: "desc" },
  });
  return { shop: store.name, items: bills.map(view) };
}
export function checkout(owner: string, data: Checkout) {
  return write(owner, async (tx, { id: storeId }) => {
    const { requestId, customerId, tenderedPaisa, method } = data;
    const payload = JSON.stringify(data);
    const prior = await tx.sale.findUnique({
      where: { storeId_requestId: { storeId, requestId } },
      include,
    });
    if (prior) {
      if (prior.payload !== payload) throw reused();
      return view(prior);
    }
    if (
      customerId &&
      !(await tx.customer.findUnique({
        where: { id: customerId, storeId, isActive: true },
      }))
    )
      throw invalid("Select an active customer in this shop");
    const ids = data.items.map((i) => i.productId);
    await tx.$queryRaw`SELECT id FROM "Product" WHERE "storeId"=${storeId}::uuid AND id IN (${Prisma.join(ids.map((id) => Prisma.sql`${id}::uuid`))}) ORDER BY id FOR UPDATE`;
    const products = await tx.product.findMany({
      where: { storeId, id: { in: ids }, isActive: true },
      include: {
        brand: { select: brandSelect },
        category: { select: { id: true, name: true } },
      },
    });
    if (products.length !== ids.length)
      throw invalid("Choose distinct available products in this shop");
    let totalPaisa = 0n;
    const items = data.items.map((i) => {
      const p = products.find((p) => p.id === i.productId);
      if (!p) throw invalid("Product unavailable");
      check(p.unit, i.quantity);
      if (p.stockQuantity.lt(i.quantity))
        throw invalid("Not enough stock for " + p.name);
      const lineTotalPaisa = BigInt(
        new Prisma.Decimal(i.quantity).times(i.pricePaisa).round().toFixed(0),
      );
      if (!lineTotalPaisa)
        throw invalid("Line total must be at least one paisa");
      totalPaisa += lineTotalPaisa;
      return {
        ...i,
        lineTotalPaisa,
        productSnapshot: {
          ...productLabel(p),
          categoryId: p.categoryId,
          category: p.category,
        },
      };
    });
    if (totalPaisa > BigInt(Number.MAX_SAFE_INTEGER))
      throw invalid("Total too large");
    const amountPaisa = Math.min(tenderedPaisa, Number(totalPaisa));
    if (method === "DIGITAL" && amountPaisa !== tenderedPaisa)
      throw invalid("Digital payment exceeds bill");
    const balancePaisa = totalPaisa - BigInt(amountPaisa);
    if (balancePaisa && (!customerId || !data.dueDate))
      throw invalid("Credit requires a customer and due date");
    if (!balancePaisa && data.dueDate)
      throw invalid("Credit must have a remaining balance");
    const bill = await tx.sale.create({
      data: {
        storeId,
        requestId,
        payload,
        customerId,
        totalPaisa,
        balancePaisa,
        dueDate: data.dueDate ? new Date(data.dueDate) : null,
        items: { create: items },
        payments: amountPaisa
          ? {
              create: {
                requestId,
                amountPaisa,
                tenderedPaisa,
                method,
                initial: true,
              },
            }
          : undefined,
      },
      include,
    });
    for (const { productId, quantity, productSnapshot } of items) {
      const p = await tx.product.update({
        where: { id: productId, storeId },
        data: { stockQuantity: { decrement: quantity } },
      });
      await tx.stockMovement.create({
        data: {
          productId,
          productSnapshot,
          storeId,
          saleId: bill.id,
          reason: "SALE",
          change: -quantity,
          balanceAfter: p.stockQuantity,
          createdById: owner,
        },
      });
    }
    return view(bill);
  });
}
