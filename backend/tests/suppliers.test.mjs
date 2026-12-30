import { beforeAll, test, expect } from "@jest/globals";
import { api, prisma } from "./database.mjs";
import { effectiveLeadTime } from "../dist/services/leadTime.js";
let a, b, c, p, s, t;
const root = "/api/suppliers";
const req = (method, path = "", data, user = a) =>
  api[method](root + path)
    .auth(user.token, { type: "bearer" })
    .send(data);
const product = (path = "", user = a) =>
  api.get("/api/products/" + p + path).auth(user.token, { type: "bearer" });
const base = { name: "Foods", phone: "9812345678" };
beforeAll(async () => {
  const account = async (phone, role = "OWNER") =>
    (
      await api
        .post("/api/auth/register")
        .send({
          phone,
          role,
          fullName: "Test Person",
          shopName: "Test Store",
          shopAddress: "Tole",
          password: "Example123",
        })
        .expect(201)
    ).body;
  a = await account("9800090201");
  b = await account("9800090202");
  c = await account("9800090203", "CUSTOMER");
  const categoryId = (
    await api
      .post("/api/categories")
      .auth(a.token, { type: "bearer" })
      .send({ name: "Food" })
      .expect(201)
  ).body.category.id;
  p = (
    await api
      .post("/api/products")
      .auth(a.token, { type: "bearer" })
      .send({
        name: "Oil",
        categoryId,
        unit: "ML",
        openingStock: 1.5,
        sellingPricePaisa: 100,
      })
      .expect(201)
  ).body.product.id;
});
test("pure delivery rule includes zero", () => {
  expect(effectiveLeadTime(null, 2)).toBe(2);
  expect(effectiveLeadTime(0, 3)).toBe(0);
  expect(effectiveLeadTime(6, 2)).toBe(6);
});
test("create, update, duplicate, phone and name search, pagination", async () => {
  s = (await req("post", "", base).expect(201)).body.supplier.id;
  await req("post", "", { ...base, name: " FOODS " }).expect(409);
  await req("patch", "/" + s, {
    defaultLeadTimeDays: 4,
    contactPerson: "Maya",
  }).expect(200);
  t = (
    await req("post", "", { name: "Oil House", phone: "014123456" }).expect(201)
  ).body.supplier.id;
  expect((await req("get", "?search=Foo")).body.items[0].contactPerson).toBe(
    "Maya",
  );
  expect((await req("get", "?search=014")).body.total).toBe(1);
  expect((await req("get", "?pageSize=1&page=2")).body.items[0].id).toBe(t);
});
test.each([
  { phone: "9612345678" },
  { altPhone: "1234" },
  { defaultLeadTimeDays: 61 },
  { defaultLeadTimeDays: 1.5 },
  { panVatNumber: "123" },
  { storeId: "x" },
])("invalid supplier %j", async (data) => {
  await req("post", "", { ...base, ...data }).expect(400);
});
test("supplier and product isolation", async () => {
  await api.get(root).expect(401);
  await req("get", "", undefined, c).expect(403);
  await req("get", "/" + s, undefined, b).expect(404);
  await req("patch", "/" + s, { name: "New" }, b).expect(404);
  const other = (await req("post", "", base, b)).body.supplier.id;
  await req("post", "/" + other + "/products", { productId: p }, b).expect(404);
  await product("/suppliers", b).expect(404);
});
test("link product, default time, override, stock and delete protection", async () => {
  await req("post", "/" + s + "/products", {
    productId: p,
    isPreferred: true,
    lastCostPaisa: 99,
  }).expect(201);
  expect((await req("get", "/" + s)).body.supplier.products[0]).toMatchObject({
    stockQuantity: 1.5,
    effectiveLeadTimeDays: 4,
    lastCostPaisa: 99,
  });
  expect((await req("get")).body.items[0].productCount).toBe(1);
  await req("delete", "/" + s).expect(409);
  await req("patch", "/" + s + "/products/" + p, { leadTimeDays: -1 }).expect(
    400,
  );
  await req("patch", "/" + s + "/products/" + p, { leadTimeDays: 0 }).expect(
    200,
  );
  expect(
    (await product()).body.product.preferredSupplier.effectiveLeadTimeDays,
  ).toBe(0);
});
test("changing preferred supplier, concurrent changes and hiding", async () => {
  await req("post", "/" + t + "/products", {
    productId: p,
    isPreferred: true,
  }).expect(201);
  expect((await product()).body.product.preferredSupplier.name).toBe(
    "Oil House",
  );
  await Promise.all(
    [s, t].map((id) =>
      req("patch", "/" + id + "/products/" + p, { isPreferred: true }).expect(
        200,
      ),
    ),
  );
  const rows = (await product("/suppliers")).body.suppliers.filter(
    (l) => l.isPreferred,
  );
  expect(rows).toHaveLength(1);
  const path = "/" + rows[0].supplierId;
  await req("patch", path + "/deactivate").expect(200);
  expect((await product()).body.product.preferredSupplier).toBeNull();
  expect((await req("get")).body.total).toBe(1);
  expect((await req("get", "?status=INACTIVE")).body.total).toBe(1);
  await req("patch", path + "/reactivate").expect(200);
  await req("delete", path + "/products/" + p).expect(204);
  await req("delete", path).expect(204);
  expect(await prisma.auditLog.count({ where: { action: "LEAD_TIME" } })).toBe(
    2,
  );
});
