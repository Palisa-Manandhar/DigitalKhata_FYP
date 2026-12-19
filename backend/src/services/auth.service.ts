import { prisma } from "../lib/prisma.js";
import { Prisma } from "../generated/prisma/client.js";
import { env } from "../config/env.js";
import { hashPassword, matches } from "../utils/password.js";
import { sign } from "../utils/jwt.js";
import { AppError } from "../utils/app-error.js";
import type { Registration, Login } from "../validators/auth.validator.js";

const select = {
  id: true,
  fullName: true,
  phone: true,
  email: true,
  role: true,
  status: true,
  store: {
    select: { id: true, name: true, address: true, profileCompleted: true },
  },
} as const;
type Profile = Prisma.UserGetPayload<{ select: typeof select }>;
function profile({ id, fullName, phone, email, role, status, store }: Profile) {
  if (status === "SUSPENDED")
    throw new AppError(403, "SUSPENDED", "This account is suspended");
  return {
    id,
    fullName,
    phone,
    email,
    role,
    status,
    ...(role === "OWNER"
      ? { store, profileCompleted: store?.profileCompleted ?? false }
      : {}),
  };
}
export type User = ReturnType<typeof profile>;
const session = (user: User) => ({ token: sign(user), user });
export const unauthorized = () =>
  new AppError(401, "UNAUTHORIZED", "Please log in again");
export async function currentUser(id: string) {
  const row = await prisma.user.findUnique({ where: { id }, select });
  if (!row) throw unauthorized();
  return profile(row);
}
export async function register(input: Registration) {
  const { role, fullName, phone, email, password } = input;
  const passwordHash = await hashPassword(password);
  try {
    // Nested writes run as one transaction, including the optional shop.
    const row = await prisma.$transaction(async (tx) => {
      const created = await tx.user.create({
        select,
        data: {
          role,
          fullName,
          phone,
          email,
          passwordHash,
          store:
            input.role === "OWNER"
              ? {
                  create: {
                    name: input.shopName,
                    address: input.shopAddress,
                    streetAddress: input.shopAddress,
                    phone: input.shopPhone,
                  },
                }
              : undefined,
        },
      });
      if (created.store)
        await tx.auditLog.create({
          data: {
            actorId: created.id,
            storeId: created.store.id,
            action: "CREATE",
            entityType: "Store",
            entityId: created.store.id,
            details: { source: "registration" },
          },
        });
      return created;
    });
    return session(profile(row));
  } catch (error) {
    if (
      error instanceof Prisma.PrismaClientKnownRequestError &&
      error.code === "P2002"
    ) {
      const phoneTaken = await prisma.user.findUnique({
        where: { phone },
        select: { id: true },
      });
      const field = phoneTaken ? "phone" : "email";
      const message = phoneTaken
        ? "This phone number is already registered"
        : "This email is already registered";
      throw new AppError(409, "DUPLICATE", message, { [field]: message });
    }
    throw error;
  }
}
export async function login({ phone, password }: Login) {
  const row = await prisma.user.findUnique({
    where: { phone },
    select: { ...select, passwordHash: true },
  });
  // Run the same bcrypt work for unknown phone numbers.
  const ok = await matches(
    password,
    row?.passwordHash ??
      "$2b$12$C6UzMDM.H6dfI/f/IKcEe.aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
  );
  if (!row || !ok)
    throw new AppError(
      401,
      "INVALID_CREDENTIALS",
      "Incorrect phone number or password",
    );
  return session(profile(row));
}
export async function seedAdmin() {
  return prisma.$transaction(async (tx) => {
    await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(942701)`;
    if (await tx.user.findFirst({ where: { role: "ADMIN" } }))
      return "Admin already exists";
    if (await tx.user.findUnique({ where: { phone: env.ADMIN_PHONE } }))
      throw new Error("Admin phone belongs to a non-admin user");
    await tx.user.create({
      data: {
        role: "ADMIN",
        fullName: env.ADMIN_NAME,
        phone: env.ADMIN_PHONE,
        passwordHash: await hashPassword(env.ADMIN_PASSWORD),
      },
    });
    return "Admin created";
  });
}
export async function updateAdmin() {
  const admin = await prisma.user.findFirstOrThrow({
    where: { role: "ADMIN" },
  });
  await prisma.user.update({
    where: { id: admin.id },
    data: {
      fullName: env.ADMIN_NAME,
      phone: env.ADMIN_PHONE,
      passwordHash: await hashPassword(env.ADMIN_PASSWORD),
    },
  });
}
