import type { RequestHandler } from "express";
import * as service from "../services/auth.service.js";
import * as schema from "../validators/auth.validator.js";
import { AppError } from "../utils/app-error.js";
export const register: RequestHandler = async (req, res) => {
  if (!["OWNER", "CUSTOMER"].includes(req.body?.role))
    throw new AppError(403, "FORBIDDEN", "Admin accounts cannot be registered");
  res
    .status(201)
    .json(await service.register(schema.registration.parse(req.body)));
};
export const login: RequestHandler = async (req, res) => {
  res.json(await service.login(schema.login.parse(req.body)));
};
export const me: RequestHandler = (req, res) => {
  res.json({ user: res.locals.user });
};
export const ping: RequestHandler = (req, res) => {
  res.json({ ok: true, role: res.locals.user.role });
};
