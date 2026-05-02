# 🛒 MultiVendor E-Commerce Platform — PostgreSQL Database

> **Production-grade relational database powering a multi-vendor e-commerce marketplace, purpose-built for the Nigerian and emerging-market context.**
---


### 🎯 Problem Statement

- **Many e-commerce platforms struggle with:**
- Managing multiple independent vendors
- Ensuring accurate order processing and stock control
- Tracking commissions and vendor payouts
- Handling disputes and customer trust
- Generating actionable business insights

This creates real, documented problems:

| Problem | Impact |
|---|---|
| Vendors not paid correctly | Millions in disputed payouts monthly on Nigerian platforms |
| No stock tracking | Customers ordering out-of-stock items, eroding trust |
| No dispute resolution layer | Fraudulent sellers operate without accountability |
| No customer segmentation | Marketing spend wasted on wrong audiences |
| Unverified reviews | Fake 5-star ratings mislead buyers |

### What This Project Solves

This database schema is the **data backbone** for any team building:

- A **Jumia / Konga-style** marketplace for West Africa
- A **niche vertical platform** (fashion, electronics, books, food)
- An **internal multi-vendor admin system** for logistics companies
- A **fintech-adjacent commerce platform** processing vendor payouts

It encodes **business rules directly into the database** — commissions, loyalty points, stock deduction, review eligibility, and dispute flagging all happen at the data layer, making the application layer simpler and more reliable.

---

## 🗂️ Project Structure

```
multivendor-ecommerce-db/
│
├── README.md
├── .gitignore
│
├── sql/
│   ├── schema/
│   │   └── 01_schema.sql          # All 14 tables with constraints & indexes
│   ├── seed/
│   │   └── 02_seed.sql            # Realistic Nigerian market sample data
│   ├── procedures/
│   │   ├── 03_place_order.sql     # Atomic order placement procedure
│   │   └── 04_vendor_payout.sql   # Vendor payout processing procedure
│   ├── triggers/
│   │   └── 05_triggers.sql        # 4 business-logic triggers
│   └── analytics/
│       └── 06_analytics.sql       # 5 business intelligence queries
│
├── docs/
│   ├── SCHEMA_OVERVIEW.md         # Table-by-table field reference
│
└── diagrams/
    └── erd.png                    # Entity Relationship Diagram
```

---

## 🏗️ Schema — 14 Tables at a Glance

```
┌─────────────┐     ┌─────────────┐     ┌──────────────────┐
│  customers  │────▶│   orders    │────▶│   order_items    │
└─────────────┘     └─────────────┘     └──────────────────┘
                                                │
┌─────────────┐     ┌─────────────┐            │
│   vendors   │────▶│  products   │─────────────
└─────────────┘     └─────────────┘
      │                   │
      │             ┌─────────────────┐    ┌────────────────┐
      │             │product_variants │    │ product_images │
      │             └─────────────────┘    └────────────────┘
      │
      ▼
┌───────────────┐    ┌──────────────┐    ┌──────────┐
│vendor_payouts │    │   payments   │    │ coupons  │
└───────────────┘    └──────────────┘    └──────────┘

┌───────────┐    ┌───────────┐    ┌────────────┐
│  reviews  │    │ disputes  │    │ categories │
└───────────┘    └───────────┘    └────────────┘
```

### Table Summary

| # | Table | Purpose |
|---|---|---|
| 1 | `customers` | Registered buyers with loyalty points |
| 2 | `vendors` | Marketplace sellers with commission rates |
| 3 | `categories` | Self-referencing category hierarchy |
| 4 | `products` | Product catalog per vendor |
| 5 | `product_variants` | SKU-level size/color/stock/price |
| 6 | `product_images` | Multi-image gallery per product |
| 7 | `orders` | Order header with status lifecycle |
| 8 | `order_items` | Line items with auto-computed commission |
| 9 | `payments` | Payment records supporting 5 methods |
| 10 | `vendor_payouts` | Periodic payout reconciliation |
| 11 | `reviews` | Verified-purchase review system |
| 12 | `disputes` | Buyer-seller dispute workflow |
| 13 | `coupons` | Global and vendor-specific promotions |
| 14 | *indexes* | 9 performance indexes |

---

## ⚙️ Stored Procedures

### `place_order(customer_id, address, city, coupon_code, ...items)`
Atomically:
1. Validates coupon (expiry, minimum spend, usage cap)
2. Creates order shell
3. Checks stock for every variant
4. Inserts all line items
5. Deducts stock
6. Applies discount and updates order total

```sql
CALL place_order(
  1,                          -- customer_id
  '15 Admiralty Way, Lekki',  -- delivery address
  'Lagos',                    -- city
  'WELCOME10',                -- coupon code (optional)
  1, 1,                       -- variant_id 1, qty 1
  6, 2                        -- variant_id 6, qty 2
);
```

---

### `process_vendor_payout(vendor_id, period_start, period_end)`
- Aggregates all `delivered` line items in the period
- Calculates gross GMV, platform commission, and net vendor earnings
- Guards against duplicate payouts for the same period
- Inserts a `vendor_payouts` record with status `Pending`

```sql
CALL process_vendor_payout(1, '2026-01-01', '2026-01-31');
```

---

## 🔁 Triggers (4 Active)

| Trigger | Table | Action |
|---|---|---|
| `trg_update_vendor_rating` | `reviews` | Recalculates vendor's avg rating on every new review |
| `trg_review_eligibility` | `reviews` | Blocks review unless item status is `Delivered` |
| `trg_flag_dispute` | `disputes` | Holds order in `Processing` when dispute is raised |
| `trg_loyalty_points` | `order_items` | Awards 1 point per ₦1,000 spent on delivery |

---

## 📊 Business Analytics Queries (5)

| Query | What It Answers |
|---|---|
| **Q1 — Vendor Scoreboard** | GMV, net earnings, platform commission, disputes, return rate per vendor |
| **Q2 — Customer RFM** | Segments buyers into Champions, Loyals, At-Risk VIPs, Lost Customers |
| **Q3 — Category Performance** | GMV by category, top vendor per category, active vendor count |
| **Q4 — Low Stock Alert** | Days-of-inventory per SKU with Critical / Low / OK flags |
| **Q5 — Dispute SLA Tracker** | Age of open disputes, SLA breach detection (3-day warning, 7-day breach) |

---

## 🚀 Quick Start

### Prerequisites
- PostgreSQL 15 or higher
- `psql` CLI or any GUI (DBeaver, TablePlus, pgAdmin)

### Installation

```bash
# 1. Clone the repository
git clone git clone https://github.com/adiomuizz/Multi-Vendor-E-Commerce-Database-PostgreSQL.git
cd multivendor-ecommerce-db

# 2. Create a new database
createdb multivendor_db

# 3. Run all SQL files in order
psql -d multivendor_db -f sql/schema/01_schema.sql
psql -d multivendor_db -f sql/seed/02_seed.sql
psql -d multivendor_db -f sql/procedures/03_place_order.sql
psql -d multivendor_db -f sql/procedures/04_vendor_payout.sql
psql -d multivendor_db -f sql/triggers/05_triggers.sql
psql -d multivendor_db -f sql/analytics/06_analytics.sql
```

### Or run everything at once

```bash
cat sql/**/*.sql | psql -d multivendor_db
```

---

## 💡 Key Design Decisions

### 1. Commission Baked Into Order Items
Every `order_item` stores `commission_pct` at the time of purchase — this means vendor payout calculations remain accurate even if commission rates change later.

### 2. Generated Columns for Financials
`line_total`, `commission_amount`, and `vendor_amount` are `GENERATED ALWAYS AS ... STORED` — the database guarantees arithmetic correctness, not application code.

### 3. Self-Referencing Categories
The `categories` table uses `parent_id` to support unlimited nesting depth (Electronics → Phones & Tablets → Android Phones).

### 4. Multi-Vendor Orders
A single order can span multiple vendors. Each `order_item` carries its own `vendor_id` and `item_status`, enabling per-vendor fulfilment tracking within one customer order.

### 5. Nigerian Payment Rails
The `payments.method` CHECK constraint explicitly includes `USSD` and `Transfer` — the two dominant payment methods in Nigeria — alongside Card, Wallet, and Cash.

---

## 🧪 Sample Data Snapshot

- **6 vendors** (electronics, fashion, books, home goods)
- **12 products** with **13 SKU variants**
- **7 customers** across Lagos, Abuja, Kano, Enugu, Owerri, Ibadan
- **10 orders** spanning all status stages
- **16 order items** with realistic Naira pricing
- **6 payments** via Card, Transfer, and Wallet
- **10 reviews** on delivered items only
- **1 dispute** (Wrong Item — resolved in favour of buyer)
- **3 coupons** (percentage, fixed amount, flash sale)

---

## 🔒 Data Integrity Highlights

```sql
-- No negative prices or stock
CHECK(base_price >= 0)
CHECK(stock_quantity >= 0)

-- Valid order statuses enforced at DB level
CHECK(status IN ('Pending','Processing','Shipped','Delivered','Cancelled','Refunded'))

-- Ratings must be 1–5
CHECK(rating BETWEEN 1 AND 5)

-- Unique SKUs across the entire catalog
sku VARCHAR(100) NOT NULL UNIQUE

-- Cascade deletes: removing a vendor removes their products and order association
ON DELETE CASCADE
```

---

## 🗺️ Roadmap

- [ ] Add `wishlists` and `cart_sessions` tables
- [ ] Add `notifications` table for order event hooks
- [ ] Add `shipping_zones` table for dynamic shipping fee calculation
- [ ] Build a PostgREST API layer on top of this schema
- [ ] Docker Compose setup with PostgreSQL + pgAdmin
- [ ] Add CI with `pg_regress` automated tests

---

## 🤝 Contributing

Pull requests are welcome. For major schema changes, please open an issue first to discuss the design impact.

1. Fork the repo
2. Create your feature branch (`git checkout -b feature/add-wishlist-table`)
3. Commit your changes (`git commit -m 'Add wishlists table'`)
4. Push to the branch (`git push origin feature/add-wishlist-table`)
5. Open a Pull Request

---

## 📄 License

MIT License — free to use, modify, and distribute with attribution.

---

## 👤 Author

**[Adio Muizz Adeniyi]**

- Twitter/X: `@TherealADten`
- LinkedIn: `https://www.linkedin.com/in/adio-muizz-adeniyi`
- Email: `Muizzadio@gmail.com`

