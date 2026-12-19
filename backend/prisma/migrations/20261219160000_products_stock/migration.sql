-- CreateEnum
CREATE TYPE "ProductUnit" AS ENUM ('PIECE', 'PACKET', 'KG', 'GRAM', 'LITRE', 'ML', 'BOTTLE', 'SACK', 'DOZEN', 'BOX');

-- CreateEnum
CREATE TYPE "StockReason" AS ENUM ('OPENING', 'ADJUSTMENT_ADD', 'ADJUSTMENT_REMOVE', 'DAMAGED', 'EXPIRED', 'COUNT_CORRECTION', 'PURCHASE', 'SALE');

-- CreateTable
CREATE TABLE "Product" (
    "id" UUID NOT NULL,
    "storeId" UUID NOT NULL,
    "categoryId" UUID,
    "name" TEXT NOT NULL,
    "nameNormalised" TEXT NOT NULL,
    "unit" "ProductUnit" NOT NULL,
    "sellingPricePaisa" INTEGER NOT NULL,
    "costPricePaisa" INTEGER,
    "stockQuantity" DECIMAL(12,3) NOT NULL DEFAULT 0,
    "lowStockLevel" DECIMAL(12,3) NOT NULL DEFAULT 0,
    "sku" TEXT,
    "isActive" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Product_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "StockMovement" (
    "id" UUID NOT NULL,
    "storeId" UUID NOT NULL,
    "productId" UUID NOT NULL,
    "change" DECIMAL(12,3) NOT NULL,
    "balanceAfter" DECIMAL(12,3) NOT NULL,
    "reason" "StockReason" NOT NULL,
    "note" TEXT,
    "createdById" UUID NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "StockMovement_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Product_storeId_isActive_stockQuantity_idx" ON "Product"("storeId", "isActive", "stockQuantity");

-- CreateIndex
CREATE UNIQUE INDEX "Product_storeId_nameNormalised_unit_key" ON "Product"("storeId", "nameNormalised", "unit");

-- CreateIndex
CREATE UNIQUE INDEX "Product_storeId_sku_key" ON "Product"("storeId", "sku");

-- CreateIndex
CREATE INDEX "StockMovement_productId_createdAt_idx" ON "StockMovement"("productId", "createdAt");

-- AddForeignKey
ALTER TABLE "Product" ADD CONSTRAINT "Product_storeId_fkey" FOREIGN KEY ("storeId") REFERENCES "Store"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Product" ADD CONSTRAINT "Product_categoryId_fkey" FOREIGN KEY ("categoryId") REFERENCES "Category"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StockMovement" ADD CONSTRAINT "StockMovement_storeId_fkey" FOREIGN KEY ("storeId") REFERENCES "Store"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StockMovement" ADD CONSTRAINT "StockMovement_productId_fkey" FOREIGN KEY ("productId") REFERENCES "Product"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StockMovement" ADD CONSTRAINT "StockMovement_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "Product" ADD CHECK ("sellingPricePaisa" BETWEEN 1 AND 100000000 AND "costPricePaisa" >= 0),
  ADD CHECK ("stockQuantity" >= 0 AND "lowStockLevel" >= 0),
  ADD CHECK ("unit" IN ('KG','GRAM','LITRE','ML') OR
    ("stockQuantity" = trunc("stockQuantity") AND "lowStockLevel" = trunc("lowStockLevel")));
ALTER TABLE "StockMovement" ADD CHECK ("balanceAfter" >= 0);
