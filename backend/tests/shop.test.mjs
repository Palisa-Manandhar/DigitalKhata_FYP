import { beforeAll, test, expect } from "@jest/globals";
import { api, prisma } from "./database.mjs";
const profile = "/api/store/profile",
  complete = profile + "/complete",
  categories = "/api/categories";
const details = {
  name: "Market",
  phone: "014123456",
  district: "Kathmandu",
  municipality: "Kathmandu",
  streetAddress: "Basantapur",
  shopType: "KIRANA",
  panNumber: "123456789",
  wardNo: 4,
  openingTime: "08:00",
  closingTime: "19:00",
};
const base = {
  role: "OWNER",
  fullName: "Demo Owner",
  shopName: "New shop",
  shopAddress: "Tole",
  password: "Example123",
};
let a, b, customer;
const send = (who, method, path, data) =>
  api[method](path).auth(who.token, { type: "bearer" }).send(data);
beforeAll(async () => {
  const account = async (phone, role = "OWNER") =>
    (
      await api
        .post("/api/auth/register")
        .send({ ...base, phone, role })
        .expect(201)
    ).body;
  a = await account("9800090001");
  b = await account("9800090002");
  customer = await account("9800090003", "CUSTOMER");
});
test("registration preserves address and profile starts incomplete", async () => {
  expect(a.user.profileCompleted).toBe(false);
  const { body } = await send(a, "get", profile).expect(200);
  expect(body.store).toMatchObject({
    streetAddress: "Tole",
    profileCompleted: false,
    shopType: "KIRANA",
  });
});
test("complete, edit and restore updated store through login and me", async () => {
  await send(a, "post", complete, { name: "Shop" }).expect(400);
  const saved = await send(a, "post", complete, details).expect(200);
  expect(saved.body.store.profileCompleted).toBe(true);
  const changed = await send(a, "put", profile, {
    name: "New Market",
    wardNo: 5,
    panNumber: null,
  }).expect(200);
  expect(changed.body.store.address).toContain("Ward 5");
  expect(changed.body.store.panNumber).toBeNull();
  const login = await api
    .post("/api/auth/login")
    .send({ phone: a.user.phone, password: base.password })
    .expect(200);
  const me = await send(a, "get", "/api/auth/me").expect(200);
  for (const session of [a, login.body]) {
    const response = await send(
      session,
      "get",
      "/api/inventory/low-stock",
    ).expect(200);
    expect(response.body).toEqual({ groups: [] });
  }
  const inventory = await send(
    login.body,
    "get",
    "/api/inventory/summary",
  ).expect(200);
  expect(inventory.body).toMatchObject({
    activeProducts: 0,
    lowCount: 0,
    outCount: 0,
    stockValueAtCostPaisa: 0,
  });
  for (const r of [login, me])
    expect(r.body.user).toMatchObject({
      profileCompleted: true,
      store: { name: "New Market", profileCompleted: true },
    });
  expect((await send(b, "get", profile)).body.store.name).toBe("New shop");
});
test.each([
  ["phone", "123456789"],
  ["panNumber", "abcdefghi"],
  ["wardNo", 36],
  ["openingTime", "25:00"],
  ["closingTime", "07:59"],
])("reject invalid %s", async (k, v) => {
  const { body } = await send(b, "post", complete, {
    ...details,
    [k]: v,
  }).expect(400);
  expect(body.error.fields[k]).toBeTruthy();
});
test("owner routes enforce auth and forbid supplied store IDs", async () => {
  await api.get(profile).expect(401);
  for (const path of [profile, categories])
    await send(customer, "get", path).expect(403);
  await send(a, "put", profile, {
    storeId: b.user.store.id,
    name: "Other",
  }).expect(400);
  await send(a, "post", categories, {
    name: "Tea",
    storeId: b.user.store.id,
  }).expect(400);
});
test("trimmed names, uniqueness, isolation, rename and delete", async () => {
  const add = (who, name) => send(who, "post", categories, { name });
  const row = (await add(b, " Tea ").expect(201)).body.category;
  expect(row).toMatchObject({ name: "Tea", productCount: 0 });
  await add(b, "tea").expect(409);
  await add(a, "tea").expect(201);
  await add(b, "Coffee").expect(201);
  const url = categories + "/" + row.id;
  await send(a, "patch", url, { name: "Coffee" }).expect(404);
  await send(a, "delete", url).expect(404);
  await send(b, "patch", url, { name: "COFFEE" }).expect(409);
  await send(b, "patch", url, { name: "Green tea" }).expect(200);
  await send(b, "delete", url).expect(204);
  expect(
    (await send(b, "get", categories)).body.categories.map((c) => c.name),
  ).toEqual(["Coffee"]);
  const logs = await prisma.auditLog.findMany({
    where: { actorId: b.user.id, storeId: b.user.store.id, entityId: row.id },
  });
  expect(logs.map((l) => l.action).sort()).toEqual([
    "CREATE",
    "DELETE",
    "UPDATE",
  ]);
});
test("defaults skip existing names on repeated calls", async () => {
  await send(b, "post", categories, { name: "dairy" }).expect(201);
  const seed = () => send(b, "post", categories + "/defaults", {}).expect(200);
  expect((await seed()).body.added).toBe(10);
  expect((await seed()).body.added).toBe(0);
  expect((await send(b, "get", categories)).body.categories).toHaveLength(12);
  expect(
    await prisma.auditLog.count({
      where: {
        entityType: "Store",
        storeId: a.user.store.id,
        action: "UPDATE",
      },
    }),
  ).toBe(2);
});
