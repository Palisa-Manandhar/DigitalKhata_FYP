import { beforeAll, expect, test } from "@jest/globals";
import { api, prisma } from "./database.mjs";

const root = "/api/customers";
let owner, other, customer, admin;
const call = (method, path = "", input, user = owner) =>
  api[method](root + path)
    .auth(user.token, { type: "bearer" })
    .send(input);
const add = async (data, user) =>
  (await call("post", "", data, user).expect(201)).body.customer;
const list = async (query = {}, user) =>
  (await call("get", "", undefined, user).query(query).expect(200)).body;

beforeAll(async () => {
  const { seedAdmin } = await import("../dist/services/auth.service.js");
  await seedAdmin();
  admin = (
    await api
      .post("/api/auth/login")
      .send({
        phone: process.env.ADMIN_PHONE,
        password: process.env.ADMIN_PASSWORD,
      })
      .expect(200)
  ).body;
  async function register(phone, role = "OWNER") {
    return (
      await api
        .post("/api/auth/register")
        .send({
          phone,
          role,
          password: "Example123",
          fullName: "Test Person",
          shopName: "Local Shop",
          shopAddress: "Tole",
        })
        .expect(201)
    ).body;
  }
  owner = await register("9800094001");
  other = await register("9800094002");
  customer = await register("9800094003", "CUSTOMER");
});

test("a directory contact has no login, even with a registered phone", async () => {
  const users = await prisma.user.count();
  const data = {
    fullName: "  राम   श्रेष्ठ  ",
    phone: "+977 980-009-4003",
    email: "  RAM@Example.com  ",
    notes: "  Deliver Friday  ",
    address: "  Tole  ",
  };
  const row = await add(data);
  expect(row).toMatchObject({
    fullName: "राम श्रेष्ठ",
    address: "Tole",
    email: "ram@example.com",
    notes: "Deliver Friday",
    isActive: true,
  });
  expect(new Date(row.createdAt).getTime()).toBeGreaterThan(0);
  expect(row).not.toHaveProperty("userId");
  expect(row).not.toHaveProperty("storeId");
  expect(await prisma.user.count()).toBe(users);
  expect(row.phone).toBe("+9779800094003");
  expect(
    (await api.get(root).auth(owner.token, { type: "bearer" })).headers[
      "cache-control"
    ],
  ).toContain("no-store");
  expect(
    await prisma.customer.findUnique({ where: { id: row.id } }),
  ).toMatchObject({
    userId: null,
    normalizedPhone: "9800094003",
    storeId: owner.user.store.id,
  });
  expect((await list({ search: "राम" })).items).toEqual([
    { id: row.id, fullName: row.fullName, phone: row.phone, isActive: true },
  ]);
  for (const search of [
    "9800094003",
    "+977 9800094003",
    "९८०००९४००३",
    "0094",
  ]) {
    expect((await list({ search })).items).toMatchObject([{ id: row.id }]);
  }
  expect((await list({ search: "%" })).total).toBe(0);
  await call("get", "/" + row.id, undefined, customer).expect(403);
  expect(
    await prisma.auditLog.findFirst({ where: { entityId: row.id } }),
  ).toMatchObject({ details: { fields: expect.arrayContaining(["notes"]) } });
  expect(
    JSON.stringify(
      await prisma.auditLog.findMany({ where: { entityId: row.id } }),
    ),
  ).not.toContain(row.notes);
});

test.each([
  [{ phone: "9800094004" }, "fullName"],
  [{ fullName: "Ram" }, "phone"],
  ...["", "   ", "#123", "123", "क1", "x", "A!", "X".repeat(101)].map(
    (fullName) => [{ fullName, phone: "9800094004" }, "fullName"],
  ),
  ...[
    "",
    " ",
    "+977",
    "1234567890",
    "98412345",
    "98000940044",
    "98400abc12",
    "0123456789",
    "+919800094004",
  ].map((phone) => [{ fullName: "Valid Name", phone }, "phone"]),
  ...[
    { email: "bad@" },
    { address: "a".repeat(301) },
    { notes: "x".repeat(501) },
  ].map((row) => [
    { fullName: "Valid Name", phone: "9800094004", ...row },
    Object.keys(row)[0],
  ]),
])("invalid input %# reports the relevant field", async (data, key) => {
  const result = await call("post", "", data).expect(400);
  expect(result.body.error.fields[key]).toBeTruthy();
});

test("store-scoped uniqueness covers concurrent writes, local digits, and archived records", async () => {
  const data = { fullName: "Sita Gurung", phone: "9800094010" };
  const results = await Promise.all([
    call("post", "", data),
    call("post", "", { ...data, phone: "+977 9800094010" }),
  ]);
  expect(results.map((r) => r.status).sort()).toEqual([201, 409]);
  const { id } = results.find((r) => r.status === 201).body.customer;
  const path = "/" + id;
  const second = await add(data, other);
  expect(second.id).not.toBe(id);
  expect((await list({}, other)).items).toMatchObject([{ id: second.id }]);
  const archived = (await call("patch", path + "/archive").expect(200)).body
    .customer;
  expect(archived.isActive).toBe(false);
  for (const phone of [
    data.phone,
    "+9779800094010",
    "९८०००९४०१०",
    "977 980-009-4010",
  ]) {
    const conflict = await call("post", "", { ...data, phone }).expect(409);
    expect(conflict.body.error.fields.phone).toBeTruthy();
  }
  expect(await list({ status: "ARCHIVED", search: "sITa" })).toMatchObject({
    activeCount: 1,
    total: 1,
    items: [{ id }],
  });
  expect(await list({ search: "sita" })).toMatchObject({
    activeCount: 1,
    total: 0,
  });
  expect((await call("get", path)).body.customer).toEqual(archived);
  expect(
    (await call("patch", path + "/restore").expect(200)).body.customer,
  ).toMatchObject({ id, isActive: true, createdAt: archived.createdAt });
  expect((await list({ search: "Sita" })).total).toBe(1);
  await call("delete", path).expect(404);
});

test("partial edits clear optional fields, reserve the updated number and preserve status", async () => {
  const row = await add({
    fullName: "Kalpana",
    phone: "9800094011",
    notes: "leave at counter",
  });
  const path = "/" + row.id;
  await call("patch", path, { phone: "9800094003" }).expect(409);
  await call("patch", path, { email: "oops" }).expect(400);
  await call("patch", path, {}).expect(400);
  await call("patch", path, {
    phone: "+977 9700094012",
    fullName: "  Maya   Rai  ",
    address: "Kaski",
    email: "maya@example.org",
  }).expect(200);
  const updated = (await call("get", path)).body.customer;
  expect(updated).toMatchObject({
    fullName: "Maya Rai",
    notes: row.notes,
    email: "maya@example.org",
    address: "Kaski",
    createdAt: row.createdAt,
  });
  expect(
    (
      await call("patch", path, {
        notes: null,
        address: "  ",
        email: "",
      }).expect(200)
    ).body.customer,
  ).toMatchObject({ notes: null, address: null, email: null });
  await call("post", "", { fullName: "Sita", phone: "9700094012" }).expect(409);
  expect((await list({ search: "9700094012" })).items).toMatchObject([
    { id: row.id },
  ]);
});

test("every operation checks role, store ownership and input allowlist", async () => {
  const data = { fullName: "Puja Lama", phone: "9800094013", notes: "private" };
  const row = await add(data);
  const path = "/" + row.id;
  for (const [method, url, body] of [
    ["get", ""],
    ["post", "", data],
    ["get", path],
    ["patch", path, { fullName: "Change" }],
    ["patch", path + "/archive"],
    ["patch", path + "/restore"],
  ]) {
    await api[method](root + url)
      .send(body)
      .expect(401);
    await call(method, url, body, customer).expect(403);
    await call(method, url, body, admin).expect(403);
    if (url) await call(method, url, body, other).expect(404);
  }
  for (const input of [
    { userId: customer.user.id },
    { storeId: other.user.store.id },
    { isActive: false },
    { balance: 20 },
    { id: row.id },
  ]) {
    await call("post", "", { ...data, ...input }).expect(400);
    await call("patch", path, input).expect(400);
  }
  await call("get").query({ storeId: owner.user.store.id }).expect(400);
  await call("patch", path + "/archive", {
    storeId: other.user.store.id,
  }).expect(400);
  await call("get", "/invalid").expect(400);
  expect((await call("get", path)).body.customer).toEqual(row);
});

test("alphabetical order, pagination and active count independent of search", async () => {
  const a = await add({ fullName: "Abinash Rana", phone: "9800094020" });
  const b = await add({ fullName: "Binita Rai", phone: "9800094021" });
  const all = await list({ status: "ALL" });
  const page = await list({ pageSize: 1, page: 2 });
  expect(all.items[0].id).toBe(a.id);
  expect(page.items).toMatchObject([{ id: b.id }]);
  expect(page.activeCount).toBe(all.total);
  expect(await list({ search: "binita" })).toMatchObject({
    activeCount: all.total,
    total: 1,
  });
  for (const q of [{ page: -1 }, { pageSize: 51 }, { status: "DELETED" }])
    await call("get").query(q).expect(400);
});
