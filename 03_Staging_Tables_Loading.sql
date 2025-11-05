-- Task 03: Load data into staging tables
-- Purpose: Extract data from source tables and load into staging for ETL

SET search_path TO northwind;

-- Clear staging tables before loading
TRUNCATE TABLE staging_order_details;
TRUNCATE TABLE staging_orders;
TRUNCATE TABLE staging_products;
TRUNCATE TABLE staging_customers;
TRUNCATE TABLE staging_employees;
TRUNCATE TABLE staging_categories;
TRUNCATE TABLE staging_shippers;
TRUNCATE TABLE staging_suppliers;

-- Load customers
INSERT INTO staging_customers 
SELECT CustomerID, CompanyName, ContactName, ContactTitle, Address, City, Region, PostalCode, Country, Phone, Fax
FROM customers;
-- Verify load
SELECT 'staging_customers' as table_name, COUNT(*) as row_count FROM staging_customers;

-- Load employees
INSERT INTO staging_employees 
SELECT EmployeeID, LastName, FirstName, Title, TitleOfCourtesy, BirthDate, HireDate, Address, City, Region, PostalCode, Country, HomePhone, Extension, Notes, ReportsTo
FROM employees;
-- Verify load
SELECT 'staging_employees' as table_name, COUNT(*) as row_count FROM staging_employees;

-- Load shippers
INSERT INTO staging_shippers 
SELECT ShipperID, CompanyName, Phone FROM shippers;
SELECT 'staging_shippers' as table_name, COUNT(*) as row_count FROM staging_shippers;

-- Load suppliers
INSERT INTO staging_suppliers 
SELECT SupplierID, CompanyName, ContactName, ContactTitle, Address, City, Region, PostalCode, Country, Phone, Fax, HomePage
FROM suppliers;
SELECT 'staging_suppliers' as table_name, COUNT(*) as row_count FROM staging_suppliers;

-- Load categories
INSERT INTO staging_categories 
SELECT CategoryID, CategoryName, Description FROM categories;
SELECT 'staging_categories' as table_name, COUNT(*) as row_count FROM staging_categories;

-- Load products
INSERT INTO staging_products 
SELECT ProductID, ProductName, SupplierID, CategoryID, QuantityPerUnit, UnitPrice, UnitsInStock, UnitsOnOrder, ReorderLevel, Discontinued
FROM products;
SELECT 'staging_products' as table_name, COUNT(*) as row_count FROM staging_products;

-- Load orders
INSERT INTO staging_orders 
SELECT OrderID, CustomerID, EmployeeID, OrderDate, RequiredDate, ShippedDate, ShipVia, Freight
FROM orders;
SELECT 'staging_orders' as table_name, COUNT(*) as row_count FROM staging_orders;

-- Load order details
INSERT INTO staging_order_details 
SELECT OrderID, ProductID, UnitPrice, Quantity, Discount FROM order_details;
SELECT 'staging_order_details' as table_name, COUNT(*) as row_count FROM staging_order_details;

-- Summary of staging loads
SELECT 'Summary: All Staging Tables Loaded' as status,
       (SELECT COUNT(*) FROM staging_customers) as customers,
       (SELECT COUNT(*) FROM staging_employees) as employees,
       (SELECT COUNT(*) FROM staging_shippers) as shippers,
       (SELECT COUNT(*) FROM staging_suppliers) as suppliers,
       (SELECT COUNT(*) FROM staging_categories) as categories,
       (SELECT COUNT(*) FROM staging_products) as products,
       (SELECT COUNT(*) FROM staging_orders) as orders,
       (SELECT COUNT(*) FROM staging_order_details) as order_details;

-- Data quality checks
SELECT 'Orders with NULL CustomerID' as check_name, COUNT(*) as count
FROM staging_orders WHERE CustomerID IS NULL;

SELECT 'Order Details with NULL ProductID' as check_name, COUNT(*) as count
FROM staging_order_details WHERE ProductID IS NULL;

SELECT 'Order Details with negative quantity' as check_name, COUNT(*) as count
FROM staging_order_details WHERE Quantity < 0;

SELECT 'Order Details with invalid discount' as check_name, COUNT(*) as count
FROM staging_order_details WHERE Discount < 0 OR Discount > 1;
