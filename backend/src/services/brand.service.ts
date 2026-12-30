import { Prisma } from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { AppError } from "../utils/app-error.js";
import { profile, audit } from "./shop.service.js";
import type { Query } from "../validators/brand.validator.js";

export const brandSelect = { id: true, name: true, isActive: true } as const;
export const productLabelSelect = {
  name: true,
  unit: true,
  variant: true,
  packSize: true,
  packUnit: true,
  brandId: true,
  brand: { select: brandSelect },
} as const;

export function productLabel(
  p: Prisma.ProductGetPayload<{ select: typeof productLabelSelect }>,
) {
  return {
    name: p.name,
    unit: p.unit,
    variant: p.variant,
    packSize: p.packSize?.toNumber() ?? null,
    packUnit: p.packUnit,
    brandId: p.brandId,
    brand: p.brand,
  };
}

const select = {
  ...brandSelect,
  createdAt: true,
  updatedAt: true,
  _count: { select: { products: true } },
} as const;
const missing = () => new AppError(404, "NOT_FOUND", "Brand not found");

function view({
  _count,
  ...brand
}: Prisma.BrandGetPayload<{ select: typeof select }>) {
  return { ...brand, productCount: _count.products };
}

export async function list(owner: string, q: Query) {
  const { id: storeId } = await profile(owner);
  const term = q.search
    ?.toLowerCase()
    .replace(/\s+/g, " ")
    .replace(/[\\%_]/g, "\\$&");
  const where = {
    storeId,
    isActive: q.status === "ALL" ? undefined : q.status === "ACTIVE",
    nameNormalised: term ? { contains: term } : undefined,
  };
  if (q.categoryId) {
    // Page the two sets together so a matching brand never slips behind page one.
    const category = { storeId, categoryId: q.categoryId };
    const preferred = { ...where, products: { some: category } };
    const remaining = { ...where, products: { none: category } };
    const offset = (q.page - 1) * q.pageSize;
    return prisma.$transaction(
      async (tx) => {
        const count = await tx.brand.count({ where: preferred });
        const total = count + (await tx.brand.count({ where: remaining }));
        const orderBy = { nameNormalised: "asc" } as const;
        const first =
          offset >= count
            ? []
            : await tx.brand.findMany({
                where: preferred,
                select,
                orderBy,
                skip: offset,
                take: q.pageSize,
              });
        const rest =
          first.length === q.pageSize
            ? []
            : await tx.brand.findMany({
                where: remaining,
                select,
                orderBy,
                skip: Math.max(0, offset - count),
                take: q.pageSize - first.length,
              });
        return {
          items: [
            ...first.map((b) => ({ ...view(b), inCategory: true })),
            ...rest.map(view),
          ],
          total,
          page: q.page,
        };
      },
      { isolationLevel: "RepeatableRead" },
    );
  }
  const [rows, total] = await prisma.$transaction([
    prisma.brand.findMany({
      where,
      select,
      orderBy: { nameNormalised: "asc" },
      skip: (q.page - 1) * q.pageSize,
      take: q.pageSize,
    }),
    prisma.brand.count({ where }),
  ]);
  return { items: rows.map(view), total, page: q.page };
}

export async function detail(owner: string, id: string) {
  const { id: storeId } = await profile(owner);
  const row = await prisma.brand.findUnique({ where: { id, storeId }, select });
  if (!row) throw missing();
  return view(row);
}

type Action =
  | { kind: "CREATE"; name: string }
  | { kind: "UPDATE"; id: string; name: string }
  | { kind: "ACTIVATE" | "DEACTIVATE"; id: string };

export async function change(owner: string, action: Action) {
  try {
    return await prisma.$transaction(async (tx) => {
      const store = await profile(owner, tx);
      const storeId = store.id;
      const named = (name: string) => ({
        name,
        nameNormalised: name.toLowerCase(),
      });
      const row =
        action.kind === "CREATE"
          ? await tx.brand.create({
              data: { storeId, ...named(action.name) },
              select,
            })
          : await tx.brand.update({
              where: { storeId, id: action.id },
              data:
                action.kind === "UPDATE"
                  ? named(action.name)
                  : { isActive: action.kind === "ACTIVATE" },
              select,
            });
      await audit(tx, store, action.kind, "Brand", row.id, {
        name: row.name,
        isActive: row.isActive,
      });
      return view(row);
    });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError) {
      if (error.code === "P2025") throw missing();
      if (error.code === "P2002")
        throw new AppError(409, "DUPLICATE", "This brand already exists", {
          name: "This brand already exists",
        });
    }
    throw error;
  }
}
