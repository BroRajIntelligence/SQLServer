/* =====================================================================
   Running Calculations and Window Functions  |  SQL Server (T-SQL)
   Part 1: Setup (database, tables, data)
   Part 2: Demo queries in teaching order
   Part 3: Practice exercises with solutions
   ===================================================================== */

---------------------------------------------------------------------
-- PART 1 : SETUP
---------------------------------------------------------------------
IF DB_ID('RunningCalcDB') IS NOT NULL
BEGIN
    ALTER DATABASE RunningCalcDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE RunningCalcDB;
END
GO
CREATE DATABASE RunningCalcDB;
GO
USE RunningCalcDB;
GO

-- Employees (used for employee wise YTD and for FIRST_VALUE / LAST_VALUE on hire dates)
CREATE TABLE dbo.Employees
(
    EmployeeID   INT           NOT NULL PRIMARY KEY,
    EmployeeName VARCHAR(50)   NOT NULL,
    Department   VARCHAR(30)   NOT NULL,
    HireDate     DATE          NOT NULL,
    Rate         DECIMAL(8,2)  NOT NULL
);

-- Customers
CREATE TABLE dbo.Customers
(
    CustomerID   INT           NOT NULL PRIMARY KEY,
    CustomerName VARCHAR(50)   NOT NULL,
    City         VARCHAR(30)   NOT NULL
);

-- Orders (main dataset for the session)
CREATE TABLE dbo.Orders
(
    OrderID     INT            NOT NULL PRIMARY KEY,
    CustomerID  INT            NOT NULL REFERENCES dbo.Customers(CustomerID),
    EmployeeID  INT            NOT NULL REFERENCES dbo.Employees(EmployeeID),
    OrderDate   DATE           NOT NULL,
    Amount      DECIMAL(10,2)  NOT NULL
);

-- Sales (small table for the LAG demo)
CREATE TABLE dbo.Sales
(
    id        INT   NOT NULL PRIMARY KEY,
    [date]    DATE  NOT NULL,
    quantity  INT   NOT NULL
);
GO

INSERT INTO dbo.Employees (EmployeeID, EmployeeName, Department, HireDate, Rate) VALUES
(1, 'Anita',  'Sales',     '2019-03-15', 45.00),
(2, 'Rahul',  'Sales',     '2021-07-01', 38.50),
(3, 'Meera',  'Sales',     '2022-01-10', 41.00),
(4, 'Joseph', 'Support',   '2018-11-20', 35.00),
(5, 'Latha',  'Support',   '2020-05-05', 33.25);

INSERT INTO dbo.Customers (CustomerID, CustomerName, City) VALUES
(1, 'Northwind Traders', 'Kochi'),
(2, 'Blue Harbor Stores', 'Chennai'),
(3, 'Green Leaf Mart',   'Bengaluru');

INSERT INTO dbo.Orders (OrderID, CustomerID, EmployeeID, OrderDate, Amount) VALUES
( 1, 1, 1, '2023-12-10', 120),
( 2, 2, 2, '2023-12-22', 300),
( 3, 1, 1, '2024-01-01', 100),
( 4, 2, 2, '2024-01-02', 500),
( 5, 1, 1, '2024-01-05', 200),
( 6, 3, 3, '2024-01-08', 150),
( 7, 2, 2, '2024-01-10', 200),
( 8, 1, 3, '2024-01-15', 300),
( 9, 3, 3, '2024-02-01', 250),
(10, 1, 1, '2024-02-05', 400),
(11, 2, 2, '2024-02-12', 350),
(12, 3, 1, '2024-02-20', 180),
(13, 1, 3, '2024-03-03', 220),
(14, 2, 2, '2024-03-10', 450),
(15, 3, 3, '2024-03-18', 300),
(16, 1, 1, '2024-03-25', 500),
(17, 2, 1, '2024-04-02', 260),
(18, 3, 2, '2024-04-09', 410),
(19, 1, 3, '2024-04-15', 330),
(20, 2, 3, '2024-04-22', 280);

INSERT INTO dbo.Sales (id, [date], quantity) VALUES
(101, '2024-01-01', 20),
(102, '2024-02-01', 30),
(103, '2024-03-01', 40),
(104, '2024-04-01', 35),
(105, '2024-05-01', 50);
GO

-- Quick check
SELECT * FROM dbo.Orders ORDER BY OrderDate;
GO

---------------------------------------------------------------------
-- PART 2 : DEMO QUERIES
---------------------------------------------------------------------

-- 2.1 Basic window function: grand total repeated on every row (no ORDER BY)
SELECT OrderID, OrderDate, Amount,
       SUM(Amount) OVER () AS GrandTotal
FROM dbo.Orders;

-- 2.2 Running total (cumulative sum)
SELECT OrderID, OrderDate, Amount,
       SUM(Amount) OVER (
           ORDER BY OrderDate
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS RunningTotal
FROM dbo.Orders;

-- 2.3 Running total per customer (PARTITION BY resets the total)
SELECT CustomerID, OrderDate, Amount,
       SUM(Amount) OVER (
           PARTITION BY CustomerID
           ORDER BY OrderDate
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS CustomerRunningTotal
FROM dbo.Orders
ORDER BY CustomerID, OrderDate;

-- 2.4 Year to date (resets every January)
SELECT OrderDate, Amount,
       SUM(Amount) OVER (
           PARTITION BY YEAR(OrderDate)
           ORDER BY OrderDate
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS YTDSales
FROM dbo.Orders
ORDER BY OrderDate;

-- 2.5 Employee wise year to date
SELECT EmployeeID, OrderDate, Amount,
       SUM(Amount) OVER (
           PARTITION BY EmployeeID, YEAR(OrderDate)
           ORDER BY OrderDate
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS YTDSales
FROM dbo.Orders
ORDER BY EmployeeID, OrderDate;

-- 2.6 Previous month sales (aggregate first, then LAG)
WITH MonthlySales AS
(
    SELECT YEAR(OrderDate)  AS Yr,
           MONTH(OrderDate) AS Mn,
           SUM(Amount)      AS MonthlyTotal
    FROM dbo.Orders
    GROUP BY YEAR(OrderDate), MONTH(OrderDate)
)
SELECT *,
       LAG(MonthlyTotal) OVER (ORDER BY Yr, Mn) AS PreviousMonthSales
FROM MonthlySales;

-- 2.7 Month over month change
WITH MonthlySales AS
(
    SELECT YEAR(OrderDate)  AS Yr,
           MONTH(OrderDate) AS Mn,
           SUM(Amount)      AS MonthlyTotal
    FROM dbo.Orders
    GROUP BY YEAR(OrderDate), MONTH(OrderDate)
)
SELECT *,
       MonthlyTotal - LAG(MonthlyTotal) OVER (ORDER BY Yr, Mn) AS MoMChange
FROM MonthlySales;

-- 2.8 LAG with offset and default value
SELECT OrderDate, Amount,
       LAG(Amount, 1, 0) OVER (ORDER BY OrderDate) AS PrevAmount,
       LAG(Amount, 2, 0) OVER (ORDER BY OrderDate) AS TwoRowsBack
FROM dbo.Orders;

-- 2.9 LAG on the Sales table
SELECT id, [date], quantity,
       LAG(quantity) OVER (ORDER BY [date]) AS previous
FROM dbo.Sales;

-- 2.10 LEAD (next row)
SELECT OrderDate, Amount,
       LEAD(Amount, 1) OVER (ORDER BY OrderDate) AS NextAmount
FROM dbo.Orders;

-- 2.11 Employee performance change (LAG per partition)
SELECT EmployeeID, OrderDate, Amount,
       Amount - LAG(Amount) OVER (PARTITION BY EmployeeID ORDER BY OrderDate) AS PerformanceChange
FROM dbo.Orders
ORDER BY EmployeeID, OrderDate;

-- 2.12 FIRST_VALUE
SELECT CustomerID, OrderDate, Amount,
       FIRST_VALUE(Amount) OVER (
           PARTITION BY CustomerID
           ORDER BY OrderDate
       ) AS FirstOrderAmount
FROM dbo.Orders
ORDER BY CustomerID, OrderDate;

-- 2.13 LAST_VALUE trap: default frame stops at the current row
SELECT CustomerID, OrderDate, Amount,
       LAST_VALUE(Amount) OVER (
           PARTITION BY CustomerID
           ORDER BY OrderDate
       ) AS WrongLastAmount
FROM dbo.Orders
ORDER BY CustomerID, OrderDate;

-- 2.14 LAST_VALUE fixed with an explicit frame
SELECT CustomerID, OrderDate, Amount,
       LAST_VALUE(Amount) OVER (
           PARTITION BY CustomerID
           ORDER BY OrderDate
           ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
       ) AS LastOrderAmount
FROM dbo.Orders
ORDER BY CustomerID, OrderDate;

-- 2.15 Hire dates by department (FIRST_VALUE and LAST_VALUE together)
SELECT EmployeeName, Department, HireDate,
       FIRST_VALUE(HireDate) OVER (PARTITION BY Department ORDER BY HireDate) AS FirstHired,
       LAST_VALUE(HireDate)  OVER (PARTITION BY Department ORDER BY HireDate
                                   ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS LastHired
FROM dbo.Employees;

-- 2.16 Date filter: WHERE runs BEFORE the window function
SELECT OrderDate, Amount,
       SUM(Amount) OVER (ORDER BY OrderDate ASC) AS RunningTotal
FROM dbo.Orders
WHERE OrderDate < GETDATE();

-- 2.17 Filtering ON a window result needs a CTE or subquery
WITH T AS
(
    SELECT OrderDate, Amount,
           SUM(Amount) OVER (ORDER BY OrderDate) AS RunningTotal
    FROM dbo.Orders
)
SELECT * FROM T WHERE RunningTotal > 1000;

-- 2.18 Old way: self join (slow, harder to read)
SELECT o1.OrderDate, o1.Amount, SUM(o2.Amount) AS RunningTotal
FROM dbo.Orders o1
JOIN dbo.Orders o2 ON o2.OrderDate <= o1.OrderDate
GROUP BY o1.OrderDate, o1.Amount
ORDER BY o1.OrderDate;

---------------------------------------------------------------------
-- PART 3 : PRACTICE EXERCISES (solutions)
---------------------------------------------------------------------

-- Exercise 1: Running total of Amount for each customer, ordered by date
SELECT CustomerID, OrderDate, Amount,
       SUM(Amount) OVER (PARTITION BY CustomerID ORDER BY OrderDate
                         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CustomerRunningTotal
FROM dbo.Orders;

-- Exercise 2: Previous order amount and difference for every order (whole table)
SELECT OrderDate, Amount,
       LAG(Amount, 1, 0) OVER (ORDER BY OrderDate)           AS PrevAmount,
       Amount - LAG(Amount, 1, 0) OVER (ORDER BY OrderDate)  AS Difference
FROM dbo.Orders;

-- Exercise 3: Complete monthly pipeline
-- Month, Sales, Running Total, Previous Month, Change
WITH MonthlySales AS
(
    SELECT YEAR(OrderDate) AS Yr, MONTH(OrderDate) AS Mn, SUM(Amount) AS Sales
    FROM dbo.Orders
    GROUP BY YEAR(OrderDate), MONTH(OrderDate)
)
SELECT Yr, Mn, Sales,
       SUM(Sales) OVER (ORDER BY Yr, Mn ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS RunningTotal,
       LAG(Sales) OVER (ORDER BY Yr, Mn)                                                  AS PrevMonth,
       Sales - LAG(Sales) OVER (ORDER BY Yr, Mn)                                          AS Change
FROM MonthlySales;

-- Exercise 4: Repair the LAST_VALUE query so it returns the final order amount per customer
-- Broken:
--   LAST_VALUE(Amount) OVER (PARTITION BY CustomerID ORDER BY OrderDate)
-- Fixed:
SELECT CustomerID, OrderDate, Amount,
       LAST_VALUE(Amount) OVER (PARTITION BY CustomerID ORDER BY OrderDate
                                ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS LastOrderAmount
FROM dbo.Orders;
