import { z } from "zod";
const phone = z
  .string()
  .trim()
  .transform((s) => s.replace(/^\+977\s*/, ""))
  .pipe(
    z.string().regex(/^9[78]\d{8}$/, "Enter 10 digits starting with 97 or 98"),
  );
export const password = z
  .string()
  .min(8)
  .max(64)
  .regex(/[a-zA-Z]/, "Include a letter")
  .regex(/[0-9]/, "Include a number");
export const login = z.object({ phone, password });
const common = login.extend({
  fullName: z.string().trim().min(2).max(100),
  email: z.string().trim().toLowerCase().pipe(z.email()).optional(),
});
export const registration = z.discriminatedUnion("role", [
  common.extend({ role: z.literal("CUSTOMER") }),
  common.extend({
    role: z.literal("OWNER"),
    shopName: z.string().trim().min(2).max(100),
    shopAddress: z.string().trim().min(2).max(200),
    shopPhone: phone.optional(),
  }),
]);
export type Registration = z.infer<typeof registration>;
export type Login = z.infer<typeof login>;
