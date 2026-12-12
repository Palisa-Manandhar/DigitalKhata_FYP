import type { RequestHandler } from "express";
import type { Role } from "../generated/prisma/client.js";
import { verify } from "../utils/jwt.js";
import { AppError } from "../utils/app-error.js";
import {
  currentUser,
  unauthorized,
  type User,
} from "../services/auth.service.js";
declare global {
  namespace Express {
    interface Locals {
      user: User;
    }
  }
}
export const requireAuth: RequestHandler = async (req, res, next) => {
  const token = req.headers.authorization?.match(/^Bearer (\S+)$/i)?.[1];
  if (!token) throw unauthorized();
  let claims;
  try {
    claims = verify(token);
  } catch {
    throw unauthorized();
  }
  const user = await currentUser(claims.userId);
  if (user.role !== claims.role) throw unauthorized();
  res.locals.user = user;
  next();
};
export const requireRole =
  (...roles: Role[]): RequestHandler =>
  (req, res, next) => {
    if (!roles.includes(res.locals.user.role))
      throw new AppError(403, "FORBIDDEN", "Access denied");
    next();
  };
