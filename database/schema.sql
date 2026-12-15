-- ============================================
-- Project: Inventra AI
-- Phase 1 Day 4: Database Implementation
-- Database: MySQL
-- Total Planned Tables: 19
-- ============================================

CREATE DATABASE IF NOT EXISTS inventra_ai
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE inventra_ai;

-- ============================================
-- TABLE 1: COMPANIES
-- Purpose: Multi-company management
-- ============================================

CREATE TABLE IF NOT EXISTS companies (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(20),
    address TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================
-- TABLE 2: ROLES
-- Purpose: Role-Based Access Control (RBAC)
-- ============================================

CREATE TABLE IF NOT EXISTS roles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

-- ============================================
-- TABLE 3: USERS
-- Purpose: Authentication and Authorization
-- ============================================

CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    role_id INT NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, id),

    CONSTRAINT fk_users_company
        FOREIGN KEY (company_id)
        REFERENCES companies(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_users_role
        FOREIGN KEY (role_id)
        REFERENCES roles(id)
        ON DELETE RESTRICT

) ENGINE=InnoDB;

-- ============================================
-- TABLE 4: WAREHOUSES
-- Purpose: Multi-Warehouse Management
-- ============================================

CREATE TABLE IF NOT EXISTS warehouses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    warehouse_code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    location VARCHAR(255) NOT NULL,

    max_capacity_m3 DECIMAL(12,4) NOT NULL,

    capacity_warning_threshold DECIMAL(5,2)
        NOT NULL DEFAULT 80.00,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, id),
    UNIQUE (company_id, warehouse_code),

    CONSTRAINT fk_warehouses_company
        FOREIGN KEY (company_id)
        REFERENCES companies(id)
        ON DELETE RESTRICT,

    CHECK (max_capacity_m3 > 0),

    CHECK (
        capacity_warning_threshold > 0
        AND capacity_warning_threshold <= 100
    )

) ENGINE=InnoDB;

-- ============================================
-- TABLE 5: WAREHOUSE_USERS
-- Purpose: Warehouse User Assignments
-- ============================================

CREATE TABLE IF NOT EXISTS warehouse_users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    user_id INT NOT NULL,

    assigned_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (warehouse_id, user_id),

    CONSTRAINT fk_warehouse_users_warehouse
        FOREIGN KEY (company_id, warehouse_id)
        REFERENCES warehouses(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_warehouse_users_user
        FOREIGN KEY (company_id, user_id)
        REFERENCES users(company_id, id)
        ON DELETE RESTRICT

) ENGINE=InnoDB;

-- ============================================
-- TABLE 6: CATEGORIES
-- Purpose: Product Category Management
-- ============================================

CREATE TABLE IF NOT EXISTS categories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    description TEXT,

    UNIQUE (company_id, id),
    UNIQUE (company_id, name),

    CONSTRAINT fk_categories_company
        FOREIGN KEY (company_id)
        REFERENCES companies(id)
        ON DELETE RESTRICT

) ENGINE=InnoDB;

-- ============================================
-- TABLE 7: PRODUCTS
-- Purpose: Product Catalog Management
-- ============================================

CREATE TABLE IF NOT EXISTS products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    category_id INT NOT NULL,

    sku VARCHAR(100) NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT,

    unit VARCHAR(30) NOT NULL DEFAULT 'piece',
    unit_capacity_m3 DECIMAL(12,6) NOT NULL,

    cost_price DECIMAL(10,2) NOT NULL,
    selling_price DECIMAL(10,2) NOT NULL,

    barcode VARCHAR(100),
    qr_code VARCHAR(255),

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, id),
    UNIQUE (company_id, sku),
    UNIQUE (company_id, barcode),

    CONSTRAINT fk_products_company
        FOREIGN KEY (company_id)
        REFERENCES companies(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_products_category
        FOREIGN KEY (company_id, category_id)
        REFERENCES categories(company_id, id)
        ON DELETE RESTRICT,

    CHECK (unit_capacity_m3 > 0),
    CHECK (cost_price >= 0),
    CHECK (selling_price >= 0)

) ENGINE=InnoDB;

-- ============================================
-- TABLE 8: WAREHOUSE_LOCATIONS
-- Purpose: Digital Warehouse Map
-- ============================================

CREATE TABLE IF NOT EXISTS warehouse_locations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    warehouse_id INT NOT NULL,

    section VARCHAR(50) NOT NULL,
    rack VARCHAR(50) NOT NULL,
    shelf VARCHAR(50) NOT NULL,
    bin_code VARCHAR(50) NOT NULL,

    max_capacity_m3 DECIMAL(10,4),

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, warehouse_id, bin_code),
    UNIQUE (company_id, warehouse_id, id),

    CONSTRAINT fk_locations_warehouse
        FOREIGN KEY (company_id, warehouse_id)
        REFERENCES warehouses(company_id, id)
        ON DELETE RESTRICT,

    CHECK (
        max_capacity_m3 IS NULL
        OR max_capacity_m3 > 0
    )

) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS inventory (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    product_id INT NOT NULL,
    location_id INT NULL,

    quantity DECIMAL(12,3) NOT NULL DEFAULT 0,

    reserved_quantity DECIMAL(12,3)
        NOT NULL DEFAULT 0,

    min_stock_level DECIMAL(12,3)
        NOT NULL DEFAULT 10,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, warehouse_id, product_id),

    CONSTRAINT fk_inventory_warehouse
        FOREIGN KEY (company_id, warehouse_id)
        REFERENCES warehouses(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_inventory_product
        FOREIGN KEY (company_id, product_id)
        REFERENCES products(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_inventory_location
        FOREIGN KEY (company_id, warehouse_id, location_id)
        REFERENCES warehouse_locations(company_id, warehouse_id, id)
        ON DELETE RESTRICT,

    CHECK (quantity >= 0),

    CHECK (
        reserved_quantity >= 0
        AND reserved_quantity <= quantity
    ),

    CHECK (min_stock_level >= 0)

) ENGINE=InnoDB;

-- TABLE 10: INVENTORY_BATCHES
-- Purpose: Batch Tracking and Expiry Management

CREATE TABLE IF NOT EXISTS inventory_batches (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    product_id INT NOT NULL,
    location_id INT NULL,

    batch_number VARCHAR(100) NOT NULL,

    quantity DECIMAL(12,3) NOT NULL DEFAULT 0,

    reserved_quantity DECIMAL(12,3)
        NOT NULL DEFAULT 0,

    unit_cost DECIMAL(12,4) NOT NULL,

    manufacturing_date DATE,
    expiry_date DATE,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (
        company_id, warehouse_id,
        product_id, batch_number
    ),

    UNIQUE (
        company_id, warehouse_id,
        product_id, id
    ),

    CONSTRAINT fk_batches_inventory
        FOREIGN KEY (
            company_id, warehouse_id, product_id
        )
        REFERENCES inventory(
            company_id, warehouse_id, product_id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_batches_location
        FOREIGN KEY (
            company_id, warehouse_id, location_id
        )
        REFERENCES warehouse_locations(
            company_id, warehouse_id, id
        )
        ON DELETE RESTRICT,

    CHECK (quantity >= 0),

    CHECK (
        reserved_quantity >= 0
        AND reserved_quantity <= quantity
    ),

    CHECK (unit_cost >= 0),

    CHECK (
        manufacturing_date IS NULL
        OR expiry_date IS NULL
        OR expiry_date >= manufacturing_date
    ),

    INDEX idx_batches_fefo (
        company_id, warehouse_id, product_id,
        expiry_date, created_at, id
    )

) ENGINE=InnoDB;

-- TABLE 11: SUPPLIERS
-- Purpose: Supplier Management

CREATE TABLE IF NOT EXISTS suppliers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    name VARCHAR(150) NOT NULL,
    contact_person VARCHAR(100),
    email VARCHAR(150),
    phone VARCHAR(20),
    address TEXT,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, id),
    UNIQUE (company_id, name),

    CONSTRAINT fk_suppliers_company
        FOREIGN KEY (company_id)
        REFERENCES companies(id)
        ON DELETE RESTRICT

) ENGINE=InnoDB;

-- TABLE 12: PURCHASE_ORDERS
-- Purpose: Purchase Order Management

CREATE TABLE IF NOT EXISTS purchase_orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    po_number VARCHAR(100) NOT NULL,
    supplier_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    created_by INT NOT NULL,

    status ENUM(
        'DRAFT',
        'ORDERED',
        'PARTIAL',
        'RECEIVED',
        'CANCELLED'
    ) NOT NULL DEFAULT 'DRAFT',

    order_date DATE NOT NULL,
    expected_date DATE,

    total_amount DECIMAL(12,2)
        NOT NULL DEFAULT 0,

    notes TEXT,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, po_number),
    UNIQUE (company_id, id),
    UNIQUE (company_id, warehouse_id, id),

    CONSTRAINT fk_po_supplier
        FOREIGN KEY (company_id, supplier_id)
        REFERENCES suppliers(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_po_warehouse
        FOREIGN KEY (company_id, warehouse_id)
        REFERENCES warehouses(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_po_user
        FOREIGN KEY (company_id, created_by)
        REFERENCES users(company_id, id)
        ON DELETE RESTRICT,

    CHECK (total_amount >= 0),

    CHECK (
        expected_date IS NULL
        OR expected_date >= order_date
    )

) ENGINE=InnoDB;


-- TABLE 13: PURCHASE_ORDER_ITEMS
-- Purpose: Purchase Order Product Details

CREATE TABLE IF NOT EXISTS purchase_order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,
    purchase_order_id INT NOT NULL,
    product_id INT NOT NULL,

    ordered_qty DECIMAL(12,3) NOT NULL,

    received_qty DECIMAL(12,3)
        NOT NULL DEFAULT 0,

    unit_cost DECIMAL(10,2) NOT NULL,

    UNIQUE (
        company_id, purchase_order_id,
        product_id, id
    ),

    CONSTRAINT fk_po_items_order
        FOREIGN KEY (company_id, purchase_order_id)
        REFERENCES purchase_orders(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_po_items_product
        FOREIGN KEY (company_id, product_id)
        REFERENCES products(company_id, id)
        ON DELETE RESTRICT,

    CHECK (ordered_qty > 0),

    CHECK (
        received_qty >= 0
        AND received_qty <= ordered_qty
    ),

    CHECK (unit_cost >= 0)

) ENGINE=InnoDB;

-- TABLE 14: PURCHASE_RECEIPTS
-- Purpose: Goods Receiving Management

CREATE TABLE IF NOT EXISTS purchase_receipts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    receipt_number VARCHAR(100) NOT NULL,
    purchase_order_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    received_by INT NOT NULL,

    received_date DATE NOT NULL,
    supplier_invoice_no VARCHAR(100),

    notes TEXT,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (company_id, receipt_number),

    UNIQUE (company_id, id),

    UNIQUE (
        company_id, purchase_order_id,
        warehouse_id, id
    ),

    CONSTRAINT fk_receipts_order
        FOREIGN KEY (
            company_id, warehouse_id, purchase_order_id
        )
        REFERENCES purchase_orders(
            company_id, warehouse_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_receipts_user
        FOREIGN KEY (company_id, received_by)
        REFERENCES users(company_id, id)
        ON DELETE RESTRICT

) ENGINE=InnoDB;

-- TABLE 15: PURCHASE_RECEIPT_ITEMS
-- Purpose: Received Product Details

CREATE TABLE IF NOT EXISTS purchase_receipt_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    purchase_receipt_id INT NOT NULL,
    purchase_order_id INT NOT NULL,
    purchase_order_item_id INT NOT NULL,

    warehouse_id INT NOT NULL,
    product_id INT NOT NULL,
    batch_id INT NOT NULL,

    received_qty DECIMAL(12,3) NOT NULL,
    unit_cost DECIMAL(10,2) NOT NULL,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_receipt_items_receipt
        FOREIGN KEY (
            company_id, purchase_order_id,
            warehouse_id, purchase_receipt_id
        )
        REFERENCES purchase_receipts(
            company_id, purchase_order_id,
            warehouse_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_receipt_items_order_item
        FOREIGN KEY (
            company_id, purchase_order_id,
            product_id, purchase_order_item_id
        )
        REFERENCES purchase_order_items(
            company_id, purchase_order_id,
            product_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_receipt_items_batch
        FOREIGN KEY (
            company_id, warehouse_id,
            product_id, batch_id
        )
        REFERENCES inventory_batches(
            company_id, warehouse_id,
            product_id, id
        )
        ON DELETE RESTRICT,

    CHECK (received_qty > 0),
    CHECK (unit_cost >= 0)

) ENGINE=InnoDB;

-- TABLE 16: SALES_ORDERS
-- Purpose: Sales Order Management

CREATE TABLE IF NOT EXISTS sales_orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    so_number VARCHAR(100) NOT NULL,
    warehouse_id INT NOT NULL,
    created_by INT NOT NULL,

    customer_name VARCHAR(150) NOT NULL,
    customer_email VARCHAR(150),

    status ENUM(
        'PENDING',
        'CONFIRMED',
        'SHIPPED',
        'DELIVERED',
        'CANCELLED'
    ) NOT NULL DEFAULT 'PENDING',

    order_date DATE NOT NULL,

    total_amount DECIMAL(12,2)
        NOT NULL DEFAULT 0,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (company_id, so_number),
    UNIQUE (company_id, id),
    UNIQUE (company_id, warehouse_id, id),

    CONSTRAINT fk_sales_orders_warehouse
        FOREIGN KEY (company_id, warehouse_id)
        REFERENCES warehouses(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_sales_orders_user
        FOREIGN KEY (company_id, created_by)
        REFERENCES users(company_id, id)
        ON DELETE RESTRICT,

    CHECK (total_amount >= 0)

) ENGINE=InnoDB;

-- TABLE 17: SALES_ORDER_ITEMS
-- Purpose: Sales Order Product Details

CREATE TABLE IF NOT EXISTS sales_order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    sales_order_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    product_id INT NOT NULL,

    quantity DECIMAL(12,3) NOT NULL,

    reserved_qty DECIMAL(12,3)
        NOT NULL DEFAULT 0,

    fulfilled_qty DECIMAL(12,3)
        NOT NULL DEFAULT 0,

    unit_price DECIMAL(10,2) NOT NULL,

    UNIQUE (
        company_id, sales_order_id, product_id
    ),

    UNIQUE (
        company_id, warehouse_id,
        product_id, id
    ),

    CONSTRAINT fk_sales_items_order
        FOREIGN KEY (
            company_id, warehouse_id, sales_order_id
        )
        REFERENCES sales_orders(
            company_id, warehouse_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_sales_items_product
        FOREIGN KEY (company_id, product_id)
        REFERENCES products(company_id, id)
        ON DELETE RESTRICT,

    CHECK (quantity > 0),

    CHECK (reserved_qty >= 0),

    CHECK (fulfilled_qty >= 0),

    CHECK (
        reserved_qty + fulfilled_qty <= quantity
    ),

    CHECK (unit_price >= 0)

) ENGINE=InnoDB;

-- TABLE 18: SALES_BATCH_RESERVATIONS
-- Purpose: Batch-Level Stock Reservation

CREATE TABLE IF NOT EXISTS sales_batch_reservations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    warehouse_id INT NOT NULL,
    product_id INT NOT NULL,

    sales_order_item_id INT NOT NULL,
    batch_id INT NOT NULL,

    reserved_qty DECIMAL(12,3) NOT NULL,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (sales_order_item_id, batch_id),

    CONSTRAINT fk_reservations_sales_item
        FOREIGN KEY (
            company_id, warehouse_id,
            product_id, sales_order_item_id
        )
        REFERENCES sales_order_items(
            company_id, warehouse_id,
            product_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_reservations_batch
        FOREIGN KEY (
            company_id, warehouse_id,
            product_id, batch_id
        )
        REFERENCES inventory_batches(
            company_id, warehouse_id,
            product_id, id
        )
        ON DELETE RESTRICT,

    CHECK (reserved_qty > 0)

) ENGINE=InnoDB;

-- TABLE 19: STOCK_TRANSACTIONS
-- Purpose: Stock Movement and Inventory Audit

CREATE TABLE IF NOT EXISTS stock_transactions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    company_id INT NOT NULL,

    warehouse_id INT NOT NULL,
    product_id INT NOT NULL,
    batch_id INT NOT NULL,
    user_id INT NOT NULL,

    purchase_order_id INT NULL,
    purchase_receipt_id INT NULL,
    sales_order_id INT NULL,

    related_transaction_id INT NULL,
    transfer_group_id VARCHAR(64),

    transaction_type ENUM(
        'IN',
        'OUT',
        'TRANSFER_OUT',
        'TRANSFER_IN',
        'SALE',
        'RETURN',
        'DAMAGE',
        'ADJUSTMENT'
    ) NOT NULL,

    quantity DECIMAL(12,3) NOT NULL,

    unit_price DECIMAL(10,2),

    reference_number VARCHAR(100),
    remarks TEXT,

    created_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (company_id, id),
    UNIQUE (related_transaction_id),

    CONSTRAINT fk_transactions_batch
        FOREIGN KEY (
            company_id, warehouse_id,
            product_id, batch_id
        )
        REFERENCES inventory_batches(
            company_id, warehouse_id,
            product_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_transactions_user
        FOREIGN KEY (company_id, user_id)
        REFERENCES users(company_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_transactions_po
        FOREIGN KEY (
            company_id, warehouse_id,
            purchase_order_id
        )
        REFERENCES purchase_orders(
            company_id, warehouse_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_transactions_receipt
        FOREIGN KEY (
            company_id, purchase_order_id,
            warehouse_id, purchase_receipt_id
        )
        REFERENCES purchase_receipts(
            company_id, purchase_order_id,
            warehouse_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_transactions_sales
        FOREIGN KEY (
            company_id, warehouse_id,
            sales_order_id
        )
        REFERENCES sales_orders(
            company_id, warehouse_id, id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_transactions_related
        FOREIGN KEY (
            company_id, related_transaction_id
        )
        REFERENCES stock_transactions(
            company_id, id
        )
        ON DELETE RESTRICT,

    CHECK (
        (
            transaction_type IN (
                'IN', 'RETURN', 'TRANSFER_IN'
            )
            AND quantity > 0
        )
        OR
        (
            transaction_type IN (
                'OUT', 'SALE', 'DAMAGE',
                'TRANSFER_OUT'
            )
            AND quantity < 0
        )
        OR
        (
            transaction_type = 'ADJUSTMENT'
            AND quantity <> 0
        )
    ),

    CHECK (
        unit_price IS NULL OR unit_price >= 0
    ),

    CHECK (
        purchase_receipt_id IS NULL
        OR purchase_order_id IS NOT NULL
    ),

    CHECK (
        transaction_type NOT IN (
            'DAMAGE', 'ADJUSTMENT'
        )
        OR (
            remarks IS NOT NULL
            AND CHAR_LENGTH(TRIM(remarks)) > 0
        )
    ),

    CHECK (
        transaction_type NOT IN (
            'TRANSFER_IN', 'TRANSFER_OUT'
        )
        OR (
            transfer_group_id IS NOT NULL
            AND CHAR_LENGTH(TRIM(transfer_group_id)) > 0
        )
    ),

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
    ),

    INDEX idx_transactions_warehouse (
        company_id, warehouse_id, created_at
    ),

    INDEX idx_transactions_product (
        company_id, product_id, created_at
    ),

    INDEX idx_transactions_transfer (
        company_id, transfer_group_id
    )

) ENGINE=InnoDB;