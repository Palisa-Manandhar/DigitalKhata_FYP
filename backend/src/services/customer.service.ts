import { Prisma } from "../generated/prisma/client.js";
import { prisma } from "../lib/prisma.js";
import { AppError } from "../utils/app-error.js";
import { audit, profile } from "./shop.service.js";
import {
  phoneDigits,
  type Create,
  type Edit,
  type Query,
} from "../validators/customer.validator.js";

const summary = {
  id: true,
  fullName: true,
  phone: true,
  isActive: true,
} as const;
const select = {
  ...summary,
  address: true,
  email: true,
  notes: true,
  createdAt: true,
  updatedAt: true,
} as const;
const missing = () => new AppError(404, "NOT_FOUND", "Customer not found");

export async function list(owner: string, q: Query) {
  const { id: storeId } = await profile(owner);
  const term = q.search.replace(/[\\%_]/g, "\\$&");
  const digits = phoneDigits(q.search).replace(/^\+977/, "");
  const phone =
    digits.length === 13 && digits.startsWith("977") ? digits.slice(3) : digits;
  const matches: Prisma.CustomerWhereInput[] = [
    { fullName: { contains: term, mode: "insensitive" } },
  ];
  if (/^\d+$/.test(phone)) {
    matches.push({ normalizedPhone: { contains: phone } });
  }
  const where: Prisma.CustomerWhereInput = {
    storeId,
    isActive: q.status === "ALL" ? undefined : q.status === "ACTIVE",
    OR: term ? matches : undefined,
  };
  // The header always counts the entire active directory, even during search.
  const [items, total, activeCount] = await prisma.$transaction(
    [
      prisma.customer.findMany({
        where,
        select: summary,
        orderBy: [{ fullName: "asc" }, { id: "asc" }],
        skip: (q.page - 1) * q.pageSize,
        take: q.pageSize,
      }),
      prisma.customer.count({ where }),
      prisma.customer.count({ where: { storeId, isActive: true } }),
    ],
    { isolationLevel: "RepeatableRead" },
  );
  return { items, total, activeCount, page: q.page };
}

export async function detail(owner: string, id: string) {
  const { id: storeId } = await profile(owner);
  const row = await prisma.customer.findUnique({
    where: { id, storeId },
    select,
  });
  if (!row) throw missing();
  return row;
}

type Change =
  | { kind: "CREATE"; data: Create }
  | { kind: "UPDATE"; id: string; data: Edit }
  | { kind: "ARCHIVE" | "RESTORE"; id: string };

export async function change(owner: string, action: Change) {
  try {
    return await prisma.$transaction(async (tx) => {
      const store = await profile(owner, tx);
      const storeId = store.id;
      const normalize = (phone: string) => phone.slice(-10);
      const row =
        action.kind === "CREATE"
          ? await tx.customer.create({
              data: {
                ...action.data,
                storeId,
                normalizedPhone: normalize(action.data.phone),
              },
              select,
            })
          : await tx.customer.update({
              where: { id: action.id, storeId },
              data:
                action.kind === "UPDATE"
                  ? {
                      ...action.data,
                      normalizedPhone: action.data.phone
                        ? normalize(action.data.phone)
                        : undefined,
                    }
                  : { isActive: action.kind === "RESTORE" },
              select,
            });
      // Only record the affected field names. Notes and contact values are private.
      await audit(tx, store, action.kind, "Customer", row.id, {
        fields: "data" in action ? Object.keys(action.data) : ["isActive"],
      });
      return row;
    });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError) {
      if (error.code === "P2025") throw missing();
      if (error.code === "P2002") {
        const message =
          "This phone is already saved. Check active and archived customers.";
        throw new AppError(409, "DUPLICATE", message, { phone: message });
      }
    }
    throw error;
  }
}
