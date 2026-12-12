import { Router } from "express";
import { rateLimit } from "express-rate-limit";
import * as actions from "../controllers/auth.controller.js";
import { requireAuth, requireRole } from "../middleware/auth.middleware.js";
export const routes = Router();
routes.post("/auth/register", actions.register);
routes.post(
  "/auth/login",
  rateLimit({
    windowMs: 900000,
    limit: 10,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      error: {
        code: "RATE_LIMIT",
        message: "Too many attempts. Try again in 15 minutes.",
      },
    },
  }),
  actions.login,
);
routes.get("/auth/me", requireAuth, actions.me);
for (const role of ["OWNER", "CUSTOMER", "ADMIN"] as const)
  routes.get(
    "/" + role.toLowerCase() + "/ping",
    requireAuth,
    requireRole(role),
    actions.ping,
  );
