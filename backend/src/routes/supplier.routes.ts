import { Router } from "express";
import { z } from "zod";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
import * as v from "../validators/supplier.validator.js";
import * as service from "../services/supplier.service.js";
const r = Router();
export { r as supplierRoutes };
const id = (value: unknown) => z.uuid().parse(value);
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
r.get("/:id", async (req, res) => {
  res.json({
    supplier: await service.detail(res.locals.user.id, id(req.params.id)),
  });
});
r.post("/", async (req, res) => {
  res
    .status(201)
    .json({
      supplier: await service.change(res.locals.user.id, {
        kind: "CREATE",
        data: v.supplier.parse(req.body),
      }),
    });
});
r.patch("/:id", async (req, res) => {
  res.json({
    supplier: await service.change(res.locals.user.id, {
      kind: "UPDATE",
      id: id(req.params.id),
      data: v.update.parse(req.body),
    }),
  });
});
for (const kind of ["DEACTIVATE", "REACTIVATE"] as const)
  r.patch("/:id/" + kind.toLowerCase(), async (req, res) => {
    res.json({
      supplier: await service.change(res.locals.user.id, {
        kind,
        id: id(req.params.id),
      }),
    });
  });
r.delete("/:id", async (req, res) => {
  await service.change(res.locals.user.id, {
    kind: "DELETE",
    id: id(req.params.id),
  });
  res.status(204).end();
});
r.post("/:id/products", async (req, res) => {
  const { productId, ...data } = v.add.parse(req.body);
  res
    .status(201)
    .json({
      link: await service.link(
        res.locals.user.id,
        id(req.params.id),
        productId,
        "LINK",
        data,
      ),
    });
});
r.patch("/:id/products/:productId", async (req, res) => {
  res.json({
    link: await service.link(
      res.locals.user.id,
      id(req.params.id),
      id(req.params.productId),
      "UPDATE",
      v.link.refine((x) => Object.keys(x).length > 0).parse(req.body),
    ),
  });
});
r.delete("/:id/products/:productId", async (req, res) => {
  await service.link(
    res.locals.user.id,
    id(req.params.id),
    id(req.params.productId),
    "UNLINK",
  );
  res.status(204).end();
});
