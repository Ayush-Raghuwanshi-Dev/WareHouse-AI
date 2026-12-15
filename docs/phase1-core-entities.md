# Phase 1 (Day 2): Core Database Entities & Business Rules

This document defines the **7 foundational MySQL tables** for **Inventra AI**—covering multi-tenancy, authentication, role-based access control (RBAC), warehouses, and the master product catalog.

---

## 1. Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    COMPANIES ||--o{ USERS : "employs"
    COMPANIES ||--o{ WAREHOUSES : "owns"
    COMPANIES ||--o{ CATEGORIES : "defines"
    COMPANIES ||--o{ PRODUCTS : "manages"

    ROLES ||--o{ USERS : "assigned_to"

    USERS ||--o{ WAREHOUSE_USERS : "mapped_via"
    WAREHOUSES ||--o{ WAREHOUSE_USERS : "mapped_via"

    CATEGORIES ||--o{ PRODUCTS : "groups"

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
        decimal max_capacity
        decimal capacity_warning_threshold
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }

    WAREHOUSE_USERS {
        int id PK
        int warehouse_id FK
        int user_id FK
        timestamp assigned_at
    }

    CATEGORIES {
        int id PK
        int company_id FK
        varchar name
        text description
    }

    PRODUCTS {
        int id PK
        int company_id FK
        int category_id FK
        varchar sku UK
        varchar name
        text description
        varchar unit
        decimal unit_capacity
        decimal cost_price
        decimal selling_price
        int min_stock_level
        varchar barcode UK
        varchar qr_code UK
        boolean is_active
        timestamp created_at
        timestamp updated_at
    }
```

---

## 2. Access Control & Multi-Tenant Logic Flowchart

How Inventra AI verifies every request before touching warehouse or product data:

```mermaid
flowchart TD
    A[User Logs In with Email & Password] --> B{Verify bcrypt Hash & is_active = TRUE?}
    B -->|No| C[Reject: 401 Unauthorized]
    B -->|Yes| D[Issue JWT with user_id, company_id, role_id]

    D --> E[User Sends API Request with JWT]
    E --> F[Filter ALL Queries by company_id]
    F --> G{Check User Role}

    G -->|ADMIN| H[Full Access to All Company Warehouses & Analytics]
    G -->|WAREHOUSE_MANAGER| I[Check warehouse_users Mapping]
    G -->|WAREHOUSE_STAFF| J[Check warehouse_users Mapping]

    I --> K[Manage Inventory, POs & Reports for Assigned Warehouses]
    J --> L[Scan Barcodes, Stock-In/Out & Damage Logs Only]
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
| `is_active` | `BOOLEAN` | `DEFAULT TRUE` | Soft-delete flag |
| `created_at` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `ON UPDATE CURRENT_TIMESTAMP` | Audit update time |

### 2. `roles` (RBAC Permissions)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique role identifier |
| `name` | `VARCHAR(50)` | `UNIQUE, NOT NULL` | `ADMIN`, `WAREHOUSE_MANAGER`, `WAREHOUSE_STAFF` |
| `description` | `VARCHAR(255)` | `NULL` | Summary of role permissions |

### 3. `users` (Authentication)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique user identifier |
| `company_id` | `INT` | `FK -> companies.id` | Isolates user to their company |
| `role_id` | `INT` | `FK -> roles.id` | Controls RBAC access |
| `full_name` | `VARCHAR(100)` | `NOT NULL` | Display name |
| `email` | `VARCHAR(150)` | `UNIQUE, NOT NULL` | Login email |
| `password_hash` | `VARCHAR(255)` | `NOT NULL` | `bcrypt` hashed password (never plain text) |
| `is_active` | `BOOLEAN` | `DEFAULT TRUE` | Deactivate user without losing audit history |
| `created_at` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `ON UPDATE CURRENT_TIMESTAMP` | Audit update time |

### 4. `warehouses` (Multi-Warehouse Core)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique warehouse identifier |
| `company_id` | `INT` | `FK -> companies.id` | Owner company |
| `warehouse_code` | `VARCHAR(50)` | `UNIQUE (per company)` | Short code (e.g., `WH-001`) |
| `name` | `VARCHAR(150)` | `NOT NULL` | Warehouse name (e.g., Indore Hub) |
| `location` | `VARCHAR(255)` | `NOT NULL` | City / physical address |
| `max_capacity` | `DECIMAL(12,2)` | `NOT NULL` | Total storage capacity in standard units |
| `capacity_warning_threshold` | `DECIMAL(5,2)` | `DEFAULT 85.00` | Alert threshold (%) |
| `is_active` | `BOOLEAN` | `DEFAULT TRUE` | Soft-delete flag |
| `created_at` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `ON UPDATE CURRENT_TIMESTAMP` | Audit update time |

### 5. `warehouse_users` (Many-to-Many Assignment)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Mapping ID |
| `warehouse_id` | `INT` | `FK -> warehouses.id` | Assigned warehouse |
| `user_id` | `INT` | `FK -> users.id` | Assigned manager or staff |
| `assigned_at` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Assignment timestamp |
| *Composite* | — | `UNIQUE(warehouse_id, user_id)` | Prevents duplicate assignments |

### 6. `categories` (Product Grouping)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique category ID |
| `company_id` | `INT` | `FK -> companies.id` | Owner company |
| `name` | `VARCHAR(100)` | `UNIQUE (per company)` | Category name (e.g., Electronics, Pharma) |
| `description` | `TEXT` | `NULL` | Optional category notes |

### 7. `products` (Master Product Catalog)
| Column | Type | Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `INT` | `PK, AUTO_INCREMENT` | Unique product ID |
| `company_id` | `INT` | `FK -> companies.id` | Owner company |
| `category_id` | `INT` | `FK -> categories.id` | Product category |
| `sku` | `VARCHAR(100)` | `UNIQUE (per company)` | Stock Keeping Unit |
| `name` | `VARCHAR(150)` | `NOT NULL` | Product name |
| `description` | `TEXT` | `NULL` | Product specifications |
| `unit` | `VARCHAR(30)` | `NOT NULL` | Unit of measure (`pcs`, `kg`, `box`, `liter`) |
| `unit_capacity` | `DECIMAL(10,2)` | `NOT NULL` | Storage capacity consumed by 1 unit |
| `cost_price` | `DECIMAL(10,2)` | `NOT NULL` | Purchase cost (uses `DECIMAL`, never `FLOAT`) |
| `selling_price` | `DECIMAL(10,2)` | `NOT NULL` | Sale price (uses `DECIMAL`, never `FLOAT`) |
| `min_stock_level` | `INT` | `DEFAULT 10` | Low-stock alert trigger |
| `barcode` | `VARCHAR(100)` | `UNIQUE` | Scannable barcode |
| `qr_code` | `VARCHAR(255)` | `UNIQUE` | Scannable QR code |
| `is_active` | `BOOLEAN` | `DEFAULT TRUE` | Soft-delete flag |
| `created_at` | `TIMESTAMP` | `DEFAULT CURRENT_TIMESTAMP` | Audit creation time |
| `updated_at` | `TIMESTAMP` | `ON UPDATE CURRENT_TIMESTAMP` | Audit update time |

---

## 4. Quick Revision: Key Design Rules

1. **Why is `occupied_capacity` NOT a column in `warehouses`?**
   It is calculated dynamically from real inventory:
   `Capacity Utilization (%) = (SUM(quantity * unit_capacity) / max_capacity) × 100`
   This guarantees the dashboard never drifts out of sync with actual stock.
2. **Why are `quantity` and `expiry_date` NOT in `products`?**
   `products` is only the *catalog*. One product can exist in multiple warehouses with different stock counts and multiple expiry batches (designed in Day 3).
3. **Why `is_active` instead of `DELETE`?**
   Deleting a warehouse, product, or user breaks historical transaction logs and Power BI reports. Soft deletes preserve data integrity.
4. **Why `DECIMAL(10,2)` for prices?**
   `FLOAT` causes floating-point rounding errors in financial calculations. `DECIMAL` stores exact monetary values.