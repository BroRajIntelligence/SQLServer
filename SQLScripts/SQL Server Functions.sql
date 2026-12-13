/* =====================================================================
   SQL Server Aggregate and Scalar Functions :
   Run section 1 and 2 first. Then run each demo query as you teach.
   ===================================================================== */

-- SECTION 1 : DATABASE AND TABLES
IF DB_ID('SalesDemo') IS NOT NULL
BEGIN
    ALTER DATABASE SalesDemo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SalesDemo;
END
GO
CREATE DATABASE SalesDemo;
GO
USE SalesDemo;
GO

CREATE TABLE Customers (
    CustomerID   INT PRIMARY KEY,
    CustomerName VARCHAR(50) NOT NULL,
    City         VARCHAR(30),
    RegionName   VARCHAR(20)
);
CREATE TABLE Products (
    ProductID   INT PRIMARY KEY,
    ProductName VARCHAR(40) NOT NULL,
    UnitPrice   INT NOT NULL
);
CREATE TABLE Orders (
    OrderID       INT PRIMARY KEY,
    CustomerID    INT NOT NULL,
    SalespersonID INT NULL,          -- NULL means no salesperson assigned
    OrderDate     DATE NOT NULL
);
CREATE TABLE Sales_Denormalized (    -- one flat table, one row per order line
    SaleID       INT PRIMARY KEY,
    OrderID      INT,
    CustomerID   INT,
    CustomerName VARCHAR(50),
    City         VARCHAR(30),
    RegionName   VARCHAR(20),
    ProductName  VARCHAR(40),
    UnitPrice    INT,
    Quantity     INT,
    OrderDate    DATE
);
CREATE TABLE Employees (
    EmployeeID INT PRIMARY KEY,
    Name       VARCHAR(30),
    Salary     INT NULL,
    Sales      INT
);
CREATE TABLE NullDemo (ID INT NULL);  -- tiny table to prove the COUNT rules
GO

-- SECTION 2 : DATA
INSERT INTO Customers (CustomerID, CustomerName, City, RegionName) VALUES
(1, 'Arun Nair', 'Kochi', 'South'),
(2, 'Meera Iyer', 'Chennai', 'South'),
(3, 'Rahul Sharma', 'Delhi', 'North'),
(4, 'Priya Singh', 'Jaipur', 'North'),
(5, 'Karthik Rao', 'Mumbai', 'West'),
(6, 'Sneha Patil', 'Pune', 'West');

INSERT INTO Products (ProductID, ProductName, UnitPrice) VALUES
(1, 'Laptop', 55000),
(2, 'Mobile', 18000),
(3, 'Tablet', 25000),
(4, 'Headphones', 2500),
(5, 'Keyboard', 1200),
(6, 'Monitor', 12000);

INSERT INTO Orders (OrderID, CustomerID, SalespersonID, OrderDate) VALUES
(1, 1, 101, '2026-01-05'),
(2, 2, 102, '2026-01-12'),
(3, 3, NULL, '2026-02-03'),
(4, 4, 101, '2026-02-18'),
(5, 5, 103, '2026-03-07'),
(6, 6, NULL, '2026-03-21'),
(7, 1, 102, '2026-04-02'),
(8, 3, 103, '2026-04-15'),
(9, 2, 101, '2026-05-09'),
(10, 5, NULL, '2026-05-27'),
(11, 4, 102, '2026-06-14'),
(12, 6, 103, '2026-07-01');

INSERT INTO Employees (EmployeeID, Name, Salary, Sales) VALUES
(1, 'Anil', 45000, 120000),
(2, 'Bina', 52000, 95000),
(3, 'Charan', NULL, 70000),
(4, 'Divya', 61000, 150000),
(5, 'Esha', 48000, 80000);

INSERT INTO NullDemo (ID) VALUES
(NULL),
(22),
(1),
(22),
(NULL);

INSERT INTO Sales_Denormalized (SaleID, OrderID, CustomerID, CustomerName, City, RegionName, ProductName, UnitPrice, Quantity, OrderDate) VALUES
(1, 1, 1, 'Arun Nair', 'Kochi', 'South', 'Laptop', 55000, 1, '2026-01-05'),
(2, 1, 1, 'Arun Nair', 'Kochi', 'South', 'Headphones', 2500, 2, '2026-01-05'),
(3, 2, 2, 'Meera Iyer', 'Chennai', 'South', 'Mobile', 18000, 2, '2026-01-12'),
(4, 3, 3, 'Rahul Sharma', 'Delhi', 'North', 'Tablet', 25000, 1, '2026-02-03'),
(5, 3, 3, 'Rahul Sharma', 'Delhi', 'North', 'Keyboard', 1200, 3, '2026-02-03'),
(6, 4, 4, 'Priya Singh', 'Jaipur', 'North', 'Monitor', 12000, 2, '2026-02-18'),
(7, 5, 5, 'Karthik Rao', 'Mumbai', 'West', 'Laptop', 55000, 1, '2026-03-07'),
(8, 5, 5, 'Karthik Rao', 'Mumbai', 'West', 'Keyboard', 1200, 2, '2026-03-07'),
(9, 6, 6, 'Sneha Patil', 'Pune', 'West', 'Mobile', 18000, 1, '2026-03-21'),
(10, 7, 1, 'Arun Nair', 'Kochi', 'South', 'Headphones', 2500, 4, '2026-04-02'),
(11, 8, 3, 'Rahul Sharma', 'Delhi', 'North', 'Tablet', 25000, 2, '2026-04-15'),
(12, 8, 3, 'Rahul Sharma', 'Delhi', 'North', 'Headphones', 2500, 1, '2026-04-15'),
(13, 9, 2, 'Meera Iyer', 'Chennai', 'South', 'Monitor', 12000, 1, '2026-05-09'),
(14, 10, 5, 'Karthik Rao', 'Mumbai', 'West', 'Mobile', 18000, 3, '2026-05-27'),
(15, 11, 4, 'Priya Singh', 'Jaipur', 'North', 'Keyboard', 1200, 5, '2026-06-14'),
(16, 11, 4, 'Priya Singh', 'Jaipur', 'North', 'Headphones', 2500, 2, '2026-06-14'),
(17, 12, 6, 'Sneha Patil', 'Pune', 'West', 'Laptop', 55000, 1, '2026-07-01'),
(18, 12, 6, 'Sneha Patil', 'Pune', 'West', 'Monitor', 12000, 2, '2026-07-01'),
(19, 12, 6, 'Sneha Patil', 'Pune', 'West', 'Keyboard', 1200, 1, '2026-07-01'),
(20, 9, 2, 'Meera Iyer', 'Chennai', 'South', 'Keyboard', 1200, 2, '2026-05-09');
GO

/* =====================================================================
   SECTION 3 : DEMO QUERIES (run one at a time)
   ===================================================================== */

-- Q1 Quick look at the data
SELECT * FROM Customers;
SELECT * FROM Orders;
SELECT TOP 5 * FROM Sales_Denormalized;

-- SCALAR FUNCTIONS -----------------------------------------------------
-- Q2 Built in scalar functions : one result per row
SELECT CustomerName, UPPER(CustomerName) AS UpperName, LEN(CustomerName) AS NameLength, City
FROM Customers;
SELECT GETDATE() AS RightNow;

-- Q3 User defined scalar function
GO
CREATE FUNCTION dbo.Square (@Number INT)
RETURNS INT
AS
BEGIN
    RETURN @Number * @Number
END
GO
SELECT dbo.Square(8) AS Result;                              -- 64
SELECT UnitPrice, dbo.Square(Quantity) AS QtySquared FROM Sales_Denormalized;  -- runs once per row

-- AGGREGATE FUNCTIONS : COUNT ---------------------------------------------
-- Q4 COUNT(*) : every row, NULLs included
SELECT COUNT(*) AS TotalOrders FROM Orders;                  -- 12

-- Q5 COUNT(column) : NULLs ignored
SELECT COUNT(SalespersonID) AS OrdersWithSalesperson FROM Orders;   -- 9

-- Q6 COUNT(DISTINCT column) : unique, non NULL
SELECT COUNT(DISTINCT CustomerID) AS UniqueCustomers FROM Orders;   -- 6

-- Q7 All three together on the tiny NullDemo table (values NULL, 22, 1, 22, NULL)
SELECT COUNT(*) AS CountStar, COUNT(ID) AS CountID, COUNT(DISTINCT ID) AS CountDistinctID
FROM NullDemo;                                               -- 5, 3, 2

-- Q8 Counting NULL and NOT NULL values
SELECT COUNT(*) AS BlankSalesperson FROM Orders WHERE SalespersonID IS NULL;      -- 3
SELECT COUNT(*) AS FilledSalesperson FROM Orders WHERE SalespersonID IS NOT NULL; -- 9
SELECT SUM(CASE WHEN SalespersonID IS NULL THEN 1 ELSE 0 END) AS Blanks,
       SUM(CASE WHEN SalespersonID IS NOT NULL THEN 1 ELSE 0 END) AS Filled
FROM Orders;

-- Q9 System table trick : fast row count without scanning the table
SELECT rows FROM sysindexes WHERE id = OBJECT_ID('Orders') AND indid < 2;          -- 12
-- Modern equivalent
SELECT SUM(row_count) AS TotalRows
FROM sys.dm_db_partition_stats
WHERE object_id = OBJECT_ID('Orders') AND index_id < 2;

-- SUM, AVG, MIN, MAX -------------------------------------------------------
-- Q10 SUM
SELECT SUM(UnitPrice * Quantity) AS TotalSales FROM Sales_Denormalized;           -- 446100

-- Q11 AVG
SELECT AVG(UnitPrice * Quantity) AS AvgOrderValue FROM Sales_Denormalized;        -- 22305
SELECT AVG(Salary) AS AvgSalary, COUNT(Salary) AS SalaryCount, COUNT(*) AS EmployeeCount
FROM Employees;                                              -- NULL salary ignored: 51500, 4, 5

-- Q12 MIN and MAX
SELECT MIN(UnitPrice) AS CheapestProduct, MAX(UnitPrice) AS CostliestProduct FROM Products;  -- 1200, 55000
SELECT MIN(OrderDate) AS FirstOrder, MAX(OrderDate) AS LatestOrder FROM Orders;   -- 2026-01-05, 2026-07-01

-- GROUP BY and HAVING ------------------------------------------------------
-- Q13 Total sales by customer
SELECT CustomerName, SUM(UnitPrice * Quantity) AS TotalSales
FROM Sales_Denormalized
GROUP BY CustomerName
ORDER BY TotalSales DESC;

-- Q14 INVALID : City is neither aggregated nor grouped (this raises an error on purpose)
SELECT CustomerName, City, SUM(UnitPrice * Quantity)
FROM Sales_Denormalized
GROUP BY CustomerName;

-- Q15 Fixed version
SELECT CustomerName, City, SUM(UnitPrice * Quantity) AS TotalSales
FROM Sales_Denormalized
GROUP BY CustomerName, City;

-- Q16 HAVING : customers with sales above 50000
SELECT CustomerName, SUM(UnitPrice * Quantity) AS TotalSales
FROM Sales_Denormalized
GROUP BY CustomerName
HAVING SUM(UnitPrice * Quantity) > 50000
ORDER BY TotalSales DESC;                                    -- Priya Singh drops out

-- Q17 WHERE and HAVING together : WHERE filters rows first, HAVING filters groups after
SELECT RegionName, SUM(UnitPrice * Quantity) AS RegionSales
FROM Sales_Denormalized
WHERE Quantity >= 2
GROUP BY RegionName
HAVING SUM(UnitPrice * Quantity) > 60000;                    -- North 88600, West 80400

-- Q18 Regions above the average of all region totals (subquery inside HAVING)
SELECT RegionName, SUM(UnitPrice * Quantity) AS RegionSales
FROM Sales_Denormalized
GROUP BY RegionName
HAVING SUM(UnitPrice * Quantity) >
(
    SELECT AVG(RegionTotal)
    FROM (SELECT SUM(UnitPrice * Quantity) AS RegionTotal
          FROM Sales_Denormalized
          GROUP BY RegionName) AS t
);                                                           -- West only

-- Q19 INVALID : aggregate inside WHERE
SELECT CustomerName FROM Sales_Denormalized WHERE SUM(UnitPrice * Quantity) > 50000;

-- MIXING SCALAR AND AGGREGATE -----------------------------------------------
-- Q20
SELECT UPPER(CustomerName) AS Customer, SUM(UnitPrice * Quantity) AS TotalSales
FROM Sales_Denormalized
GROUP BY CustomerName;

SELECT ROUND(AVG(UnitPrice * Quantity), 2) AS AvgSales FROM Sales_Denormalized;   -- 22305

-- NUMERIC FUNCTIONS ---------------------------------------------------------
-- Q21
SELECT FLOOR(6.7) AS FloorValue,      -- 6
       CEILING(6.1) AS CeilingValue,  -- 7
       SIGN(-10) AS NegativeSign,     -- -1
       SIGN(0) AS ZeroSign,           -- 0
       SIGN(25) AS PositiveSign;      -- 1

/* =====================================================================
   SECTION 4 : EXERCISES FOR STUDENTS
   1. How many rows are in Sales_Denormalized?
   2. How many different products were sold?
   3. What is the total quantity sold for each product, highest first?
   4. Which cities have total sales above 80000?
   5. Show customer names in uppercase with their average line value rounded to 2 decimals.
   6. How many orders have no salesperson, and what is that as a percentage of all orders?
   ===================================================================== */

/* =====================================================================
   SECTION 5 : ANSWERS
   ===================================================================== */
-- A1  (20)
SELECT COUNT(*) FROM Sales_Denormalized;
-- A2  (6)
SELECT COUNT(DISTINCT ProductName) FROM Sales_Denormalized;
-- A3
SELECT ProductName, SUM(Quantity) AS TotalQty
FROM Sales_Denormalized GROUP BY ProductName ORDER BY TotalQty DESC;
-- A4
SELECT City, SUM(UnitPrice * Quantity) AS CitySales
FROM Sales_Denormalized GROUP BY City HAVING SUM(UnitPrice * Quantity) > 80000;
-- A5
SELECT UPPER(CustomerName) AS Customer, ROUND(AVG(UnitPrice * Quantity * 1.0), 2) AS AvgLineValue
FROM Sales_Denormalized GROUP BY CustomerName;
-- A6  (3 orders, 25 percent)
SELECT COUNT(*) - COUNT(SalespersonID) AS NoSalesperson,
       (COUNT(*) - COUNT(SalespersonID)) * 100.0 / COUNT(*) AS Percentage
FROM Orders;
