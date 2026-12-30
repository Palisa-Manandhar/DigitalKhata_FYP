import { beforeAll, test, expect } from "@jest/globals";
import { api, prisma } from "./database.mjs";
const root = "/api/products";
let a, b, c, cat, rice, oil, tea;
const call = (method, path = "", data, user = a) =>
  api[method](root + path)
    .auth(user.token, { type: "bearer" })
    .send(data);
const get = async (query) => (await call("get").query(query).expect(200)).body;
const base = {
  name: "Rice",
  unit: "KG",
  sellingPricePaisa: 1250,
  costPricePaisa: 1000,
  openingStock: 2.125,
  lowStockLevel: 3,
  sku: "Rice01",
};
const add = async (data) =>
  (await call("post", "", { ...base, ...data }).expect(201)).body.product;
const adjust = (id, quantity, type = "REMOVE") =>
  call("post", "/" + id + "/stock-adjustments", {
    quantity,
    type,
    reason: "COUNT_CORRECTION",
  });
beforeAll(async () => {
  const register = async (phone, role = "OWNER") =>
    (
      await api
        .post("/api/auth/register")
        .send({
          phone,
          role,
          password: "Example123",
          fullName: "Test Person",
          shopName: "Demo Shop",
          shopAddress: "Tole",
        })
        .expect(201)
    ).body;
  a = await register("9800090101");
  b = await register("9800090102");
  c = await register("9800090103", "CUSTOMER");
  base.categoryId = (
    await api
      .post("/api/categories")
      .auth(a.token, { type: "bearer" })
      .send({ name: "Other" })
      .expect(201)
  ).body.category.id;
  cat = (
    await api
      .post("/api/categories")
      .auth(a.token, { type: "bearer" })
      .send({ name: "Food" })
      .expect(201)
  ).body.category.id;
});
test("opening movement, category count and delete guard", async () => {
  rice = await add({ categoryId: cat });
  const p = (await call("get", "/" + rice.id)).body.product;
  expect(p.movements).toMatchObject([
    { reason: "OPENING", change: 2.125, balanceAfter: 2.125 },
  ]);
  expect(p.category.name).toBe("Food");
  expect(
    (await api.get("/api/categories").auth(a.token, { type: "bearer" })).body
      .categories[0].productCount,
  ).toBe(1);
  await api
    .delete("/api/categories/" + cat)
    .auth(a.token, { type: "bearer" })
    .expect(409);
});
test("duplicate normalized name and duplicate sku", async () => {
  await call("post", "", { ...base, name: " RICE ", sku: null }).expect(409);
  await call("post", "", { ...base, name: "New rice" }).expect(409);
});
test.each([
  { categoryId: null },
  { categoryId: undefined },
  { sellingPricePaisa: 0 },
  { sellingPricePaisa: 100000001 },
  { sellingPricePaisa: 1.2 },
  { costPricePaisa: -1 },
  { unit: "PIECE" },
  { openingStock: -1 },
  { openingStock: 1.0001 },
  { storeId: "bad" },
])("reject %j", async (input) => {
  await call("post", "", { ...base, ...input }).expect(400);
});
test("edit changes details only", async () => {
  await call("patch", "/" + rice.id, { stockQuantity: 50 }).expect(400);
  await call("patch", "/" + rice.id, { unit: "PIECE" }).expect(400);
  await call("patch", "/" + rice.id, { name: "Fine Rice" }).expect(200);
});
test("search, filters, summary, sorting and pagination", async () => {
  oil = await add({
    name: "Oil",
    sku: null,
    openingStock: 0,
    sellingPricePaisa: 3000,
  });
  tea = await add({
    name: "Tea",
    sku: null,
    openingStock: 7,
    sellingPricePaisa: 500,
  });
  for (const [query, ids] of [
    [{ search: "iNE" }, [rice]],
    [{ search: "Ce0" }, [rice]],
    [{ categoryId: cat }, [rice]],
    [{ search: "FoOD" }, [rice]],
    [{ stockStatus: "OUT" }, [oil]],
    [{ stockStatus: "LOW" }, [rice]],
    [{ stockStatus: "IN_STOCK" }, [tea]],
    [{ sort: "NAME" }, [rice, oil, tea]],
    [{ sort: "PRICE" }, [tea, rice, oil]],
    [{ sort: "NEWEST" }, [tea, oil, rice]],
    [{ sort: "STOCK_LOW_FIRST" }, [oil, rice, tea]],
    [{ page: 2, pageSize: 1 }, [oil]],
  ]) {
    expect((await get(query)).items.map((p) => p.id)).toEqual(
      ids.map((p) => p.id),
    );
  }
  expect(await get({ page: 2, pageSize: 1 })).toMatchObject({
    page: 2,
    total: 3,
  });
  await call("get").query({ pageSize: 51 }).expect(400);
  expect((await call("get", "/summary")).body).toEqual({
    totalActive: 3,
    lowCount: 1,
    outCount: 1,
    stockValuePaisa: 9125,
  });
});
test("owner isolation, customer and anonymous access", async () => {
  await api.get(root).expect(401);
  await call("get", "", undefined, c).expect(403);
  expect((await call("get", "", undefined, b)).body.total).toBe(0);
  await call("post", "", { ...base, categoryId: cat }, b).expect(400);
  for (const [method, path, data] of [
    ["get", ""],
    ["patch", "", { name: "Bad" }],
    ["patch", "/deactivate"],
    [
      "post",
      "/stock-adjustments",
      { type: "ADD", quantity: 1, reason: "OTHER" },
    ],
    ["delete", ""],
  ])
    await call(method, "/" + rice.id + path, data, b).expect(404);
});
test("add remove and refuse overdraft without changing balance", async () => {
  expect((await adjust(oil.id, 5, "ADD")).body.product.stockQuantity).toBe(5);
  expect((await adjust(oil.id, 2)).body.product.stockQuantity).toBe(3);
  expect((await adjust(oil.id, 4).expect(409)).body.error.message).toBe(
    "Only 3 left",
  );
  const p = (await call("get", "/" + oil.id)).body.product;
  expect(p.stockQuantity).toBe(3);
  expect(p.movements.map((m) => m.change)).toEqual([-2, 5, 0]);
});
test("concurrent withdrawals cannot overdraw", async () => {
  const results = await Promise.all([adjust(oil.id, 2), adjust(oil.id, 2)]);
  expect(results.map((r) => r.status).sort()).toEqual([200, 409]);
  expect((await call("get", "/" + oil.id)).body.product.stockQuantity).toBe(1);
});
test("hide, filter, restore, delete only opening-only products and verify audits", async () => {
  await call("patch", "/" + oil.id + "/deactivate").expect(200);
  expect((await get({})).total).toBe(2);
  expect((await get({ status: "INACTIVE" })).items[0].id).toBe(oil.id);
  expect((await get({ status: "ALL" })).total).toBe(3);
  await call("patch", "/" + oil.id + "/reactivate").expect(200);
  await call("delete", "/" + oil.id).expect(409);
  await call("delete", "/" + tea.id).expect(204);
  expect(
    (await prisma.auditLog.findMany({ where: { entityType: "Product" } })).map(
      (x) => x.action,
    ),
  ).toEqual(
    expect.arrayContaining([
      "CREATE",
      "UPDATE",
      "ADJUST",
      "DEACTIVATE",
      "REACTIVATE",
      "DELETE",
    ]),
  );
});
