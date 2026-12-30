import { z } from "zod";

const compact = (value: string) => value.trim().replace(/\s+/g, " ");

// Accept numbers typed on either English or Nepali keyboards.
export function phoneDigits(value: string) {
  return value
    .replace(/[०-९]/g, (d) => String(d.charCodeAt(0) - 0x966))
    .replace(/[\s-]/g, "");
}

const fullName = z
  .string("Enter a full name")
  .transform(compact)
  .pipe(
    z
      .string()
      .min(2, "Enter at least two letters")
      .max(100, "Use at most 100 characters")
      .refine(
        (v) =>
          /^\p{L}[\p{L}\p{M} .’'\-\u200c\u200d]*$/u.test(v) &&
          /\p{L}.*\p{L}/u.test(v),
        "Use a name with at least two letters and no digits",
      ),
  );
const phone = z
  .string("Enter a mobile number")
  .trim()
  .max(30)
  .transform(phoneDigits)
  .refine(
    (value) => /^(?:\+?977)?9[78]\d{8}$/.test(value),
    "Enter a 10-digit mobile starting with 97 or 98, with or without +977",
  )
  .transform(value=>value.length===13 ? "+"+value : value);

const optionalText = (limit: number) =>
  z
    .string()
    .trim()
    .max(limit, "Use at most " + limit + " characters")
    .regex(/^[^\u0000]*$/, "Remove invalid characters")
    .transform((v) => v || null)
    .nullish();

export const create = z.strictObject({
  fullName,
  phone,
  address: optionalText(300),
  email: z
    .string()
    .trim()
    .toLowerCase()
    .max(254)
    .transform((v) => v || null)
    .pipe(z.email("Enter a valid email address").nullable())
    .nullish(),
  notes: optionalText(500),
});
export const edit = create
  .partial()
  .refine((data) => Object.keys(data).length > 0, "Enter customer details");
export const query = z.strictObject({
  search: z.string().max(100).transform(compact).default(""),
  status: z.enum(["ACTIVE", "ARCHIVED", "ALL"]).default("ACTIVE"),
  page: z.coerce.number().int().min(1).max(40000000).default(1),
  pageSize: z.coerce.number().int().min(1).max(50).default(20),
});
export const params = z.strictObject({ id: z.uuid() });
export const empty = z.strictObject({});
export type Create = z.infer<typeof create>;
export type Edit = z.infer<typeof edit>;
export type Query = z.infer<typeof query>;
