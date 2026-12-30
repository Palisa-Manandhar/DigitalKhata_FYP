import { beforeAll, test, expect } from "@jest/globals";
import { api, prisma } from "./database.mjs";
let owner, other, customer, brand, second, foreign, category, first, plain;
const call = (method, path, data, user = owner) =>
  api[method]("/api/" + path)
    .auth(user.token, { type: "bearer" })
    .send(data);
const base = {
  name: "Noodles",
  unit: "PACKET",
  sellingPricePaisa: 2500,
  openingStock: 10,
  lowStockLevel: 12,
};
const post = (fields, user) =>
  call("post", "products", { ...base, ...fields }, user);
const add = async (fields) => (await post(fields).expect(201)).body.product;
const list = async (query) =>
  (await call("get", "products").query(query).expect(200)).body.items;
const createBrand = async (name, user) =>
  (await call("post", "brands", { name }, user).expect(201)).body.brand;
beforeAll(async () => {
  async function register(phone, role = "OWNER") {
    return (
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
  }
  owner = await register("9800090801");
  other = await register("9800090802");
  customer = await register("9800090803", "CUSTOMER");
  base.categoryId = (
    await call("post", "categories", { name: "Pantry" }).expect(201)
  ).body.category.id;
  category = (await call("post", "categories", { name: "Snacks" }).expect(201))
    .body.category.id;
});
test("owner list, counts, search, pagination, rename, validation and isolation", async () => {
  await api.get("/api/brands").expect(401);
  await call("get", "brands", undefined, customer).expect(403);
  for (const name of ["", "  ", "x".repeat(41)])
    await call("post", "brands", { name }).expect(400);
  await call("post", "brands", { name: "Test", storeId: category }).expect(400);
  brand = await createBrand("  Wai   Wai ");
  expect(brand).toMatchObject({
    name: "Wai Wai",
    productCount: 0,
    isActive: true,
  });
  for (const name of ["Wai Wai", " WAI wai "])
    await call("post", "brands", { name }).expect(409);
  foreign = await createBrand("Wai Wai", other);
  second = await createBrand("Other");
  await call("patch", "brands/" + second.id, { name: "wai wai" }).expect(409);
  expect(
    (
      await call("patch", "brands/" + second.id, { name: "Current" }).expect(
        200,
      )
    ).body.brand.name,
  ).toBe("Current");
  await call("get", "brands/invalid").expect(400);
  for (const [method, path, body] of [
    ["get", ""],
    ["patch", "", { name: "Bad" }],
    ["patch", "/deactivate"],
  ])
    await call(method, "brands/" + brand.id + path, body, other).expect(404);
  expect(
    (await call("get", "brands").query({ search: "WAI" })).body.items,
  ).toEqual([brand]);
  expect(
    (await call("get", "brands").query({ pageSize: 1, page: 2 })).body,
  ).toMatchObject({ total: 2, items: [brand] });
});
test("nullable identity, pack validation, combined filters and search", async () => {
  plain = await add({});
  await post({ name: " NOODLES ", variant: "  " }).expect(409);
  await post({ brandId: foreign.id }).expect(400);
  for (const fields of [
    { brandId: "bad" },
    { packSize: 1 },
    { packUnit: "GRAM" },
    { packSize: 1, packUnit: "BOX" },
    ...[0, -1, 1.1111].map((packSize) => ({ packSize, packUnit: "GRAM" })),
    { packSize: 1.5, packUnit: "PIECE" },
  ])
    await post(fields).expect(400);
  const data = {
    brandId: brand.id,
    variant: " Chicken ",
    packSize: 75,
    packUnit: "GRAM",
  };
  first = await add({ ...data, categoryId: category });
  expect(first).toMatchObject({
    brand: { name: "Wai Wai" },
    variant: "Chicken",
    packSize: 75,
    stockQuantity: 10,
  });
  await add({ ...data, brandId: second.id });
  await add({ ...data, variant: "Veg" });
  await add({ ...data, packSize: 150 });
  await post({
    ...data,
    name: "noODles",
    variant: "CHICKEN",
    packSize: 75.0,
  }).expect(409);
  expect(await list({ search: "wai" })).toHaveLength(3);
  expect(await list({ search: "chicken" })).toHaveLength(3);
  expect(
    await list({ brandId: brand.id, categoryId: category, stockStatus: "LOW" }),
  ).toMatchObject([{ id: first.id }]);
  expect(await list({ brandId: "UNBRANDED" })).toMatchObject([
    { id: plain.id },
  ]);
  await call("patch", "products/" + plain.id, { brandId: foreign.id }).expect(
    400,
  );
  await call("patch", "products/" + first.id, { packUnit: null }).expect(400);
  await call("patch", "products/" + first.id, {
    packSize: 150,
    packUnit: "GRAM",
  }).expect(409);
});
test("concurrent duplicates with missing fields conflict in the database", async () => {
  const results = await Promise.all([
    post({ brandId: brand.id }),
    post({ brandId: brand.id }),
  ]);
  expect(results.map((r) => r.status).sort()).toEqual([201, 409]);
});
test("inactive assignments, metadata-only changes, clearing and reactivation", async () => {
  const path = "brands/" + brand.id;
  await call("patch", path + "/deactivate").expect(200);
  expect((await call("get", path)).body.brand).toMatchObject({
    isActive: false,
    productCount: 4,
  });
  expect(
    (await call("get", "brands").query({ status: "INACTIVE" })).body.items,
  ).toHaveLength(1);
  await post({ name: "Rice", brandId: brand.id }).expect(400);
  const product = "products/" + first.id;
  const edited = await call("patch", product, {
    brandId: brand.id,
    variant: "Hot",
  }).expect(200);
  expect(edited.body.product).toMatchObject({
    stockQuantity: 10,
    brand: { isActive: false },
    packSize: 75,
  });
  await call("patch", product, {
    brandId: null,
    packSize: null,
    packUnit: null,
  }).expect(200);
  await call("patch", product, { brandId: brand.id }).expect(400);
  await call("patch", path + "/activate").expect(200);
  await call("patch", product, { brandId: brand.id }).expect(200);
  const detail = (await call("get", product)).body.product;
  expect(detail.movements).toHaveLength(1);
  expect(detail.movements[0].productSnapshot).toMatchObject({
    variant: "Chicken",
    packSize: 75,
    brandId: brand.id,
  });
  expect(detail.stockQuantity).toBe(10);
  await call("patch", product, { sku: "Noodle-123" }).expect(200);
  expect(await list({ search: "le-12", brandId: brand.id })).toMatchObject([
    { id: first.id },
  ]);
  await call("patch", product, { brandId: second.id }).expect(200);
  await call("patch", product, { brandId: brand.id }).expect(200);
  expect(
    (await prisma.auditLog.findMany({ where: { entityId: brand.id } })).map(
      (a) => a.action,
    ),
  ).toEqual(expect.arrayContaining(["CREATE", "DEACTIVATE", "ACTIVATE"]));
});
test("linked supplier, low stock, purchase snapshot and receipt use selling quantities", async () => {
  const supplier = (
    await call("post", "suppliers", {
      name: "Central Wholesale",
      phone: "9800090311",
    }).expect(201)
  ).body.supplier;
  const product = await add({
    name: "Soup",
    brandId: brand.id,
    variant: "Chicken",
    packSize: 75,
    packUnit: "GRAM",
  });
  const productId = product.id;
  await call("post", "suppliers/" + supplier.id + "/products", {
    productId,
    isPreferred: true,
  }).expect(201);
  const expected = {
    brand: { id: brand.id },
    variant: "Chicken",
    packSize: 75,
  };
  const linked = (await call("get", "suppliers/" + supplier.id).expect(200))
    .body.supplier.products;
  expect(linked).toMatchObject([{ productId, ...expected }]);
  const low = (
    await call("get", "inventory/low-stock").expect(200)
  ).body.groups.flatMap((g) => g.items);
  expect(low.find((p) => p.productId === productId)).toMatchObject(expected);
  const purchase = (
    await call("post", "purchases", {
      supplierId: supplier.id,
      items: [{ productId, quantity: 2, unitCostPaisa: 1250 }],
    }).expect(201)
  ).body.purchase;
  expect(purchase.items[0].product).toMatchObject(expected);
  await call("patch", "products/" + productId, { unit: "KG" }).expect(409);
  await call("patch", "products/" + productId, {
    variant: "Veg",
    brandId: null,
    packSize: null,
    packUnit: null,
  }).expect(200);
  const receipt = await call("post", "purchases/" + purchase.id + "/receive", {
    items: [{ itemId: purchase.items[0].id, receivedQuantity: 2 }],
  }).expect(200);
  expect(receipt.body.purchase.items[0].product).toMatchObject(expected);
  expect(
    (await call("get", "products/" + productId)).body.product,
  ).toMatchObject({ stockQuantity: 12, brand: null, variant: "Veg" });
});
