import { z } from "zod";
const requestId = z.string().regex(/^[a-f0-9]{32}$/);
const method = z.enum(["CASH", "DIGITAL"]);
const money = z.int().positive();
export const repayment = z.strictObject({
  requestId,
  method,
  amountPaisa: money,
});
export const checkout = z.strictObject({
  requestId,
  customerId: z.uuid().optional(),
  dueDate: z.iso.date().optional(),
  method,
  tenderedPaisa: z.int().nonnegative(),
  items: z
    .array(
      z.strictObject({
        productId: z.uuid(),
        quantity: z
          .number()
          .positive()
          .max(999999999.999)
          .refine((n) => /^\d+(\.\d{1,3})?$/.test(String(n))),
        pricePaisa: money.max(2147483647),
      }),
    )
    .min(1)
    .max(100),
});
export const range = z
  .strictObject({ from: z.iso.date().optional(), to: z.iso.date().optional() })
  .refine((q) => !q.from || !q.to || q.from <= q.to, {
    message: "Choose an end date on or after the start date",
  });
export type Range = z.infer<typeof range>;
export type Checkout = z.infer<typeof checkout>;
export type Repayment = z.infer<typeof repayment>;
