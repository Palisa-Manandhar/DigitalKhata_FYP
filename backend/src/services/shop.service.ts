import { Prisma, type Store } from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { AppError } from "../utils/app-error.js";
import { hours, type ShopInput } from "../validators/shop.validator.js";
type Tx = Prisma.TransactionClient;
const missing = () => new AppError(404, "NOT_FOUND", "Category not found");
const defaults = [
  "Rice & Grains",
  "Pulses & Dal",
  "Oil & Ghee",
  "Spices",
  "Snacks & Noodles",
  "Biscuits",
  "Beverages",
  "Dairy",
  "Personal Care",
  "Household",
  "Other",
];

export async function profile(ownerId: string, db: Tx = prisma) {
  const store = await db.store.findUnique({ where: { ownerId } });
  if (!store) throw new AppError(404, "NOT_FOUND", "Shop not found");
  return store;
}
export function audit(
  tx: Tx,
  s: Store,
  action: string,
  entityType: string,
  entityId: string,
  details: Prisma.InputJsonObject,
) {
  return tx.auditLog.create({
    data: {
      actorId: s.ownerId,
      storeId: s.id,
      action,
      entityType,
      entityId,
      details,
    },
  });
}
export async function saveProfile(
  ownerId: string,
  input: Partial<ShopInput>,
  complete: boolean,
) {
  return prisma.$transaction(async (tx) => {
    // Serialize edits so partial updates keep the combined address and hours consistent.
    await tx.$queryRaw`SELECT id FROM "Store" WHERE "ownerId" = ${ownerId}::uuid FOR UPDATE`;
    const store = await profile(ownerId, tx);
    const next = { ...store, ...input };
    hours.parse({
      openingTime: next.openingTime,
      closingTime: next.closingTime,
    });
    const address = [
      next.streetAddress ?? store.address,
      next.wardNo ? "Ward " + next.wardNo : null,
      next.municipality,
      next.district,
    ]
      .filter(Boolean)
      .join(", ");
    const result = await tx.store.update({
      where: { ownerId },
      data: {
        ...input,
        address,
        profileCompleted: complete || store.profileCompleted,
      },
    });
    await audit(tx, store, "UPDATE", "Store", store.id, {
      fields: Object.keys(input),
      completed: complete,
    });
    return result;
  });
}
function productCount(row: { id: string; _count?: { products: number } }) {
  return row._count?.products ?? 0;
}
const basic = { id: true, name: true } as const;
const select = { ...basic, _count: { select: { products: true } } } as const;
function view(row: { id: string; name: string }) {
  return { id: row.id, name: row.name, productCount: productCount(row) };
}
export async function list(ownerId: string) {
  const store = await profile(ownerId);
  const rows = await prisma.category.findMany({
    where: { storeId: store.id },
    orderBy: { normalizedName: "asc" },
    select,
  });
  return rows.map(view);
}
const named = (name: string) => ({ name, normalizedName: name.toLowerCase() });
export async function defaultsFor(ownerId: string) {
  return prisma.$transaction(async (tx) => {
    const s = await profile(ownerId, tx);
    const added = await tx.category.createManyAndReturn({
      data: defaults.map((name) => ({ ...named(name), storeId: s.id })),
      skipDuplicates: true,
      select: basic,
    });
    if (added.length)
      await tx.auditLog.createMany({
        data: added.map((row) => ({
          storeId: s.id,
          actorId: ownerId,
          action: "CREATE",
          entityType: "Category",
          entityId: row.id,
          details: { name: row.name, source: "defaults" },
        })),
      });
    return { added: added.length };
  });
}
export async function change(
  ownerId: string,
  operation:
    | { action: "CREATE"; name: string }
    | { action: "UPDATE"; id: string; name: string }
    | { action: "DELETE"; id: string },
) {
  try {
    return await prisma.$transaction(async (tx) => {
      const s = await profile(ownerId, tx);
      if (operation.action === "CREATE") {
        const row = await tx.category.create({
          data: { storeId: s.id, ...named(operation.name) },
          select,
        });
        await audit(tx, s, "CREATE", "Category", row.id, { name: row.name });
        return view(row);
      }
      const where = { id: operation.id, storeId: s.id };
      const old = await tx.category.findUnique({ where, select });
      if (!old) throw missing();
      if (operation.action === "DELETE") {
        if (productCount(old) > 0) throw hasProducts();
        await tx.category.delete({ where });
        await audit(tx, s, "DELETE", "Category", old.id, { name: old.name });
        return null;
      }
      const row = await tx.category.update({
        where,
        data: named(operation.name),
        select,
      });
      await audit(tx, s, "UPDATE", "Category", row.id, {
        from: old.name,
        to: row.name,
      });
      return view(row);
    });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError) {
      if (error.code === "P2002")
        throw new AppError(409, "DUPLICATE", "This category already exists", {
          name: "This category already exists",
        });
      if (error.code === "P2025") throw missing();
      if (error.code === "P2003" && operation.action === "DELETE")
        throw hasProducts();
    }
    throw error;
  }
}
function hasProducts() {
  return new AppError(
    409,
    "CATEGORY_IN_USE",
    "This category still has products",
  );
}
