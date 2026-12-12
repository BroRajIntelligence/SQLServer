/* ==========================================================
   SQL Server Query Basics - practice database
   Part 1: setup   Part 2: demo queries   Part 3: exercise answers
   Works on SQL Server 2016 or later (OFFSET FETCH needs 2012+)
   ========================================================== */
IF DB_ID('QueryBasicsDB') IS NULL CREATE DATABASE QueryBasicsDB;
GO
USE QueryBasicsDB;
GO

/* ---------- PART 1: SETUP ---------- */
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Customers;
DROP TABLE IF EXISTS Employees;
DROP TABLE IF EXISTS Sales_Denormalized;
DROP TABLE IF EXISTS SalesData;
DROP TABLE IF EXISTS film;
GO

CREATE TABLE Customers (
    CustomerID   INT PRIMARY KEY,
    CustomerName VARCHAR(50) NOT NULL,
    City         VARCHAR(50) NULL,
    Country      VARCHAR(50) NOT NULL
);
CREATE TABLE Orders (
    OrderID    INT PRIMARY KEY,
    CustomerID INT NOT NULL REFERENCES Customers(CustomerID),
    OrderDate  DATE NOT NULL,
    Amount     DECIMAL(10,2) NOT NULL
);
CREATE TABLE Employees (
    EmpID      INT PRIMARY KEY,
    EmpName    VARCHAR(50) NOT NULL,
    Department VARCHAR(30) NOT NULL,
    Salary     INT NOT NULL,
    HireDate   DATE NOT NULL
);
CREATE TABLE Sales_Denormalized (
    SaleID       INT PRIMARY KEY,
    SaleDate     DATE NOT NULL,
    CustomerName VARCHAR(50) NOT NULL,
    City         VARCHAR(50) NULL,
    ProductName  VARCHAR(50) NOT NULL,
    Category     VARCHAR(30) NOT NULL,
    Quantity     INT NOT NULL,
    UnitPrice    DECIMAL(10,2) NOT NULL
);
CREATE TABLE film (
    film_id    INT PRIMARY KEY,
    title      VARCHAR(50) NOT NULL,
    rating     VARCHAR(10) NOT NULL,
    rentalrate DECIMAL(4,2) NOT NULL
);
GO

INSERT INTO Customers (CustomerID, CustomerName, City, Country) VALUES
  (1, 'Rajesh', 'Chennai', 'India'),
  (2, 'Ramesh', 'Kochi', 'India'),
  (3, 'Anita', 'Mumbai', 'India'),
  (4, 'Suresh', 'Kochi', 'India'),
  (5, 'Rahul', 'Delhi', 'India'),
  (6, 'Jeremy', 'London', 'UK'),
  (7, 'Priya', 'Chennai', 'India'),
  (8, 'Mahesh', 'Bengaluru', 'India'),
  (9, 'Sara', 'Mumbai', 'India'),
  (10, 'Ravi', NULL, 'India'),
  (11, 'Lakshmi', 'Kochi', 'India'),
  (12, 'Omar', NULL, 'UAE');

INSERT INTO Orders (OrderID, CustomerID, OrderDate, Amount) VALUES
  (101, 1, '2024-12-28', 1200),
  (102, 2, '2025-01-03', 450),
  (103, 3, '2025-01-05', 780),
  (104, 1, '2025-01-09', 2300),
  (105, 4, '2025-01-12', 560),
  (106, 5, '2025-01-15', 990),
  (107, 2, '2025-01-18', 1500),
  (108, 6, '2025-01-22', 310),
  (109, 7, '2025-01-25', 870),
  (110, 3, '2025-01-28', 640),
  (111, 8, '2025-01-31', 1750),
  (112, 9, '2025-02-02', 420),
  (113, 10, '2025-02-06', 1100),
  (114, 4, '2025-02-10', 2050),
  (115, 11, '2025-02-14', 380);

INSERT INTO Employees (EmpID, EmpName, Department, Salary, HireDate) VALUES
  (1, 'Jerry', 'Sales', 52000, '2019-03-15'),
  (2, 'Amy', 'IT', 61000, '2020-07-01'),
  (3, 'Ali', 'HR', 45000, '2018-11-20'),
  (4, 'Anil', 'Finance', 58000, '2021-01-10'),
  (5, 'Jerome', 'Sales', 49000, '2022-05-05'),
  (6, 'Meera', 'IT', 72000, '2017-09-12'),
  (7, 'Karthik', 'Sales', 53000, '2020-02-18'),
  (8, 'Divya', 'Finance', 64000, '2019-08-30'),
  (9, 'Arun', 'IT', 67000, '2021-06-25'),
  (10, 'Nisha', 'HR', 47000, '2023-01-09'),
  (11, 'Joseph', 'Sales', 51000, '2022-10-17'),
  (12, 'Fathima', 'Finance', 69000, '2018-04-02');

INSERT INTO Sales_Denormalized (SaleID, SaleDate, CustomerName, City, ProductName, Category, Quantity, UnitPrice) VALUES
  (1, '2025-03-02', 'Jeremy', 'London', 'Mouse', 'Electronics', 4, 800),
  (2, '2025-01-12', 'Ramesh', 'Kochi', 'Pen', 'Stationery', 5, 20),
  (3, '2025-01-02', 'Ravi', NULL, 'Laptop', 'Electronics', 5, 55000),
  (4, '2025-01-08', 'Ramesh', 'Kochi', 'Desk', 'Furniture', 4, 9500),
  (5, '2025-01-27', 'Ramesh', 'Kochi', 'Chair', 'Furniture', 4, 6500),
  (6, '2025-03-21', 'Ravi', NULL, 'Laptop', 'Electronics', 2, 55000),
  (7, '2025-03-13', 'Ravi', NULL, 'Laptop', 'Electronics', 5, 55000),
  (8, '2025-03-28', 'Rajesh', 'Chennai', 'Mouse', 'Electronics', 1, 800),
  (9, '2025-01-18', 'Anita', 'Mumbai', 'Keyboard', 'Electronics', 4, 1500),
  (10, '2025-03-27', 'Ramesh', 'Kochi', 'Chair', 'Furniture', 3, 6500),
  (11, '2025-03-19', 'Lakshmi', 'Kochi', 'Mouse', 'Electronics', 1, 800),
  (12, '2025-01-18', 'Lakshmi', 'Kochi', 'Mouse', 'Electronics', 3, 800),
  (13, '2025-01-20', 'Omar', NULL, 'Laptop', 'Electronics', 5, 55000),
  (14, '2025-02-25', 'Suresh', 'Kochi', 'Desk', 'Furniture', 5, 9500),
  (15, '2025-02-12', 'Jeremy', 'London', 'Desk', 'Furniture', 5, 9500),
  (16, '2025-03-25', 'Rahul', 'Delhi', 'Mouse', 'Electronics', 2, 800),
  (17, '2025-02-17', 'Suresh', 'Kochi', 'Laptop', 'Electronics', 5, 55000),
  (18, '2025-02-20', 'Mahesh', 'Bengaluru', 'Keyboard', 'Electronics', 4, 1500),
  (19, '2025-02-06', 'Ramesh', 'Kochi', 'Laptop', 'Electronics', 5, 55000),
  (20, '2025-02-02', 'Jeremy', 'London', 'Mouse', 'Electronics', 4, 800),
  (21, '2025-03-26', 'Lakshmi', 'Kochi', 'Laptop', 'Electronics', 5, 55000),
  (22, '2025-03-16', 'Jeremy', 'London', 'Keyboard', 'Electronics', 3, 1500),
  (23, '2025-01-27', 'Ravi', NULL, 'Pen', 'Stationery', 4, 20),
  (24, '2025-03-22', 'Ramesh', 'Kochi', 'Keyboard', 'Electronics', 4, 1500);

INSERT INTO film (film_id, title, rating, rentalrate) VALUES
  (1, 'Blue Harbor', 'R', 4.99),
  (2, 'Night Train', 'R', 2.99),
  (3, 'Last Race', 'R', 0.99),
  (4, 'Sunny Days', 'G', 0.99),
  (5, 'Toy Garden', 'G', 1.99),
  (6, 'Family Trip', 'PG', 2.99),
  (7, 'Magic Lane', 'PG', 3.99),
  (8, 'Dark Alley', 'NC-17', 4.99);


/* Large table for TABLESAMPLE (about 20000 rows, spread over many pages) */
SELECT TOP (20000)
       ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS SalesID,
       ABS(CHECKSUM(NEWID())) % 5000 AS Amount,
       CAST('x' AS CHAR(200)) AS Filler
INTO SalesData
FROM sys.all_objects a CROSS JOIN sys.all_objects b;
GO

/* Check that every table has rows */
SELECT 'Customers' AS TableName, COUNT(*) AS TotalRows FROM Customers
UNION ALL SELECT 'Orders', COUNT(*) FROM Orders
UNION ALL SELECT 'Employees', COUNT(*) FROM Employees
UNION ALL SELECT 'Sales_Denormalized', COUNT(*) FROM Sales_Denormalized
UNION ALL SELECT 'SalesData', COUNT(*) FROM SalesData
UNION ALL SELECT 'film', COUNT(*) FROM film;
GO

/* ---------- PART 2: DEMO QUERIES (in teaching order) ---------- */

-- 1. SELECT
SELECT * FROM Customers;

-- 2. SELECT best practice: name only the columns you need
SELECT CustomerName, City FROM Customers;

-- 3. Column aliases
SELECT CustomerName AS Customer, City AS Location FROM Customers;

-- 3b. Alias on a calculated column
SELECT SaleID, ProductName, Quantity * UnitPrice AS LineTotal
FROM Sales_Denormalized;

-- 3c. Table aliases with a join
SELECT o.OrderID, c.CustomerName
FROM Orders o
JOIN Customers c ON o.CustomerID = c.CustomerID;

-- 4. DISTINCT
SELECT DISTINCT City FROM Customers;
SELECT DISTINCT City, Country FROM Customers;   -- unique combinations of both columns

-- 5. TOP
SELECT TOP 5 * FROM Orders;

-- 6. TOP with ORDER BY, and PERCENT
SELECT TOP 3 * FROM Orders ORDER BY OrderDate DESC;
SELECT TOP 50 PERCENT * FROM Orders ORDER BY OrderID;   -- 15 rows, rounds up to 8

-- 7. Random sampling
SELECT TOP 10 * FROM Sales_Denormalized ORDER BY NEWID();   -- run twice, rows change
SELECT * FROM SalesData TABLESAMPLE (20 PERCENT);            -- fast, approximate
SELECT * FROM SalesData TABLESAMPLE (100 ROWS);
SELECT TOP 20 * FROM Employees ORDER BY NEWID();

-- 8. OFFSET FETCH (page 2 of size 5)
SELECT * FROM Employees ORDER BY EmpID OFFSET 5 ROWS FETCH NEXT 5 ROWS ONLY;

-- 9. Pagination formula with variables
DECLARE @PageNum INT = 3, @PageSize INT = 5;
SELECT * FROM Employees
ORDER BY EmpID
OFFSET (@PageNum - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY;

-- 9b. ROW_NUMBER alternative
WITH OrderedEmployees AS (
    SELECT *, ROW_NUMBER() OVER (ORDER BY EmpID) AS RowNum
    FROM Employees
)
SELECT * FROM OrderedEmployees WHERE RowNum BETWEEN 6 AND 10;

-- 10. ORDER BY
SELECT * FROM Customers ORDER BY CustomerName ASC;
SELECT * FROM Orders ORDER BY OrderDate DESC;
SELECT * FROM Customers ORDER BY City, CustomerName;

-- 11. Logical execution order: alias in WHERE fails, in ORDER BY works
-- SELECT SaleID, Quantity * UnitPrice AS LineTotal FROM Sales_Denormalized WHERE LineTotal > 5000;   -- ERROR
SELECT SaleID, Quantity * UnitPrice AS LineTotal
FROM Sales_Denormalized
WHERE Quantity * UnitPrice > 5000;                 -- repeat the expression
SELECT * FROM (
    SELECT SaleID, Quantity * UnitPrice AS LineTotal FROM Sales_Denormalized
) AS t
WHERE LineTotal > 5000;                            -- or use a subquery
SELECT SaleID, Quantity * UnitPrice AS LineTotal
FROM Sales_Denormalized
ORDER BY LineTotal DESC;                           -- ORDER BY may use the alias

-- 12. WHERE vs HAVING
-- SELECT City, COUNT(*) FROM Customers WHERE COUNT(*) > 1;   -- ERROR: aggregate in WHERE
SELECT City, COUNT(*) AS TotalCustomers
FROM Customers
GROUP BY City
HAVING COUNT(*) > 1;

SELECT rating, AVG(rentalrate) AS AvgRate
FROM film
WHERE rating IN ('R', 'G', 'PG')
GROUP BY rating
HAVING AVG(rentalrate) < 3;

-- 13. Filters and BETWEEN
SELECT * FROM Orders WHERE OrderDate BETWEEN '2025-01-01' AND '2025-01-31';
SELECT * FROM Employees WHERE EmpID BETWEEN 2 AND 5;     -- includes 2, 3, 4 and 5

-- 14. LIKE
SELECT * FROM Customers WHERE CustomerName LIKE 'R%';
SELECT * FROM Customers WHERE CustomerName LIKE '%esh';
SELECT * FROM Customers WHERE CustomerName LIKE '%a%';
SELECT * FROM Employees WHERE EmpName LIKE 'Jer%';
SELECT * FROM Employees WHERE EmpName LIKE 'a__';

-- 15. NULL handling
SELECT * FROM Customers WHERE City = NULL;        -- wrong: returns nothing
SELECT * FROM Customers WHERE City IS NULL;
SELECT * FROM Customers WHERE City IS NOT NULL;
SELECT CustomerName, ISNULL(City, '-') AS City FROM Customers;

-- 16. SELECT ALL (the default) and DISTINCT
SELECT ALL City FROM Customers;
SELECT DISTINCT City FROM Customers;

/* ---------- PART 3: EXERCISE ANSWERS (try first, then check) ---------- */

-- Ex 1: name and city of customers from Kochi, with aliases
SELECT CustomerName AS Customer, City AS Location FROM Customers WHERE City = 'Kochi';
-- Ex 2: unique countries
SELECT DISTINCT Country FROM Customers;
-- Ex 3: latest three orders
SELECT TOP 3 * FROM Orders ORDER BY OrderDate DESC;
-- Ex 4: page 2 of Employees, salary descending, 4 rows per page
SELECT * FROM Employees ORDER BY Salary DESC OFFSET 4 ROWS FETCH NEXT 4 ROWS ONLY;
-- Ex 5: cities with more than one customer
SELECT City, COUNT(*) AS TotalCustomers FROM Customers GROUP BY City HAVING COUNT(*) > 1;
-- Ex 6: February 2025 orders above 400
SELECT * FROM Orders WHERE OrderDate BETWEEN '2025-02-01' AND '2025-02-28' AND Amount > 400;
-- Ex 7: names starting with R and city not missing
SELECT * FROM Customers WHERE CustomerName LIKE 'R%' AND City IS NOT NULL;
-- Ex 8: every customer city, missing replaced with a dash
SELECT CustomerName, ISNULL(City, '-') AS City FROM Customers;
