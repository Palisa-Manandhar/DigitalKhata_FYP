import { forProduct } from "../services/supplier.service.js";
import { Router } from "express";
import { z } from "zod";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
import * as v from "../validators/product.validator.js";
import * as service from "../services/product.service.js";
const r = Router();
export { r as productRoutes };
r.use(requireAuth, requireRole("OWNER"), (req, res, next) => {
  if (req.method !== "GET" || req.path !== "/")
    z.strictObject({}).parse(req.query);
  if (
    ["GET", "DELETE"].includes(req.method) ||
    /\/(deactivate|reactivate)\/?$/i.test(req.path)
  )
    z.strictObject({}).parse(req.body ?? {});
  next();
});
r.get("/", async (req, res) => {
  res.json(await service.list(res.locals.user.id, v.query.parse(req.query)));
});
r.get("/summary", async (req, res) => {
  res.json(await service.summary(res.locals.user.id));
});
r.get("/:id", async (req, res) => {
  res.json({
    product: await service.detail(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
    ),
  });
});
r.post("/", async (req, res) => {
  res.status(201).json({
    product: await service.create(res.locals.user.id, v.create.parse(req.body)),
  });
});
r.patch("/:id", async (req, res) => {
  res.json({
    product: await service.change(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
      { kind: "UPDATE", data: v.edit.parse(req.body) },
    ),
  });
});
r.post("/:id/stock-adjustments", async (req, res) => {
  res.json({
    product: await service.change(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
      { kind: "ADJUST", data: v.adjustment.parse(req.body) },
    ),
  });
});
for (const kind of ["DEACTIVATE", "REACTIVATE"] as const)
  r.patch("/:id/" + kind.toLowerCase(), async (req, res) => {
    res.json({
      product: await service.change(
        res.locals.user.id,
        z.uuid().parse(req.params.id),
        { kind },
      ),
    });
  });
r.delete("/:id", async (req, res) => {
  await service.change(res.locals.user.id, z.uuid().parse(req.params.id), {
    kind: "DELETE",
  });
  res.status(204).end();
});
r.get("/:id/suppliers", async (req, res) => {
  res.json({
    suppliers: await forProduct(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
    ),
  });
});
