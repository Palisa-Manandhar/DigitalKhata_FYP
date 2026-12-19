import { z } from "zod";
import { ProductUnit } from "../generated/prisma/client.js";
const quantity = z.number().min(0).max(999999999.999).multipleOf(0.001);
const fields = z.strictObject({
  name: z.string().trim().min(2).max(80),
  unit: z.enum(ProductUnit),
  categoryId: z.uuid().nullish(),
  sellingPricePaisa: z.int().positive().max(100000000),
  costPricePaisa: z.int().min(0).max(2147483647).nullish(),
  sku: z.string().trim().min(1).max(80).nullish(),
  lowStockLevel: quantity.optional(),
});
export const create = fields.extend({ openingStock: quantity.default(0) });
export const edit = fields.partial().refine((x) => Object.keys(x).length > 0);
export const adjustment = z
  .strictObject({
    type: z.enum(["ADD", "REMOVE"]),
    quantity: quantity.positive(),
    reason: z.enum([
      "ADJUSTMENT_ADD",
      "ADJUSTMENT_REMOVE",
      "OTHER",
      "DAMAGED",
      "EXPIRED",
      "COUNT_CORRECTION",
    ]),
    note: z.string().trim().max(500).nullish(),
  })
  .refine(
    (x) =>
      !x.reason.startsWith("ADJUSTMENT_") ||
      x.reason === "ADJUSTMENT_" + x.type,
  );
export const query = z.strictObject({
  search: z.string().trim().max(100).optional(),
  categoryId: z.uuid().optional(),
  stockStatus: z.enum(["IN_STOCK", "LOW", "OUT"]).optional(),
  status: z.enum(["ACTIVE", "INACTIVE", "ALL"]).default("ACTIVE"),
  sort: z.enum(["NAME", "STOCK_LOW_FIRST", "NEWEST", "PRICE"]).default("NAME"),
  page: z.coerce.number().int().min(1).max(40000000).default(1),
  pageSize: z.coerce.number().int().min(1).max(50).default(20),
});
export type Create = z.infer<typeof create>;
export type Edit = z.infer<typeof edit>;
export type Adjustment = z.infer<typeof adjustment>;
export type Query = z.infer<typeof query>;
