-- Task 04: Load Dimension Tables - Transform and load data from staging tables into dimensions

SET search_path TO northwind;

-- Clear dimension tables before loading (removes old data)
TRUNCATE TABLE DimCustomer CASCADE;
TRUNCATE TABLE DimEmployee CASCADE;
TRUNCATE TABLE DimShipper CASCADE;
TRUNCATE TABLE DimSupplier CASCADE;
TRUNCATE TABLE DimCategory CASCADE;
TRUNCATE TABLE DimProduct CASCADE;
TRUNCATE TABLE DimDate CASCADE;

-- Load DimCustomer with data from staging_customers, handle NULL Region
INSERT INTO DimCustomer (CustomerID, CompanyName, ContactName, ContactTitle, Address, City, Region, PostalCode, Country, Phone)
SELECT CustomerID, CompanyName, ContactName, ContactTitle, Address, City, COALESCE(Region, 'N/A'), PostalCode, Country, Phone
FROM staging_customers;
SELECT 'DimCustomer' as dimension, COUNT(*) as row_count FROM DimCustomer;

-- Load DimEmployee with data from staging_employees
-- Load DimEmployee with only existing columns
INSERT INTO DimEmployee (EmployeeID, LastName, FirstName, Title, BirthDate, HireDate, ReportsTo, Photo, Notes)
SELECT EmployeeID, LastName, FirstName, Title, BirthDate, HireDate, ReportsTo, Photo, Notes
FROM staging_employees;

-- Row count check
SELECT 'DimEmployee' as dimension, COUNT(*) as row_count FROM DimEmployee;


-- Load DimShipper with data from staging_shippers
INSERT INTO DimShipper (ShipperID, CompanyName, Phone)
SELECT ShipperID, CompanyName, Phone
FROM staging_shippers;
SELECT 'DimShipper' as dimension, COUNT(*) as row_count FROM DimShipper;

-- Load DimSupplier with data from staging_suppliers
INSERT INTO DimSupplier (SupplierID, CompanyName, ContactName, ContactTitle, Address, City, Region, PostalCode, Country, Phone)
SELECT SupplierID, CompanyName, ContactName, ContactTitle, Address, City, Region, PostalCode, Country, Phone
FROM staging_suppliers;
SELECT 'DimSupplier' as dimension, COUNT(*) as row_count FROM DimSupplier;

-- Load DimCategory with data from staging_categories
INSERT INTO DimCategory (CategoryID, CategoryName, Description)
SELECT CategoryID, CategoryName, Description
FROM staging_categories;
SELECT 'DimCategory' as dimension, COUNT(*) as row_count FROM DimCategory;

-- Load DimProduct with data from staging_products
INSERT INTO DimProduct (ProductID, ProductName, SupplierID, CategoryID, QuantityPerUnit, UnitPrice, UnitsInStock)
SELECT ProductID, ProductName, SupplierID, CategoryID, QuantityPerUnit, UnitPrice, UnitsInStock
FROM staging_products;
SELECT 'DimProduct' as dimension, COUNT(*) as row_count FROM DimProduct;

-- Load DimDate by generating series from orders + buffer
INSERT INTO DimDate (Date, Day, Month, Year, Quarter, WeekOfYear, MonthName, DayOfWeek, DayName, IsWeekend)
SELECT date_series::DATE,
       EXTRACT(DAY FROM date_series)::INTEGER,
       EXTRACT(MONTH FROM date_series)::INTEGER,
       EXTRACT(YEAR FROM date_series)::INTEGER,
       EXTRACT(QUARTER FROM date_series)::INTEGER,
       EXTRACT(WEEK FROM date_series)::INTEGER,
       TO_CHAR(date_series, 'Month'),
       EXTRACT(DOW FROM date_series)::INTEGER,
       TO_CHAR(date_series, 'Day'),
       CASE WHEN EXTRACT(DOW FROM date_series) IN (0,6) THEN TRUE ELSE FALSE END
FROM generate_series(
    (SELECT MIN(OrderDate) FROM staging_orders) - INTERVAL '1 year',
    (SELECT MAX(OrderDate) FROM staging_orders) + INTERVAL '2 years',
    INTERVAL '1 day'
) as date_series;
SELECT 'DimDate' as dimension, COUNT(*) as row_count FROM DimDate;

-- Show date range
SELECT 'DimDate Date Range' as info, MIN(Date) as min_date, MAX(Date) as max_date, COUNT(*) as total_days FROM DimDate;

-- Summary of dimension table loads
SELECT 'Summary: All Dimension Tables Loaded' as status,
       (SELECT COUNT(*) FROM DimCustomer) as customers,
       (SELECT COUNT(*) FROM DimEmployee) as employees,
       (SELECT COUNT(*) FROM DimShipper) as shippers,
       (SELECT COUNT(*) FROM DimSupplier) as suppliers,
       (SELECT COUNT(*) FROM DimCategory) as categories,
       (SELECT COUNT(*) FROM DimProduct) as products,
       (SELECT COUNT(*) FROM DimDate) as dates;

-- Referential integrity checks
-- Check if all products have valid categories
SELECT 'Products without valid CategoryID' as check_name, COUNT(*) as count
FROM DimProduct p LEFT JOIN DimCategory c ON p.CategoryID = c.CategoryID
WHERE p.CategoryID IS NOT NULL AND c.CategoryID IS NULL;

-- Check if all products have valid suppliers
SELECT 'Products without valid SupplierID' as check_name, COUNT(*) as count
FROM DimProduct p LEFT JOIN DimSupplier s ON p.SupplierID = s.SupplierID
WHERE p.SupplierID IS NOT NULL AND s.SupplierID IS NULL;
