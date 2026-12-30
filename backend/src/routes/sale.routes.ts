import { performance } from "../services/performance.service.js";
import { Router } from "express";
import { z } from "zod";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
import * as sales from "../services/sale.service.js";
import * as v from "../validators/sale.validator.js";
export const saleRoutes = Router();
saleRoutes.use(requireAuth, requireRole("OWNER"), (req, res, next) => {
  if (req.method !== "GET" || req.path !== "/performance")
    z.strictObject({}).parse(req.query);
  next();
});
saleRoutes.get("/performance", async (req, res) => {
  res.json(await performance(res.locals.user.id, v.range.parse(req.query)));
});
saleRoutes.get("/", async (req, res) => {
  res.json(await sales.history(res.locals.user.id));
});
saleRoutes.post("/", async (req, res) => {
  res.status(201).json({
    sale: await sales.checkout(res.locals.user.id, v.checkout.parse(req.body)),
  });
});
saleRoutes.post("/:id/payments", async (req, res) => {
  res.json({
    sale: await sales.repay(
      res.locals.user.id,
      z.uuid().parse(req.params.id),
      v.repayment.parse(req.body),
    ),
  });
});
