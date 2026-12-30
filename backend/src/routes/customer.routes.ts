import { Router } from "express";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
import * as customer from "../controllers/customer.controller.js";
import { empty } from "../validators/customer.validator.js";

export const customerRoutes = Router();
customerRoutes.use(requireAuth, requireRole("OWNER"), (req, res, next) => {
  res.set("Cache-Control", "private, no-store");
  if (req.method !== "GET" || req.path !== "/") empty.parse(req.query);
  if (req.method === "GET") empty.parse(req.body ?? {});
  next();
});
customerRoutes.post("/", customer.create);
customerRoutes.get("/", customer.list);
customerRoutes.get("/:id", customer.detail);
customerRoutes.patch("/:id", customer.update);
customerRoutes.patch("/:id/archive", customer.status("ARCHIVE"));
customerRoutes.patch("/:id/restore", customer.status("RESTORE"));
