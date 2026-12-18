/* =====================================================================
   SQL SERVER APPLY : PRACTICAL SCRIPT
   Run one block at a time (select the block and press F5).
   Needs SQL Server 2016 SP1 or later.
   ===================================================================== */

/* SETUP 1 : Practice database */
IF DB_ID(N'ApplyPracticeDB') IS NULL
    CREATE DATABASE ApplyPracticeDB;
GO
USE ApplyPracticeDB;
GO

/* SETUP 2 : Clean start (safe to run again) */
DROP TABLE IF EXISTS dbo.OrderDetails;
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.Customers;
GO

/* SETUP 3 : Tables */
CREATE TABLE dbo.Customers (
    CustomerID   INT          NOT NULL PRIMARY KEY,
    CustomerName VARCHAR(50)  NOT NULL,
    City         VARCHAR(50)  NOT NULL
);

CREATE TABLE dbo.Products (
    ProductID    INT           NOT NULL PRIMARY KEY,
    ProductName  VARCHAR(50)   NOT NULL,
    UnitPrice    DECIMAL(10,2) NOT NULL
);

CREATE TABLE dbo.Orders (
    OrderID      INT  NOT NULL PRIMARY KEY,
    CustomerID   INT  NOT NULL REFERENCES dbo.Customers(CustomerID),
    OrderDate    DATE NOT NULL
);

CREATE TABLE dbo.OrderDetails (
    OrderDetailID INT NOT NULL PRIMARY KEY,
    OrderID       INT NOT NULL REFERENCES dbo.Orders(OrderID),
    ProductID     INT NOT NULL REFERENCES dbo.Products(ProductID),
    Quantity      INT NOT NULL
);
GO

/* SETUP 4 : Data. David and Sarah have NO orders on purpose. */
INSERT INTO dbo.Customers (CustomerID, CustomerName, City) VALUES
(1, 'Raj',   'Mumbai'),
(2, 'John',  'Pune'),
(3, 'David', 'Delhi'),
(4, 'Sarah', 'Chennai');

INSERT INTO dbo.Products (ProductID, ProductName, UnitPrice) VALUES
(1, 'Laptop',   55000),
(2, 'Mouse',      700),
(3, 'Keyboard',  1500),
(4, 'Monitor',  12000);

INSERT INTO dbo.Orders (OrderID, CustomerID, OrderDate) VALUES
(101, 1, '20260110'),
(103, 1, '20260305'),
(105, 1, '20260620'),
(201, 2, '20260214'),
(202, 2, '20260701');

INSERT INTO dbo.OrderDetails (OrderDetailID, OrderID, ProductID, Quantity) VALUES
(1, 101, 2, 2),
(2, 103, 3, 1),
(3, 105, 1, 1),
(4, 105, 2, 1),
(5, 201, 4, 2),
(6, 202, 3, 2);
GO

/* SETUP 5 : Look at the data */
SELECT * FROM dbo.Customers;
SELECT * FROM dbo.Products;
SELECT * FROM dbo.Orders;
SELECT * FROM dbo.OrderDetails;
GO

/* =====================================================================
   DEMO 1 : A normal JOIN cannot look at the left table.
   Remove the comment marks and run. Expected error:
   Msg 4104, The multi-part identifier "c.CustomerID" could not be bound.
   ===================================================================== */
/*
SELECT *
FROM dbo.Customers c
JOIN (
    SELECT * FROM dbo.Orders WHERE CustomerID = c.CustomerID
) o
  ON o.CustomerID = c.CustomerID;
*/

/* DEMO 2 : APPLY allows it */
SELECT *
FROM dbo.Customers c
CROSS APPLY (
    SELECT * FROM dbo.Orders WHERE CustomerID = c.CustomerID
) o;
GO

/* DEMO 3 : CROSS APPLY. Expected 5 rows. David and Sarah are missing. */
SELECT c.CustomerName, o.OrderID, o.OrderDate
FROM dbo.Customers c
CROSS APPLY (
    SELECT OrderID, OrderDate
    FROM dbo.Orders
    WHERE CustomerID = c.CustomerID
) o
ORDER BY c.CustomerID, o.OrderID;

/* Same answer with INNER JOIN */
SELECT c.CustomerName, o.OrderID, o.OrderDate
FROM dbo.Customers c
INNER JOIN dbo.Orders o ON o.CustomerID = c.CustomerID
ORDER BY c.CustomerID, o.OrderID;
GO

/* DEMO 4 : Latest order per customer. Expected Raj 105, John 202. */
SELECT c.CustomerName, o.OrderID, o.OrderDate
FROM dbo.Customers c
CROSS APPLY (
    SELECT TOP (1) OrderID, OrderDate
    FROM dbo.Orders
    WHERE CustomerID = c.CustomerID
    ORDER BY OrderDate DESC, OrderID DESC   /* OrderID breaks a tie */
) o
ORDER BY c.CustomerID;
GO

/* DEMO 5 : OUTER APPLY. Expected 4 rows, NULL for David and Sarah. */
SELECT c.CustomerName, o.OrderID, o.OrderDate
FROM dbo.Customers c
OUTER APPLY (
    SELECT TOP (1) OrderID, OrderDate
    FROM dbo.Orders
    WHERE CustomerID = c.CustomerID
    ORDER BY OrderDate DESC, OrderID DESC
) o
ORDER BY c.CustomerID;
GO

/* DEMO 6 : Total amount per customer.
   Raj 58600, John 27000, David NULL, Sarah NULL. */
SELECT c.CustomerName, t.TotalAmount
FROM dbo.Customers c
OUTER APPLY (
    SELECT SUM(od.Quantity * p.UnitPrice) AS TotalAmount
    FROM dbo.Orders o
    JOIN dbo.OrderDetails od ON o.OrderID = od.OrderID
    JOIN dbo.Products p      ON od.ProductID = p.ProductID
    WHERE o.CustomerID = c.CustomerID
) t
ORDER BY c.CustomerID;

/* SURPRISE : CROSS APPLY here ALSO returns 4 rows, because SUM without
   GROUP BY always returns one row (holding NULL). */
SELECT c.CustomerName, t.TotalAmount
FROM dbo.Customers c
CROSS APPLY (
    SELECT SUM(od.Quantity * p.UnitPrice) AS TotalAmount
    FROM dbo.Orders o
    JOIN dbo.OrderDetails od ON o.OrderID = od.OrderID
    JOIN dbo.Products p      ON od.ProductID = p.ProductID
    WHERE o.CustomerID = c.CustomerID
) t
ORDER BY c.CustomerID;
GO

/* DEMO 7 : Inline table valued function */
CREATE OR ALTER FUNCTION dbo.fn_GetOrders (@CustomerID INT)
RETURNS TABLE
AS
RETURN
(
    SELECT OrderID, CustomerID, OrderDate
    FROM dbo.Orders
    WHERE CustomerID = @CustomerID
);
GO

SELECT c.CustomerName, o.OrderID
FROM dbo.Customers c
CROSS APPLY dbo.fn_GetOrders(c.CustomerID) o
ORDER BY c.CustomerID, o.OrderID;

SELECT c.CustomerName, o.OrderID
FROM dbo.Customers c
OUTER APPLY dbo.fn_GetOrders(c.CustomerID) o
ORDER BY c.CustomerID, o.OrderID;
GO

/* DEMO 8 : APPLY with VALUES, name a calculation once and reuse it */
SELECT od.OrderID, p.ProductName, v.LineAmount
FROM dbo.OrderDetails od
JOIN dbo.Products p ON p.ProductID = od.ProductID
CROSS APPLY (VALUES (od.Quantity * p.UnitPrice)) v(LineAmount)
WHERE v.LineAmount > 2000
ORDER BY v.LineAmount DESC;
GO

/* DEMO 9 : Other ways to write "latest order" */

/* Correlated subquery: one column per subquery */
SELECT c.CustomerName,
       (SELECT TOP (1) o.OrderID   FROM dbo.Orders o
         WHERE o.CustomerID = c.CustomerID
         ORDER BY o.OrderDate DESC, o.OrderID DESC) AS OrderID,
       (SELECT TOP (1) o.OrderDate FROM dbo.Orders o
         WHERE o.CustomerID = c.CustomerID
         ORDER BY o.OrderDate DESC, o.OrderID DESC) AS OrderDate
FROM dbo.Customers c
ORDER BY c.CustomerID;

/* ROW_NUMBER */
WITH Ranked AS (
    SELECT CustomerID, OrderID, OrderDate,
           ROW_NUMBER() OVER (PARTITION BY CustomerID
                              ORDER BY OrderDate DESC, OrderID DESC) AS rn
    FROM dbo.Orders
)
SELECT c.CustomerName, r.OrderID, r.OrderDate
FROM dbo.Customers c
LEFT JOIN Ranked r ON r.CustomerID = c.CustomerID AND r.rn = 1
ORDER BY c.CustomerID;
GO

/* DEMO 10 : When GROUP BY is enough */
SELECT c.CustomerName, COUNT(o.OrderID) AS OrderCount
FROM dbo.Customers c
LEFT JOIN dbo.Orders o ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.CustomerName
ORDER BY c.CustomerID;
GO

/* DEMO 11 : Index that helps APPLY. Turn on Actual Execution Plan
   (Ctrl + M) and run Demo 4 again. With very few rows SQL Server
   may still choose a scan. */
CREATE INDEX IX_Orders_CustomerID_OrderDate
ON dbo.Orders (CustomerID, OrderDate DESC, OrderID DESC);
GO

/* =====================================================================
   EXERCISES (try first, answers are below)
   E1 : Every customer with the latest TWO orders, keep all customers.
   E2 : For each buying customer, the single costliest order line.
   E3 : Every customer with order count and last order date.
   E4 : Function that returns the latest N orders of a customer.
   E5 : Customers who never ordered, using OUTER APPLY.
   ===================================================================== */












/* ANSWER E1 : 6 rows */
SELECT c.CustomerName, o.OrderID, o.OrderDate
FROM dbo.Customers c
OUTER APPLY (
    SELECT TOP (2) OrderID, OrderDate
    FROM dbo.Orders
    WHERE CustomerID = c.CustomerID
    ORDER BY OrderDate DESC, OrderID DESC
) o
ORDER BY c.CustomerID, o.OrderDate DESC;
GO

/* ANSWER E2 : Raj Laptop 55000, John Monitor 24000 */
SELECT c.CustomerName, x.ProductName, x.LineAmount
FROM dbo.Customers c
CROSS APPLY (
    SELECT TOP (1) p.ProductName, od.Quantity * p.UnitPrice AS LineAmount
    FROM dbo.Orders o
    JOIN dbo.OrderDetails od ON od.OrderID = o.OrderID
    JOIN dbo.Products p      ON p.ProductID = od.ProductID
    WHERE o.CustomerID = c.CustomerID
    ORDER BY LineAmount DESC
) x
ORDER BY c.CustomerID;
GO

/* ANSWER E3 : Raj 3, John 2, David 0, Sarah 0 */
SELECT c.CustomerName, s.OrderCount, s.LastOrderDate
FROM dbo.Customers c
OUTER APPLY (
    SELECT COUNT(*) AS OrderCount, MAX(OrderDate) AS LastOrderDate
    FROM dbo.Orders
    WHERE CustomerID = c.CustomerID
) s
ORDER BY c.CustomerID;
GO

/* ANSWER E4 */
CREATE OR ALTER FUNCTION dbo.fn_GetLatestOrders (@CustomerID INT, @N INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (@N) OrderID, OrderDate
    FROM dbo.Orders
    WHERE CustomerID = @CustomerID
    ORDER BY OrderDate DESC, OrderID DESC
);
GO
SELECT c.CustomerName, o.OrderID, o.OrderDate
FROM dbo.Customers c
CROSS APPLY dbo.fn_GetLatestOrders(c.CustomerID, 2) o
ORDER BY c.CustomerID, o.OrderDate DESC;
GO

/* ANSWER E5 : David and Sarah */
SELECT c.CustomerName
FROM dbo.Customers c
OUTER APPLY (
    SELECT TOP (1) OrderID FROM dbo.Orders WHERE CustomerID = c.CustomerID
) o
WHERE o.OrderID IS NULL
ORDER BY c.CustomerID;
GO
