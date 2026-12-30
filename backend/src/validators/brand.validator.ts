import { z } from "zod";
export const brand = z.strictObject({
  name: z
    .string()
    .trim()
    .min(2)
    .max(40)
    .transform((value) => value.replace(/\s+/g, " "))
    .pipe(z.string().min(2)),
});
export const query = z.strictObject({
  categoryId: z.uuid().optional(),
  search: z.string().trim().max(100).optional(),
  status: z.enum(["ACTIVE", "INACTIVE", "ALL"]).default("ACTIVE"),
  page: z.coerce.number().int().min(1).max(40000000).default(1),
  pageSize: z.coerce.number().int().min(1).max(50).default(20),
});
export type Query = z.infer<typeof query>;
