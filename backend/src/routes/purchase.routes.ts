import { lowFilters } from "../validators/product.validator.js";
import { Router } from "express";
import { z } from "zod";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
import * as service from "../services/purchase.service.js";
import * as inventory from "../services/inventory.service.js";
import * as v from "../validators/purchase.validator.js";
export const purchaseRoutes = Router(),
  inventoryRoutes = Router();
for (const r of [purchaseRoutes, inventoryRoutes])
  r.use(requireAuth, requireRole("OWNER"), (req, res, next) => {
    if (
      req.method !== "GET" ||
      req.path !== (r === inventoryRoutes ? "/low-stock" : "/")
    )
      z.strictObject({}).parse(req.query);
    if (
      ["GET", "DELETE"].includes(req.method) ||
      /\/(order|cancel)\/?$/i.test(req.path)
    )
      z.strictObject({}).parse(req.body ?? {});
    next();
  });
inventoryRoutes.get("/summary", async (req, res) => {
  res.json(await inventory.summary(res.locals.user.id));
});
inventoryRoutes.get("/low-stock", async (req, res) => {
  res.json(
    await inventory.lowStock(res.locals.user.id, lowFilters.parse(req.query)),
  );
});
const r = purchaseRoutes;
r.get("/", async (req, res) => {
  res.json(await service.list(res.locals.user.id, v.query.parse(req.query)));
});
r.get("/:id", async (req, res) => {
  res.json({
    purchase: await service.detail(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
    ),
  });
});
r.post("/", async (req, res) => {
  res.status(201).json({
    purchase: await service.create(
      res.locals.user.id,
      v.create.parse(req.body),
    ),
  });
});
r.post("/from-low-stock", async (req, res) => {
  res
    .status(201)
    .json(
      await service.fromLow(
        res.locals.user.id,
        v.selection.parse(req.body).productIds,
      ),
    );
});
r.patch("/:id", async (req, res) => {
  res.json({
    purchase: await service.change(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
      "UPDATE",
      v.edit.parse(req.body),
    ),
  });
});
for (const action of ["ORDER", "CANCEL"] as const)
  r.post("/:id/" + action.toLowerCase(), async (req, res) => {
    res.json({
      purchase: await service.change(
        res.locals.user.id,
        z.uuid().parse(req.params.id),
        action,
      ),
    });
  });
r.post("/:id/receive", async (req, res) => {
  res.json({
    purchase: await service.receive(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
      v.receive.parse(req.body),
    ),
  });
});
r.delete("/:id", async (req, res) => {
  await service.change(
    res.locals.user.id,
    z.uuid().parse(req.params.id),
    "DELETE",
  );
  res.status(204).end();
});
