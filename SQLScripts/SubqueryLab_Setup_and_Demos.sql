/*==============================================================
  SQL SUBQUERIES MASTERCLASS  |  SQL Server practice script
  Part A: setup (run once)   Part B: demos 1 to 18
  Part C: exercises and solutions
==============================================================*/

/*---------------- PART A : SETUP ----------------*/
USE master;
GO
IF DB_ID('SubqueryLab') IS NOT NULL
BEGIN
    ALTER DATABASE SubqueryLab SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SubqueryLab;
END
GO
CREATE DATABASE SubqueryLab;
GO
USE SubqueryLab;
GO

CREATE TABLE Customers (
    CustomerID   INT         NOT NULL PRIMARY KEY,
    CustomerName VARCHAR(50) NOT NULL,
    City         VARCHAR(30) NULL
);

CREATE TABLE Orders (
    OrderID     INT           NOT NULL PRIMARY KEY,
    CustomerID  INT           NULL REFERENCES Customers(CustomerID),  -- NULL allowed on purpose (guest order)
    OrderDate   DATE          NOT NULL,
    TotalAmount DECIMAL(10,2) NOT NULL
);

CREATE TABLE Products (
    ProductID   INT           NOT NULL PRIMARY KEY,
    ProductName VARCHAR(50)   NOT NULL,
    Category    VARCHAR(30)   NOT NULL,
    UnitPrice   DECIMAL(10,2) NOT NULL
);

CREATE TABLE Employees (
    EmployeeID   INT         NOT NULL PRIMARY KEY,
    EmployeeName VARCHAR(50) NOT NULL,
    ManagerID    INT         NULL REFERENCES Employees(EmployeeID)
);
GO

INSERT INTO Customers (CustomerID, CustomerName, City) VALUES
(1,  'Anita Sharma',  'Kochi'),
(2,  'Rahul Verma',   'Mumbai'),
(3,  'Priya Nair',    'Thrissur'),
(4,  'Arjun Menon',   'Palakkad'),
(5,  'Sneha Iyer',    'Chennai'),
(6,  'Vikram Das',    'Delhi'),
(7,  'Divya Pillai',  'Kozhikode'),
(8,  'Manoj Kumar',   'Bengaluru'),
(9,  'Karan Shah',    'Ahmedabad'),   -- never ordered
(10, 'Meera Joseph',  'Kottayam');    -- never ordered

INSERT INTO Orders (OrderID, CustomerID, OrderDate, TotalAmount) VALUES
(101, 1,    '2025-01-05', 1200.00),
(102, 1,    '2025-01-20',   85.00),
(103, 1,    '2025-02-11',  430.00),
(104, 1,    '2025-03-02',   60.00),
(105, 1,    '2025-03-18',  920.00),
(106, 2,    '2025-01-09',  310.00),
(107, 2,    '2025-02-01',  150.00),
(108, 2,    '2025-02-25',   45.00),
(109, 2,    '2025-03-30',  780.00),
(110, 3,    '2025-01-14',  520.00),
(111, 3,    '2025-02-19',   95.00),
(112, 3,    '2025-03-08',  230.00),
(113, 4,    '2025-02-03',  640.00),
(114, 4,    '2025-03-21',   75.00),
(115, 5,    '2025-01-27',  410.00),
(116, 5,    '2025-03-12',   35.00),
(117, 6,    '2025-02-14',  260.00),
(118, 7,    '2025-03-05',  120.00),
(119, 8,    '2025-03-25',   55.00),
(120, NULL, '2025-03-28',  199.00);   -- guest order, no customer

INSERT INTO Products (ProductID, ProductName, Category, UnitPrice) VALUES
(1,  'Laptop',       'Electronics',  900.00),
(2,  'Smartphone',   'Electronics',  500.00),
(3,  'Monitor',      'Electronics',  220.00),
(4,  'Headphones',   'Electronics',   60.00),
(5,  'Keyboard',     'Electronics',   45.00),
(6,  'Sofa',         'Furniture',   1200.00),
(7,  'Desk',         'Furniture',    320.00),
(8,  'Office Chair', 'Furniture',    150.00),
(9,  'Bookshelf',    'Furniture',    110.00),
(10, 'Notebook',     'Stationery',     5.00),
(11, 'Pen Set',      'Stationery',    12.00),
(12, 'Planner',      'Stationery',    20.00),
(13, 'Backpack',     'Accessories',   40.00);

INSERT INTO Employees (EmployeeID, EmployeeName, ManagerID) VALUES
(1, 'Rohan',  NULL),
(2, 'Meena',  1),
(3, 'Suresh', 1),
(4, 'Anu',    2),
(5, 'Dev',    2),
(6, 'Lekha',  3),
(7, 'Imran',  4);
GO

-- Quick check of what we created
SELECT 'Customers' AS TableName, COUNT(*) AS TotalRows FROM Customers UNION ALL
SELECT 'Orders',    COUNT(*) FROM Orders    UNION ALL
SELECT 'Products',  COUNT(*) FROM Products  UNION ALL
SELECT 'Employees', COUNT(*) FROM Employees;
GO

/*---------------- PART B : DEMOS ----------------*/

-- DEMO 1 : subquery in HAVING (customers whose total spend is above the average order amount)
SELECT CustomerID, SUM(TotalAmount) AS TotalSpent
FROM Orders
GROUP BY CustomerID
HAVING SUM(TotalAmount) > (SELECT AVG(TotalAmount) FROM Orders);

-- DEMO 2 : scalar subquery in SELECT
SELECT c.CustomerName,
       (SELECT COUNT(*)
        FROM Orders o
        WHERE o.CustomerID = c.CustomerID) AS OrderCount
FROM Customers c;

-- DEMO 3 : scalar subquery trap. EXPECTED TO FAIL with Msg 512
SELECT c.CustomerName,
       (SELECT o.OrderID
        FROM Orders o
        WHERE o.CustomerID = c.CustomerID) AS OrderID
FROM Customers c;

-- DEMO 3 fix 1 : guarantee a single row
SELECT c.CustomerName,
       (SELECT TOP 1 o.OrderID
        FROM Orders o
        WHERE o.CustomerID = c.CustomerID
        ORDER BY o.TotalAmount DESC) AS BiggestOrderID
FROM Customers c;

-- DEMO 3 fix 2 : expect many values, so use IN
SELECT OrderID, CustomerID, TotalAmount
FROM Orders
WHERE CustomerID IN (SELECT CustomerID FROM Customers WHERE City = 'Kochi');

-- DEMO 4 : multi row subquery with IN (non correlated)
SELECT CustomerID, CustomerName
FROM Customers
WHERE CustomerID IN (
    SELECT CustomerID FROM Orders
);

-- DEMO 5 : non correlated subquery, runs once
SELECT ProductName, UnitPrice
FROM Products
WHERE UnitPrice > (
    SELECT AVG(UnitPrice) FROM Products
);

-- DEMO 6 : correlated subquery, orders bigger than that customer's own average
SELECT o.OrderID, o.CustomerID, o.TotalAmount
FROM Orders o
WHERE o.TotalAmount > (
    SELECT AVG(o2.TotalAmount)
    FROM Orders o2
    WHERE o2.CustomerID = o.CustomerID
);

-- DEMO 7 : EXISTS
SELECT c.CustomerID, c.CustomerName
FROM Customers c
WHERE EXISTS (
    SELECT 1
    FROM Orders o
    WHERE o.CustomerID = c.CustomerID
);

-- DEMO 8 : NOT EXISTS (customers with no orders)
SELECT c.CustomerID, c.CustomerName
FROM Customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM Orders o
    WHERE o.CustomerID = c.CustomerID
);

-- DEMO 9 : NOT IN with a NULL in the list. Returns ZERO rows
SELECT CustomerName
FROM Customers
WHERE CustomerID NOT IN (
    SELECT CustomerID FROM Orders
);

-- DEMO 10 : NOT EXISTS gives the correct answer (Karan and Meera)
SELECT c.CustomerName
FROM Customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM Orders o
    WHERE o.CustomerID = c.CustomerID
);

-- DEMO 10 bonus : NOT IN works only if you remove the NULLs
SELECT CustomerName
FROM Customers
WHERE CustomerID NOT IN (
    SELECT CustomerID FROM Orders WHERE CustomerID IS NOT NULL
);

-- DEMO 11 : > ANY means greater than the MINIMUM electronics price (45)
SELECT ProductName, UnitPrice
FROM Products
WHERE UnitPrice > ANY (
    SELECT UnitPrice FROM Products
    WHERE Category = 'Electronics'
);

-- DEMO 12 : > ALL means greater than the MAXIMUM electronics price (900). Only the Sofa
SELECT ProductName, UnitPrice
FROM Products
WHERE UnitPrice > ALL (
    SELECT UnitPrice FROM Products
    WHERE Category = 'Electronics'
);

-- DEMO 13 : derived table (alias is mandatory)
SELECT *
FROM (
    SELECT CustomerID, COUNT(*) AS OrderCount
    FROM Orders
    GROUP BY CustomerID
) AS dt
WHERE OrderCount > 3;

-- DEMO 14 : derived table joined to Customers (loyalty report)
SELECT c.CustomerName, d.OrderCount
FROM Customers c
JOIN (
    SELECT CustomerID, COUNT(*) AS OrderCount
    FROM Orders
    GROUP BY CustomerID
) AS d ON c.CustomerID = d.CustomerID
WHERE d.OrderCount > 1;

-- DEMO 15 : the same report written as a CTE
WITH OrderSummary AS (
    SELECT CustomerID, COUNT(*) AS OrderCount
    FROM Orders
    GROUP BY CustomerID
)
SELECT *
FROM OrderSummary
WHERE OrderCount > 1;

-- DEMO 16 : recursive CTE (org chart). SQL Server uses plain WITH, not WITH RECURSIVE
WITH OrgChart AS (
    SELECT EmployeeID, EmployeeName, ManagerID, 0 AS Level
    FROM Employees
    WHERE ManagerID IS NULL
    UNION ALL
    SELECT e.EmployeeID, e.EmployeeName, e.ManagerID, o.Level + 1
    FROM Employees e
    JOIN OrgChart o ON e.ManagerID = o.EmployeeID
)
SELECT * FROM OrgChart;

-- DEMO 17 : CROSS APPLY, top 2 orders per customer
SELECT c.CustomerName, t.OrderID, t.TotalAmount
FROM Customers c
CROSS APPLY (
    SELECT TOP 2 OrderID, TotalAmount
    FROM Orders o
    WHERE o.CustomerID = c.CustomerID
    ORDER BY TotalAmount DESC
) AS t;

-- DEMO 18 : a subquery nested inside a subquery
SELECT CustomerName
FROM Customers
WHERE CustomerID IN (
    SELECT CustomerID
    FROM Orders
    WHERE TotalAmount > (SELECT AVG(TotalAmount) FROM Orders)
);

/*---------------- PART C : EXERCISES (try first, then scroll down) ----------------
  1. Products priced above the average price of their own category (correlated subquery)
  2. Customers whose total spending is above 1000 (derived table)
  3. Products cheaper than every Furniture product (ALL)
  4. Orders above the average order total (scalar subquery)
  5. Customers with at least one order above 500 (EXISTS)
------------------------------------------------------------------------------------*/























/*---------------- SOLUTIONS ----------------*/

-- Solution 1
SELECT p.ProductName, p.Category, p.UnitPrice
FROM Products p
WHERE p.UnitPrice > (
    SELECT AVG(p2.UnitPrice)
    FROM Products p2
    WHERE p2.Category = p.Category
);

-- Solution 2
SELECT c.CustomerName, d.TotalSpent
FROM Customers c
JOIN (
    SELECT CustomerID, SUM(TotalAmount) AS TotalSpent
    FROM Orders
    GROUP BY CustomerID
) AS d ON c.CustomerID = d.CustomerID
WHERE d.TotalSpent > 1000;

-- Solution 3
SELECT ProductName, UnitPrice
FROM Products
WHERE UnitPrice < ALL (
    SELECT UnitPrice FROM Products WHERE Category = 'Furniture'
);

-- Solution 4
SELECT OrderID, CustomerID, TotalAmount
FROM Orders
WHERE TotalAmount > (SELECT AVG(TotalAmount) FROM Orders);

-- Solution 5
SELECT c.CustomerName
FROM Customers c
WHERE EXISTS (
    SELECT 1
    FROM Orders o
    WHERE o.CustomerID = c.CustomerID
      AND o.TotalAmount > 500
);
