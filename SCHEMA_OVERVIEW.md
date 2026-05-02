# Schema Overview

## customers
| Column | Type | Notes |
|---|---|---|
| customer_id | INT IDENTITY PK | Auto-generated |
| full_name | VARCHAR(255) | Required |
| email | VARCHAR(255) | Unique |
| phone_number | VARCHAR(20) | Optional |
| city / state | VARCHAR(100) | Location for delivery & segmentation |
| loyalty_points | INT | Default 0; incremented by trigger on delivery |
| is_active | BOOLEAN | Soft-delete flag |
| joined_at | TIMESTAMP | Auto-set |

## vendors
| Column | Type | Notes |
|---|---|---|
| vendor_id | INT IDENTITY PK | |
| company_name | VARCHAR(255) | Unique |
| comission_rate | DECIMAL(5,2) | Default 8.00%; stored per vendor |
| rating | DECIMAL(3,2) | Auto-updated by trigger |
| is_verified | BOOLEAN | Admin approval gate |

## categories
Self-referencing via `parent_id` — supports unlimited depth hierarchy.

## products / product_variants
Products hold the catalog entry. Variants hold the SKU-level stock, price, size, and color. All inventory management happens at the variant level.

## orders / order_items
- `orders` is the header (customer, status, total, address).
- `order_items` is the line-item detail, one row per SKU per order.
- `line_total`, `comission_amount`, and `venodor_amount` are GENERATED columns — the DB computes them, guaranteeing accuracy.

## payments
Supports 5 payment methods: Card, Transfer, Wallet, USSD, Cash. `gateway_ref` stores the payment processor reference.

## vendor_payouts
Periodic settlement records. Created by `process_vendor_payout()` stored procedure.

## reviews
Linked to `order_items`, not products directly — ensures only buyers of a specific variant can review it. Trigger blocks undelivered-item reviews.

## disputes
Full lifecycle: Open → Investigating → Resolved Buyer / Resolved Seller → Closed. Trigger holds the parent order in Processing while dispute is active.

## coupons
`vendor_id = NULL` means platform-wide coupon. Non-null means vendor-specific. `use_count` is incremented by the `place_order` procedure.
