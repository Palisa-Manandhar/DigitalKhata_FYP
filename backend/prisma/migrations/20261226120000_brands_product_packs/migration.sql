BEGIN;
LOCK TABLE "Product" IN SHARE ROW EXCLUSIVE MODE;
-- Old rows have no brand, variant or pack. Stop before replacing their key.
DO $$
DECLARE conflicts uuid[];
BEGIN
  SELECT array_agg(id) INTO conflicts FROM "Product"
  GROUP BY "storeId", lower(btrim(regexp_replace(name, '[[:space:]]+', ' ', 'g'))), unit
  HAVING count(*) > 1 LIMIT 1;
  IF conflicts IS NOT NULL THEN
    RAISE EXCEPTION 'Duplicate product IDs %. Review before migration.', conflicts;
  END IF;
END $$;

CREATE TABLE "Brand" (
  id uuid PRIMARY KEY,
  "storeId" uuid NOT NULL REFERENCES "Store"(id) ON UPDATE CASCADE ON DELETE RESTRICT,
  name text NOT NULL,
  "nameNormalised" text NOT NULL,
  "isActive" boolean NOT NULL DEFAULT true,
  "createdAt" timestamp(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" timestamp(3) NOT NULL,
  UNIQUE ("storeId", "nameNormalised"),
  UNIQUE ("storeId", id)
);
CREATE INDEX "Brand_storeId_isActive_nameNormalised_idx" ON "Brand" ("storeId", "isActive", "nameNormalised");

ALTER TABLE "Product"
  ADD COLUMN "brandId" uuid,
  ADD COLUMN variant text,
  ADD COLUMN "packSize" decimal(12,3),
  ADD COLUMN "packUnit" "ProductUnit",
  ADD CONSTRAINT "Product_storeId_brandId_fkey" FOREIGN KEY ("storeId", "brandId")
    REFERENCES "Brand" ("storeId", id) ON UPDATE CASCADE ON DELETE RESTRICT,
  ADD CONSTRAINT "Product_pack_check" CHECK (
    ("packSize" IS NULL AND "packUnit" IS NULL) OR
    ("packSize" IS NOT NULL AND "packSize" > 0 AND "packUnit" IS NOT NULL
      AND "packUnit" IN ('GRAM','KG','ML','LITRE','PIECE')
      AND ("packUnit" <> 'PIECE' OR trunc("packSize") = "packSize"))
  );
CREATE INDEX "Product_storeId_brandId_idx" ON "Product" ("storeId", "brandId");
-- PostgreSQL 15+. Keep this expression index when reviewing future Prisma diffs.
CREATE UNIQUE INDEX "Product_identity_key" ON "Product" (
  "storeId", lower(btrim(regexp_replace(name, '[[:space:]]+', ' ', 'g'))),
  "brandId", nullif(lower(btrim(regexp_replace(variant, '[[:space:]]+', ' ', 'g'))), ''),
  "packSize", "packUnit", unit
) NULLS NOT DISTINCT;
DROP INDEX "Product_storeId_nameNormalised_unit_key";
-- Earlier purchase lines have no historical label. Do not infer one.
ALTER TABLE "PurchaseItem" ADD COLUMN "productSnapshot" jsonb;
COMMIT;
