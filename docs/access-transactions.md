# Access Transaction Mapping

## Schema

The Access `Products` table is represented by the existing shop-scoped
`products` table; no second product catalogue is added. `ID` maps to `id`,
`ProductName` to `name`, and `Rate` to `selling_price`. The existing catalogue
also has `shop_id`, category, barcode, unit, status, and timestamps. Its name
limit and selling-price precision remain the existing application limits
(150 characters and 12,2) rather than changing the established product API.

| Access table / field | Dukaan Manager mapping | PostgreSQL type / behavior |
|---|---|---|
| `Products.ID` | `products.id` | Existing integer primary key |
| `Products.ProductName` | `products.name` | Existing `varchar(150)`, required by the existing catalogue |
| `Products.Rate` | `products.selling_price` | Existing `numeric(12,2)`; the Access field was Currency |
| `PurchaseParent.PurchaseNo` | `purchase_parents.id` | Integer primary key |
| `PurchaseParent.Supplier` | `purchase_parents.supplier` | `varchar(255)`, nullable |
| `PurchaseParent.PurchaseDate` | `purchase_parents.purchase_date` | Timestamp without time zone, nullable |
| `PurchaseParent.Total` | `purchase_parents.total` | `numeric(19,4)`, nullable and recalculated by the API |
| `PurchaseChild.PurhcaseChildID` | `purchase_children.id` | Integer primary key; source spelling retained here for traceability |
| `PurchaseChild.PurchaseNo` | `purchase_children.purchase_id` | Required FK to its parent, scoped to the same shop |
| `PurchaseChild.ProductID` | `purchase_children.product_id` | Nullable FK to a product in the same shop |
| `PurchaseChild.PurchaseQty` | `purchase_children.purchase_qty` | Nullable integer |
| `PurchaseChild.PurchaseRate` | `purchase_children.purchase_rate` | Nullable integer |
| `PurchaseChild.PurchaseAmt` | `purchase_children.purchase_amt` | `numeric(19,4)`, nullable; calculated by the API |
| `SaleParent.SaleNo` | `sale_parents.id` | Integer primary key |
| `SaleParent.Customer` | `sale_parents.customer` | `varchar(255)`, nullable |
| `SaleParent.SaleDate` | `sale_parents.sale_date` | Timestamp without time zone, nullable |
| `SaleParent.Total` | `sale_parents.total` | `numeric(19,4)`, nullable and recalculated by the API |
| `SaleChild.SaleChildID` | `sale_children.id` | Integer primary key |
| `SaleChild.SaleNo` | `sale_children.sale_id` | Required FK to its parent, scoped to the same shop |
| `SaleChild.ProductID` | `sale_children.product_id` | Nullable FK to a product in the same shop |
| `SaleChild.SaleQty` | `sale_children.sale_qty` | Nullable integer |
| `SaleChild.SaleRate` | `sale_children.sale_rate` | Nullable integer |
| `SaleChild.SaleAmt` | `sale_children.sale_amt` | `numeric(19,4)`, nullable; calculated by the API |

Access marked every non-key field optional and had no table defaults or
validation rules. Transaction party/date, product, quantity, and rate fields
remain nullable. `shop_id` is required by the existing tenancy model, and a
child's parent FK is required so a saved child cannot be detached from a
transaction. Existing product name/price requirements and precision are kept
to avoid breaking the established catalogue API.

The new child-to-parent and child-to-product constraints include `shop_id`;
this prevents cross-shop references at the database layer. Parent deletion
cascades to its own children. Access's parent-child relationships were not
enforced. Access had no ProductID relationship, but this application enforces
one.

## Input workflow and calculations

- Product entry continues through the existing catalogue API and screen.
- A purchase or sale is saved as a parent with zero or more child lines.
- Each line amount is `quantity * rate` when both values are present; otherwise
  the amount remains null, consistent with optional Access fields.
- Parent total is the sum of non-null child amounts, or null if there are no
  calculated amounts. The backend recalculates and persists it on create, line
  update, and line delete. The Flutter display is only a preview.
- The recovered Access purchase-total handler used `PurhcaseNo`; the actual
  child column is `PurchaseNo`. The API uses the correct parent FK and does not
  reproduce the broken Access criterion.
- The Access form handlers recalculated amounts on Rate Exit and totals on
  Amount Exit. The Flutter form previews line amounts as quantity/rate change;
  the backend remains authoritative and recalculates totals after mutations.

## Query mapping and adaptations

`QrySale` and `QryPurchase` are represented by transaction detail responses,
which include party/date, product name, and quantities. Stock aggregation
follows `StockQry1`/`StockQry2`/`StockQry3`: purchase quantity minus sale
quantity. It is scoped to the authenticated shop.

Access grouped stock by product name. Dukaan Manager groups by `product_id` so
distinct products with the same name remain separate. The stock response
includes every product in the shop, with zero totals/balance when it has no
purchase or sale lines; Access's movement-based query omitted products with no
transactions. Lines with a null product ID do not contribute to stock.

## API

- `GET /api/v1/purchases` and `GET /api/v1/sales` return shop-scoped parent
  records with their lines; `/api/v1/purchases/{id}` and
  `/api/v1/sales/{id}` return one transaction.
- `POST /api/v1/purchases` and `POST /api/v1/sales` atomically create a parent
  and its submitted lines. The corresponding `PATCH /api/v1/purchases/{id}`
  and `PATCH /api/v1/sales/{id}` routes update optional party/date fields.
- `POST /api/v1/purchases/{id}/lines`,
  `PATCH /api/v1/purchases/{id}/lines/{line_id}`, and
  `DELETE /api/v1/purchases/{id}/lines/{line_id}` provide purchase-line
  mutations. The equivalent sale routes use `/api/v1/sales`. Each operation
  recalculates the parent total in the same transaction.
- `GET /api/v1/stock` returns paginated, authenticated-shop stock totals.
