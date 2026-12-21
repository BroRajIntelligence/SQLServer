/* =====================================================================
   GROUPING EXTENSIONS IN SQL SERVER
   Practical demo script: ROLLUP, CUBE, GROUPING SETS, GROUPING()
   and the empty grouping set ()

   Run the SETUP section first. Then run each DEMO one query at a time
   while you teach. Works on SQL Server 2016 or later (DROP IF EXISTS).
   ===================================================================== */


/* =====================================================================
   SETUP: database, demo table and exercise table
   ===================================================================== */
IF DB_ID('GroupingDemo') IS NULL
    CREATE DATABASE GroupingDemo;
GO

USE GroupingDemo;
GO

-- Main teaching table (the Sales dataset: East and West, TV and Radio)
DROP TABLE IF EXISTS dbo.Sales;
GO

CREATE TABLE dbo.Sales (
    Region  VARCHAR(50),
    Product VARCHAR(50),
    Amount  INT
);
GO

INSERT INTO dbo.Sales (Region, Product, Amount) VALUES
('East', 'TV',    1000),
('East', 'Radio',  500),
('West', 'TV',    1200),
('West', 'Radio',  700);
GO

-- Exercise table (North and South, TV and Radio)
DROP TABLE IF EXISTS dbo.SalesNorthSouth;
GO

CREATE TABLE dbo.SalesNorthSouth (
    Region  VARCHAR(20),
    Product VARCHAR(20),
    Amount  INT
);
GO

INSERT INTO dbo.SalesNorthSouth (Region, Product, Amount) VALUES
('North', 'TV',    1000),
('North', 'Radio',  500),
('South', 'TV',     700),
('South', 'Radio',  400);
GO

-- Check: you should see 4 rows in each table
SELECT * FROM dbo.Sales;
SELECT * FROM dbo.SalesNorthSouth;
GO


/* =====================================================================
   DEMO 1: The limit of a plain GROUP BY and the old UNION ALL way
   ===================================================================== */

-- 1A. One level per query
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY Region, Product
ORDER BY Region, Product;

SELECT Region, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY Region;

SELECT Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY Product;

-- 1B. The old way: three queries glued together with UNION ALL
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY Region, Product
UNION ALL
SELECT Region, NULL, SUM(Amount)
FROM dbo.Sales
GROUP BY Region
UNION ALL
SELECT NULL, NULL, SUM(Amount)
FROM dbo.Sales;


/* =====================================================================
   DEMO 2: ROLLUP (hierarchical subtotals plus grand total)
   Expect 7 rows: 4 detail, 2 region subtotals, 1 grand total
   ===================================================================== */
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY ROLLUP (Region, Product)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;


/* =====================================================================
   DEMO 3: ROLLUP column order matters
   Same columns, flipped order: now the subtotals are per Product
   ===================================================================== */
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY ROLLUP (Product, Region)
ORDER BY GROUPING(Product), Product, GROUPING(Region), Region;


/* =====================================================================
   DEMO 4: CUBE (all possible combinations)
   Expect 9 rows: 4 detail, 2 region subtotals, 2 product subtotals,
   1 grand total
   ===================================================================== */
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY CUBE (Region, Product)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;


/* =====================================================================
   DEMO 5: GROUPING SETS (you choose the levels)
   These four sets give exactly the same 9 rows as CUBE
   ===================================================================== */
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY GROUPING SETS (
    (Region, Product),   -- normal group
    (Region),            -- subtotal by Region
    (Product),           -- subtotal by Product
    ()                   -- grand total
)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;


/* =====================================================================
   DEMO 6: One query instead of many
   Region and Product and both together. No grand total, because
   we did not ask for one. Expect 8 rows.
   ===================================================================== */
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY GROUPING SETS (
    (Region),
    (Product),
    (Region, Product)
)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;


/* =====================================================================
   DEMO 7: ROLLUP and CUBE together inside GROUPING SETS
   SQL Server does not remove duplicate groups, so the levels shared
   by ROLLUP and CUBE appear twice. Expect 16 rows (7 plus 9).
   ===================================================================== */
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY GROUPING SETS (
    ROLLUP (Region, Product),
    CUBE (Region, Product)
)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;


/* =====================================================================
   DEMO 8: The empty grouping set ()
   ===================================================================== */

-- 8A. Grand total only
SELECT 'ALL' AS Label, SUM(Amount) AS GrandTotal
FROM dbo.Sales
GROUP BY ();

-- 8B. Region totals plus the overall total
SELECT Region, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY GROUPING SETS (
    (Region),
    ()
)
ORDER BY GROUPING(Region), Region;


/* =====================================================================
   DEMO 9: The NULL ambiguity problem
   We add one East row whose Product is genuinely missing (NULL).
   ===================================================================== */
INSERT INTO dbo.Sales (Region, Product, Amount) VALUES ('East', NULL, 300);

-- Two East rows now show NULL in Product. Which one is the subtotal?
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.Sales
GROUP BY ROLLUP (Region, Product)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;


/* =====================================================================
   DEMO 10: GROUPING() solves it
   0 = column is part of the real group, 1 = column was aggregated away
   ===================================================================== */
SELECT
    Region,
    Product,
    SUM(Amount)       AS TotalAmount,
    GROUPING(Region)  AS RegionGrouped,
    GROUPING(Product) AS ProductGrouped
FROM dbo.Sales
GROUP BY ROLLUP (Region, Product)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;

-- Clean up the extra row so the numbers return to normal
DELETE FROM dbo.Sales WHERE Product IS NULL;
SELECT COUNT(*) AS RowsInSales FROM dbo.Sales;   -- should be 4


/* =====================================================================
   DEMO 11: Label subtotal and grand total rows with CASE and GROUPING()
   ===================================================================== */
SELECT
    CASE WHEN GROUPING(s.Region) = 1
         THEN 'ALL REGIONS'
         ELSE s.Region END   AS Region,
    CASE WHEN GROUPING(s.Product) = 1
         THEN 'ALL PRODUCTS'
         ELSE s.Product END  AS Product,
    SUM(s.Amount)            AS TotalAmount
FROM dbo.Sales s
GROUP BY ROLLUP (s.Region, s.Product)
ORDER BY GROUPING(s.Region), s.Region, GROUPING(s.Product), s.Product;


/* =====================================================================
   PRACTICE EXERCISE (table: dbo.SalesNorthSouth)
   Try each task yourself first, then check the solutions below.

   Task 1. Region subtotals and a grand total using ROLLUP.
   Task 2. Add product subtotals as well using CUBE.
   Task 3. Return only product totals and the grand total using
           GROUPING SETS.
   Task 4. Label the subtotal and grand total rows using GROUPING().
   ===================================================================== */


/* =====================================================================
   EXERCISE SOLUTIONS
   ===================================================================== */

-- Task 1: ROLLUP
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.SalesNorthSouth
GROUP BY ROLLUP (Region, Product)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;

-- Task 2: CUBE
SELECT Region, Product, SUM(Amount) AS TotalAmount
FROM dbo.SalesNorthSouth
GROUP BY CUBE (Region, Product)
ORDER BY GROUPING(Region), Region, GROUPING(Product), Product;

-- Task 3: GROUPING SETS (product totals and grand total only)
SELECT Product, SUM(Amount) AS TotalAmount
FROM dbo.SalesNorthSouth
GROUP BY GROUPING SETS (
    (Product),
    ()
)
ORDER BY GROUPING(Product), Product;

-- Task 4: labels with CASE and GROUPING()
SELECT
    CASE WHEN GROUPING(s.Region) = 1
         THEN 'ALL REGIONS'
         ELSE s.Region END   AS Region,
    CASE WHEN GROUPING(s.Product) = 1
         THEN 'ALL PRODUCTS'
         ELSE s.Product END  AS Product,
    SUM(s.Amount)            AS TotalAmount
FROM dbo.SalesNorthSouth s
GROUP BY ROLLUP (s.Region, s.Product)
ORDER BY GROUPING(s.Region), s.Region, GROUPING(s.Product), s.Product;


/* =====================================================================
   OPTIONAL BONUS: AdventureWorks sample database
   Change the database name below to match your installation.
   ===================================================================== */
-- USE AdventureWorks2022;
-- GO

-- ROLLUP: total for each sales person, then a grand total
-- SELECT s.SalesPersonID, s.CustomerID, SUM(s.SubTotal) AS SubTotalSum
-- FROM Sales.SalesOrderHeader s
-- GROUP BY ROLLUP (s.SalesPersonID, s.CustomerID);

-- ROLLUP on territories: group, then country, then territory name
-- SELECT [Group], CountryRegionCode, Name, SUM(SalesYTD) AS YtdSales
-- FROM Sales.SalesTerritory
-- GROUP BY ROLLUP ([Group], CountryRegionCode, Name);

-- CUBE on inventory
-- SELECT LocationID, Shelf, SUM(Quantity) AS TotalQuantity
-- FROM Production.ProductInventory
-- GROUP BY CUBE (LocationID, Shelf);

-- GROUPING SETS with ROLLUP and CUBE together
-- SELECT LocationID, Shelf, SUM(Quantity) AS TotalQuantity
-- FROM Production.ProductInventory
-- GROUP BY GROUPING SETS (ROLLUP (LocationID, Shelf), CUBE (LocationID, Shelf));

-- Location totals plus the overall total
-- SELECT LocationID, SUM(Quantity) AS TotalQuantity
-- FROM Production.ProductInventory
-- GROUP BY GROUPING SETS (LocationID, ());
