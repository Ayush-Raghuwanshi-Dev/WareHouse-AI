# Phase 1 (Day 2): Core Database Entities & Business Rules (Revised)

This document defines the **7 foundational MySQL 8.0+ tables** for **Inventra AI**—covering strict multi-tenant isolation, authentication, role-based access control (RBAC), cubic-meter (`m³`) warehouse capacity, and the master product catalog.

---

## 1. Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    COMPANIES ||--o{ USERS : "employs"
    COMPANIES ||--o{ WAREHOUSES : "owns"
    COMPANIES ||--o{ CATEGORIES : "defines"
    COMPANIES ||--o{ PRODUCTS : "manages"

    ROLES ||--o{ USERS : "assigned_to"

    USERS ||--o{ WAREHOUSE_USERS : "mapped_same_company"
    WAREHOUSES ||--o{ WAREHOUSE_USERS : "mapped_same_company"

    CATEGORIES ||--o{ PRODUCTS : "groups_same_company"

    COMPANIES {
        int id PK
        varchar name
        varchar email UK
        varchar phone
        text address
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    ROLES {
        int id PK
        varchar name UK
        varchar description
    }

    USERS {
        int id PK
        int company_id FK
        int role_id FK
        varchar full_name
        varchar email UK
        varchar password_hash
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    WAREHOUSES {
        int id PK
        int company_id FK
        varchar warehouse_code UK
        varchar name
        varchar location
        decimal max_capacity_m3
        decimal capacity_warning_threshold
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    WAREHOUSE_USERS {
        int id PK
        int company_id FK
        int warehouse_id FK
        int user_id FK
        timestamp assigned_at
    }

    CATEGORIES {
        int id PK
        int company_id FK
        varchar name UK
        text description
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    PRODUCTS {
        int id PK
        int company_id FK
        int category_id FK
        varchar sku UK
        varchar name
        text description
        varchar unit
        decimal unit_capacity_m3
        decimal cost_price
        decimal selling_price
        varchar barcode UK
        varchar qr_code UK
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }
```

---

## 2. Authentication & Multi-Tenant Authorization Flowchart

How Inventra AI authenticates users and enforces company, role, and warehouse permissions on every API request:

```mermaid
flowchart TD
    A["User Logs In with Email & Password"] --> B{"Verify bcrypt Hash & User + Company Active?"}
    B -->|No| C["Reject: 401 Unauthorized"]
    B -->|Yes| D["Issue Short-Lived JWT (user_id, company_id, role_id)"]

    D --> E["User Sends API Request with JWT"]
    E --> F{"Is JWT Valid & Not Expired?"}
    F -->|No| G["Reject: 401 Unauthorized"]
    F -->|Yes| H["Scope ALL SQL Queries by JWT company_id"]

    H --> I{"Check Role & Warehouse Permission"}
    I -->|Unauthorized Role or Warehouse| J["Reject: 403 Forbidden"]
    I -->|ADMIN| K["Full Access to All Company Warehouses & Analytics"]
    I -->|WAREHOUSE_MANAGER| L{"Verify (company_id, warehouse_id, user_id) in warehouse_users"}
    I -->|WAREHOUSE_STAFF| M{"Verify (company_id, warehouse_id, user_id) in warehouse_users"}

    L -->|Assigned| N["Manage Inventory, Batches, POs & Reports for Assigned Warehouses"]
    M -->|Assigned| O["Scan Barcodes/QR, Stock-In/Out & Damage Logs Only"]
```

---

## 3. Core Data Dictionary

### 1. `companies` (Multi-Tenant Root)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique company identifier |
| `name` | `VARCHAR(150)` | `NOT NULL` | Company name |
| `email` | `VARCHAR(150)` | `UNIQUE, NOT NULL` | Official company email |
| `phone` | `VARCHAR(20)` | `NULL` | Contact number |
| `address` | `TEXT` | `NULL` | Headquarters address |
| `is_active` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Soft-delete flag |
| `created_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Audit update time |

### 2. `roles` (RBAC Permissions)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique role identifier |
| `name` | `VARCHAR(50)` | `UNIQUE, NOT NULL` | `ADMIN`, `WAREHOUSE_MANAGER`, `WAREHOUSE_STAFF` |
| `description` | `VARCHAR(255)` | `NULL` | Summary of role permissions |

### 3. `users` (Authentication & Tenant Ownership)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique user identifier |
| `company_id` | `INT` | `FK -> companies.id, NOT NULL` | Isolates user to their company |
| `role_id` | `INT` | `FK -> roles.id, NOT NULL` | Controls RBAC access |
| `full_name` | `VARCHAR(100)` | `NOT NULL` | Display name |
| `email` | `VARCHAR(150)` | `UNIQUE (Global), NOT NULL` | Globally unique login email |
| `password_hash` | `VARCHAR(255)` | `NOT NULL` | `bcrypt` hashed password (never plain text) |
| `is_active` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Deactivate user without losing audit history |
| `created_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Audit update time |
| *Composite* | — | `UNIQUE(company_id, id)` | Enables tenant-safe composite FK in child tables |

### 4. `warehouses` (Multi-Warehouse Core)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique warehouse identifier |
| `company_id` | `INT` | `FK -> companies.id, NOT NULL` | Owner company |
| `warehouse_code` | `VARCHAR(50)` | `UNIQUE(company_id, warehouse_code), NOT NULL` | Company-scoped code (e.g., `WH-001`) |
| `name` | `VARCHAR(150)` | `NOT NULL` | Warehouse name (e.g., Indore Hub) |
| `location` | `VARCHAR(255)` | `NOT NULL` | City / physical address |
| `max_capacity_m3` | `DECIMAL(12,2)` | `NOT NULL, CHECK (> 0)` | Total storage capacity in cubic meters (`m³`) |
| `capacity_warning_threshold` | `DECIMAL(5,2)` | `NOT NULL DEFAULT 85.00` | Alert threshold (%) |
| `is_active` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Soft-delete flag |
| `created_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Audit update time |
| *Composite* | — | `UNIQUE(company_id, id)` | Enables tenant-safe composite FK in child tables |

### 5. `warehouse_users` (Tenant-Safe Warehouse Assignments)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Mapping ID |
| `company_id` | `INT` | `NOT NULL` | Enforces same-company assignment |
| `warehouse_id` | `INT` | `COMPOSITE FK -> warehouses(company_id, id)` | Assigned warehouse (same company only) |
| `user_id` | `INT` | `COMPOSITE FK -> users(company_id, id)` | Assigned manager or staff (same company only) |
| `assigned_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Assignment timestamp |
| *Composite* | — | `UNIQUE(company_id, warehouse_id, user_id)` | Prevents duplicate assignments |

### 6. `categories` (Product Grouping)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique category ID |
| `company_id` | `INT` | `FK -> companies.id, NOT NULL` | Owner company |
| `name` | `VARCHAR(100)` | `UNIQUE(company_id, name), NOT NULL` | Company-scoped category name |
| `description` | `TEXT` | `NULL` | Optional category notes |
| `is_active` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Soft-delete flag |
| `created_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Audit update time |
| *Composite* | — | `UNIQUE(company_id, id)` | Enables tenant-safe composite FK in `products` |

### 7. `products` (Master Product Catalog)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique product ID |
| `company_id` | `INT` | `FK -> companies.id, NOT NULL` | Owner company |
| `category_id` | `INT` | `COMPOSITE FK -> categories(company_id, id)` | Product category (same company only) |
| `sku` | `VARCHAR(100)` | `UNIQUE(company_id, sku), NOT NULL` | Company-scoped Stock Keeping Unit |
| `name` | `VARCHAR(150)` | `NOT NULL` | Product name |
| `description` | `TEXT` | `NULL` | Product specifications |
| `unit` | `VARCHAR(30)` | `NOT NULL` | Unit of measure (`pcs`, `kg`, `box`, `liter`) |
| `unit_capacity_m3` | `DECIMAL(10,4)` | `NOT NULL, CHECK (> 0)` | Storage volume consumed by 1 unit in `m³` |
| `cost_price` | `DECIMAL(10,2)` | `NOT NULL, CHECK (>= 0)` | Default catalog purchase cost |
| `selling_price` | `DECIMAL(10,2)` | `NOT NULL, CHECK (>= 0)` | Default catalog sale price |
| `barcode` | `VARCHAR(100)` | `UNIQUE(company_id, barcode), NULL` | Company-scoped manufacturer/internal barcode |
| `qr_code` | `VARCHAR(150)` | `UNIQUE(company_id, qr_code), NULL` | Company-scoped text payload (rendered as QR in UI) |
| `is_active` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Soft-delete flag |
| `created_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Audit update time |
| *Composite* | — | `UNIQUE(company_id, id)` | Enables tenant-safe composite FK in future tables |

---

## 4. Quick Revision: Key Design Rules

1. **Why use Composite Foreign Keys `(company_id, ...)`?**
   Standard foreign keys only check if an ID exists—they would allow a Company A user to be assigned to a Company B warehouse. Composite FKs (`(company_id, warehouse_id)` and `(company_id, user_id)`) physically block cross-company links inside MySQL.
2. **Why is `occupied_capacity` NOT a column in `warehouses`?**
   It is calculated dynamically in cubic meters (`m³`) from real inventory:
   `Capacity Utilization (%) = (SUM(quantity × unit_capacity_m3) / max_capacity_m3) × 100`
   This guarantees dashboards never drift out of sync with actual stock.
3. **Why were `min_stock_level`, `quantity`, and `expiry_date` kept out of `products`?**
   `products` is only the master catalog.
   - `quantity` and warehouse-specific `min_stock_level` live in `inventory` (Indore can alert at `10` units while Jabalpur alerts at `20`).
   - `manufacturing_date` and `expiry_date` live in `inventory_batches` to support multiple lots and **FEFO (First Expiry, First Out)**.
4. **Why are `sku`, `warehouse_code`, `barcode`, and `qr_code` company-scoped while `users.email` is global?**
   Multiple companies can create `WH-001` or stock the same manufacturer barcode without blocking each other, while global `users.email` lets users log in with just email + password. Also, `qr_code` stores a lightweight text identifier—never an image file.
5. **Why `is_active` + `ON DELETE RESTRICT` + `DECIMAL`?**
   Soft deletes (`is_active`) and `ON DELETE RESTRICT` protect historical transactions for Power BI and ML models, while `DECIMAL(10,2)` and `DECIMAL(10,4)` eliminate floating-point rounding errors.
6. **HTTP `401` vs. `403`:**
   - `401 Unauthorized` = Not logged in, invalid JWT, or expired JWT.
   - `403 Forbidden` = Logged in with a valid JWT, but lacking the required role or `warehouse_users` assignment.