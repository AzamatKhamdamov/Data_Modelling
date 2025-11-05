-- 07_Data_Validation_and_Testing.sql
SET search_path TO northwind;

-- SECTION 1: Table existence & row counts
SELECT '=== TABLE EXISTENCE AND ROW COUNTS ===' as section_header;

-- Staging tables
SELECT table_name,
       (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='northwind' AND table_name=t.table_name) as column_count,
       CASE table_name
           WHEN 'staging_customers' THEN (SELECT COUNT(*) FROM staging_customers)
           WHEN 'staging_employees' THEN (SELECT COUNT(*) FROM staging_employees)
           WHEN 'staging_shippers' THEN (SELECT COUNT(*) FROM staging_shippers)
           WHEN 'staging_suppliers' THEN (SELECT COUNT(*) FROM staging_suppliers)
           WHEN 'staging_categories' THEN (SELECT COUNT(*) FROM staging_categories)
           WHEN 'staging_products' THEN (SELECT COUNT(*) FROM staging_products)
           WHEN 'staging_orders' THEN (SELECT COUNT(*) FROM staging_orders)
           WHEN 'staging_order_details' THEN (SELECT COUNT(*) FROM staging_order_details)
       END as row_count
FROM information_schema.tables t
WHERE table_schema='northwind' AND table_name LIKE 'staging_%'
ORDER BY table_name;

-- Dimension tables
SELECT table_name,
       (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='northwind' AND table_name=t.table_name) as column_count,
       CASE table_name
           WHEN 'dimcustomer' THEN (SELECT COUNT(*) FROM DimCustomer)
           WHEN 'dimemployee' THEN (SELECT COUNT(*) FROM DimEmployee)
           WHEN 'dimshipper' THEN (SELECT COUNT(*) FROM DimShipper)
           WHEN 'dimsupplier' THEN (SELECT COUNT(*) FROM DimSupplier)
           WHEN 'dimcategory' THEN (SELECT COUNT(*) FROM DimCategory)
           WHEN 'dimproduct' THEN (SELECT COUNT(*) FROM DimProduct)
           WHEN 'dimdate' THEN (SELECT COUNT(*) FROM DimDate)
       END as row_count
FROM information_schema.tables t
WHERE table_schema='northwind' AND table_name LIKE 'dim%'
ORDER BY table_name;

-- Fact table
SELECT 'FactSales' as table_name,
       (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='northwind' AND table_name='factsales') as column_count,
       (SELECT COUNT(*) FROM FactSales) as row_count;

-- SECTION 2: Data completeness
SELECT '=== DATA COMPLETENESS ===' as section_header;

SELECT 'DimCustomer CompanyName NULL' as check_type, COUNT(*) as null_count FROM DimCustomer WHERE CompanyName IS NULL
UNION ALL
SELECT 'DimProduct ProductName NULL', COUNT(*) FROM DimProduct WHERE ProductName IS NULL
UNION ALL
SELECT 'DimEmployee LastName NULL', COUNT(*) FROM DimEmployee WHERE LastName IS NULL
UNION ALL
SELECT 'DimCategory CategoryName NULL', COUNT(*) FROM DimCategory WHERE CategoryName IS NULL;

SELECT 'FactSales DateID NULL', COUNT(*) FROM FactSales WHERE DateID IS NULL
UNION ALL
SELECT 'FactSales CustomerID NULL', COUNT(*) FROM FactSales WHERE CustomerID IS NULL
UNION ALL
SELECT 'FactSales ProductID NULL', COUNT(*) FROM FactSales WHERE ProductID IS NULL
UNION ALL
SELECT 'FactSales QuantitySold NULL', COUNT(*) FROM FactSales WHERE QuantitySold IS NULL
UNION ALL
SELECT 'FactSales TotalAmount NULL', COUNT(*) FROM FactSales WHERE TotalAmount IS NULL;

-- SECTION 3: Referential integrity
SELECT '=== REFERENTIAL INTEGRITY ===' as section_header;

SELECT 'Invalid DateID', COUNT(*) FROM FactSales fs LEFT JOIN DimDate d ON fs.DateID=d.DateID WHERE d.DateID IS NULL
UNION ALL
SELECT 'Invalid CustomerID', COUNT(*) FROM FactSales fs LEFT JOIN DimCustomer c ON fs.CustomerID=c.CustomerID WHERE c.CustomerID IS NULL
UNION ALL
SELECT 'Invalid ProductID', COUNT(*) FROM FactSales fs LEFT JOIN DimProduct p ON fs.ProductID=p.ProductID WHERE p.ProductID IS NULL
UNION ALL
SELECT 'Invalid CategoryID', COUNT(*) FROM FactSales fs LEFT JOIN DimCategory cat ON fs.CategoryID=cat.CategoryID WHERE fs.CategoryID IS NOT NULL AND cat.CategoryID IS NULL
UNION ALL
SELECT 'Invalid ShipperID', COUNT(*) FROM FactSales fs LEFT JOIN DimShipper s ON fs.ShipperID=s.ShipperID WHERE fs.ShipperID IS NOT NULL AND s.ShipperID IS NULL
UNION ALL
SELECT 'Invalid SupplierID', COUNT(*) FROM FactSales fs LEFT JOIN DimSupplier sup ON fs.SupplierID=sup.SupplierID WHERE fs.SupplierID IS NOT NULL AND sup.SupplierID IS NULL;

-- SECTION 4: Business logic checks
SELECT '=== BUSINESS LOGIC ===' as section_header;

SELECT 'Quantity <=0', COUNT(*) FROM FactSales WHERE QuantitySold <=0
UNION ALL
SELECT 'UnitPrice <0', COUNT(*) FROM FactSales WHERE UnitPrice<0
UNION ALL
SELECT 'Discount invalid', COUNT(*) FROM FactSales WHERE Discount<0 OR Discount>1
UNION ALL
SELECT 'TotalAmount <0', COUNT(*) FROM FactSales WHERE TotalAmount<0
UNION ALL
SELECT 'TotalAmount mismatch', COUNT(*) FROM FactSales WHERE ABS(TotalAmount - QuantitySold*UnitPrice*(1-Discount))>0.01
UNION ALL
SELECT 'TaxAmount mismatch', COUNT(*) FROM FactSales WHERE ABS(TaxAmount - TotalAmount*0.1)>0.01;

-- SECTION 5: Data reconciliation
SELECT '=== DATA RECONCILIATION ===' as section_header;

SELECT 'Source order_details count', COUNT(*) FROM order_details
UNION ALL
SELECT 'FactSales count', COUNT(*) FROM FactSales
UNION ALL
SELECT 'Difference', (SELECT COUNT(*) FROM order_details)-(SELECT COUNT(*) FROM FactSales);

SELECT 'Source total', ROUND(SUM(Quantity*UnitPrice*(1-Discount))::NUMERIC,2) FROM order_details
UNION ALL
SELECT 'FactSales total', ROUND(SUM(TotalAmount)::NUMERIC,2) FROM FactSales
UNION ALL
SELECT 'Difference', ROUND(
    (
        (SELECT SUM(Quantity*UnitPrice*(1-Discount))::NUMERIC FROM order_details)
        -
        (SELECT SUM(TotalAmount)::NUMERIC FROM FactSales)
    ), 2
);

-- SECTION 6: Dimension coverage
SELECT '=== DIMENSION COVERAGE ===' as section_header;

SELECT 'Unique Customers', COUNT(DISTINCT CustomerID), (SELECT COUNT(*) FROM DimCustomer),
       ROUND(COUNT(DISTINCT CustomerID)::NUMERIC / NULLIF((SELECT COUNT(*) FROM DimCustomer),0) * 100,2) FROM FactSales
UNION ALL
SELECT 'Unique Products', COUNT(DISTINCT ProductID), (SELECT COUNT(*) FROM DimProduct),
       ROUND(COUNT(DISTINCT ProductID)::NUMERIC / NULLIF((SELECT COUNT(*) FROM DimProduct),0) * 100,2) FROM FactSales
UNION ALL
SELECT 'Unique Employees', COUNT(DISTINCT EmployeeID), (SELECT COUNT(*) FROM DimEmployee),
       ROUND(COUNT(DISTINCT EmployeeID)::NUMERIC / NULLIF((SELECT COUNT(*) FROM DimEmployee),0) * 100,2) FROM FactSales WHERE EmployeeID IS NOT NULL
UNION ALL
SELECT 'Unique Categories', COUNT(DISTINCT CategoryID), (SELECT COUNT(*) FROM DimCategory),
       ROUND(COUNT(DISTINCT CategoryID)::NUMERIC / NULLIF((SELECT COUNT(*) FROM DimCategory),0) * 100,2) FROM FactSales WHERE CategoryID IS NOT NULL;

-- SECTION 7: Summary stats
SELECT '=== SUMMARY STATISTICS ===' as section_header;

SELECT 'Total Sales Transactions', COUNT(*), NULL FROM FactSales
UNION ALL
SELECT 'Total Quantity Sold', NULL, TO_CHAR(SUM(QuantitySold),'999,999,999') FROM FactSales
UNION ALL
SELECT 'Total Sales Amount', NULL, TO_CHAR(SUM(TotalAmount),'$999,999,999.99') FROM FactSales
UNION ALL
SELECT 'Total Tax Amount', NULL, TO_CHAR(SUM(TaxAmount),'$999,999,999.99') FROM FactSales
UNION ALL
SELECT 'Average Transaction Amount', NULL, TO_CHAR(AVG(TotalAmount),'$999,999.99') FROM FactSales
UNION ALL
SELECT 'Date Range (Days)',
       CASE WHEN (SELECT COUNT(*) FROM FactSales) = 0 THEN NULL
            ELSE (SELECT MAX(Date)-MIN(Date) FROM DimDate WHERE DateID IN (SELECT DateID FROM FactSales))
       END,
       NULL;

-- SECTION 8: Final validation summary
SELECT '=== FINAL VALIDATION SUMMARY ===' as section_header;

WITH ValidationResults AS (
    SELECT 
        CASE WHEN (SELECT COUNT(*) FROM FactSales WHERE DateID IS NULL)=0 THEN 'PASS' ELSE 'FAIL' END as null_check,
        CASE WHEN (SELECT COUNT(*) FROM FactSales fs LEFT JOIN DimCustomer c ON fs.CustomerID=c.CustomerID WHERE c.CustomerID IS NULL)=0 THEN 'PASS' ELSE 'FAIL' END as referential_integrity,
        CASE WHEN (SELECT COUNT(*) FROM FactSales WHERE ABS(TotalAmount - QuantitySold*UnitPrice*(1-Discount))>0.01)=0 THEN 'PASS' ELSE 'FAIL' END as calculation_accuracy,
        CASE WHEN ABS((SELECT SUM(TotalAmount) FROM FactSales)-(SELECT SUM(Quantity*UnitPrice*(1-Discount)) FROM order_details))<1 THEN 'PASS' ELSE 'FAIL' END as reconciliation
)
SELECT 'NULL Value Check', null_check FROM ValidationResults
UNION ALL
SELECT 'Referential Integrity Check', referential_integrity FROM ValidationResults
UNION ALL
SELECT 'Calculation Accuracy Check', calculation_accuracy FROM ValidationResults
UNION ALL
SELECT 'Data Reconciliation Check', reconciliation FROM ValidationResults;

-- Completion message
SELECT '=== VALIDATION COMPLETE ===' as message, NOW() as completion_time;
