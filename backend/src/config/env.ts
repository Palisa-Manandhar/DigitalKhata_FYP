import "dotenv/config";
import { z } from "zod";
import { password } from "../validators/auth.validator.js";
export const env = z
  .object({
    PORT: z.coerce.number().int().min(1).max(65535).default(4000),
    DATABASE_URL: z.url(),
    JWT_SECRET: z.string().min(32),
    JWT_EXPIRES_IN: z
      .string()
      .regex(/^[1-9]\d*[smhd]$/)
      .default("7d"),
    ADMIN_NAME: z.string().trim().min(2).max(100),
    ADMIN_PHONE: z.string().regex(/^9[78]\d{8}$/),
    ADMIN_PASSWORD: password,
  })
  .parse(process.env);
