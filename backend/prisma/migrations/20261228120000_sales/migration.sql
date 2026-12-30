-- CreateEnum
CREATE TYPE "PaymentMethod" AS ENUM ('CASH', 'DIGITAL');

-- AlterTable
ALTER TABLE "StockMovement" ADD COLUMN     "saleId" UUID;

-- CreateTable
CREATE TABLE "Sale" (
    "id" UUID NOT NULL,
    "storeId" UUID NOT NULL,
    "customerId" UUID,
    "requestId" TEXT NOT NULL,
    "payload" TEXT NOT NULL,
    "totalPaisa" BIGINT NOT NULL,
    "balancePaisa" BIGINT NOT NULL,
    "dueDate" DATE,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Sale_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "SaleItem" (
    "saleId" UUID NOT NULL,
    "productId" UUID NOT NULL,
    "productSnapshot" JSONB NOT NULL,
    "quantity" DECIMAL(12,3) NOT NULL,
    "pricePaisa" INTEGER NOT NULL,
    "lineTotalPaisa" BIGINT NOT NULL,

    CONSTRAINT "SaleItem_pkey" PRIMARY KEY ("saleId","productId")
);

-- CreateTable
CREATE TABLE "SalePayment" (
    "id" UUID NOT NULL,
    "saleId" UUID NOT NULL,
    "requestId" TEXT NOT NULL,
    "method" "PaymentMethod" NOT NULL,
    "amountPaisa" BIGINT NOT NULL,
    "tenderedPaisa" BIGINT NOT NULL,
    "initial" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "SalePayment_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Sale_storeId_createdAt_idx" ON "Sale"("storeId", "createdAt");

-- CreateIndex
CREATE INDEX "Sale_storeId_customerId_dueDate_idx" ON "Sale"("storeId", "customerId", "dueDate");

-- CreateIndex
CREATE UNIQUE INDEX "Sale_storeId_requestId_key" ON "Sale"("storeId", "requestId");

-- CreateIndex
CREATE UNIQUE INDEX "SalePayment_saleId_requestId_key" ON "SalePayment"("saleId", "requestId");

-- CreateIndex
CREATE UNIQUE INDEX "Customer_storeId_id_key" ON "Customer"("storeId", "id");

-- CreateIndex
CREATE UNIQUE INDEX "StockMovement_saleId_productId_key" ON "StockMovement"("saleId", "productId");

-- AddForeignKey
ALTER TABLE "StockMovement" ADD CONSTRAINT "StockMovement_saleId_fkey" FOREIGN KEY ("saleId") REFERENCES "Sale"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Sale" ADD CONSTRAINT "Sale_storeId_fkey" FOREIGN KEY ("storeId") REFERENCES "Store"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Sale" ADD CONSTRAINT "Sale_storeId_customerId_fkey" FOREIGN KEY ("storeId", "customerId") REFERENCES "Customer"("storeId", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "SaleItem" ADD CONSTRAINT "SaleItem_saleId_fkey" FOREIGN KEY ("saleId") REFERENCES "Sale"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "SaleItem" ADD CONSTRAINT "SaleItem_productId_fkey" FOREIGN KEY ("productId") REFERENCES "Product"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "SalePayment" ADD CONSTRAINT "SalePayment_saleId_fkey" FOREIGN KEY ("saleId") REFERENCES "Sale"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "Sale" ADD CHECK ("totalPaisa" > 0 AND "balancePaisa" BETWEEN 0 AND "totalPaisa" AND ("balancePaisa" = 0 OR ("customerId" IS NOT NULL AND "dueDate" IS NOT NULL)));
ALTER TABLE "SalePayment" ADD CHECK ("amountPaisa" > 0 AND "tenderedPaisa" >= "amountPaisa");
ALTER TABLE "SaleItem" ADD CHECK ("quantity" > 0 AND "pricePaisa" > 0 AND "lineTotalPaisa" > 0);
