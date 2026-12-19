import { Router } from "express";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
import * as shop from "../controllers/shop.controller.js";
import { noInput } from "../validators/shop.validator.js";
export const shopRoutes = Router();
shopRoutes.use(requireAuth, requireRole("OWNER"), (req, res, next) => {
  noInput.parse(req.query);
  if (
    ["GET", "DELETE"].includes(req.method) ||
    /^\/categories\/defaults\/?$/i.test(req.path)
  )
    noInput.parse(req.body ?? {});
  next();
});
shopRoutes.get("/store/profile", shop.getProfile);
shopRoutes.put("/store/profile", shop.save(false));
shopRoutes.post("/store/profile/complete", shop.save(true));
shopRoutes.get("/categories", shop.list);
shopRoutes.post("/categories", shop.create);
shopRoutes.post("/categories/defaults", shop.defaults);
shopRoutes.patch("/categories/:id", shop.rename);
shopRoutes.delete("/categories/:id", shop.remove);
