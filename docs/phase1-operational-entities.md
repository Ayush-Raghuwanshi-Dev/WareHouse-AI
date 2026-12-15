
# Phase 1 (Day 3): Operational & Analytics Database Entities (Corrected v2)

## Project: Inventra AI

This document defines the **12 operational MySQL 8.0.16+ tables** for Inventra AI.

The database supports:

- Multi-company and multi-warehouse management
- Digital warehouse mapping
- Inventory and stock management
- Batch and expiry tracking
- FEFO stock allocation
- Supplier management
- Purchase orders and partial deliveries
- Sales orders and stock reservations
- Warehouse transfers
- Data Analytics and Power BI dashboards
- Machine Learning and demand forecasting

Together with the 7 core tables from Day 2, the database contains **19 tables**.

---

## 1. Database Entity Summary

| No. | Table | Purpose |
| --- | --- | --- |
| 8 | warehouse_locations | Physical warehouse storage locations |
| 9 | inventory | Warehouse-level stock summary |
| 10 | inventory_batches | Batch, expiry and acquisition cost tracking |
| 11 | suppliers | Supplier management |
| 12 | purchase_orders | Purchase order management |
| 13 | purchase_order_items | Products ordered from suppliers |
| 14 | purchase_receipts | Partial and complete deliveries |
| 15 | purchase_receipt_items | Batch-level received products |
| 16 | sales_orders | Customer sales orders |
| 17 | sales_order_items | Products included in sales orders |
| 18 | sales_batch_reservations | Batch-level sales reservations |
| 19 | stock_transactions | Stock movement and audit history |

---

## 2. Operational Entity-Relationship Diagram

```mermaid
erDiagram
    WAREHOUSES ||--o{ WAREHOUSE_LOCATIONS : contains
    WAREHOUSES ||--o{ INVENTORY : manages
    WAREHOUSES ||--o{ INVENTORY_BATCHES : stores
    WAREHOUSES ||--o{ PURCHASE_ORDERS : receives
    WAREHOUSES ||--o{ PURCHASE_RECEIPTS : records
    WAREHOUSES ||--o{ SALES_ORDERS : fulfills
    WAREHOUSES ||--o{ STOCK_TRANSACTIONS : tracks

    PRODUCTS ||--o{ INVENTORY : tracked_in
    PRODUCTS ||--o{ INVENTORY_BATCHES : batched_in
    PRODUCTS ||--o{ PURCHASE_ORDER_ITEMS : ordered
    PRODUCTS ||--o{ PURCHASE_RECEIPT_ITEMS : received
    PRODUCTS ||--o{ SALES_ORDER_ITEMS : sold
    PRODUCTS ||--o{ STOCK_TRANSACTIONS : moved

    INVENTORY ||--o{ INVENTORY_BATCHES : summarizes

    WAREHOUSE_LOCATIONS o|--o{ INVENTORY : primary_location
    WAREHOUSE_LOCATIONS o|--o{ INVENTORY_BATCHES : stores

    SUPPLIERS ||--o{ PURCHASE_ORDERS : supplies

    PURCHASE_ORDERS ||--o{ PURCHASE_ORDER_ITEMS : contains
    PURCHASE_ORDERS ||--o{ PURCHASE_RECEIPTS : fulfilled_by
    PURCHASE_ORDERS o|--o{ STOCK_TRANSACTIONS : referenced_in

    PURCHASE_RECEIPTS ||--o{ PURCHASE_RECEIPT_ITEMS : contains
    PURCHASE_RECEIPTS o|--o{ STOCK_TRANSACTIONS : referenced_in

    PURCHASE_ORDER_ITEMS ||--o{ PURCHASE_RECEIPT_ITEMS : received_against

    INVENTORY_BATCHES ||--o{ PURCHASE_RECEIPT_ITEMS : stocked_into
    INVENTORY_BATCHES ||--o{ STOCK_TRANSACTIONS : moved

    SALES_ORDERS ||--o{ SALES_ORDER_ITEMS : contains
    SALES_ORDERS o|--o{ STOCK_TRANSACTIONS : referenced_in

    SALES_ORDER_ITEMS ||--o{ SALES_BATCH_RESERVATIONS : allocates
    INVENTORY_BATCHES ||--o{ SALES_BATCH_RESERVATIONS : reserved_from

    USERS ||--o{ PURCHASE_ORDERS : creates
    USERS ||--o{ PURCHASE_RECEIPTS : receives
    USERS ||--o{ SALES_ORDERS : creates
    USERS ||--o{ STOCK_TRANSACTIONS : records

    STOCK_TRANSACTIONS o|--o| STOCK_TRANSACTIONS : paired_transfer

    WAREHOUSE_LOCATIONS {
        int id PK
        int company_id FK
        int warehouse_id FK
        varchar section
        varchar rack
        varchar shelf
        varchar bin_code
        decimal max_capacity_m3
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    INVENTORY {
        int id PK
        int company_id FK
        int warehouse_id FK
        int product_id FK
        int location_id FK
        decimal quantity
        decimal reserved_quantity
        decimal min_stock_level
        timestamp updated_at
    }

    INVENTORY_BATCHES {
        int id PK
        int company_id FK
        int warehouse_id FK
        int product_id FK
        int location_id FK
        varchar batch_number
        decimal quantity
        decimal reserved_quantity
        decimal unit_cost
        date manufacturing_date
        date expiry_date
        timestamp created_at
        timestamp updated_at
    }

    SUPPLIERS {
        int id PK
        int company_id FK
        varchar name
        varchar contact_person
        varchar email
        varchar phone
        text address
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    PURCHASE_ORDERS {
        int id PK
        int company_id FK
        varchar po_number
        int supplier_id FK
        int warehouse_id FK
        int created_by FK
        enum status
        date order_date
        date expected_date
        decimal total_amount
        text notes
        timestamp created_at
        timestamp updated_at
    }

    PURCHASE_ORDER_ITEMS {
        int id PK
        int company_id FK
        int purchase_order_id FK
        int product_id FK
        decimal ordered_qty
        decimal received_qty
        decimal unit_cost
    }

    PURCHASE_RECEIPTS {
        int id PK
        int company_id FK
        varchar receipt_number
        int purchase_order_id FK
        int warehouse_id FK
        int received_by FK
        date received_date
        varchar supplier_invoice_no
        text notes
        timestamp created_at
    }

    PURCHASE_RECEIPT_ITEMS {
        int id PK
        int company_id FK
        int purchase_receipt_id FK
        int purchase_order_id FK
        int purchase_order_item_id FK
        int warehouse_id FK
        int product_id FK
        int batch_id FK
        decimal received_qty
        decimal unit_cost
        timestamp created_at
    }

    SALES_ORDERS {
        int id PK
        int company_id FK
        varchar so_number
        int warehouse_id FK
        int created_by FK
        varchar customer_name
        varchar customer_email
        enum status
        date order_date
        decimal total_amount
        timestamp created_at
        timestamp updated_at
    }

    SALES_ORDER_ITEMS {
        int id PK
        int company_id FK
        int sales_order_id FK
        int warehouse_id FK
        int product_id FK
        decimal quantity
        decimal reserved_qty
        decimal fulfilled_qty
        decimal unit_price
    }

    SALES_BATCH_RESERVATIONS {
        int id PK
        int company_id FK
        int warehouse_id FK
        int product_id FK
        int sales_order_item_id FK
        int batch_id FK
        decimal reserved_qty
        timestamp created_at
    }

    STOCK_TRANSACTIONS {
        int id PK
        int company_id FK
        int warehouse_id FK
        int product_id FK
        int batch_id FK
        int user_id FK
        int purchase_order_id FK
        int purchase_receipt_id FK
        int sales_order_id FK
        int related_transaction_id FK
        varchar transfer_group_id
        enum transaction_type
        decimal quantity
        decimal unit_price
        varchar reference_number
        text remarks
        timestamp created_at
    }
```

---

## 3. Operational Data Dictionary

### Table 8: warehouse_locations

**Purpose:** Represents the physical storage structure of a warehouse.

Storage hierarchy:

Warehouse → Section → Rack → Shelf → Bin

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Unique location ID |
| company_id | INT | NOT NULL | Company ID |
| warehouse_id | INT | NOT NULL, FK | Parent warehouse |
| section | VARCHAR(50) | NOT NULL | Warehouse section |
| rack | VARCHAR(50) | NOT NULL | Rack number |
| shelf | VARCHAR(50) | NOT NULL | Shelf number |
| bin_code | VARCHAR(50) | NOT NULL | Unique bin identifier within warehouse |
| max_capacity_m3 | DECIMAL(10,4) | NULL, CHECK (> 0) | Maximum bin capacity |
| is_active | BOOLEAN | DEFAULT TRUE, NOT NULL | Location status |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Creation time |
| updated_at | TIMESTAMP | AUTO UPDATE | Last modification |

#### Unique Constraints

- UNIQUE(company_id, warehouse_id, bin_code)
- UNIQUE(company_id, warehouse_id, id)

#### Foreign Keys

- (company_id, warehouse_id) → warehouses(company_id, id)

#### Example

| Section | Rack | Shelf | Bin Code |
| --- | --- | --- | --- |
| Electronics | R01 | S01 | E-R01-S01 |
| Grocery | R02 | S03 | G-R02-S03 |

---

### Table 9: inventory

**Purpose:** Stores the total physical and reserved stock of each product inside a warehouse.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Inventory ID |
| company_id | INT | NOT NULL | Company ID |
| warehouse_id | INT | NOT NULL, FK | Warehouse ID |
| product_id | INT | NOT NULL, FK | Product ID |
| location_id | INT | NULL, FK | Primary storage location |
| quantity | DECIMAL(12,3) | DEFAULT 0, NOT NULL | Physical stock |
| reserved_quantity | DECIMAL(12,3) | DEFAULT 0, NOT NULL | Reserved stock |
| min_stock_level | DECIMAL(12,3) | DEFAULT 10, NOT NULL | Reorder threshold |
| updated_at | TIMESTAMP | AUTO UPDATE | Last stock update |

#### Unique Constraints

- UNIQUE(company_id, warehouse_id, product_id)

#### Foreign Keys

- (company_id, warehouse_id) → warehouses(company_id, id)
- (company_id, product_id) → products(company_id, id)
- (company_id, warehouse_id, location_id) → warehouse_locations(company_id, warehouse_id, id)

#### Check Constraints

```sql
CHECK (quantity >= 0)

CHECK (
    reserved_quantity >= 0
    AND reserved_quantity <= quantity
)

CHECK (min_stock_level >= 0)
```

#### Physical Unreserved Stock

```text
Unreserved Stock = Quantity - Reserved Quantity
```

Example:

- Physical stock = 100
- Reserved stock = 20
- Unreserved stock = 80

Note: Sellable stock may be lower if some batches have expired.

---

### Table 10: inventory_batches

**Purpose:** Tracks individual product batches, expiry dates, reserved stock and acquisition costs.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Batch ID |
| company_id | INT | NOT NULL | Company ID |
| warehouse_id | INT | NOT NULL, FK | Warehouse ID |
| product_id | INT | NOT NULL, FK | Product ID |
| location_id | INT | NULL, FK | Exact storage location |
| batch_number | VARCHAR(100) | NOT NULL | Batch identifier |
| quantity | DECIMAL(12,3) | DEFAULT 0, NOT NULL | Remaining batch quantity |
| reserved_quantity | DECIMAL(12,3) | DEFAULT 0, NOT NULL | Reserved batch stock |
| unit_cost | DECIMAL(12,4) | NOT NULL | Weighted-average acquisition cost |
| manufacturing_date | DATE | NULL | Manufacturing date |
| expiry_date | DATE | NULL | Product expiry date |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Batch creation time |
| updated_at | TIMESTAMP | AUTO UPDATE | Last modification |

#### Unique Constraints

- UNIQUE(company_id, warehouse_id, product_id, batch_number)
- UNIQUE(company_id, warehouse_id, product_id, id)

#### Foreign Keys

- (company_id, warehouse_id) → warehouses(company_id, id)
- (company_id, product_id) → products(company_id, id)
- (company_id, warehouse_id, location_id) → warehouse_locations(company_id, warehouse_id, id)
- (company_id, warehouse_id, product_id) → inventory(company_id, warehouse_id, product_id)

#### Check Constraints

```sql
CHECK (quantity >= 0)

CHECK (
    reserved_quantity >= 0
    AND reserved_quantity <= quantity
)

CHECK (unit_cost >= 0)

CHECK (
    expiry_date IS NULL
    OR manufacturing_date IS NULL
    OR expiry_date >= manufacturing_date
)
```

#### Batch Inventory Value

```text
Batch Value = Quantity × Unit Cost
```

#### Weighted Average Cost

```text
New Unit Cost =
(Existing Quantity × Existing Cost
 + Received Quantity × Received Cost)
/
(Existing Quantity + Received Quantity)
```

#### Example

| Product | Batch | Quantity | Unit Cost | Expiry |
| --- | --- | --- | --- | --- |
| Milk | B001 | 50 | 25.00 | 2027-01-10 |
| Milk | B002 | 100 | 26.00 | 2027-01-15 |

The batch with the earliest valid expiry date is selected first.

---

### Table 11: suppliers

**Purpose:** Stores supplier and vendor information.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Supplier ID |
| company_id | INT | NOT NULL, FK | Owner company |
| name | VARCHAR(150) | NOT NULL | Supplier name |
| contact_person | VARCHAR(100) | NULL | Contact person |
| email | VARCHAR(150) | NULL | Supplier email |
| phone | VARCHAR(20) | NULL | Contact number |
| address | TEXT | NULL | Supplier address |
| is_active | BOOLEAN | DEFAULT TRUE, NOT NULL | Supplier status |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Creation time |
| updated_at | TIMESTAMP | AUTO UPDATE | Last modification |

#### Unique Constraints

- UNIQUE(company_id, name)
- UNIQUE(company_id, id)

#### Foreign Keys

- company_id → companies(id)

---

### Table 12: purchase_orders

**Purpose:** Stores purchase orders created to replenish warehouse stock.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Purchase order ID |
| company_id | INT | NOT NULL | Company ID |
| po_number | VARCHAR(100) | NOT NULL | Purchase order number |
| supplier_id | INT | NOT NULL, FK | Supplier ID |
| warehouse_id | INT | NOT NULL, FK | Receiving warehouse |
| created_by | INT | NOT NULL, FK | User who created order |
| status | ENUM | DEFAULT DRAFT, NOT NULL | Purchase order status |
| order_date | DATE | NOT NULL | Order creation date |
| expected_date | DATE | NULL | Expected delivery |
| total_amount | DECIMAL(12,2) | DEFAULT 0, NOT NULL | Total purchase value |
| notes | TEXT | NULL | Additional information |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Creation time |
| updated_at | TIMESTAMP | AUTO UPDATE | Last modification |

#### Purchase Order Status

```text
DRAFT
ORDERED
PARTIAL
RECEIVED
CANCELLED
```

#### Unique Constraints

- UNIQUE(company_id, po_number)
- UNIQUE(company_id, id)
- UNIQUE(company_id, warehouse_id, id)

#### Foreign Keys

- (company_id, supplier_id) → suppliers(company_id, id)
- (company_id, warehouse_id) → warehouses(company_id, id)
- (company_id, created_by) → users(company_id, id)

#### Check Constraints

```sql
CHECK (total_amount >= 0)

CHECK (
    expected_date IS NULL
    OR expected_date >= order_date
)
```

---

### Table 13: purchase_order_items

**Purpose:** Stores individual products included in a purchase order.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Purchase order item ID |
| company_id | INT | NOT NULL | Company ID |
| purchase_order_id | INT | NOT NULL, FK | Purchase order ID |
| product_id | INT | NOT NULL, FK | Product ID |
| ordered_qty | DECIMAL(12,3) | NOT NULL | Ordered quantity |
| received_qty | DECIMAL(12,3) | DEFAULT 0, NOT NULL | Received quantity |
| unit_cost | DECIMAL(10,2) | NOT NULL | Negotiated purchase cost |

#### Unique Constraints

- UNIQUE(company_id, purchase_order_id, product_id, id)

#### Foreign Keys

- (company_id, purchase_order_id) → purchase_orders(company_id, id)
- (company_id, product_id) → products(company_id, id)

#### Check Constraints

```sql
CHECK (ordered_qty > 0)

CHECK (
    received_qty >= 0
    AND received_qty <= ordered_qty
)

CHECK (unit_cost >= 0)
```

#### Calculations

```text
Pending Quantity = Ordered Quantity - Received Quantity

Line Amount = Ordered Quantity × Unit Cost
```

---

### Table 14: purchase_receipts

**Purpose:** Records actual supplier deliveries and supports partial purchase order fulfillment.

Also known as Goods Received Note (GRN).

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Receipt ID |
| company_id | INT | NOT NULL | Company ID |
| receipt_number | VARCHAR(100) | NOT NULL | GRN number |
| purchase_order_id | INT | NOT NULL, FK | Purchase order ID |
| warehouse_id | INT | NOT NULL | Receiving warehouse |
| received_by | INT | NOT NULL, FK | Receiving user |
| received_date | DATE | NOT NULL | Delivery date |
| supplier_invoice_no | VARCHAR(100) | NULL | Supplier invoice |
| notes | TEXT | NULL | Inspection notes |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Creation time |

#### Unique Constraints

- UNIQUE(company_id, receipt_number)
- UNIQUE(company_id, id)
- UNIQUE(company_id, purchase_order_id, warehouse_id, id)

#### Foreign Keys

- (company_id, warehouse_id, purchase_order_id) → purchase_orders(company_id, warehouse_id, id)
- (company_id, received_by) → users(company_id, id)

#### Example

A warehouse orders 100 laptops.

- First delivery: 60 laptops
- Second delivery: 40 laptops

The system creates two separate purchase receipts.

---

### Table 15: purchase_receipt_items

**Purpose:** Records products and batches received in each delivery.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Receipt item ID |
| company_id | INT | NOT NULL | Company ID |
| purchase_receipt_id | INT | NOT NULL, FK | Receipt ID |
| purchase_order_id | INT | NOT NULL | Purchase order ID |
| purchase_order_item_id | INT | NOT NULL, FK | Purchase order line |
| warehouse_id | INT | NOT NULL | Receiving warehouse |
| product_id | INT | NOT NULL | Received product |
| batch_id | INT | NOT NULL, FK | Inventory batch |
| received_qty | DECIMAL(12,3) | NOT NULL | Received quantity |
| unit_cost | DECIMAL(10,2) | NOT NULL | Actual acquisition cost |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Creation time |

#### Composite Foreign Keys

- (company_id, purchase_order_id, warehouse_id, purchase_receipt_id) → purchase_receipts(company_id, purchase_order_id, warehouse_id, id)
- (company_id, purchase_order_id, product_id, purchase_order_item_id) → purchase_order_items(company_id, purchase_order_id, product_id, id)
- (company_id, warehouse_id, product_id, batch_id) → inventory_batches(company_id, warehouse_id, product_id, id)

#### Check Constraints

```sql
CHECK (received_qty > 0)

CHECK (unit_cost >= 0)
```

---

### Table 16: sales_orders

**Purpose:** Stores customer orders fulfilled by a particular warehouse.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Sales order ID |
| company_id | INT | NOT NULL | Company ID |
| so_number | VARCHAR(100) | NOT NULL | Sales order number |
| warehouse_id | INT | NOT NULL, FK | Dispatch warehouse |
| created_by | INT | NOT NULL, FK | User creating order |
| customer_name | VARCHAR(150) | NOT NULL | Customer name |
| customer_email | VARCHAR(150) | NULL | Customer email |
| status | ENUM | DEFAULT PENDING, NOT NULL | Order status |
| order_date | DATE | NOT NULL | Order date |
| total_amount | DECIMAL(12,2) | DEFAULT 0, NOT NULL | Order value |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Creation time |
| updated_at | TIMESTAMP | AUTO UPDATE | Last modification |

#### Sales Order Status

```text
PENDING
CONFIRMED
SHIPPED
DELIVERED
CANCELLED
```

#### Unique Constraints

- UNIQUE(company_id, so_number)
- UNIQUE(company_id, id)
- UNIQUE(company_id, warehouse_id, id)

#### Foreign Keys

- (company_id, warehouse_id) → warehouses(company_id, id)
- (company_id, created_by) → users(company_id, id)

#### Check Constraints

```sql
CHECK (total_amount >= 0)
```

---

### Table 17: sales_order_items

**Purpose:** Stores individual products included in a sales order.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Sales order item ID |
| company_id | INT | NOT NULL | Company ID |
| sales_order_id | INT | NOT NULL, FK | Sales order ID |
| warehouse_id | INT | NOT NULL | Dispatch warehouse |
| product_id | INT | NOT NULL, FK | Product ID |
| quantity | DECIMAL(12,3) | NOT NULL | Ordered quantity |
| reserved_qty | DECIMAL(12,3) | DEFAULT 0, NOT NULL | Reserved quantity |
| fulfilled_qty | DECIMAL(12,3) | DEFAULT 0, NOT NULL | Shipped quantity |
| unit_price | DECIMAL(10,2) | NOT NULL | Actual selling price |

#### Unique Constraints

- UNIQUE(company_id, sales_order_id, product_id)
- UNIQUE(company_id, warehouse_id, product_id, id)

#### Foreign Keys

- (company_id, warehouse_id, sales_order_id) → sales_orders(company_id, warehouse_id, id)
- (company_id, product_id) → products(company_id, id)

#### Check Constraints

```sql
CHECK (quantity > 0)

CHECK (reserved_qty >= 0)

CHECK (fulfilled_qty >= 0)

CHECK (reserved_qty + fulfilled_qty <= quantity)

CHECK (unit_price >= 0)
```

#### Sales Amount

```text
Line Amount = Quantity × Unit Price
```

---

### Table 18: sales_batch_reservations

**Purpose:** Tracks the exact product batches reserved for each sales order item.

This table prevents incorrect stock deduction when multiple customers order the same product.

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Reservation ID |
| company_id | INT | NOT NULL | Company ID |
| warehouse_id | INT | NOT NULL | Warehouse ID |
| product_id | INT | NOT NULL | Product ID |
| sales_order_item_id | INT | NOT NULL, FK | Sales order item |
| batch_id | INT | NOT NULL, FK | Reserved batch |
| reserved_qty | DECIMAL(12,3) | NOT NULL | Reserved batch quantity |
| created_at | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Reservation time |

#### Unique Constraints

- UNIQUE(sales_order_item_id, batch_id)

#### Composite Foreign Keys

- (company_id, warehouse_id, product_id, sales_order_item_id) → sales_order_items(company_id, warehouse_id, product_id, id)
- (company_id, warehouse_id, product_id, batch_id) → inventory_batches(company_id, warehouse_id, product_id, id)

#### Check Constraints

```sql
CHECK (reserved_qty > 0)
```

#### Example

A customer orders 80 units.

| Batch | Available Stock | Reserved Stock |
| --- | --- | --- |
| B001 | 50 | 50 |
| B002 | 100 | 30 |

The system creates two reservation records for the same sales order item.

Only active reservations are stored in this table.

Reservations are removed after shipment or cancellation. Shipment history remains in stock_transactions.

---

### Table 19: stock_transactions

**Purpose:** Maintains an append-only history of all stock movements.

This table is important for:

- Inventory auditing
- Sales analytics
- Demand forecasting
- Anomaly detection
- Warehouse performance
- Power BI dashboards

| Column | Data Type | Constraints | Description |
| --- | --- | --- | --- |
| id | INT | PK, AUTO_INCREMENT | Transaction ID |
| company_id | INT | NOT NULL | Company ID |
| warehouse_id | INT | NOT NULL, FK | Warehouse ID |
| product_id | INT | NOT NULL, FK | Product ID |
| batch_id | INT | NOT NULL, FK | Affected batch |
| user_id | INT | NOT NULL, FK | Responsible user |
| purchase_order_id | INT | NULL, FK | Related purchase order |
| purchase_receipt_id | INT | NULL, FK | Related receipt |
| sales_order_id | INT | NULL, FK | Related sales order |
| related_transaction_id | INT | NULL, FK | Paired transfer transaction |
| transfer_group_id | VARCHAR(64) | NULL | Transfer reference |
| transaction_type | ENUM | NOT NULL | Movement type |
| quantity | DECIMAL(12,3) | NOT NULL | Signed stock movement |
| unit_price | DECIMAL(10,2) | NULL | Transaction-time price |
| reference_number | VARCHAR(100) | NULL | External reference |
| remarks | TEXT | NULL | Transaction notes |
| created_at | TIMESTAMP | DEFAULT_CURRENT_TIMESTAMP | Transaction time |

#### Transaction Types

| Type | Quantity Sign | Description |
| --- | --- | --- |
| IN | Positive | Stock received |
| OUT | Negative | Non-sales stock removal |
| SALE | Negative | Customer order shipped |
| RETURN | Positive | Accepted customer return |
| DAMAGE | Negative | Damaged or expired stock removed |
| TRANSFER_IN | Positive | Stock received from another warehouse |
| TRANSFER_OUT | Negative | Stock sent to another warehouse |
| ADJUSTMENT | Positive or negative | Inventory correction |

#### Unique Constraints

- UNIQUE(company_id, id)
- UNIQUE(related_transaction_id)

#### Composite Foreign Keys

- (company_id, warehouse_id) → warehouses(company_id, id)
- (company_id, product_id) → products(company_id, id)
- (company_id, warehouse_id, product_id, batch_id) → inventory_batches(company_id, warehouse_id, product_id, id)
- (company_id, user_id) → users(company_id, id)
- (company_id, warehouse_id, purchase_order_id) → purchase_orders(company_id, warehouse_id, id)
- (company_id, purchase_order_id, warehouse_id, purchase_receipt_id) → purchase_receipts(company_id, purchase_order_id, warehouse_id, id)
- (company_id, warehouse_id, sales_order_id) → sales_orders(company_id, warehouse_id, id)
- (company_id, related_transaction_id) → stock_transactions(company_id, id)

#### Check Constraints

```sql
CHECK (
    (
        transaction_type IN (
            'IN',
            'RETURN',
            'TRANSFER_IN'
        )
        AND quantity > 0
    )
    OR
    (
        transaction_type IN (
            'OUT',
            'SALE',
            'DAMAGE',
            'TRANSFER_OUT'
        )
        AND quantity < 0
    )
    OR
    (
        transaction_type = 'ADJUSTMENT'
        AND quantity <> 0
    )
)

CHECK (
    unit_price IS NULL
    OR unit_price >= 0
)

CHECK (
    purchase_receipt_id IS NULL
    OR purchase_order_id IS NOT NULL
)

CHECK (
    transaction_type NOT IN ('DAMAGE', 'ADJUSTMENT')
    OR (
        remarks IS NOT NULL
        AND CHAR_LENGTH(TRIM(remarks)) > 0
    )
)

CHECK (
    transaction_type NOT IN ('TRANSFER_IN', 'TRANSFER_OUT')
    OR (
        transfer_group_id IS NOT NULL
        AND CHAR_LENGTH(TRIM(transfer_group_id)) > 0
    )
)

CHECK (
    (
        transaction_type = 'TRANSFER_IN'
        AND related_transaction_id IS NOT NULL
    )
    OR
    (
        transaction_type <> 'TRANSFER_IN'
        AND related_transaction_id IS NULL
    )
)
```

#### Important Rules

- Never directly update or delete historical stock transactions.
- Incorrect transactions must be corrected using compensating transactions.
- Every stock movement must reference an inventory batch.
- Transfers must contain matching inbound and outbound records.
- SALE transactions must reference a sales order.
- Purchase receipt transactions must reference their purchase order.
- Backend logic must validate transaction references and paired transfers.

---

## 4. Stock Movement Flowchart

```mermaid
flowchart TD
    A[Stock Movement Request] --> B[Validate User and Warehouse Access]
    B --> C[Start MySQL Transaction]
    C --> D[Lock Required Warehouse and Inventory Rows]
    D --> E{Movement Type}

    E -->|Stock IN or Return| F[Validate Capacity and Batch]
    F --> G[Increase Batch Quantity]
    G --> H[Increase Inventory Quantity]
    H --> I[Record Positive Transaction]

    E -->|Stock OUT| J[Select Unexpired FEFO Batches]
    J --> K{Enough Unreserved Stock?}
    K -->|No| X[Rollback Transaction]
    K -->|Yes| L[Deduct Batch Quantity]
    L --> M[Deduct Inventory Quantity]
    M --> N[Record Negative Transaction]

    E -->|Damage or Adjustment| O[Validate Affected Batch]
    O --> P[Update Batch and Inventory]
    P --> Q[Record Signed Transaction]

    I --> Z[Commit Transaction]
    N --> Z
    Q --> Z
```

---

## 5. FEFO Stock Allocation

FEFO stands for **First Expired, First Out**.

Products with the earliest valid expiry date should be allocated first.

### FEFO SQL Query

```sql
SELECT
    id,
    batch_number,
    quantity,
    reserved_quantity,
    expiry_date
FROM inventory_batches
WHERE company_id = ?
    AND warehouse_id = ?
    AND product_id = ?
    AND quantity - reserved_quantity > 0
    AND (
        expiry_date IS NULL
        OR expiry_date >= CURDATE()
    )
ORDER BY
    expiry_date IS NULL ASC,
    expiry_date ASC,
    created_at ASC,
    id ASC
FOR UPDATE;
```

### FEFO Rules

- Expired products cannot be allocated to normal sales.
- Products without expiry dates are selected last.
- Reserved quantities cannot be allocated to another order.
- Expired stock can be removed using DAMAGE or negative ADJUSTMENT.
- Reserved expired stock must be released or reallocated before removal.
- All deductions must happen inside a database transaction.
- The business timezone must be defined consistently for expiry checks.

---

## 6. Sales Order Lifecycle

```mermaid
flowchart TD
    A[Create Sales Order] --> B[PENDING]
    B --> C{Confirm Order?}

    C -->|No - Cancel| X[CANCELLED]
    C -->|Yes| D[Lock Order and Inventory]

    D --> E[Select Unexpired FEFO Batches]
    E --> F{Enough Sellable Stock?}

    F -->|No| G[Rollback and Return Error]
    F -->|Yes| H[Create Batch Reservations]

    H --> I[Increase Reserved Quantities]
    I --> J[CONFIRMED]

    J --> K{Next Action}

    K -->|Cancel| L[Release Exact Batch Reservations]
    L --> M[Clear Reservation Records]
    M --> X

    K -->|Ship| N[Recheck Reserved Batch Expiry]
    N --> O{All Allocated Batches Valid?}

    O -->|No| P[Reject Shipment and Reallocate]
    O -->|Yes| Q[Deduct Physical and Reserved Stock]

    Q --> R[Record SALE Transactions]
    R --> S[Clear Active Reservations]
    S --> T[SHIPPED]
    T --> U[DELIVERED]
```

### Status Rules

| Status | Physical Stock | Reserved Stock |
| --- | --- | --- |
| PENDING | No change | No change |
| CONFIRMED | No change | Increase |
| SHIPPED | Decrease | Decrease |
| DELIVERED | No change | No change |
| CANCELLED | No change | Release if previously confirmed |

### Important Rules

- Confirming an order reserves stock but does not deduct physical stock.
- Shipping deducts both physical and reserved stock.
- Cancelling releases the exact batch allocations.
- Delivered status must not deduct stock again.
- An already shipped order cannot be directly cancelled.
- Returned goods require a separate RETURN transaction.
- The initial version supports full-order shipment only.
- All status changes and stock changes must be atomic.

---

## 7. Purchase Order Lifecycle

```mermaid
flowchart TD
    A[Create Purchase Order] --> B[DRAFT]
    B --> C[Place Order with Supplier]
    C --> D[ORDERED]
    D --> E[Receive Delivery]

    E --> F[Validate Remaining Ordered Quantity]
    F --> G[Check Warehouse and Bin Capacity]
    G --> H[Create Purchase Receipt]
    H --> I[Create Receipt Items]
    I --> J[Create or Update Inventory Batches]
    J --> K[Update Batch Acquisition Cost]
    K --> L[Increase Inventory Quantity]
    L --> M[Record IN Transactions]

    M --> N{Complete Order Received?}
    N -->|No| O[PARTIAL]
    O --> E
    N -->|Yes| P[RECEIVED]
```

### Purchase Order Rules

- Received quantity cannot exceed ordered quantity.
- Each delivery creates a separate purchase receipt.
- A purchase receipt must belong to the correct warehouse and purchase order.
- Actual acquisition cost is stored in purchase_receipt_items.
- Inventory batch cost is updated using weighted-average costing.
- Purchase order status is updated inside the same transaction.
- Received stock cannot be reversed simply by cancelling the purchase order.

---

## 8. Inter-Warehouse Stock Transfer

```mermaid
flowchart TD
    A[Create Transfer Request] --> B[Validate Source and Destination]
    B --> C[Validate Same Company]
    C --> D[Start Database Transaction]
    D --> E[Lock Warehouses in Ascending ID Order]
    E --> F[Lock Source and Destination Inventory]
    F --> G[Select Source FEFO Batches]

    G --> H{Enough Unreserved Stock?}
    H -->|No| X[Rollback Transaction]
    H -->|Yes| I[Check Destination Capacity]

    I --> J{Capacity Available?}
    J -->|No| X
    J -->|Yes| K[Deduct Source Batch and Inventory]

    K --> L[Record TRANSFER_OUT]
    L --> M[Create or Update Destination Batch]
    M --> N[Increase Destination Inventory]
    N --> O[Record TRANSFER_IN]
    O --> P[Link Both Transactions]
    P --> Q[Commit Transaction]
```

### Example

Transfer 50 laptops from Warehouse A to Warehouse B.

| Warehouse | Transaction Type | Quantity | Transfer Group |
| --- | --- | --- | --- |
| Warehouse A | TRANSFER_OUT | -50 | TRF-001 |
| Warehouse B | TRANSFER_IN | +50 | TRF-001 |

### Transfer Rules

- Source and destination must belong to the same company.
- Source and destination warehouses must be different.
- Reserved stock cannot be transferred.
- Both records must use the same transfer_group_id.
- TRANSFER_IN references the corresponding TRANSFER_OUT.
- Both records must have matching products and opposite quantities.
- Batch expiry, manufacturing date and acquisition cost must be preserved.
- Destination capacity must be validated before transferring.
- Both transfer legs must succeed or fail together.
- One transfer group can contain multiple batch-level transfer pairs.
- Transfers must not be counted as sales or supplier purchases.

---

## 9. Warehouse Capacity Management

Warehouse capacity is measured in cubic meters (m³).

### Occupied Capacity

```text
Occupied Capacity =
SUM(Inventory Quantity × Product Unit Capacity)
```

### Remaining Capacity

```text
Remaining Capacity =
Maximum Capacity - Occupied Capacity
```

A negative remaining capacity indicates over-capacity.

### Capacity Utilization

```text
Capacity Utilization (%) =
(Occupied Capacity / Maximum Capacity) × 100
```

### Example

- Maximum warehouse capacity = 1000 m³
- Occupied capacity = 750 m³
- Remaining capacity = 250 m³
- Utilization = 75%

### Capacity Rules

- Use inventory quantity for warehouse-level capacity calculations.
- Use inventory_batches quantity for bin-level capacity calculations.
- Do not join both stock sources in a way that duplicates quantities.
- Reserved stock still occupies physical warehouse capacity.
- Expired stock also occupies capacity until physically removed.
- Lock warehouse rows before checking and changing capacity.
- Reject inbound stock if warehouse or bin capacity would be exceeded.

---

## 10. Inventory Synchronization Rules

The inventory table contains warehouse-level summary quantities.

The inventory_batches table contains batch-level quantities.

Both must remain synchronized.

```text
inventory.quantity
=
SUM(inventory_batches.quantity)
```

```text
inventory.reserved_quantity
=
SUM(inventory_batches.reserved_quantity)
```

```text
inventory_batches.reserved_quantity
=
SUM(sales_batch_reservations.reserved_qty)
```

```text
sales_order_items.reserved_qty
=
SUM(sales_batch_reservations.reserved_qty)
```

### Transaction Management

```sql
START TRANSACTION;

-- Lock required records using SELECT ... FOR UPDATE

-- Validate stock, capacity and permissions

-- Update batch quantities

-- Update inventory summary

-- Insert stock transaction records

COMMIT;
```

If an operation fails:

```sql
ROLLBACK;
```

### Concurrency Rules

- Use the InnoDB storage engine.
- Create missing inventory summary rows before locking them.
- Lock warehouses, order headers, inventory rows and batches consistently.
- Lock multiple rows in a deterministic key order.
- Retry transactions when MySQL reports a deadlock.
- Do not perform stock changes outside database transactions.

---

## 11. Data Analytics and Business KPIs

### Inventory Analytics

| KPI | Calculation |
| --- | --- |
| Physical Stock | SUM(inventory.quantity) |
| Reserved Stock | SUM(inventory.reserved_quantity) |
| Unreserved Stock | Physical Stock - Reserved Stock |
| Sellable Stock | Unreserved quantity in unexpired batches |
| Inventory Value | SUM(batch.quantity × batch.unit_cost) |
| Low Stock Products | Products below warehouse reorder threshold |
| Out of Stock Products | Products with zero sellable stock |

### Warehouse Analytics

| KPI | Calculation |
| --- | --- |
| Occupied Capacity | SUM(quantity × unit_capacity_m3) |
| Remaining Capacity | Maximum Capacity - Occupied Capacity |
| Capacity Utilization | Occupied Capacity / Maximum Capacity × 100 |
| Warehouse Sales | SUM(ABS(SALE quantity) × unit_price) |
| Warehouse Wastage | SUM(ABS(DAMAGE quantity)) |

### Sales Analytics

- Total shipped sales revenue
- Monthly sales revenue
- Top-selling products
- Category-wise sales
- Warehouse-wise sales
- Average order value
- Sales growth percentage
- Product demand trends

### Supplier Analytics

- Total purchase orders
- Total purchase value
- Supplier delivery lead time
- Pending deliveries
- On-time delivery percentage
- Partial delivery frequency
- Supplier-wise acquisition costs

### Expiry Analytics

| Risk Level | Days to Expiry |
| --- | --- |
| EXPIRED | Less than 0 |
| CRITICAL | 0–7 |
| HIGH | 8–30 |
| MODERATE | 31–90 |
| SAFE | More than 90 |
| NO_EXPIRY | NULL |

```sql
DATEDIFF(expiry_date, CURDATE())
```

### Expiry Risk Value

```text
Expiry Risk Value =
Remaining Batch Quantity × Batch Unit Cost
```

Expiry valuation includes reserved stock because it is still physically present.

### Analytics Rules

- Use actual transaction-time prices for sales revenue.
- Use batch acquisition costs for current inventory valuation.
- Exclude warehouse transfers from sales and purchase metrics.
- Keep physical stock and sellable stock separate.
- Do not count the same stock movement twice.
- Do not sum quantities across incompatible units such as kilograms and laptops without grouping by product or unit.

---

## 12. Machine Learning Applications

| ML Feature | Required Data |
| --- | --- |
| Demand Forecasting | Historical SALE transactions |
| Stock Prediction | Inventory and historical stock movements |
| Expiry Risk Prediction | Batch quantities, expiry dates and sales history |
| Anomaly Detection | Stock transactions and adjustments |
| Smart Picking | Warehouse locations and sales reservations |
| Supplier Performance | Purchase orders and purchase receipts |
| Warehouse Performance | Sales, inventory, capacity and wastage |

### Recommended ML Dataset Fields

- transaction_date
- company_id
- warehouse_id
- product_id
- category_id
- transaction_type
- quantity
- unit_price
- batch_id
- expiry_date
- warehouse_capacity
- stock_level

Historical stock levels and capacity features must be reconstructed from historical records or collected as dated snapshots. Current inventory values must not be treated as historical values.

---

## 13. Recommended Database Indexes

### Inventory Batches

```sql
CREATE INDEX idx_batches_fefo
ON inventory_batches (
    company_id,
    warehouse_id,
    product_id,
    expiry_date,
    created_at,
    id
);
```

### Warehouse Stock Transactions

```sql
CREATE INDEX idx_transactions_warehouse_date
ON stock_transactions (
    company_id,
    warehouse_id,
    created_at
);
```

### Product Stock Transactions

```sql
CREATE INDEX idx_transactions_product_date
ON stock_transactions (
    company_id,
    product_id,
    created_at
);
```

### Warehouse Transfers

```sql
CREATE INDEX idx_transfer_group
ON stock_transactions (
    company_id,
    transfer_group_id
);
```

### Batch Reservations

```sql
CREATE INDEX idx_reservations_batch
ON sales_batch_reservations (
    batch_id
);
```

Avoid creating duplicate indexes where an existing primary, unique or foreign key index already provides the required access path.

---

## 14. Security and Multi-Tenant Isolation

### Company-Level Isolation

Every company must only access its own data.

Composite foreign keys prevent records from referencing products, warehouses or users belonging to another company.

### Warehouse-Level Isolation

Warehouse Managers and Warehouse Staff must only access warehouses assigned to them.

### Authorization Rules

- Validate JWT authentication.
- Check whether the user is active.
- Check whether the company is active.
- Check the user's role.
- Verify warehouse assignment.
- Verify company ownership.
- Validate permissions before every operation.
- Never trust company_id supplied directly by the frontend.
- Derive company_id from the authenticated user context.
- Use parameterized SQL queries.
- Never store plain-text passwords.

### Role Permissions

| Feature | Admin | Manager | Staff |
| --- | --- | --- | --- |
| Manage Company | Yes | No | No |
| Create Warehouse | Yes | No | No |
| Manage Users | Yes | No | No |
| Manage Products | Yes | Assigned permissions | No |
| Manage Inventory | Yes | Assigned warehouse | Assigned operations |
| Create Purchase Orders | Yes | Assigned warehouse | No |
| Receive Stock | Yes | Assigned warehouse | Assigned warehouse |
| Process Sales | Yes | Assigned warehouse | Assigned warehouse |
| View Analytics | All warehouses | Assigned warehouses | Limited |
| Approve Adjustments | Yes | Assigned warehouse | No |

Composite foreign keys do not replace backend authorization.

---

## 15. Database Implementation Standards

### MySQL Requirements

- MySQL 8.0.16 or newer
- InnoDB storage engine
- utf8mb4 character set
- Matching foreign key data types and signedness
- Explicit primary and foreign keys
- Composite unique constraints
- Valid CHECK constraints
- Strict SQL mode

### Timestamp Standards

```sql
created_at TIMESTAMP
NOT NULL
DEFAULT CURRENT_TIMESTAMP
```

```sql
updated_at TIMESTAMP
NOT NULL
DEFAULT CURRENT_TIMESTAMP
ON UPDATE CURRENT_TIMESTAMP
```

Store timestamps consistently in UTC and configure the application business timezone.

### Foreign Key Standards

The Day 2 core tables must contain:

```text
users:
UNIQUE(company_id, id)

warehouses:
UNIQUE(company_id, id)

products:
UNIQUE(company_id, id)
```

Additional core-table relationships must also enforce company ownership, including warehouse_users and product categories.

### Delete Rules

- Use ON DELETE RESTRICT for historical business records.
- Use soft deletion through is_active where appropriate.
- Do not delete historical products, warehouses or users referenced by transactions.
- Restrict UPDATE and DELETE permissions on stock_transactions.
- Correct ledger errors using compensating entries.

### Quantity Standards

```sql
DECIMAL(12,3)
```

Supports:

- Whole products
- Kilograms
- Liters
- Other fractional units

The backend must reject fractional quantities for products sold only as whole units.

### Financial Standards

- Use DECIMAL instead of FLOAT for money.
- Preserve actual purchase and selling prices.
- Calculate order totals from order items.
- Update stored totals within the same database transaction.
- Use weighted-average batch costing.
- Preserve receipt-level acquisition costs for auditing.

---

## 16. Initial Version Design Decisions

To keep the first version manageable:

1. One product batch occupies one bin per warehouse.
2. Batch costing uses the weighted-average method.
3. Sales orders are shipped completely, not partially.
4. Purchase orders support partial deliveries.
5. Active sales reservations are removed after shipment or cancellation.
6. Stock transactions preserve historical stock movements.
7. Warehouse transfers are atomic and immediately completed.
8. Advanced multi-bin batch storage and partial shipments can be implemented later.

---

## 17. Database Testing Checklist

- [ ] Prevent negative inventory quantities.
- [ ] Prevent negative reserved quantities.
- [ ] Prevent reservations greater than physical stock.
- [ ] Prevent cross-company warehouse access.
- [ ] Prevent cross-company product references.
- [ ] Prevent cross-warehouse batch references.
- [ ] Prevent expired products from being sold.
- [ ] Prevent duplicate product batches.
- [ ] Prevent receiving more than ordered quantity.
- [ ] Prevent warehouse capacity overflow.
- [ ] Test partial purchase receipts.
- [ ] Test sales order confirmation.
- [ ] Test sales order cancellation.
- [ ] Test sales order shipment.
- [ ] Test linked warehouse transfers.
- [ ] Test damaged and expired stock removal.
- [ ] Test weighted-average batch costing.
- [ ] Test concurrent sales reservations.
- [ ] Test transaction rollback.
- [ ] Verify inventory and batch synchronization.
- [ ] Verify active batch reservation totals.
- [ ] Verify stock transaction reconciliation.
- [ ] Verify analytics calculations.

---

## 18. Final Database Structure

### Core Tables — Day 2

1. companies
2. roles
3. users
4. warehouses
5. warehouse_users
6. categories
7. products

### Operational Tables — Day 3

8. warehouse_locations
9. inventory
10. inventory_batches
11. suppliers
12. purchase_orders
13. purchase_order_items
14. purchase_receipts
15. purchase_receipt_items
16. sales_orders
17. sales_order_items
18. sales_batch_reservations
19. stock_transactions

### Total Database Tables: 19

---

## 19. Next Step — Phase 1 (Day 4)

Convert this database design into executable MySQL code.

### Required Folder Structure

```text
Inventra-AI/
├── docs/
│   ├── 01_project_overview.md
│   ├── 02_requirements.md
│   ├── 03_core_database_design.md
│   └── 04_operational_database_design.md
├── database/
│   ├── schema.sql
│   ├── views.sql
│   ├── seed.sql
│   └── test_queries.sql
├── frontend/
├── backend/
├── analytics/
├── machine-learning/
└── README.md
```

### Upcoming Tasks

- [x] Day 1: Project Planning and Requirements
- [x] Day 2: Core Database Design
- [x] Day 3: Operational Database Design
- [ ] Day 4: MySQL Schema Implementation
- [ ] Day 5: Sample Data and Analytical Views
- [ ] Day 6: Database Testing and Validation
- [ ] Phase 2: Backend Development

---

## Conclusion

The Inventra AI database is designed to support multi-company warehouse management, inventory tracking, expiry management, supplier management, sales reservations, warehouse transfers, Data Analytics and Machine Learning.

The database contains 19 planned relational tables with primary keys, composite foreign keys, unique constraints, check constraints and recommended indexes.

The next step is to implement the database schema in MySQL Workbench and validate all relationships and business rules.

**Document Status:** Database Design Completed — Implementation and Testing Pending.

**Version:** 2.0

**Project:** Inventra AI
