BEGIN;
CREATE TABLE "Customer" (
    "id" UUID NOT NULL,
    "storeId" UUID NOT NULL,
    "userId" UUID,
    "fullName" TEXT NOT NULL,
    "phone" TEXT NOT NULL,
    "normalizedPhone" TEXT NOT NULL,
    "address" TEXT,
    "email" TEXT,
    "notes" TEXT,
    "isActive" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "Customer_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "Customer_storeId_fkey" FOREIGN KEY ("storeId")
      REFERENCES "Store"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Customer_userId_fkey" FOREIGN KEY ("userId")
      REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

-- Archiving preserves both the phone reservation and any verified link.
CREATE UNIQUE INDEX "Customer_storeId_normalizedPhone_key" ON "Customer"("storeId", "normalizedPhone");
CREATE UNIQUE INDEX "Customer_storeId_userId_key" ON "Customer"("storeId", "userId");
CREATE INDEX "Customer_storeId_isActive_fullName_id_idx" ON "Customer"("storeId", "isActive", "fullName", "id");
CREATE INDEX "Customer_userId_idx" ON "Customer"("userId");
COMMIT;
