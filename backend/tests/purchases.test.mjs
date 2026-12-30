import { beforeAll, test, expect } from "@jest/globals";
import { api, prisma } from "./database.mjs";
import { measuredLeadTime } from "../dist/services/leadTime.js";
let a, b, c, s, t, x, y, z, p;
const root = "/api/purchases";
const send = (method, path, data, user = a) =>
  api[method](path).auth(user.token, { type: "bearer" }).send(data);
const call = (method, path = "", data, user = a) =>
  send(method, root + path, data, user);
const low = async () =>
  (await send("get", "/api/inventory/low-stock").expect(200)).body.groups;
const summary = async () =>
  (await send("get", "/api/inventory/summary").expect(200)).body;
const line = (productId, quantity = 2) => ({
  productId,
  quantity,
  unitCostPaisa: 1250,
});
const body = () => ({ supplierId: s, items: [line(x, 1.5), line(y)] });
const make = async (data = body()) =>
  (await call("post", "", data).expect(201)).body.purchase;
const receipt = (order) => ({
  items: order.items.map((i) => ({
    itemId: i.id,
    receivedQuantity: i.productId === x ? 1.25 : 1,
    unitCostPaisa: 1500,
  })),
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
          fullName: "Test Buyer",
          shopName: "Test Store",
          shopAddress: "Tole",
        })
        .expect(201)
    ).body;
  a = await register("9800090301");
  b = await register("9800090302");
  c = await register("9800090303", "CUSTOMER");
  const supplier = async (name) =>
    (
      await send("post", "/api/suppliers", {
        name,
        phone: "9800090311",
      }).expect(201)
    ).body.supplier.id;
  s = await supplier("Rice House");
  t = await supplier("Oil House");
  const categoryId = (
    await send("post", "/api/categories", { name: "Food" }).expect(201)
  ).body.category.id;
  const product = async (name, unit) =>
    (
      await send("post", "/api/products", {
        name,
        unit,
        categoryId,
        openingStock: 1,
        lowStockLevel: 5,
        sellingPricePaisa: 2000,
      }).expect(201)
    ).body.product.id;
  x = await product("Rice", "KG");
  y = await product("Oil", "BOTTLE");
  z = await product("Tea", "PACKET");
  for (const [supplier, productId] of [
    [s, x],
    [t, y],
  ])
    await send("post", "/api/suppliers/" + supplier + "/products", {
      productId,
      isPreferred: true,
      leadTimeDays: 4,
    }).expect(201);
});
test("draft number, server totals and unchanged stock", async () => {
  p = await make();
  expect(p).toMatchObject({
    status: "DRAFT",
    purchaseNumber: "PUR-0001",
    totalPaisa: 4375,
  });
  expect((await summary()).totalUnitsByStatus.LOW).toBe(3);
  expect(
    (
      await call("patch", "/" + p.id, { ...body(), note: "updated" }).expect(
        200,
      )
    ).body.purchase.note,
  ).toBe("updated");
});
test("invalid products, quantities, duplicates and client totals", async () => {
  for (const items of [
    [],
    [line(y, 1.5)],
    [line(x), line(x)],
    [line(x, 0)],
    [{ ...line(x), unitCostPaisa: -1 }],
  ])
    await call("post", "", { supplierId: s, items }).expect(400);
  await call("post", "", { ...body(), totalPaisa: 1 }).expect(400);
  await call("post", "", body(), b).expect(400);
});
test("order uses longest effective delivery time, no stock increase, incoming counted", async () => {
  p = (await call("post", "/" + p.id + "/order").expect(200)).body.purchase;
  expect(Date.parse(p.expectedAt) - Date.parse(p.orderedAt)).toBe(4 * 86400000);
  expect((await summary()).incomingPurchases.count).toBe(1);
  expect(
    (await low()).flatMap((g) => g.items).find((i) => i.productId === x),
  ).toMatchObject({ onOrder: 1.5, suggestedQuantity: 7.5, stockQuantity: 1 });
  await call("delete", "/" + p.id).expect(409);
});
test("grouped low stock creates separate drafts and reports missing suppliers", async () => {
  expect(await low()).toHaveLength(3);
  const r = (
    await call("post", "/from-low-stock", { productIds: [x, y, z] }).expect(201)
  ).body;
  expect(r.needsSupplier[0].productId).toBe(z);
  expect(r.purchases).toHaveLength(2);
  for (const d of r.purchases) {
    expect(d.status).toBe("DRAFT");
    await call("delete", "/" + d.id).expect(204);
  }
});
test("foreign shop and customer denied", async () => {
  for (const [method, path, data] of [
    ["get", ""],
    ["post", "/receive", receipt(p)],
    ["post", "/cancel"],
    ["patch", "", { note: "bad" }],
    ["delete", ""],
  ])
    await call(method, "/" + p.id + path, data, b).expect(404);
  expect((await call("get", "", undefined, b)).body.total).toBe(0);
  await call("get", "", undefined, c).expect(403);
  await send("get", "/api/inventory/summary", undefined, c).expect(403);
  await api.get(root).expect(401);
});
test("invalid or incomplete receipt rolls back every change", async () => {
  const data = receipt(p);
  data.items[1].receivedQuantity = 99;
  await call("post", "/" + p.id + "/receive", data).expect(400);
  await call("post", "/" + p.id + "/receive", {
    items: data.items.slice(0, 1),
  }).expect(400);
  await call("post", "/" + p.id + "/receive", {
    ...receipt(p),
    receivedAt: "2099-01-01T00:00:00Z",
  }).expect(400);
  expect((await call("get", "/" + p.id)).body.purchase.status).toBe("ORDERED");
  expect(
    await prisma.stockMovement.count({ where: { reason: "PURCHASE" } }),
  ).toBe(0);
});
test("parallel receipts change stock once, update links, prices, movements and measured days", async () => {
  await prisma.purchase.update({
    where: { id: p.id },
    data: { orderedAt: new Date(Date.now() - 3 * 86400000) },
  });
  const replies = await Promise.all(
    [1, 2].map(() => call("post", "/" + p.id + "/receive", receipt(p))),
  );
  expect(replies.map((r) => r.status).sort()).toEqual([200, 409]);
  expect(replies.find((r) => r.status === 409).body.error.message).toBe(
    "This purchase was already received",
  );
  expect(replies.find((r) => r.status === 200).body.purchase).toMatchObject({
    totalPaisa: 3375,
    actualLeadTimeDays: 3,
  });
  const prod = (await send("get", "/api/products/" + x)).body.product;
  expect(prod).toMatchObject({ stockQuantity: 2.25, costPricePaisa: 1500 });
  expect(prod.movements[0]).toMatchObject({
    reason: "PURCHASE",
    balanceAfter: 2.25,
    purchaseId: p.id,
    change: 1.25,
  });
  expect(
    (await send("get", "/api/suppliers/" + s)).body.supplier
      .measuredLeadTimeDays,
  ).toBe(3);
  expect(
    await prisma.supplierProduct.count({
      where: { supplierId: s, lastCostPaisa: 1500 },
    }),
  ).toBe(2);
  expect(await prisma.auditLog.count({ where: { action: "RECEIVE" } })).toBe(1);
  expect((await summary()).stockValueAtCostPaisa).toBe(6375);
});
test("received records protected, date filters and measured window", async () => {
  await call("patch", "/" + p.id, { note: "bad" }).expect(409);
  await call("post", "/" + p.id + "/cancel").expect(409);
  await call("delete", "/" + p.id).expect(409);
  expect(
    (
      await call(
        "get",
        "?status=RECEIVED&dateField=receivedAt&from=2000-01-01&supplierId=" + s,
      )
    ).body.total,
  ).toBe(1);
  expect(
    measuredLeadTime(
      [1, 2, 3, 4, 5, 60].map((actualLeadTimeDays) => ({ actualLeadTimeDays })),
    ),
  ).toBe(3);
});
test("cancel blocks receipt, draft receipt with zero quantity writes no movement", async () => {
  const order = await make({ ...body(), markAsOrdered: true });
  await call("post", "/" + order.id + "/cancel").expect(200);
  await call("post", "/" + order.id + "/receive", receipt(order)).expect(409);
  const draft = await make();
  const data = receipt(draft);
  data.items.forEach((i) => (i.receivedQuantity = 0));
  expect(
    (await call("post", "/" + draft.id + "/receive", data).expect(200)).body
      .purchase.totalPaisa,
  ).toBe(0);
  expect(
    await prisma.stockMovement.count({ where: { purchaseId: draft.id } }),
  ).toBe(0);
});
