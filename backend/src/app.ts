import { saleRoutes } from "./routes/sale.routes.js";
import { purchaseRoutes, inventoryRoutes } from "./routes/purchase.routes.js";
import { supplierRoutes } from "./routes/supplier.routes.js";
import { customerRoutes } from "./routes/customer.routes.js";
import { brandRoutes } from "./routes/brand.routes.js";
import { productRoutes } from "./routes/product.routes.js";
import express from "express";
import cors from "cors";
import { routes } from "./routes/auth.routes.js";
import { shopRoutes } from "./routes/shop.routes.js";
import { handleError } from "./middleware/error.middleware.js";
export const app = express();
app.disable("x-powered-by");
app.use(cors(), express.json({ limit: "16kb" }));
app.get("/api/health", (req, res) => {
  res.json({ status: "ok" });
});
app.use("/api", routes);
app.use("/api/suppliers", supplierRoutes);
app.use("/api/purchases", purchaseRoutes);
app.use("/api/inventory", inventoryRoutes);
app.use("/api/sales", saleRoutes);
app.use("/api/products", productRoutes);
app.use("/api/brands", brandRoutes);
app.use("/api/customers", customerRoutes);
app.use(/^\/api(?=\/(?:store|categories)(?:\/|$))/, shopRoutes);
app.use((req, res) => {
  res
    .status(404)
    .json({ error: { code: "NOT_FOUND", message: "Route not found" } });
});
app.use(handleError);
