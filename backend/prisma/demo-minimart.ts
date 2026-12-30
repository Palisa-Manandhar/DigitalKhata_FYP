/** Local-only. Run from backend: node --import tsx prisma/demo-minimart.ts <confirmed store UUID>
 * A DemoMiniMartV1 audit entry holds the IDs of new records. Never overwrite a
 * completed demo or guess at ownership of a partially completed batch.
 */
import assert from "node:assert/strict";
import { env } from "../src/config/env.js";
import { prisma as db } from "../src/lib/prisma.js";
import * as shop from "../src/services/shop.service.js";
import * as brand from "../src/services/brand.service.js";
import * as products from "../src/services/product.service.js";
import * as suppliers from "../src/services/supplier.service.js";
import * as purchases from "../src/services/purchase.service.js";
import * as validator from "../src/validators/product.validator.js";
import { supplier } from "../src/validators/supplier.validator.js";
import { create as orderInput } from "../src/validators/purchase.validator.js";
import { dayMs } from "../src/services/leadTime.js";

const categories =
  "Noodles|Biscuits|Rice|Snacks|Beverages|Dairy Products|Cooking Oil|Chocolates|Personal Care|Spices|Pulses|Household Essentials".split(
    "|",
  );
const brands =
  "Wai Wai|Current|Mayos|Britannia|McVitie's|Parle|Coca-Cola|Pepsi|Frooti|Dabur|Cadbury|Haldiram's|India Gate|Dhara|Nestlé".split(
    "|",
  );
const vendors: [string, string, number][] = [
  ["Himal Annapurna Traders", "Kalimati, Kathmandu", 2],
  ["Bagmati Snacks Supply", "Balkumari, Lalitpur", 1],
  ["Sajha Beverage Depot", "Koteshwor, Kathmandu", 2],
  ["Seti Fresh Dairy", "Dhapasi, Kathmandu", 1],
  ["Gandaki Grocery Wholesale", "Suryabinayak, Bhaktapur", 3],
  ["Lumbini Home Supplies", "Kalanki, Kathmandu", 4],
];
// Category, brand (zero = loose/local), supplier, product, pack, selling unit,
// wholesale and retail NPR, opening quantity and reorder alert.
const rows: [
  number,
  number,
  number,
  string,
  string,
  string,
  number,
  number,
  number,
  number,
][] = [
  [1, 1, 2, "Chicken Noodles", "75g", "PACKET", 20, 25, 72, 15],
  [1, 2, 2, "Hot & Spicy Noodles", "100g", "PACKET", 42, 50, 5, 12],
  [1, 3, 2, "Chicken Noodles", "75g", "PACKET", 18, 25, 0, 10],
  [1, 1, 2, "Veg Masala Noodles", "75g", "PACKET", 19, 25, 42, 10],
  [2, 4, 2, "Good Day Cashew", "100g", "PACKET", 42, 50, 36, 8],
  [2, 5, 2, "Digestive Biscuits", "250g", "PACKET", 165, 195, 15, 5],
  [2, 6, 2, "Parle-G Glucose", "100g", "PACKET", 16, 20, 45, 12],
  [2, 4, 2, "Marie Gold", "120g", "PACKET", 32, 40, 4, 8],
  [3, 13, 1, "Basmati Classic", "5kg", "SACK", 1240, 1390, 9, 3],
  [3, 13, 1, "Basmati Everyday", "1kg", "PACKET", 198, 225, 16, 5],
  [3, 0, 1, "Mansuli Rice", "", "KG", 73, 85, 48.5, 12],
  [3, 0, 1, "Jeera Masino Rice", "25kg", "SACK", 2120, 2350, 2, 4],
  [4, 12, 2, "Aloo Bhujia", "200g", "PACKET", 95, 120, 29, 7],
  [4, 12, 2, "Khatta Meetha", "200g", "PACKET", 99, 120, 19, 6],
  [4, 0, 2, "Masala Potato Chips", "60g", "PACKET", 38, 50, 0, 10],
  [4, 0, 2, "Roasted Peanuts", "100g", "PACKET", 52, 65, 20, 6],
  [5, 7, 3, "Original Cola", "500ml", "BOTTLE", 52, 65, 38, 12],
  [5, 8, 3, "Cola", "1.5L", "BOTTLE", 135, 160, 4, 6],
  [5, 9, 3, "Mango Drink", "200ml", "BOX", 21, 25, 54, 12],
  [5, 10, 3, "Real Mixed Fruit Juice", "1L", "BOX", 238, 275, 11, 4],
  [5, 0, 3, "Mineral Water", "1L", "BOTTLE", 12, 20, 60, 15],
  [6, 0, 4, "Pasteurised Milk", "500ml", "PACKET", 46, 50, 21, 8],
  [6, 0, 4, "Plain Curd", "500g", "PIECE", 82, 95, 7, 3],
  [6, 0, 4, "Salted Butter", "100g", "PACKET", 108, 125, 0, 4],
  [6, 15, 4, "EveryDay Dairy Whitener", "400g", "PACKET", 448, 495, 12, 4],
  [7, 14, 5, "Mustard Oil", "1L", "BOTTLE", 285, 320, 16, 5],
  [7, 14, 5, "Sunflower Oil", "1L", "BOTTLE", 228, 255, 3, 6],
  [7, 0, 5, "Soybean Oil", "1L", "PACKET", 207, 230, 22, 6],
  [8, 11, 2, "Dairy Milk", "24g", "PIECE", 41, 50, 37, 10],
  [8, 15, 2, "KitKat", "18g", "PIECE", 32, 40, 18, 7],
  [8, 11, 2, "Five Star", "40g", "PIECE", 46, 55, 0, 8],
  [9, 10, 6, "Red Toothpaste", "100g", "PIECE", 88, 105, 24, 6],
  [9, 10, 6, "Amla Hair Oil", "180ml", "BOTTLE", 165, 195, 10, 4],
  [9, 0, 6, "Neem Bath Soap", "75g", "PIECE", 35, 45, 25, 8],
  [10, 0, 5, "Turmeric Powder", "100g", "PACKET", 53, 65, 19, 6],
  [10, 0, 5, "Cumin Seeds", "", "KG", 840, 990, 1.25, 2],
  [10, 0, 5, "Garam Masala", "50g", "PACKET", 72, 90, 22, 6],
  [10, 0, 5, "Timur", "", "GRAM", 2, 3, 450, 100],
  [11, 0, 1, "Masoor Dal", "", "KG", 143, 165, 19.75, 6],
  [11, 0, 1, "Chana Dal", "", "KG", 132, 155, 24, 6],
  [11, 0, 1, "Black Gram Dal", "", "KG", 202, 235, 3.5, 5],
  [11, 0, 1, "Chickpeas", "", "KG", 153, 180, 16, 4],
  [12, 0, 6, "Dishwashing Liquid", "500ml", "BOTTLE", 125, 155, 21, 5],
  [12, 0, 6, "Laundry Powder", "1kg", "PACKET", 184, 215, 18, 5],
  [12, 0, 6, "Kitchen Tissue", "2pc", "PACKET", 110, 140, 15, 4],
];
function pack(text: string) {
  if (!text) return {};
  const [, n, u] = text.match(/^([\d.]+)(kg|g|ml|L|pc)$/)!;
  return {
    packSize: Number(n),
    packUnit: (
      { kg: "KG", g: "GRAM", ml: "ML", L: "LITRE", pc: "PIECE" } as Record<
        string,
        string
      >
    )[u],
  };
}
async function main() {
  const storeId = process.argv[2];
  const url = new URL(env.DATABASE_URL);
  assert(
    ["localhost", "127.0.0.1", "[::1]"].includes(url.hostname) &&
      url.pathname === "/digital_khata" &&
      !url.search &&
      ["", "development"].includes(process.env.NODE_ENV ?? ""),
  );
  const [check] = await db.$queryRaw<
    { ok: boolean }[]
  >`SELECT current_database()='digital_khata' AND current_schema()='public' AND inet_server_addr() IN (inet '::1',inet '127.0.0.1') AND inet_server_port()=5432 AS ok`;
  assert(check.ok && storeId, "Local development and explicit store required");
  const store = await db.store.findUniqueOrThrow({
    where: { id: storeId },
    include: {
      owner: { select: { role: true, status: true } },
      categories: true,
      _count: true,
    },
  });
  assert(
    store.name === "Palisa Chhen" &&
      store.owner.role === "OWNER" &&
      store.owner.status === "ACTIVE",
    "Wrong store",
  );
  const owner = store.ownerId,
    entityType = "DemoMiniMartV1";
  const prior = await db.auditLog.findFirst({ where: { storeId, entityType } });
  if (prior) {
    assert(
      prior.action === "COMPLETE",
      "Interrupted batch: inspect manifest before continuing",
    );
    console.log("Already populated. No writes.");
    return;
  }
  // This shop originally has only categories. Refuse to adopt existing business rows.
  assert(
    !store._count.products &&
      !store._count.purchases &&
      !store._count.brands &&
      !store._count.suppliers,
    "Unexpected prior business data",
  );
  const manifest: Record<string, string[]> = {
    categories: [],
    brands: [],
    suppliers: [],
    products: [],
    links: [],
    purchases: [],
    items: [],
    movements: [],
    audits: [],
  };
  // A unique, store-specific marker prevents parallel runs.
  const marker = await db.auditLog.create({
    data: {
      id: storeId,
      storeId,
      actorId: owner,
      entityType,
      entityId: storeId,
      action: "START",
      details: manifest,
    },
  });
  const checkpoint = async (action = "START") =>
    db.auditLog.update({
      where: { id: marker.id },
      data: { details: manifest, action },
    });
  const ago = (days: number) =>
    new Date(marker.createdAt.getTime() - days * dayMs);
  try {
    const cats: string[] = [];
    for (const name of categories) {
      const old = store.categories.find(
        (c) => c.normalizedName === name.toLowerCase(),
      );
      if (old) {
        cats.push(old.id);
        continue;
      }
      const c = await shop.change(owner, { action: "CREATE", name });
      assert(c);
      cats.push(c.id);
      manifest.categories.push(c.id);
    }
    for (const name of brands)
      manifest.brands.push(
        (await brand.change(owner, { kind: "CREATE", name })).id,
      );
    for (const [i, [name, address, defaultLeadTimeDays]] of vendors.entries()) {
      const s = await suppliers.change(owner, {
        kind: "CREATE",
        data: supplier.parse({
          name,
          address,
          defaultLeadTimeDays,
          phone: "980000070" + i,
          notes: "Fictional demo contact. Do not call.",
        }),
      });
      assert(s);
      manifest.suppliers.push(s.id);
    }
    await checkpoint();
    for (const [
      i,
      [cat, b, v, name, size, unit, buy, sell, openingStock, lowStockLevel],
    ] of rows.entries()) {
      const input = validator.create.parse({
        name,
        categoryId: cats[cat - 1],
        brandId: b ? manifest.brands[b - 1] : null,
        ...pack(size),
        unit,
        sku: "DK-MART-" + String(i + 1).padStart(3, "0"),
        costPricePaisa: buy * 100,
        sellingPricePaisa: sell * 100,
        openingStock,
        lowStockLevel,
      });
      const p = await products.create(owner, input);
      manifest.products.push(p.id);
      await db.product.update({
        where: { storeId, id: p.id },
        data: { createdAt: ago(32) },
      });
      await db.stockMovement.updateMany({
        where: { storeId, productId: p.id, reason: "OPENING" },
        data: { createdAt: ago(32) },
      });
      for (const index of i % 7 === 0 ? [v - 1, v % 6] : [v - 1]) {
        const l = await suppliers.link(
          owner,
          manifest.suppliers[index],
          p.id,
          "LINK",
          {
            lastCostPaisa: buy * 100 + (index === v - 1 ? 0 : 100),
            isPreferred: index === v - 1 && ![2, 14, 37, 44].includes(i),
            leadTimeDays: i % 5 === 0 ? 3 : null,
          },
        );
        manifest.links.push(l.id);
      }
    }
    await checkpoint();
    // Product indices are zero based. Each order only contains items from one vendor.
    const orders: [number, string, number[]][] = [
      [27, "RECEIVED", [8, 9, 10]],
      [24, "RECEIVED", [0, 3, 4]],
      [21, "RECEIVED", [16, 18, 20]],
      [18, "RECEIVED", [25, 27]],
      [15, "CANCELLED", [31, 32]],
      [12, "RECEIVED", [21, 22]],
      [9, "RECEIVED", [42, 43]],
      [6, "RECEIVED", [38, 39]],
      [3, "DRAFT", [28, 29]],
      [2, "ORDERED", [26, 34]],
      [1, "ORDERED", [11, 40]],
      [0, "DRAFT", [1, 7]],
      [0, "DRAFT", [17, 19]],
    ];
    for (const [index, [age, status, indices]] of orders.entries()) {
      const vendor = rows[indices[0]][2];
      assert(indices.every((i) => rows[i][2] === vendor));
      const input = orderInput.parse({
        supplierId: manifest.suppliers[vendor - 1],
        note: "Demo delivery " + (index + 1),
        markAsOrdered: status !== "DRAFT",
        items: indices.map((i) => ({
          productId: manifest.products[i],
          unitCostPaisa: rows[i][6] * 100,
          quantity: rows[i][5] === "SACK" ? 3 : rows[i][5] === "KG" ? 5 : 6,
        })),
      });
      const p = await purchases.create(owner, input);
      manifest.purchases.push(p.id);
      manifest.items.push(...p.items.map((item) => item.id));
      const date = ago(age);
      await db.purchase.update({
        where: { id: p.id, storeId },
        data: {
          createdAt: date,
          orderedAt: p.orderedAt ? date : null,
          expectedAt: p.expectedAt
            ? new Date(
                date.getTime() +
                  p.expectedAt.getTime() -
                  p.orderedAt!.getTime(),
              )
            : null,
        },
      });
      if (status === "RECEIVED") {
        const receivedAt = ago(age - ((index % 3) + 1));
        await purchases.receive(owner, p.id, {
          receivedAt,
          supplierBillNo: "DM-" + (1001 + index),
          items: p.items.map((item) => ({
            itemId: item.id,
            receivedQuantity: item.orderedQuantity,
          })),
        });
        await db.stockMovement.updateMany({
          where: { storeId, purchaseId: p.id },
          data: { createdAt: receivedAt },
        });
      } else if (status === "CANCELLED")
        await purchases.change(owner, p.id, "CANCEL");
    }
    for (const [i, type, quantity, reason, note] of [
      [0, "ADD", 3, "OTHER", "Extra packets in carton"],
      [4, "REMOVE", 2, "DAMAGED", "Crushed packets"],
      [21, "REMOVE", 1, "EXPIRED", "Past use-by date"],
      [10, "REMOVE", 0.5, "COUNT_CORRECTION", "Reweighed loose rice"],
      [42, "REMOVE", 1, "OTHER", "Leaking bottle"],
    ] as const) {
      await products.change(owner, manifest.products[i], {
        kind: "ADJUST",
        data: { type, quantity, reason, note },
      });
    }
    const ids = Object.values(manifest).flat();
    manifest.movements = (
      await db.stockMovement.findMany({
        where: { storeId, productId: { in: manifest.products } },
        select: { id: true },
      })
    ).map((m) => m.id);
    manifest.audits = (
      await db.auditLog.findMany({
        where: { storeId, entityId: { in: ids } },
        select: { id: true },
      })
    ).map((a) => a.id);
    await checkpoint("COMPLETE");
    console.log(
      Object.fromEntries(
        Object.entries(manifest).map(([k, v]) => [k, v.length]),
      ),
    );
  } catch (e) {
    await checkpoint("INCOMPLETE");
    throw e;
  }
}
main()
  .catch((e) => {
    console.error(
      "Stopped",
      e.name,
      e.code,
      e.issues?.map((i: { path: string[] }) => i.path),
      e.stack?.split("\n").find((s: string) => s.includes("demo-minimart.ts:")),
    );
    process.exitCode = 1;
  })
  .finally(() => db.$disconnect());
