import { z } from "zod";
const phone = z
  .string()
  .trim()
  .regex(
    /^(?:9[78]\d{8}|0\d{8,9})$/,
    "Enter a Nepali mobile or landline number",
  );
const days = z.int().min(0).max(60);
export const supplier = z.strictObject({
  name: z.string().trim().min(2).max(80),
  contactPerson: z.string().trim().max(80).nullish(),
  phone,
  altPhone: phone.nullish(),
  address: z.string().trim().max(300).nullish(),
  panVatNumber: z
    .string()
    .trim()
    .regex(/^\d{9}$/)
    .nullish(),
  defaultLeadTimeDays: days.optional(),
  notes: z.string().trim().max(500).nullish(),
});
export const update = supplier
  .partial()
  .refine((x) => Object.keys(x).length > 0);
export const link = z.strictObject({
  leadTimeDays: days.nullish(),
  lastCostPaisa: z.int().min(0).max(2147483647).nullish(),
  isPreferred: z.boolean().optional(),
});
export const add = link.extend({ productId: z.uuid() });
export const query = z.strictObject({
  search: z.string().trim().max(100).optional(),
  status: z.enum(["ACTIVE", "INACTIVE", "ALL"]).default("ACTIVE"),
  page: z.coerce.number().int().min(1).max(40000000).default(1),
  pageSize: z.coerce.number().int().min(1).max(50).default(20),
});
export type Query = z.infer<typeof query>;
export type SupplierInput = z.infer<typeof supplier>;
export type Link = z.infer<typeof link>;
