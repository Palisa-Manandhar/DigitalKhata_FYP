import { Router } from "express";
import { z } from "zod";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
import * as v from "../validators/brand.validator.js";
import * as service from "../services/brand.service.js";

export const brandRoutes = Router();
brandRoutes.use(requireAuth, requireRole("OWNER"), (req, res, next) => {
  if (req.method !== "GET" || req.path !== "/")
    z.strictObject({}).parse(req.query);
  if (req.method === "GET" || /\/(activate|deactivate)\/?$/i.test(req.path))
    z.strictObject({}).parse(req.body ?? {});
  next();
});
brandRoutes.get("/", async (req, res) => {
  res.json(await service.list(res.locals.user.id, v.query.parse(req.query)));
});
brandRoutes.get("/:id", async (req, res) => {
  res.json({
    brand: await service.detail(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
    ),
  });
});
brandRoutes.post("/", async (req, res) => {
  const brand = await service.change(res.locals.user.id, {
    kind: "CREATE",
    ...v.brand.parse(req.body),
  });
  res.status(201).json({ brand });
});
brandRoutes.patch("/:id", async (req, res) => {
  const brand = await service.change(res.locals.user.id, {
    kind: "UPDATE",
    id: z.uuid().parse(req.params.id),
    ...v.brand.parse(req.body),
  });
  res.json({ brand });
});
for (const kind of ["ACTIVATE", "DEACTIVATE"] as const) {
  brandRoutes.patch("/:id/" + kind.toLowerCase(), async (req, res) => {
    const brand = await service.change(res.locals.user.id, {
      kind,
      id: z.uuid().parse(req.params.id),
    });
    res.json({ brand });
  });
}
