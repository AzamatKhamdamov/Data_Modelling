-- Task 02: Create star schema
-- Purpose: Create dimension and fact tables following star schema design for the data warehouse

SET search_path TO northwind;

-- Drop existing tables to allow rerun
DROP TABLE IF EXISTS FactSales CASCADE;
DROP TABLE IF EXISTS DimDate CASCADE;
DROP TABLE IF EXISTS DimCustomer CASCADE;
DROP TABLE IF EXISTS DimProduct CASCADE;
DROP TABLE IF EXISTS DimEmployee CASCADE;
DROP TABLE IF EXISTS DimCategory CASCADE;
DROP TABLE IF EXISTS DimShipper CASCADE;
DROP TABLE IF EXISTS DimSupplier CASCADE;

-- Date dimension
CREATE TABLE DimDate (
    DateID SERIAL PRIMARY KEY,
    Date DATE NOT NULL UNIQUE,
    Day INTEGER NOT NULL,
    Month INTEGER NOT NULL,
    Year INTEGER NOT NULL,
    Quarter INTEGER NOT NULL,
    WeekOfYear INTEGER NOT NULL,
    MonthName VARCHAR(10),
    DayOfWeek INTEGER,
    DayName VARCHAR(10),
    IsWeekend BOOLEAN
);
CREATE INDEX idx_dimdate_date ON DimDate(Date);
CREATE INDEX idx_dimdate_year_month ON DimDate(Year, Month);
COMMENT ON TABLE DimDate IS 'Date dimension with calendar details';
COMMENT ON COLUMN DimDate.DateID IS 'Surrogate key for date';
COMMENT ON COLUMN DimDate.Quarter IS 'Quarter number (1-4)';
COMMENT ON COLUMN DimDate.WeekOfYear IS 'ISO week number (1-53)';

-- Customer dimension
CREATE TABLE DimCustomer (
    CustomerID VARCHAR(5) PRIMARY KEY,
    CompanyName VARCHAR(40) NOT NULL,
    ContactName VARCHAR(30),
    ContactTitle VARCHAR(30),
    Address VARCHAR(60),
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    Phone VARCHAR(24)
);
CREATE INDEX idx_dimcustomer_country ON DimCustomer(Country);
CREATE INDEX idx_dimcustomer_city ON DimCustomer(City);
COMMENT ON TABLE DimCustomer IS 'Customer dimension with contact details';
COMMENT ON COLUMN DimCustomer.CustomerID IS 'Natural key from source';

-- Product dimension
CREATE TABLE DimProduct (
    ProductID INTEGER PRIMARY KEY,
    ProductName VARCHAR(40) NOT NULL,
    SupplierID INTEGER,
    CategoryID INTEGER,
    QuantityPerUnit VARCHAR(20),
    UnitPrice NUMERIC(10, 2),
    UnitsInStock INTEGER
);
CREATE INDEX idx_dimproduct_category ON DimProduct(CategoryID);
CREATE INDEX idx_dimproduct_supplier ON DimProduct(SupplierID);
COMMENT ON TABLE DimProduct IS 'Product dimension with supplier and category info';
COMMENT ON COLUMN DimProduct.ProductID IS 'Natural key from source';

-- Employee dimension
CREATE TABLE DimEmployee (
    EmployeeID INTEGER PRIMARY KEY,
    LastName VARCHAR(20) NOT NULL,
    FirstName VARCHAR(10) NOT NULL,
    Title VARCHAR(30),
    BirthDate DATE,
    HireDate DATE,
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    HomePhone VARCHAR(24),
    Extension VARCHAR(4)
);
CREATE INDEX idx_dimemployee_title ON DimEmployee(Title);
CREATE INDEX idx_dimemployee_country ON DimEmployee(Country);
COMMENT ON TABLE DimEmployee IS 'Employee dimension with work info';
COMMENT ON COLUMN DimEmployee.EmployeeID IS 'Natural key from source';

-- Category dimension
CREATE TABLE DimCategory (
    CategoryID INTEGER PRIMARY KEY,
    CategoryName VARCHAR(15) NOT NULL,
    Description TEXT
);
COMMENT ON TABLE DimCategory IS 'Category dimension for products';
COMMENT ON COLUMN DimCategory.CategoryID IS 'Natural key from source';

-- Shipper dimension
CREATE TABLE DimShipper (
    ShipperID INTEGER PRIMARY KEY,
    CompanyName VARCHAR(40) NOT NULL,
    Phone VARCHAR(24)
);
COMMENT ON TABLE DimShipper IS 'Shipper dimension with company info';
COMMENT ON COLUMN DimShipper.ShipperID IS 'Natural key from source';

-- Supplier dimension
CREATE TABLE DimSupplier (
    SupplierID INTEGER PRIMARY KEY,
    CompanyName VARCHAR(40) NOT NULL,
    ContactName VARCHAR(30),
    ContactTitle VARCHAR(30),
    Address VARCHAR(60),
    City VARCHAR(15),
    Region VARCHAR(15),
    PostalCode VARCHAR(10),
    Country VARCHAR(15),
    Phone VARCHAR(24)
);
CREATE INDEX idx_dimsupplier_country ON DimSupplier(Country);
COMMENT ON TABLE DimSupplier IS 'Supplier dimension with contact info';
COMMENT ON COLUMN DimSupplier.SupplierID IS 'Natural key from source';

-- FactSales table
CREATE TABLE FactSales (
    SalesID SERIAL PRIMARY KEY,
    DateID INTEGER NOT NULL,
    CustomerID VARCHAR(5) NOT NULL,
    ProductID INTEGER NOT NULL,
    EmployeeID INTEGER,
    CategoryID INTEGER,
    ShipperID INTEGER,
    SupplierID INTEGER,
    QuantitySold INTEGER NOT NULL,
    UnitPrice NUMERIC(10, 2) NOT NULL,
    Discount REAL DEFAULT 0,
    TotalAmount NUMERIC(12, 2) NOT NULL,
    TaxAmount NUMERIC(12, 2) DEFAULT 0,
    CONSTRAINT fk_factsales_date FOREIGN KEY (DateID) REFERENCES DimDate(DateID),
    CONSTRAINT fk_factsales_customer FOREIGN KEY (CustomerID) REFERENCES DimCustomer(CustomerID),
    CONSTRAINT fk_factsales_product FOREIGN KEY (ProductID) REFERENCES DimProduct(ProductID),
    CONSTRAINT fk_factsales_employee FOREIGN KEY (EmployeeID) REFERENCES DimEmployee(EmployeeID),
    CONSTRAINT fk_factsales_category FOREIGN KEY (CategoryID) REFERENCES DimCategory(CategoryID),
    CONSTRAINT fk_factsales_shipper FOREIGN KEY (ShipperID) REFERENCES DimShipper(ShipperID),
    CONSTRAINT fk_factsales_supplier FOREIGN KEY (SupplierID) REFERENCES DimSupplier(SupplierID),
    CONSTRAINT chk_quantity_positive CHECK (QuantitySold > 0),
    CONSTRAINT chk_unitprice_positive CHECK (UnitPrice >= 0),
    CONSTRAINT chk_discount_valid CHECK (Discount >= 0 AND Discount <= 1)
);
CREATE INDEX idx_factsales_date ON FactSales(DateID);
CREATE INDEX idx_factsales_customer ON FactSales(CustomerID);
CREATE INDEX idx_factsales_product ON FactSales(ProductID);
CREATE INDEX idx_factsales_employee ON FactSales(EmployeeID);
CREATE INDEX idx_factsales_category ON FactSales(CategoryID);
CREATE INDEX idx_factsales_shipper ON FactSales(ShipperID);
CREATE INDEX idx_factsales_supplier ON FactSales(SupplierID);
CREATE INDEX idx_factsales_date_product ON FactSales(DateID, ProductID);
CREATE INDEX idx_factsales_date_customer ON FactSales(DateID, CustomerID);
COMMENT ON TABLE FactSales IS 'Fact table with sales transactions and measures';
COMMENT ON COLUMN FactSales.SalesID IS 'Surrogate key';
COMMENT ON COLUMN FactSales.TotalAmount IS 'QuantitySold * UnitPrice * (1 - Discount)';
COMMENT ON COLUMN FactSales.TaxAmount IS 'Tax calculated at 10% of TotalAmount';

-- Verify tables
SELECT 
    'Dimension Tables' as table_type,
    COUNT(*) as count
FROM information_schema.tables 
WHERE table_schema = 'northwind' AND table_name LIKE 'Dim%'
UNION ALL
SELECT 
    'Fact Tables' as table_type,
    COUNT(*) as count
FROM information_schema.tables 
WHERE table_schema = 'northwind' AND table_name LIKE 'Fact%';

-- List all created tables
SELECT 
    table_name,
    table_type
FROM information_schema.tables 
WHERE table_schema = 'northwind' AND (table_name LIKE 'Dim%' OR table_name LIKE 'Fact%')
ORDER BY CASE WHEN table_name LIKE 'Dim%' THEN 1 ELSE 2 END, table_name;
