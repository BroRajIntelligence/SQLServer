
/* ============================================================
   Setup: run this part once before the class
   ============================================================ */
IF DB_ID('TeachingSales') IS NULL
    CREATE DATABASE TeachingSales;
GO
USE TeachingSales;
GO
DROP TABLE IF EXISTS Sales_Denormalized;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Prod;
GO
CREATE TABLE Sales_Denormalized (
    OrderID          INT           NOT NULL PRIMARY KEY,
    OrderDate        DATE          NOT NULL,
    CustomerName     VARCHAR(50)   NOT NULL,
    ProductName      VARCHAR(50)   NOT NULL,
    Category         VARCHAR(30)   NOT NULL,
    UnitPrice        DECIMAL(10,2) NOT NULL,
    Quantity         INT           NOT NULL,
    SalespersonName  VARCHAR(50)   NOT NULL,
    Email            VARCHAR(100)  NOT NULL
);
CREATE TABLE Prod (
    ProdCode  CHAR(4)     NOT NULL PRIMARY KEY,
    ProdName  VARCHAR(50) NOT NULL
);
CREATE TABLE Orders (
    OrderNo   INT           NOT NULL PRIMARY KEY,
    ProdCode  CHAR(4)       NOT NULL REFERENCES Prod(ProdCode),
    Qty       INT           NOT NULL,
    Price     DECIMAL(10,2) NOT NULL
);
GO
INSERT INTO Sales_Denormalized VALUES
    (1, '2026-01-05', 'Anita', 'Laptop', 'Electronics', 45000, 1, 'Rahul Sharma', 'rahul.sharma@example.com'),
    (2, '2026-01-09', 'Vikram', 'Mouse', 'Electronics', 450, 4, 'Priya Nair', 'priya.nair@example.com'),
    (3, '2026-01-12', 'Meena', 'Notebook', 'Stationery', 60, 20, 'Ritu Verma', 'ritu.verma@example.com'),
    (4, '2026-01-18', 'Suresh', 'Chair', 'Furniture', 3500, 2, 'Amit Das', 'amit.das@example.com'),
    (5, '2026-01-25', 'Farah', 'Headphones', 'Electronics', 1500, 2, 'rohan Gupta', 'rohan.gupta@example.com'),
    (6, '2026-02-03', 'Vikram', 'Desk', 'Furniture', 7000, 1, 'Rahul Sharma', 'rahul.sharma@example.com'),
    (7, '2026-02-08', 'Meena', 'Desk', 'Furniture', 7000, 3, 'Priya Nair', 'priya.nair@example.com'),
    (8, '2026-02-14', 'Karan', 'Pen', 'Stationery', 20, 30, 'Ritu Verma', 'ritu.verma@example.com'),
    (9, '2026-02-20', 'Anita', 'Headphones', 'Electronics', 1500, 2, 'Amit Das', 'amit.das@example.com'),
    (10, '2026-02-26', 'Suresh', 'Biscuits', 'Grocery', 40, 25, 'rohan Gupta', 'rohan.gupta@example.com'),
    (11, '2026-03-02', 'Farah', 'Laptop', 'Electronics', 45000, 1, 'Priya Nair', 'priya.nair@example.com'),
    (12, '2026-03-07', 'Anita', 'Mouse', 'Electronics', 450, 2, 'Rahul Sharma', 'rahul.sharma@example.com'),
    (13, '2026-03-11', 'Vikram', 'Headphones', 'Electronics', 1500, 2, 'Ritu Verma', 'ritu.verma@example.com'),
    (14, '2026-03-16', 'Karan', 'Tea', 'Grocery', 90, 10, 'Amit Das', 'amit.das@example.com'),
    (15, '2026-03-21', 'Meena', 'Marker', 'Stationery', 35, 40, 'rohan Gupta', 'rohan.gupta@example.com'),
    (16, '2026-03-28', 'Vikram', 'Mouse', 'Electronics', 450, 2, 'Priya Nair', 'priya.nair@example.com'),
    (17, '2026-03-29', 'Farah', 'Mouse', 'Electronics', 450, 2, 'Ritu Verma', 'ritu.verma@example.com'),
    (18, '2026-03-30', 'Karan', 'Coffee', 'Grocery', 250, 4, 'Amit Das', 'amit.das@example.com');
GO
INSERT INTO Prod VALUES
    ('P101', 'Laptop'),
    ('P102', 'Mouse'),
    ('P103', 'Headphones'),
    ('P104', 'Notebook'),
    ('P105', 'Pen'),
    ('P106', 'Marker'),
    ('P107', 'Coffee'),
    ('P108', 'Biscuits'),
    ('P109', 'Chair'),
    ('P110', 'Desk'),
    ('P111', 'Tea'),
    ('P112', 'Eraser');
GO
INSERT INTO Orders VALUES
    (1, 'P101', 1, 45000),
    (2, 'P102', 4, 450),
    (3, 'P104', 20, 60),
    (4, 'P109', 2, 3500),
    (5, 'P103', 2, 1500),
    (6, 'P110', 1, 7000),
    (7, 'P110', 3, 7000),
    (8, 'P105', 30, 20),
    (9, 'P103', 2, 1500),
    (10, 'P108', 25, 40),
    (11, 'P101', 1, 45000),
    (12, 'P102', 2, 450),
    (13, 'P103', 2, 1500),
    (14, 'P111', 10, 90),
    (15, 'P106', 40, 35),
    (16, 'P102', 2, 450),
    (17, 'P102', 2, 450),
    (18, 'P107', 4, 250);
GO
SELECT * FROM Sales_Denormalized ORDER BY OrderID;
SELECT * FROM Prod;
SELECT * FROM Orders;
GO

/* ============================================================
   Demo 1: Total amount spent by each customer
   ============================================================ */
SELECT
    CustomerName,
    SUM(UnitPrice * Quantity) AS TotalAmountSpent
FROM Sales_Denormalized
GROUP BY CustomerName
ORDER BY TotalAmountSpent DESC;
GO

/* ============================================================
   Demo 2: Top spender
   ============================================================ */
SELECT TOP 1
    CustomerName,
    SUM(UnitPrice * Quantity) AS TotalAmountSpent
FROM Sales_Denormalized
GROUP BY CustomerName
ORDER BY TotalAmountSpent DESC;
GO

/* ============================================================
   Demo 3: Top spender including ties
   ============================================================ */
SELECT TOP 1 WITH TIES
    CustomerName,
    SUM(UnitPrice * Quantity) AS TotalAmountSpent
FROM Sales_Denormalized
GROUP BY CustomerName
ORDER BY TotalAmountSpent DESC;
GO

/* ============================================================
   Demo 4: Monthly sales by category
   ============================================================ */
SELECT
    YEAR(OrderDate)  AS SalesYear,
    MONTH(OrderDate) AS SalesMonth,
    Category,
    SUM(UnitPrice * Quantity) AS MonthlySales
FROM Sales_Denormalized
GROUP BY YEAR(OrderDate), MONTH(OrderDate), Category
ORDER BY MonthlySales DESC;
GO

/* ============================================================
   Demo 5: Best category in each month
   ============================================================ */
WITH CategorySales AS (
    SELECT
        YEAR(OrderDate)  AS SalesYear,
        MONTH(OrderDate) AS SalesMonth,
        Category,
        SUM(UnitPrice * Quantity) AS MonthlySales,
        RANK() OVER (
            PARTITION BY YEAR(OrderDate), MONTH(OrderDate)
            ORDER BY SUM(UnitPrice * Quantity) DESC
        ) AS rnk
    FROM Sales_Denormalized
    GROUP BY YEAR(OrderDate), MONTH(OrderDate), Category
)
SELECT *
FROM CategorySales
WHERE rnk = 1
ORDER BY SalesYear, SalesMonth;
GO

/* ============================================================
   Demo 6: Products priced below 100
   ============================================================ */
SELECT DISTINCT
    ProductName,
    Category,
    UnitPrice
FROM Sales_Denormalized
WHERE UnitPrice < 100
ORDER BY UnitPrice;
GO

/* ============================================================
   Demo 7: Product names using a subquery
   ============================================================ */
SELECT ProdName
FROM Prod
WHERE ProdCode IN (
    SELECT ProdCode
    FROM Orders
    WHERE Price < 100
);
GO

/* ============================================================
   Demo 8: Salespersons whose name starts with R
   ============================================================ */
SELECT DISTINCT
    SalespersonName,
    Email
FROM Sales_Denormalized
WHERE SalespersonName LIKE 'R%';
GO

/* ============================================================
   Exercises: write your own query under each question
   ============================================================ */

/* Exercise 1: Total sales amount for each category, highest first */


/* Exercise 2: Top 3 customers by amount spent, keeping ties */


/* Exercise 3: Customers who spent more than 20000 */


/* Exercise 4: Salesperson with the highest total sales */


/* Exercise 5: Products that have never been ordered */


/* Exercise 6: Salespersons whose name ends with a */

