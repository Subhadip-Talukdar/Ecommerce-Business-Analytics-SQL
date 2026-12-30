# E-Commerce Business Analysis (MySQL)

**Tools:** MySQL & MySQL Workbench  
**Dataset:** [Olist Brazilian E-Commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (9-table relational dataset, ~100k real anonymised orders — **Sep 2016 to Oct 2018**, CC BY-NC-SA 4.0)  
**Column Profile:** [`DATA_PROFILE.md`](DATA_PROFILE.md)


## 1. Project Overview

Olist connects small Brazilian sellers to large marketplaces. This project designs and loads a **9-table relational schema** in MySQL, cleans and deduplicates the raw CSV files, runs automated integrity and reconciliation tests, and answers core leadership, marketing, logistics, and seller-relations questions using multi-table joins, CTEs, window functions, cohort retention, and RFM segmentation. Reusable logic is packaged into a SQL view and a stored procedure.

## 2. Business Questions

1. How fast is the business growing across monthly revenue, orders, AOV, and MoM % growth?
2. Which product categories, customer states, and seller→customer routes drive revenue?
3. How does Black Friday week (Nov 2017) compare against a normal 2017 week?
4. How many customers are new vs. returning each month, what is the repeat-purchase rate, and how do cohorts retain over time?
5. Which customer segments emerge from RFM scoring (`NTILE(5)`), and how much revenue does each generate?
6. How do customers pay (payment type share, average installments by price band, and orders paid with 2+ methods)?
7. What are average and median delivery days and late % by state and month?
8. How do late vs. on-time deliveries affect review scores and 1–2 star review rates?
9. Who are the top sellers (`DENSE_RANK`), what share of revenue do the top 10% generate, and which sellers fall on the risk list (`avg review < 3.00` and `> 50 orders`)?


## 3. Dataset Summary

| Table | Raw Rows | Clean Rows | Grain | Key Columns |
|---|---:|---:|---|---|
| `customers` | 99,441 | 99,441 *(96,096 unique people)* | 1 row per order-customer | `customer_id` (PK), `customer_unique_id`, `customer_zip_code_prefix`, `customer_city`, `customer_state` |
| `orders` | 99,441 | 99,441 | 1 row per order | `order_id` (PK), `customer_id` (FK), `order_status`, `order_purchase_timestamp`, `order_approved_at`, `order_delivered_carrier_date`, `order_delivered_customer_date`, `order_estimated_delivery_date` |
| `order_items` | 112,650 | 112,650 | 1 row per item in order | `order_id` (PK), `order_item_id` (PK), `product_id`, `seller_id`, `shipping_limit_date`, `price`, `freight_value` |
| `order_payments` | 103,886 | 103,886 | 1 row per payment line | `order_id` (PK), `payment_sequential` (PK), `payment_type`, `payment_installments`, `payment_value` |
| `order_reviews` | 99,224 | 98,673 | 1 row per order *(latest review)* | `order_id` (PK), `review_id`, `review_score`, `review_comment_title`, `review_comment_message`, `review_creation_date`, `review_answer_timestamp` |
| `products` | 32,951 | 32,951 | 1 row per product | `product_id` (PK), `product_category_name`, `product_category_name_english`, dimensions |
| `sellers` | 3,095 | 3,095 | 1 row per seller | `seller_id` (PK), `seller_zip_code_prefix`, `seller_city`, `seller_state` |
| `category_translation` | 71 | 71 | 1 row per category | `product_category_name` (PK), `product_category_name_english` |
| `geo_zip` *(from `geolocation`)* | 1,000,163 | ~19,015 | 1 row per zip prefix | `geolocation_zip_code_prefix` (PK), `geolocation_lat`, `geolocation_lng`, `geolocation_city`, `geolocation_state` |

**Relationships:**
- `orders.customer_id` → `customers.customer_id` *(use `customer_unique_id` for unique customer counts & retention)*
- `order_items.order_id`, `order_payments.order_id`, `order_reviews.order_id` → `orders.order_id`
- `order_items.product_id` → `products.product_id`
- `order_items.seller_id` → `sellers.seller_id`
- `products.product_category_name` → `category_translation.product_category_name`


## 4. Repository Structure

```text
Ecommerce-Business-SQL/
├── Data/
│   ├── olist_customers_dataset.csv
│   ├── olist_orders_dataset.csv
│   ├── olist_order_items_dataset.csv
│   ├── olist_order_payments_dataset.csv
│   ├── olist_order_reviews_dataset.csv
│   ├── olist_products_dataset.csv
│   ├── olist_sellers_dataset.csv
│   ├── product_category_name_translation.csv
│   └── olist_geolocation_dataset.csv.gz
│
├── SQL/
│   ├── 01_schema.sql
│   ├── 02_load_clean.sql
│   ├── 03_tests.sql
│   ├── 04_analysis.sql
│   └── 05_views_functions.sql
│
├── DATA_PROFILE.md
└── README.md
```

- **`Data/`**: Raw CSV source files loaded into MySQL staging tables via `LOAD DATA LOCAL INFILE`.
- **`SQL/`**: Modular MySQL pipeline split into 5 sequential scripts:
  - `01_schema.sql` — Database creation (`olist_ecommerce`), 9 `VARCHAR`-typed staging tables, and `LOAD DATA LOCAL INFILE` ingestion.
  - `02_load_clean.sql` — Type casting, date parsing, category translation, deduplication, geolocation aggregation, keys, indexes, and 11 cleaning verification checks.
  - `03_tests.sql` — Automated data-integrity and revenue reconciliation tests.
  - `04_analysis.sql` — Core and advanced SQL analysis across sales, customers, payments, delivery, and sellers.
  - `05_views_functions.sql` — Reusable `VIEW order_summary`, `PROCEDURE seller_scorecard`, and view reconciliation tests (Tests 5 & 6).
- **`DATA_PROFILE.md`**: Column-level schema and metadata profile.
- **`README.md`**: Project documentation, cleaning workflow, validation tests, key findings, and recommendations.


## 5. Data Cleaning & Preparation

All 11 data-quality issues were resolved and verified in **`SQL/02_load_clean.sql`**:

| # | Issue Found | MySQL Fix |
|---|---|---|
| 1 | Timestamps arrive as text | Parsed via `STR_TO_DATE(TRIM(...), '%Y-%m-%d %H:%i:%s')` (with `NULLIF` for optional delivery dates) |
| 2 | Geolocation dataset is gzipped | Loaded uncompressed `olist_geolocation_dataset.csv` into `geolocation_stg` (1,000,163 rows) |
| 3 | `customer_id` is per order, not per person | Indexed `customers(customer_unique_id)` and used it for all customer counts & retention (96,096 unique) |
| 4 | 610 products have no category | Replaced `NULL`/blank values with `'unknown'` |
| 5 | Category names in Portuguese | Added `product_category_name_english` and updated via `LEFT JOIN category_translation` |
| 6 | Misspelt columns in `products` | Renamed `product_name_lenght` → `product_name_length` and `product_description_lenght` → `product_description_length` |
| 7 | Undelivered orders have `NULL` delivery dates (~3%) | Filtered `order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL` for delivery metrics; added composite index |
| 8 | Multiple reviews per order | Deduplicated to latest review per `order_id` using `ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY review_answer_timestamp DESC, review_id DESC)` |
| 9 | Fan-out (`items × payments` multiplies rows) | Pre-aggregated `order_items` and `order_payments` to `order_id` in separate CTEs before joining |
| 10 | Geolocation has 261,831 duplicate rows | Collapsed into `geo_zip` grouped by `geolocation_zip_code_prefix` using `AVG(lat)` and `AVG(lng)` (~19,015 unique zips) |
| 11 | Reviews free text mostly empty (~88% no title) | Converted blank strings to `NULL` via `NULLIF(TRIM(...), '')` and excluded free text from numeric analysis |

**Keys & Indexes:** Added primary keys on `customers(customer_id)`, `orders(order_id)`, `order_items(order_id, order_item_id)`, `order_payments(order_id, payment_sequential)`, `order_reviews(order_id)`, `products(product_id)`, `sellers(seller_id)`, `category_translation(product_category_name)`, and `geo_zip(geolocation_zip_code_prefix)`, plus indexes on foreign keys, `customer_unique_id`, `order_purchase_timestamp`, `order_status`, and `review_score`.


## 6. Exploratory & Advanced Analysis (SQL Workflow)

All analysis queries live in **`SQL/04_analysis.sql`** and reusable objects live in **`SQL/05_views_functions.sql`**:

**Sales**
- Monthly revenue, orders, AOV, and MoM % growth using `LAG()`.
- Top 10 categories by revenue and by units sold.
- Revenue by customer state and top 20 `seller_state → customer_state` flow routes.
- Black Friday week (Nov 2017) vs. normal 2017 weekly averages.

**Customers**
- New vs. returning customers per month (`MIN(order_purchase_timestamp) OVER (PARTITION BY customer_unique_id)`).
- Overall repeat-purchase rate.
- **Cohort retention matrix:** `cohort_month` × `month_index` (months 0–12).
- **RFM segmentation:** `NTILE(5)` scoring into `Champions`, `Loyal Customers`, `New / Recent Buyers`, `At Risk`, and `Hibernating / One-Time`.

**Payments**
- Revenue share and average installments by `payment_type`.
- Average credit-card installments by price band (`Under R$50` to `R$500+`).
- Count of orders paid using 2+ distinct payment methods.

**Delivery & Satisfaction**
- Average and median delivery days by customer state (`ROW_NUMBER()` median logic).
- Late delivery % by state and by month.
- Average review score and % of 1–2 star reviews for late vs. on-time orders.

**Sellers**
- Top 10 sellers ranked via `DENSE_RANK()`.
- Revenue share of the top 10% of sellers (`NTILE(10)`).
- Risk list of sellers with average review `< 3.00` and `> 50` orders.

**Reusable Objects (`SQL/05_views_functions.sql`)**
- `VIEW order_summary`: Order-level summary combining revenue, freight, payment, review, delivery days, and `is_late` flag (pre-aggregated to prevent fan-out).
- `PROCEDURE seller_scorecard(p_seller_id)`: Returns orders, revenue, average review score, and late delivery % for any given seller.


## 7. Data-Validation Tests

### A. Data-Integrity Tests

Automated checks live in **`SQL/03_tests.sql`** (Tests 1–4) and **`SQL/05_views_functions.sql`** (Tests 5–6):

| # | Test | Validation Rule / Check | Expected | Status |
|---|---|---|---|---|
| 1 | Orders with no items | `LEFT JOIN order_items` where `oi.order_id IS NULL` | `775` *(canceled / unavailable)* | **PASS** |
| 2 | Orphan order items | `LEFT JOIN orders` where `o.order_id IS NULL` | `0` | **PASS** |
| 3 | Payment vs. item + freight reconciliation | `ABS(payment_total - order_total) > 1.00` | `249` of `98,665` orders *(interest / vouchers)* | **PASS** |
| 4 | Distinct `customer_unique_id` | `COUNT(DISTINCT customer_unique_id)` | `96,096` | **PASS** |
| 5 | `order_summary` view row count | `COUNT(*)` vs. `orders` table | `99,441` | **PASS** |
| 6 | View revenue reconciliation | `SUM(item_revenue)` vs. `SUM(price)` | `R$13.59 M` *(diff `0.00`)* | **PASS** |


## 8. Key Findings

- **Clean Dataset & Row Counts:** The MySQL database (`olist_ecommerce`) contains **99,441 orders**, **112,650 order items**, **103,886 payments**, **98,673 deduplicated reviews** (down from 99,224 raw rows using `ROW_NUMBER()`), **32,951 products** (610 missing categories mapped to `unknown`), **3,095 sellers**, and **99,441 order-level customer IDs** representing **96,096 unique people** (`customer_unique_id`). Geolocation was aggregated from **1,000,163** raw rows to **~19,015** unique zip prefixes (`geo_zip`) to prevent join fan-out.
- **Revenue & Order Value:** Total item revenue reached **R$13.59 M**, plus **R$2.25 M** in freight value, across **99,441 orders**. Average order value (**AOV**) is **R$138**, with a median of **R$87**.
- **Time Range & Growth Trend:** Orders span **24 active months** (September 2016 – October 2018). Monthly orders grew from **~800** (Jan 2017) to **~7,000** (2018), with Jan–Aug revenue increasing **2.4× year-over-year**. Peak volume occurred in **November 2017 (Black Friday)** with **7,544 orders** (~1.5× a normal month).
- **Top Categories:** The three leading categories by revenue are **`health_beauty`**, **`watches_gifts`**, and **`bed_bath_table`**, each generating roughly **R$1.0–1.3 M**.
- **Geographic Concentration:** Across all **27 Brazilian states**, São Paulo (**SP**) alone drives **38%** of total revenue; **SP + RJ + MG** combined account for **63%** of all revenue.
- **Customer Retention, Cohorts & RFM:** Only **3.1%** of the **96,096** unique customers placed a second order (~97% are one-time buyers). The cohort analysis produced **189 cohort-month activity records** (up to 12 months post-purchase), and `NTILE(5)` RFM scoring classified customers into **5 segments** (`Champions`, `Loyal Customers`, `New / Recent Buyers`, `At Risk`, and `Hibernating / One-Time`).
- **Payment Behaviour:** Credit cards dominate payment volume across **5 payment types**, followed by boleto, voucher, and debit card:

| Payment Type | Revenue / Share | Avg. Installments |
| :--- | ---: | ---: |
| `credit_card` | **74.0%** | **3.5** |
| `boleto` | **19.0%** | — |
| `voucher` | **5.6%** | — |
| `debit_card` | **1.5%** | — |

- **Logistics & Delivery Performance:** Across **27 states** and **23 delivered months**, average delivery takes **12.1 days**, with **6.8%** of delivered orders arriving late. Delivery times vary widely by region, averaging **8.3 days** in **SP** versus **26–29 days** in northern states (e.g., **RR ~29 days**).
- **Review Scores & Delivery Impact:** Overall average review score is **4.09** (**58%** are 5-star; **11.5%** are 1-star). Late deliveries heavily penalize ratings, averaging **2.27 stars** (with **62%** receiving 1–2 stars) compared to **4.29 stars** for on-time orders.
- **Seller Concentration & Risk List:** The **top 10% of sellers** generate **67.5%** of total revenue. **6 sellers** met the high-risk threshold (`avg_review < 3.00` and `> 50 orders`), while canceled and unavailable orders make up **1.2%** of all orders (**775** orders have no line items).
- **Data Integrity & Reusable Objects:** Orphan checks returned **0** unmapped records across `order_items`, `order_payments`, and `order_reviews`. Comparing `SUM(payment_value)` vs. `SUM(price + freight_value)` flagged **249 of 98,665** orders with discrepancies > R$1 (driven by installment interest and vouchers). Tests 5 and 6 execute at the end of `05_views_functions.sql` after creating `VIEW order_summary` and `PROCEDURE seller_scorecard`, reconciling to **99,441 rows** and **R$13.59 M** in item revenue.


## 9. Recommendations

1. **Launch a Retention Programme:** With ~97% one-time buyers, roll out 30/60-day win-back emails, loyalty credits, and category-based recommendations targeting RFM segments.
2. **Enforce Logistics SLAs:** Implement seller dispatch SLAs, carrier scorecards, and realistic regional delivery estimates—the 6.8% late orders drive the bulk of 1-star reviews.
3. **Expand Regional Fulfilment:** Partner with carriers or add fulfilment hubs serving the North and North-East to reduce 26–29 day delivery times.
4. **Add a Seller-Quality Gate:** Automatically flag sellers with average review `< 3.00` and `> 50` orders (via the risk-list query and `seller_scorecard`) for coaching or suspension.
5. **Prepare for Seasonal Peaks:** Scale operations and carrier capacity ahead of November (Black Friday runs ~1.5× a normal month).
6. **Optimize Payment Options:** Offer interest-free installments on higher-ticket categories to lift AOV.


## 10. Deliverables

- **`SQL/01_schema.sql`** — Database setup, 9 staging tables, and `LOAD DATA LOCAL INFILE` ingestion
- **`SQL/02_load_clean.sql`** — Cleaning, type casting, deduplication, keys, indexes, and 11 cleaning checks
- **`SQL/03_tests.sql`** — Data-integrity and payment/order reconciliation tests
- **`SQL/04_analysis.sql`** — Sales, customer (cohort/RFM), payment, delivery, and seller analysis queries
- **`SQL/05_views_functions.sql`** — `VIEW order_summary`, `PROCEDURE seller_scorecard`, and view reconciliation tests
- **`README.md`** — Documentation, validation summary, key findings, and recommendations
