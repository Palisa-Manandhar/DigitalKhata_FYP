import { beforeAll, afterAll, test, expect } from "@jest/globals";
import request from "supertest";
import dotenv from "dotenv";
import { execFileSync } from "node:child_process";
dotenv.config({ path: ".env.test", override: true, quiet: true });
const url = new URL(process.env.DATABASE_URL);
if (
  url.hostname !== "localhost" ||
  url.pathname !== "/digital_khata_test" ||
  url.search
)
  throw Error("Tests require a separate local test database");
execFileSync(process.execPath, [
  "node_modules/prisma/build/index.js",
  "migrate",
  "deploy",
], {env: {...process.env}});
const { app } = await import("../dist/app.js");
const { prisma } = await import("../dist/lib/prisma.js");
const { seedAdmin } = await import("../dist/services/auth.service.js");
const api = request(app);
const owner = {
  role: "OWNER",
  fullName: "Test Owner",
  phone: "9811000001",
  password: "Sample1234",
  email: "TEST@example.org",
  shopName: "Test Shop",
  shopAddress: "Patan",
};
const customer = {
  role: "CUSTOMER",
  fullName: "Test Customer",
  phone: "9711000002",
  password: owner.password,
};
const admin = {
  role: "ADMIN",
  phone: process.env.ADMIN_PHONE,
  password: process.env.ADMIN_PASSWORD,
};
const register = (data) => api.post("/api/auth/register").send(data);
const login = ({ phone, password }) =>
  api.post("/api/auth/login").send({ phone, password });
let token;
beforeAll(async () => {
  const [db] = await prisma.$queryRaw`SELECT current_database() AS name`;
  if(db.name!=='digital_khata_test') throw Error('Unsafe test connection');
  await prisma.store.deleteMany();
  await prisma.user.deleteMany();
});
afterAll(async () => {
  await prisma.$disconnect();
});
test("seed creates exactly one admin", async () => {
  expect(await seedAdmin()).toBe("Admin created");
  expect(await seedAdmin()).toBe("Admin already exists");
  expect(await prisma.user.count({ where: { role: "ADMIN" } })).toBe(1);
});
test("owner and store saved together", async () => {
  const { body } = await register({
    ...owner,
    phone: " +977 " + owner.phone,
  }).expect(201);
  expect(body.user.store.name).toBe(owner.shopName);
  expect(body.user.email).toBe("test@example.org");
  expect(await prisma.store.count()).toBe(1);
});
test("customer ignores shop data", async () => {
  const { body } = await register({ ...customer, shopName: "ignored" }).expect(
    201,
  );
  token = body.token;
  expect(body.user).not.toHaveProperty("store");
  expect(await prisma.store.count()).toBe(1);
});
test("reject admin", async () => {
  await register(admin).expect(403);
});
test("duplicate phone", async () => {
  await register(customer).expect(409);
});
test("duplicate email", async () => {
  await register({ ...owner, phone: "9811000003" }).expect(409);
});
test.each([
  ["phone", "123"],
  ["password", "abcdefgh"],
  ["shopAddress", ""],
])("invalid %s", async (field, value) => {
  const { body } = await register({ ...owner, [field]: value }).expect(400);
  expect(body.error.fields[field]).toBeTruthy();
});
test.each([owner, customer, admin])("login $role", async (data) => {
  const { body } = await login(data).expect(200);
  expect(body.user.role).toBe(data.role);
  expect(body.user).not.toHaveProperty("passwordHash");
  await api
    .get("/api/" + data.role.toLowerCase() + "/ping")
    .auth(body.token, { type: "bearer" })
    .expect(200);
});
test("wrong password and unknown phone", async () => {
  const failure = await login({ ...owner, password: "Incorrect1" }).expect(401);
  expect(
    (await login({ ...owner, phone: "9811000099" }).expect(401)).body,
  ).toEqual(failure.body);
});
test("me requires token", async () => {
  await api.get("/api/auth/me").expect(401);
  await api
    .get("/api/auth/me")
    .set("Authorization", "Bearer invalid")
    .expect(401);
});
test("customer cannot access admin", async () => {
  await api.get("/api/admin/ping").auth(token, { type: "bearer" }).expect(403);
});
test("suspended account loses access", async () => {
  await prisma.user.update({
    where: { phone: customer.phone },
    data: { status: "SUSPENDED" },
  });
  await login(customer).expect(403);
  await api.get("/api/auth/me").auth(token, { type: "bearer" }).expect(403);
});
test("login limit applies on eleventh request", async () => {
  for (let i = 0; i < 4; i++)
    await login({ phone: "x", password: "x" }).expect(400);
  await login(customer).expect(429);
});
