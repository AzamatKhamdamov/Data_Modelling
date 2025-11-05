-- Task 01: Create staging tables
-- Purpose: Create staging tables to hold raw data from Northwind source tables for ETL processing

SET search_path TO northwind;

-- Drop existing staging tables if they exist for clean rerun
DROP TABLE IF EXISTS staging_order_details CASCADE;
DROP TABLE IF EXISTS staging_orders CASCADE;
DROP TABLE IF EXISTS staging_products CASCADE;
DROP TABLE IF EXISTS staging_customers CASCADE;
DROP TABLE IF EXISTS staging_employees CASCADE;
DROP TABLE IF EXISTS staging_categories CASCADE;
DROP TABLE IF EXISTS staging_shippers CASCADE;
DROP TABLE IF EXISTS staging_suppliers CASCADE;

-- Customers staging table
CREATE TABLE staging_customers (
    CustomerID VARCHAR(5),
    CompanyName VARCHAR(40),
    ContactName VARCHAR(30),
    ContactTitle VARCHAR(30),
    Address VARCHAR(60),
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    Phone VARCHAR(24),
    Fax VARCHAR(24)
);
COMMENT ON TABLE staging_customers IS 'Staging table for customer data';

-- Employees staging table
CREATE TABLE staging_employees (
    EmployeeID INTEGER,
    LastName VARCHAR(20),
    FirstName VARCHAR(10),
    Title VARCHAR(30),
    TitleOfCourtesy VARCHAR(25),
    BirthDate DATE,
    HireDate DATE,
    Address VARCHAR(60),
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    HomePhone VARCHAR(24),
    Extension VARCHAR(4),
    Notes TEXT,
    ReportsTo INTEGER
);
COMMENT ON TABLE staging_employees IS 'Staging table for employee data';

-- Shippers staging table
CREATE TABLE staging_shippers (
    ShipperID INTEGER,
    CompanyName VARCHAR(40),
    Phone VARCHAR(24)
);
COMMENT ON TABLE staging_shippers IS 'Staging table for shipper data';

-- Suppliers staging table
CREATE TABLE staging_suppliers (
    SupplierID INTEGER,
    CompanyName VARCHAR(40),
    ContactName VARCHAR(30),
    ContactTitle VARCHAR(30),
    Address VARCHAR(60),
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    Phone VARCHAR(24),
    Fax VARCHAR(24),
    HomePage TEXT
);
COMMENT ON TABLE staging_suppliers IS 'Staging table for supplier data';

-- Categories staging table
CREATE TABLE staging_categories (
    CategoryID INTEGER,
    CategoryName VARCHAR(15),
    Description TEXT
);
COMMENT ON TABLE staging_categories IS 'Staging table for category data';

-- Products staging table
CREATE TABLE staging_products (
    ProductID INTEGER,
    ProductName VARCHAR(40),
    SupplierID INTEGER,
    CategoryID INTEGER,
    QuantityPerUnit VARCHAR(20),
    UnitPrice NUMERIC(10, 2),
    UnitsInStock INTEGER,
    UnitsOnOrder INTEGER,
    ReorderLevel INTEGER,
    Discontinued BOOLEAN
);
COMMENT ON TABLE staging_products IS 'Staging table for product data';

-- Orders staging table
CREATE TABLE staging_orders (
    OrderID INTEGER,
    CustomerID VARCHAR(5),
    EmployeeID INTEGER,
    OrderDate DATE,
    RequiredDate DATE,
    ShippedDate DATE,
    ShipVia INTEGER,
    Freight NUMERIC(10, 2)
);
COMMENT ON TABLE staging_orders IS 'Staging table for order header data';

-- Order details staging table
CREATE TABLE staging_order_details (
    OrderID INTEGER,
    ProductID INTEGER,
    UnitPrice NUMERIC(10, 2),
    Quantity INTEGER,
    Discount REAL
);
COMMENT ON TABLE staging_order_details IS 'Staging table for order detail data';

-- Verify staging table creation
SELECT 
    table_name,
    (SELECT COUNT(*) FROM information_schema.columns 
     WHERE table_schema = 'northwind' AND table_name = t.table_name) as column_count
FROM information_schema.tables t
WHERE table_schema = 'northwind' 
    AND table_name LIKE 'staging_%'
ORDER BY table_name;

COMMENT ON SCHEMA northwind IS 'Data Warehouse schema containing staging tables';
