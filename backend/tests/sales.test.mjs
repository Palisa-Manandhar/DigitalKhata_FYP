import { test, expect } from "@jest/globals";
import { api, prisma } from "./database.mjs";
import { randomBytes } from "node:crypto";
const key = () => randomBytes(16).toString("hex");
test("credit ledger, payment races, store isolation and stock", async () => {
  async function register(phone, role = "OWNER") {
    return (
      await api
        .post("/api/auth/register")
        .send({
          phone,
          role,
          password: "Example123",
          fullName: "Shop Owner",
          shopName: "Local Shop",
          shopAddress: "Tole",
        })
        .expect(201)
    ).body.token;
  }
  const token = await register("9800015678"),
    other = await register("9800015679"),
    client = await register("9800015677", "CUSTOMER");
  const call = (path = "", user = token) =>
    api.post("/api/sales" + path).auth(user, { type: "bearer" });
  const list = (user = token) =>
    api.get("/api/sales").auth(user, { type: "bearer" });
  const { customer } = (
    await api
      .post("/api/customers")
      .auth(token, { type: "bearer" })
      .send({ fullName: "Local Buyer", phone: "9800015677" })
      .expect(201)
  ).body;
  const product = async (name) =>
    prisma.product.create({
      data: {
        storeId:
          customer.storeId ??
          (await prisma.customer.findUnique({ where: { id: customer.id } }))
            .storeId,
        name,
        nameNormalised: name,
        unit: "KG",
        stockQuantity: 3,
        sellingPricePaisa: 101,
      },
    });
  const a = await product("Rice"),
    b = await product("Sugar");
  const bill = {
    requestId: key(),
    customerId: customer.id,
    method: "CASH",
    tenderedPaisa: 50,
    dueDate: "2026-01-01",
    items: [a, b].map((p) => ({
      productId: p.id,
      quantity: 1.5,
      pricePaisa: 101,
    })),
  };
  await list(client).expect(403);
  await call("", other).send(bill).expect(400);
  await call()
    .send({ ...bill, customerId: undefined })
    .expect(400);
  const [one, two] = await Promise.all(
    [1, 2].map(() => call().send(bill).expect(201)),
  );
  const sale = one.body.sale;
  expect(sale.id).toBe(two.body.sale.id);
  expect(sale.balancePaisa).toBe(254);
  expect((await list(other)).body.items).toHaveLength(0);
  const path = "/" + sale.id + "/payments";
  const payment = { method: "DIGITAL", requestId: key(), amountPaisa: 154 };
  await call(path, other).send(payment).expect(404);
  await call(path).send(payment).expect(200);
  await call(path).send(payment).expect(200);
  const results = await Promise.all(
    [1, 2].map(() =>
      call(path).send({ ...payment, requestId: key(), amountPaisa: 100 }),
    ),
  );
  expect(results.map((r) => r.status).sort()).toEqual([200, 400]);
  const history = (await list()).body.items;
  expect(history).toHaveLength(1);
  expect(history[0].balancePaisa).toBe(0);
  expect(history[0].payments).toHaveLength(3);
  expect(await prisma.stockMovement.count()).toBe(2);
  const cash = {
    ...bill,
    dueDate: undefined,
    customerId: undefined,
    tenderedPaisa: 500,
  };
  const sales = await Promise.all(
    [1, 2].map(() => call().send({ ...cash, requestId: key() })),
  );
  expect(sales.map((r) => r.status).sort()).toEqual([201, 400]);
  expect(
    sales.find((r) => r.status === 201).body.sale.payments[0].amountPaisa,
  ).toBe(304);
  expect(await prisma.product.count({ where: { stockQuantity: 0 } })).toBe(2);
  const c = await product("Flour");
  const items = [{ productId: c.id, quantity: 1, pricePaisa: 123 }];
  const credit = { ...bill, items, requestId: key(), tenderedPaisa: 0 };
  const full = (await call().send(credit).expect(201)).body.sale;
  expect(full.balancePaisa).toBe(123);
  expect(full.payments).toHaveLength(0);
  await call()
    .send({ ...credit, tenderedPaisa: 1 })
    .expect(409);
  const digital = {
    ...cash,
    items,
    requestId: key(),
    tenderedPaisa: 123,
    method: "DIGITAL",
  };
  await call("", other).send(digital).expect(400);
  const paid = (await call().send(digital).expect(201)).body.sale;
  expect(paid.balancePaisa).toBe(0);
  expect(paid.payments[0].method).toBe("DIGITAL");
});
