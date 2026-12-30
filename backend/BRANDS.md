# Digital Khata — brands and product packs

## Local migration

Use PostgreSQL 15 or newer. The migration uses PostgreSQL's NULLS NOT DISTINCT option. Stop the local API during deployment and take a verified backup. Confirm that the backend connection targets a local development database. Run the following read-only check before applying the migration.

```sql
SELECT "storeId", array_agg(id ORDER BY id) AS conflicting_ids
FROM "Product"
GROUP BY "storeId", lower(btrim(regexp_replace(name, '[[:space:]]+', ' ', 'g'))), unit
HAVING count(*) > 1;
```

If the query returns any rows, stop and review those IDs with the store owner. The first migration checks again under a lock and raises an exception with a conflicting group. Never delete or merge rows automatically.

From the backend folder, run these commands against the verified development database.

```powershell
npx prisma migrate status
npx prisma migrate deploy
npx prisma generate
npm run build
```

Review pending migrations before deployment. These two follow the Week 2 migrations.

- **20261226120000_brands_product_packs** adds store-scoped brands, nullable product metadata, a same-store foreign key, paired pack checks, product identity and nullable purchase line snapshots.
- **20261226121000_stock_movement_labels** adds nullable movement snapshots.

The first migration builds Product_identity_key before dropping the Week 2 name/unit index. It folds case, trims and collapses whitespace in product names and variants, and treats a blank variant as absent. The key includes store, product name, brand UUID, variant, decimal size, pack unit and selling unit. Missing values compare equal. Decimal 75 and 75.000 are equal. A concurrent duplicate returns HTTP 409. The existing SKU key remains independent. Prisma cannot express the entire index. Review future generated SQL to retain the expression index and pack check.

No existing product needs an update. All four optional fields start null. Product IDs, names, stock balances, supplier links, categories, movements and purchases stay attached to the same products. Never reset the database to install this feature.

## Owner API

Use the existing bearer token. Every query derives the store from the owner. Counts cover active and inactive products. All brand changes write an audit entry.

| Request | Purpose |
| --- | --- |
| POST /api/brands | Create with name |
| GET /api/brands | Search with search, status (ACTIVE by default, INACTIVE, ALL), page and pageSize |
| GET /api/brands/:id | Get a brand and its productCount |
| PATCH /api/brands/:id | Rename with name |
| PATCH /api/brands/:id/deactivate | Hide from new assignments |
| PATCH /api/brands/:id/activate | Make available again |
| POST /api/products and PATCH /api/products/:id | Assign or clear brandId, variant, packSize and packUnit. Send both pack fields together, including two nulls to clear |
| GET /api/products | Combine brandId (UUID or UNBRANDED), categoryId, search, visibility, stock, sort and pagination. Search covers product, brand, variant and SKU |
| GET /api/products/:id | Read the current brand and movement labels |

Product writes and adjustments return the updated product. Supplier details, purchase lines, low-stock groups and purchase drafts created from low stock carry the identifying fields. Selling quantities, cost in paisa, preferred supplier and delivery calculations use the existing product ID and selling unit.

## History and future reporting

New purchase items capture product metadata when created or explicitly replaced. New stock movements capture the product at posting. A receipt can therefore show the ordered label and the movement can show a later label for the same ID. The UI marks older lines that resolve through today's product record. Historical labels from before this migration cannot be reconstructed reliably. Selling unit changes are blocked once purchases or movements beyond opening exist.

When sales are introduced, save immutable SaleItem snapshots in the transaction that posts each sale. Include store ID, time, product ID and name, nullable brand ID and name, nullable category ID and name, variant, pack size and pack unit, selling unit, sold quantity, price, discount and line revenue in integer paisa. Keep returns linked to the original line. Group by store, sale date, brand ID and category at sale time. Preserve the null brand group for loose goods. This allows name changes, reassignment or deactivation without changing past totals.

## Android acceptance checks on a disposable local shop

1. Sign in as an owner. Open More → Manage brands. Add a brand with surrounding spaces, search for it, then try a case-only duplicate. Check that another store can use the same name.
2. In Stock, start a new product. Fill in its name and price, open the brand picker and add a second brand. Check that it is selected and form values are kept. Save a 75 g variant with selling unit packet and 10 packets in stock. Save another with a different variant or pack. Confirm that saving the identical combination shows a duplicate error.
3. Select a category, then a brand in Filters. Search the variant or code. Clear filters, try Unbranded and check a loose item. Tap a brand in More to view associated products including hidden ones.
4. Deactivate a brand. Check that its count and existing products survive. Edit the price of an associated product. Open the picker on a different product and confirm that only active brands are assignable. Reactivate it, change a product's brand, then clear it with No brand. Clear the pack size and choose None to remove measurements.
5. Link a branded product to two suppliers, set a preferred supplier and inspect the running-low list. Order two packets and edit the variant before receiving. Check the original purchase label, the movement at receipt and the opening label. The balance should be 12 packets. Confirm that lead time and unit cost still use the supplier and product pair.
6. Check an existing product's stock adjustments, supplier and purchase history. Verify that a customer is redirected from /shop/brands and that a second owner cannot open a foreign brand.

## Implementation files

Paths are relative to the repository root. Generated Prisma client files are local build output.

### Added

- `backend/BRANDS.md`
- `backend/prisma/migrations/20261226120000_brands_product_packs/migration.sql`
- `backend/prisma/migrations/20261226121000_stock_movement_labels/migration.sql`
- `backend/src/routes/brand.routes.ts`
- `backend/src/services/brand.service.ts`
- `backend/src/validators/brand.validator.ts`
- `backend/tests/brands.test.mjs`
- `mobile/lib/features/brands/data/brand_repository.dart`
- `mobile/lib/features/brands/models/brand.dart`
- `mobile/lib/features/brands/providers/brand_provider.dart`
- `mobile/lib/features/brands/screens/brand_detail_screen.dart`
- `mobile/lib/features/brands/screens/brands_screen.dart`
- `mobile/lib/features/brands/widgets/brand_name_sheet.dart`
- `mobile/lib/features/products/models/product_display.dart`
- `mobile/test/brands_test.dart`

### Modified

- `backend/prisma/schema.prisma`
- `backend/src/app.ts`
- `backend/src/services/inventory.service.ts`
- `backend/src/services/product.service.ts`
- `backend/src/services/purchase.service.ts`
- `backend/src/services/supplier.service.ts`
- `backend/src/validators/product.validator.ts`
- `backend/tests/database.mjs`
- `mobile/lib/core/router/app_router.dart`
- `mobile/lib/features/inventory/data/inventory_repository.dart`
- `mobile/lib/features/products/models/product.dart`
- `mobile/lib/features/products/providers/product_detail_provider.dart`
- `mobile/lib/features/products/screens/product_detail_screen.dart`
- `mobile/lib/features/products/screens/product_form_screen.dart`
- `mobile/lib/features/products/screens/stock_screen.dart`
- `mobile/lib/features/products/widgets/adjust_stock_sheet.dart`
- `mobile/lib/features/products/widgets/filter_sheet.dart`
- `mobile/lib/features/products/widgets/product_row.dart`
- `mobile/lib/features/purchases/data/purchase_repository.dart`
- `mobile/lib/features/purchases/models/purchase.dart`
- `mobile/lib/features/purchases/widgets/add_item_sheet.dart`
- `mobile/lib/features/shopkeeper/screens/more_screen.dart`
- `mobile/lib/features/shopkeeper/widgets/restock_list.dart`
- `mobile/lib/features/suppliers/models/supplier.dart`
- `mobile/lib/features/suppliers/widgets/link_product_sheet.dart`
