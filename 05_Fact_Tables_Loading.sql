-- Task 05: Load Fact Table - Transform and load data into FactSales with calculated measures

SET search_path TO northwind;

-- Clear fact table before loading
TRUNCATE TABLE FactSales;

-- Load FactSales by joining staging tables with dimension tables
-- Calculate TotalAmount and TaxAmount with explicit NUMERIC cast for PostgreSQL
INSERT INTO FactSales (
    DateID, CustomerID, ProductID, EmployeeID, CategoryID, ShipperID, SupplierID,
    QuantitySold, UnitPrice, Discount, TotalAmount, TaxAmount
)
SELECT
    d.DateID,
    c.CustomerID,
    p.ProductID,
    e.EmployeeID,
    cat.CategoryID,
    s.ShipperID,
    sup.SupplierID,
    od.Quantity as QuantitySold,
    od.UnitPrice,
    od.Discount,
    ROUND((od.Quantity * od.UnitPrice * (1 - od.Discount))::NUMERIC, 2) as TotalAmount,
    ROUND((od.Quantity * od.UnitPrice * (1 - od.Discount) * 0.1)::NUMERIC, 2) as TaxAmount
FROM staging_order_details od
JOIN staging_orders o ON od.OrderID = o.OrderID
JOIN DimCustomer c ON o.CustomerID = c.CustomerID
JOIN DimProduct p ON od.ProductID = p.ProductID
LEFT JOIN DimEmployee e ON o.EmployeeID = e.EmployeeID
LEFT JOIN DimCategory cat ON p.CategoryID = cat.CategoryID
LEFT JOIN DimShipper s ON o.ShipVia = s.ShipperID
LEFT JOIN DimSupplier sup ON p.SupplierID = sup.SupplierID
LEFT JOIN DimDate d ON o.OrderDate = d.Date
WHERE o.OrderDate IS NOT NULL AND d.DateID IS NOT NULL;

-- Verify fact table load
SELECT 'FactSales' as fact_table, COUNT(*) as row_count FROM FactSales;

-- Display summary statistics
SELECT 
    'FactSales Summary' as info,
    COUNT(*) as total_transactions,
    SUM(QuantitySold) as total_quantity_sold,
    ROUND(SUM(TotalAmount)::NUMERIC, 2) as total_sales_amount,
    ROUND(SUM(TaxAmount)::NUMERIC, 2) as total_tax_amount,
    ROUND(AVG(TotalAmount)::NUMERIC, 2) as avg_transaction_amount,
    MIN(TotalAmount) as min_transaction,
    MAX(TotalAmount) as max_transaction
FROM FactSales;

-- Data quality validation checks
SELECT 'NULL DateID' as check_name, COUNT(*) as count FROM FactSales WHERE DateID IS NULL
UNION ALL
SELECT 'NULL CustomerID', COUNT(*) FROM FactSales WHERE CustomerID IS NULL
UNION ALL
SELECT 'NULL ProductID', COUNT(*) FROM FactSales WHERE ProductID IS NULL;

SELECT 'Invalid Quantities (<=0)' as check_name, COUNT(*) as count FROM FactSales WHERE QuantitySold <= 0;
SELECT 'Negative TotalAmount' as check_name, COUNT(*) as count FROM FactSales WHERE TotalAmount < 0;

-- Referential integrity validation
SELECT 'FactSales records with invalid CustomerID' as check_name, COUNT(*) as count
FROM FactSales f LEFT JOIN DimCustomer c ON f.CustomerID = c.CustomerID WHERE c.CustomerID IS NULL;

SELECT 'FactSales records with invalid ProductID' as check_name, COUNT(*) as count
FROM FactSales f LEFT JOIN DimProduct p ON f.ProductID = p.ProductID WHERE p.ProductID IS NULL;

SELECT 'FactSales records with invalid DateID' as check_name, COUNT(*) as count
FROM FactSales f LEFT JOIN DimDate d ON f.DateID = d.DateID WHERE d.DateID IS NULL;

-- Business logic validation
SELECT 'TotalAmount Calculation Check' as check_name, COUNT(*) as count
FROM FactSales WHERE ABS(TotalAmount - (QuantitySold * UnitPrice * (1 - Discount))::NUMERIC) > 0.01;

SELECT 'TaxAmount Calculation Check' as check_name, COUNT(*) as count
FROM FactSales WHERE ABS(TaxAmount - (TotalAmount * 0.1)::NUMERIC) > 0.01;

-- Sample records from FactSales
SELECT 
    fs.SalesID,
    d.Date,
    c.CompanyName as Customer,
    p.ProductName as Product,
    e.FirstName || ' ' || e.LastName as Employee,
    fs.QuantitySold,
    fs.UnitPrice,
    fs.Discount,
    fs.TotalAmount,
    fs.TaxAmount
FROM FactSales fs
JOIN DimDate d ON fs.DateID = d.DateID
JOIN DimCustomer c ON fs.CustomerID = c.CustomerID
JOIN DimProduct p ON fs.ProductID = p.ProductID
LEFT JOIN DimEmployee e ON fs.EmployeeID = e.EmployeeID
ORDER BY fs.SalesID
LIMIT 10;

-- ETL Process Complete
SELECT 'ETL Process Complete' as status, 'Fact and Dimension tables loaded successfully' as message, NOW() as completion_time;
