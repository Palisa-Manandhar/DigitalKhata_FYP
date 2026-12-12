import jwt from "jsonwebtoken";
import { z } from "zod";
import { env } from "../config/env.js";
import type { Role } from "../generated/prisma/client.js";
export const sign = (user: { id: string; role: Role }) =>
  jwt.sign({ userId: user.id, role: user.role }, env.JWT_SECRET, {
    algorithm: "HS256",
    expiresIn: env.JWT_EXPIRES_IN as jwt.SignOptions["expiresIn"],
  });
export const verify = (token: string) =>
  z
    .object({
      userId: z.uuid(),
      role: z.enum(["OWNER", "CUSTOMER", "ADMIN"]),
      exp: z.number(),
    })
    .parse(jwt.verify(token, env.JWT_SECRET, { algorithms: ["HS256"] }));
