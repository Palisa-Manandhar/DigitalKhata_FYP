import { productLabelSelect, productLabel } from "./brand.service.js";
import {
  Prisma,
  type Store,
  type SupplierProduct,
  type Supplier,
} from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { AppError } from "../utils/app-error.js";
import { audit, profile } from "./shop.service.js";
import { effectiveLeadTime, measuredLeadTime } from "./leadTime.js";
import type {
  SupplierInput,
  Link,
  Query,
} from "../validators/supplier.validator.js";
const missing = () =>
  new AppError(404, "NOT_FOUND", "Supplier, product or link not found");
const blocked = () =>
  new AppError(
    409,
    "IN_USE",
    "This supplier has linked products or purchase history. Hide the supplier instead.",
  );
export function supplierView({
  supplier,
  ...link
}: SupplierProduct & { supplier: Supplier }) {
  return {
    ...link,
    name: supplier.name,
    phone: supplier.phone,
    isActive: supplier.isActive,
    defaultLeadTimeDays: supplier.defaultLeadTimeDays,
    effectiveLeadTimeDays: effectiveLeadTime(
      link.leadTimeDays,
      supplier.defaultLeadTimeDays,
    ),
  };
}
export async function list(owner: string, q: Query) {
  const { id: storeId } = await profile(owner);
  const term = q.search?.replace(/[\\%_]/g, "\\$&");
  const where: Prisma.SupplierWhereInput = {
    storeId,
    isActive: q.status === "ALL" ? undefined : q.status === "ACTIVE",
    OR: term
      ? [
          { nameNormalised: { contains: term.toLowerCase() } },
          { phone: { contains: term } },
          { altPhone: { contains: term } },
        ]
      : undefined,
  };
  const [rows, total] = await prisma.$transaction([
    prisma.supplier.findMany({
      where,
      orderBy: { nameNormalised: "asc" },
      take: q.pageSize,
      skip: (q.page - 1) * q.pageSize,
      include: { _count: { select: { products: true } } },
    }),
    prisma.supplier.count({ where }),
  ]);
  return {
    items: rows.map(({ _count, ...s }) => ({
      ...s,
      productCount: _count.products,
    })),
    total,
    page: q.page,
  };
}
export async function detail(owner: string, id: string) {
  const { id: storeId } = await profile(owner);
  const s = await prisma.supplier.findUnique({
    where: { id, storeId },
    include: {
      purchases: {
        where: { status: "RECEIVED", actualLeadTimeDays: { not: null } },
        orderBy: { receivedAt: "desc" },
        take: 5,
        select: { actualLeadTimeDays: true },
      },
      products: {
        include: {
          product: {
            select: {
              ...productLabelSelect,
              stockQuantity: true,
              isActive: true,
              costPricePaisa: true,
            },
          },
        },
        orderBy: { product: { nameNormalised: "asc" } },
      },
    },
  });
  if (!s) throw missing();
  return {
    ...s,
    purchases: undefined,
    measuredLeadTimeDays: measuredLeadTime(s.purchases),
    measuredCount: s.purchases.length,
    productCount: s.products.length,
    products: s.products.map(({ product, ...l }) => ({
      ...l,
      ...productLabel(product),
      stockQuantity: product.stockQuantity.toNumber(),
      isActive: product.isActive,
      productCostPaisa: product.costPricePaisa,
      effectiveLeadTimeDays: effectiveLeadTime(
        l.leadTimeDays,
        s.defaultLeadTimeDays,
      ),
    })),
  };
}
export async function forProduct(owner: string, id: string) {
  const { id: storeId } = await profile(owner);
  const p = await prisma.product.findUnique({
    where: { id, storeId },
    include: {
      suppliers: {
        include: { supplier: true },
        orderBy: { isPreferred: "desc" },
      },
    },
  });
  if (!p) throw missing();
  return p.suppliers.map(supplierView);
}
async function write<T>(
  owner: string,
  fn: (tx: Prisma.TransactionClient, s: Store) => Promise<T>,
) {
  try {
    return await prisma.$transaction(async (tx) => {
      // Lock one shop while replacing preferences or checking delete eligibility.
      await tx.$queryRaw`SELECT id FROM "Store" WHERE "ownerId"=${owner}::uuid FOR UPDATE`;
      return fn(tx, await profile(owner, tx));
    });
  } catch (e) {
    if (e instanceof Prisma.PrismaClientKnownRequestError) {
      if (e.code === "P2002")
        throw new AppError(
          409,
          "DUPLICATE",
          "Supplier name or product link already exists",
        );
      if (e.code === "P2025") throw missing();
      if (e.code === "P2003") throw blocked();
    }
    throw e;
  }
}
type Action =
  | { kind: "CREATE"; data: SupplierInput }
  | { kind: "UPDATE"; id: string; data: Partial<SupplierInput> }
  | { kind: "DEACTIVATE" | "REACTIVATE" | "DELETE"; id: string };
export function change(owner: string, a: Action) {
  return write(owner, async (tx, s) => {
    const storeId = s.id;
    if (a.kind === "CREATE") {
      const row = await tx.supplier.create({
        data: { ...a.data, storeId, nameNormalised: a.data.name.toLowerCase() },
      });
      await audit(tx, s, a.kind, "Supplier", row.id, {
        name: row.name,
        days: row.defaultLeadTimeDays,
      });
      return row;
    }
    const where = { id: a.id, storeId };
    const old = await tx.supplier.findUnique({
      where,
      include: { _count: { select: { products: true } } },
    });
    if (!old) throw missing();
    if (a.kind === "DELETE") {
      if (old._count.products) throw blocked();
      await tx.supplier.delete({ where });
      await audit(tx, s, a.kind, "Supplier", a.id, { name: old.name });
      return null;
    }
    const data =
      a.kind === "UPDATE"
        ? { ...a.data, nameNormalised: a.data.name?.toLowerCase() }
        : { isActive: a.kind === "REACTIVATE" };
    const row = await tx.supplier.update({ where, data });
    await audit(tx, s, a.kind, "Supplier", row.id, {
      fields: Object.keys(data),
    });
    if (old.defaultLeadTimeDays !== row.defaultLeadTimeDays)
      await audit(tx, s, "LEAD_TIME", "Supplier", row.id, {
        from: old.defaultLeadTimeDays,
        to: row.defaultLeadTimeDays,
      });
    return row;
  });
}
export function link(
  owner: string,
  supplierId: string,
  productId: string,
  kind: "LINK" | "UPDATE" | "UNLINK",
  data: Link = {},
) {
  return write(owner, async (tx, s) => {
    const storeId = s.id;
    if (
      !(await tx.supplier.findUnique({ where: { id: supplierId, storeId } })) ||
      !(await tx.product.findUnique({ where: { id: productId, storeId } }))
    )
      throw missing();
    const where = { supplierId_productId: { supplierId, productId } };
    const old = await tx.supplierProduct.findUnique({ where });
    if (!old && kind !== "LINK") throw missing();
    if (data.isPreferred)
      await tx.supplierProduct.updateMany({
        where: {
          productId,
          isPreferred: true,
          supplierId: { not: supplierId },
        },
        data: { isPreferred: false },
      });
    const row =
      kind === "LINK"
        ? await tx.supplierProduct.create({
            data: { supplierId, productId, ...data },
          })
        : kind === "UPDATE"
          ? await tx.supplierProduct.update({ where, data })
          : await tx.supplierProduct.delete({ where });
    await audit(tx, s, kind, "SupplierProduct", row.id, {
      productId,
      supplierId,
      ...data,
    });
    if (kind !== "UNLINK" && row.leadTimeDays !== (old?.leadTimeDays ?? null))
      await audit(tx, s, "LEAD_TIME", "SupplierProduct", row.id, {
        from: old?.leadTimeDays ?? null,
        to: row.leadTimeDays,
      });
    return row;
  });
}
