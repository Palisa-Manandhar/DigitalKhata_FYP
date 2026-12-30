-- Only new movements have a verifiable label at the time of recording.
ALTER TABLE "StockMovement" ADD COLUMN "productSnapshot" jsonb;
