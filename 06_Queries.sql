-- 06_Business_Report_Queries.sql
SET search_path TO northwind;

-- REPORT 1: Monthly sales per category (Jan-Mar)
SELECT 
    d.Year, d.Month, d.MonthName, cat.CategoryName,
    COUNT(fs.SalesID) as TransactionCount,
    SUM(fs.QuantitySold) as TotalQuantitySold,
    ROUND(AVG(fs.TotalAmount)::NUMERIC, 2) as AvgSalesAmount,
    ROUND(SUM(fs.TotalAmount)::NUMERIC, 2) as TotalSalesAmount
FROM FactSales fs
JOIN DimDate d ON fs.DateID = d.DateID
JOIN DimCategory cat ON fs.CategoryID = cat.CategoryID
WHERE d.Month IN (1,2,3)
GROUP BY d.Year, d.Month, d.MonthName, cat.CategoryName
ORDER BY d.Year, d.Month, cat.CategoryName;

-- REPORT 2: Top 5 products by transactions & sales monthly
WITH ProductSalesMetrics AS (
    SELECT d.Year, d.Month, d.MonthName, p.ProductID, p.ProductName, cat.CategoryName,
           COUNT(fs.SalesID) as TransactionCount,
           SUM(fs.QuantitySold) as TotalQuantitySold,
           ROUND(SUM(fs.TotalAmount)::NUMERIC,2) as TotalSales,
           ROUND(SUM(fs.TaxAmount)::NUMERIC,2) as TotalTax
    FROM FactSales fs
    JOIN DimDate d ON fs.DateID = d.DateID
    JOIN DimProduct p ON fs.ProductID = p.ProductID
    JOIN DimCategory cat ON fs.CategoryID = cat.CategoryID
    GROUP BY d.Year, d.Month, d.MonthName, p.ProductID, p.ProductName, cat.CategoryName
),
RankedProducts AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY Year, Month ORDER BY TransactionCount DESC, TotalSales DESC) as ProductRank
    FROM ProductSalesMetrics
)
SELECT Year, Month, MonthName, ProductRank, ProductName, CategoryName,
       TransactionCount, TotalQuantitySold, TotalSales, TotalTax
FROM RankedProducts
WHERE ProductRank <= 5
ORDER BY Year, Month, ProductRank;

-- REPORT 3: Top 5 customers
SELECT c.CustomerID, c.CompanyName, c.ContactName, c.Country,
       COUNT(fs.SalesID) as TransactionCount,
       SUM(fs.QuantitySold) as TotalItemsPurchased,
       ROUND(SUM(fs.TotalAmount)::NUMERIC,2) as TotalPurchaseAmount,
       ROUND(AVG(fs.TotalAmount)::NUMERIC,2) as AvgTransactionValue
FROM FactSales fs
JOIN DimCustomer c ON fs.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.ContactName, c.Country
ORDER BY TotalPurchaseAmount DESC, TransactionCount DESC
LIMIT 5;

-- REPORT 4: First week sales (days 1-7)
SELECT d.Year, d.Month, d.MonthName, d.Day, d.Date,
       COUNT(fs.SalesID) as TransactionCount,
       SUM(fs.QuantitySold) as TotalQuantitySold,
       ROUND(SUM(fs.TotalAmount)::NUMERIC,2) as TotalSalesAmount
FROM FactSales fs
JOIN DimDate d ON fs.DateID = d.DateID
WHERE d.Day BETWEEN 1 AND 7
GROUP BY d.Year, d.Month, d.MonthName, d.Day, d.Date
ORDER BY d.Year, d.Month, d.Day;

-- REPORT 5: Weekly sales by category
WITH WeeklySales AS (
    SELECT d.Year, d.Month, d.MonthName, d.WeekOfYear, cat.CategoryName,
           COUNT(fs.SalesID) as TransactionCount,
           SUM(fs.QuantitySold) as TotalQuantitySold,
           ROUND(SUM(fs.TotalAmount)::NUMERIC,2) as WeeklySalesAmount
    FROM FactSales fs
    JOIN DimDate d ON fs.DateID = d.DateID
    JOIN DimCategory cat ON fs.CategoryID = cat.CategoryID
    WHERE d.Year = (SELECT MAX(Year) FROM DimDate WHERE DateID IN (SELECT DateID FROM FactSales))
    GROUP BY d.Year, d.Month, d.MonthName, d.WeekOfYear, cat.CategoryName
),
MonthlySales AS (
    SELECT d.Year, d.Month, d.MonthName, cat.CategoryName,
           ROUND(SUM(fs.TotalAmount)::NUMERIC,2) as MonthlySalesAmount
    FROM FactSales fs
    JOIN DimDate d ON fs.DateID = d.DateID
    JOIN DimCategory cat ON fs.CategoryID = cat.CategoryID
    WHERE d.Year = (SELECT MAX(Year) FROM DimDate WHERE DateID IN (SELECT DateID FROM FactSales))
    GROUP BY d.Year, d.Month, d.MonthName, cat.CategoryName
)
SELECT ws.Year, ws.Month, ws.MonthName, ws.WeekOfYear, ws.CategoryName,
       ws.TransactionCount, ws.TotalQuantitySold, ws.WeeklySalesAmount,
       ms.MonthlySalesAmount,
       ROUND((ws.WeeklySalesAmount / NULLIF(ms.MonthlySalesAmount,0)*100)::NUMERIC,2) as PercentOfMonthly
FROM WeeklySales ws
JOIN MonthlySales ms ON ws.Year = ms.Year AND ws.Month = ms.Month AND ws.CategoryName = ms.CategoryName
ORDER BY ws.Year, ws.Month, ws.WeekOfYear, ws.CategoryName;

-- REPORT 6: Median sales by category & country
WITH MonthlyCategorySales AS (
    SELECT d.Year, d.Month, cat.CategoryName, c.Country,
           ROUND(SUM(fs.TotalAmount)::NUMERIC,2) as MonthlySalesAmount
    FROM FactSales fs
    JOIN DimDate d ON fs.DateID = d.DateID
    JOIN DimCategory cat ON fs.CategoryID = cat.CategoryID
    JOIN DimCustomer c ON fs.CustomerID = c.CustomerID
    GROUP BY d.Year, d.Month, cat.CategoryName, c.Country
)
SELECT CategoryName, Country, COUNT(*) as MonthCount,
       ROUND(MIN(MonthlySalesAmount)::NUMERIC,2) as MinMonthlySales,
       ROUND(MAX(MonthlySalesAmount)::NUMERIC,2) as MaxMonthlySales,
       ROUND(AVG(MonthlySalesAmount)::NUMERIC,2) as AvgMonthlySales,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP(ORDER BY MonthlySalesAmount)::NUMERIC,2) as MedianMonthlySales
FROM MonthlyCategorySales
GROUP BY CategoryName, Country
ORDER BY CategoryName, Country;

-- REPORT 7: Sales ranking by category
WITH CategorySales AS (
    SELECT cat.CategoryID, cat.CategoryName, cat.Description,
           COUNT(DISTINCT fs.SalesID) as TransactionCount,
           COUNT(DISTINCT fs.CustomerID) as UniqueCustomers,
           SUM(fs.QuantitySold) as TotalQuantitySold,
           ROUND(SUM(fs.TotalAmount)::NUMERIC,2) as TotalSalesAmount,
           ROUND(AVG(fs.TotalAmount)::NUMERIC,2) as AvgTransactionAmount
    FROM FactSales fs
    JOIN DimCategory cat ON fs.CategoryID = cat.CategoryID
    GROUP BY cat.CategoryID, cat.CategoryName, cat.Description
)
SELECT RANK() OVER(ORDER BY TotalSalesAmount DESC) as SalesRank,
       CategoryName, Description, TransactionCount, UniqueCustomers,
       TotalQuantitySold, TotalSalesAmount, AvgTransactionAmount,
       ROUND((TotalSalesAmount / SUM(TotalSalesAmount) OVER ()*100)::NUMERIC,2) as PercentOfTotalSales
FROM CategorySales
ORDER BY SalesRank;
