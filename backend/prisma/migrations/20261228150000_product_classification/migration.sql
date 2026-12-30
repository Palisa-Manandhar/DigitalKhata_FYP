BEGIN;
-- Keep nullable IDs on legacy products. Validate the stronger FK before retiring the original.
CREATE UNIQUE INDEX "Category_storeId_id_key" ON "Category" ("storeId", id);
CREATE INDEX "Product_storeId_categoryId_brandId_idx" ON "Product" ("storeId", "categoryId", "brandId");
ALTER TABLE "Product" ADD CONSTRAINT "Product_storeId_categoryId_fkey"
  FOREIGN KEY ("storeId", "categoryId") REFERENCES "Category" ("storeId", id)
  ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE "Product" DROP CONSTRAINT "Product_categoryId_fkey";
COMMIT;
