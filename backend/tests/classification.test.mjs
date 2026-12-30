import { test, expect } from "@jest/globals";
import { randomBytes } from "node:crypto";
import { api, prisma } from "./database.mjs";

test("classification, brand priority, filtered restocking and sale-time demand", async () => {
  const register = async (phone, role = "OWNER") =>
    (
      await api
        .post("/api/auth/register")
        .send({
          phone,
          role,
          password: "Example123",
          fullName: "Store Owner",
          shopName: "Local Shop",
          shopAddress: "Tole",
        })
        .expect(201)
    ).body.token;
  const owner = await register("9800097101"),
    other = await register("9800097102"),
    buyer = await register("9800097103", "CUSTOMER");
  const call = (method, path, token = owner) =>
    api[method]("/api/" + path).auth(token, { type: "bearer" });
  const post = async (path, data) =>
    (await call("post", path).send(data).expect(201)).body;
  const get = async (path, q = {}, user) =>
    (await call("get", path, user).query(q).expect(200)).body;
  const categoryId = (await post("categories", { name: "Noodles" })).category
    .id;
  const biscuits = (await post("categories", { name: "Biscuits" })).category.id;
  const brandId = (await post("brands", { name: "Wai Wai" })).brand.id;
  const second = (await post("brands", { name: "Current" })).brand.id;
  const add = async (name, extra = {}) =>
    (
      await post("products", {
        name,
        categoryId,
        brandId,
        unit: "PACKET",
        openingStock: 5,
        lowStockLevel: 4,
        sellingPricePaisa: 2500,
        ...extra,
      })
    ).product.id;
  const a = await add("Chicken"),
    b = await add("Hot", { brandId: second, openingStock: 0 }),
    c = await add("Digestive", { categoryId: biscuits });
  const d = await add("Veg", { openingStock: 2 });
  const unbranded = await add("Loose", { brandId: null, unit: "KG" });
  expect((await get("products", { categoryId })).total).toBe(4);
  expect((await get("products", { brandId })).total).toBe(3);
  expect((await get("products", { categoryId, brandId })).total).toBe(2);
  expect(
    (await get("brands", { categoryId: biscuits, pageSize: 1 })).items,
  ).toMatchObject([{ id: brandId, inCategory: true }]);
  expect(
    (await get("brands", { categoryId: biscuits, pageSize: 1, page: 2 })).items,
  ).toMatchObject([{ id: second }]);
  const low = async (q) =>
    (await get("inventory/low-stock", q)).groups.flatMap((g) => g.items);
  expect(await low({ categoryId, brandId, stockStatus: "LOW" })).toMatchObject([
    {
      productId: d,
      category: { name: "Noodles" },
      brand: { name: "Wai Wai" },
      suggestedQuantity: 6,
    },
  ]);
  expect(
    await low({ categoryId, brandId: second, stockStatus: "OUT" }),
  ).toMatchObject([{ productId: b }]);
  expect(await low({ categoryId: biscuits })).toEqual([]);
  const report = "sales/performance";
  expect((await get(report)).sales).toEqual([]);
  await call("get", report, buyer).expect(403);
  await call("get", report)
    .query({ from: "2026-01-02", to: "2026-01-01" })
    .expect(400);
  const { sale } = await post("sales", {
    requestId: randomBytes(16).toString("hex"),
    method: "CASH",
    tenderedPaisa: 8750,
    items: [
      [a, 2],
      [c, 1],
      [unbranded, 0.5],
    ].map(([productId, quantity]) => ({
      productId,
      quantity,
      pricePaisa: 2500,
    })),
  });
  await prisma.sale.update({
    where: { id: sale.id },
    data: { createdAt: new Date("2026-01-01T18:15:00Z") },
  });
  await call("patch", "products/" + a)
    .send({ categoryId: null })
    .expect(400);
  const edit = await call("patch", "products/" + a)
    .send({ categoryId: biscuits, brandId: second })
    .expect(200);
  expect(edit.body.product).toMatchObject({
    stockQuantity: 3,
    categoryId: biscuits,
    brandId: second,
  });
  await call("patch", "brands/" + brandId)
    .send({ name: "Renamed" })
    .expect(200);
  await call("patch", "categories/" + categoryId)
    .send({ name: "Renamed noodles" })
    .expect(200);
  expect((await get(report, { to: "2026-01-01" })).sales).toHaveLength(0);
  const result = await get(report, { from: "2026-01-02", to: "2026-01-02" });
  expect(result.sales).toHaveLength(3);
  expect(result.sales.find((i) => i.productId === a)).toMatchObject({
    soldMilli: "2000",
    revenuePaisa: "5000",
    productSnapshot: {
      categoryId,
      brandId,
      brand: { name: "Wai Wai" },
      category: { name: "Noodles" },
    },
  });
  expect(result.stock.find((i) => i.productId === a)).toMatchObject({
    availableMilli: "3000",
    product: { categoryId: biscuits, brandId: second },
  });
  expect(result.sales.find((i) => i.productId === unbranded)).toMatchObject({
    soldMilli: "500",
    productSnapshot: { brandId: null, unit: "KG" },
  });
  expect(await get(report, {}, other)).toEqual({ stock: [], sales: [] });
});
