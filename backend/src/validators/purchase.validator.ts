import { z } from "zod";
import { PurchaseStatus } from "../generated/prisma/client.js";
const cost = z.int().min(0).max(2147483647);
const qty = z.number().min(0).max(999999999.999).multipleOf(0.001);
const bill = z.string().trim().max(80).nullish();
const item = z.strictObject({
  productId: z.uuid(),
  quantity: qty.positive(),
  unitCostPaisa: cost,
});
const fields = z.strictObject({
  supplierId: z.uuid(),
  items: z
    .array(item)
    .min(1)
    .refine(
      (rows) => new Set(rows.map((i) => i.productId)).size === rows.length,
      "Use each product once",
    ),
  supplierBillNo: bill,
  note: z.string().trim().max(500).nullish(),
});
export const create = fields.extend({ markAsOrdered: z.boolean().optional() });
export const edit = fields.partial().refine((v) => Object.keys(v).length > 0);
export const receive = z.strictObject({
  items: z
    .array(
      z.strictObject({
        itemId: z.uuid(),
        receivedQuantity: qty,
        unitCostPaisa: cost.optional(),
      }),
    )
    .min(1),
  supplierBillNo: bill,
  receivedAt: z.iso
    .datetime({ offset: true })
    .transform((s) => new Date(s))
    .refine((d) => d.getTime() <= Date.now(), "Cannot receive in the future")
    .optional(),
});
export const selection = z.strictObject({
  productIds: z.array(z.uuid()).min(1),
});
const date = z.union([z.iso.date(), z.iso.datetime({ offset: true })]);
export const query = z.strictObject({
  status: z.enum(PurchaseStatus).optional(),
  supplierId: z.uuid().optional(),
  dateField: z.enum(["createdAt", "receivedAt"]).default("createdAt"),
  from: date.optional(),
  to: date.optional(),
  page: z.coerce.number().int().min(1).max(40000000).default(1),
  pageSize: z.coerce.number().int().min(1).max(50).default(20),
});
export type Create = z.infer<typeof create>;
export type Edit = z.infer<typeof edit>;
export type Receive = z.infer<typeof receive>;
export type Query = z.infer<typeof query>;
