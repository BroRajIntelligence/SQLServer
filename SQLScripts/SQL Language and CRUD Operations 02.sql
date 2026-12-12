/* ============================================================
   02_Demo_and_Exercises.sql
   Run 01_Setup_Dataset.sql first.
   Each section matches a slide in the presentation.
   Run one section at a time (highlight, then press F5).
   ============================================================ */
USE SQLTeachingDB;
GO

/* ################ PART 1 : DDL ################ */

/* ===== CREATE ===== */
CREATE TABLE dbo.Products_Stage
(
    ProductID   INT PRIMARY KEY,
    ProductName VARCHAR(100),
    Category    VARCHAR(50),
    UnitPrice   DECIMAL(10,2)
);
GO

/* ===== CREATE : behind the scenes ===== */
SELECT name, object_id, type_desc, create_date
FROM sys.objects
WHERE name = 'Products_Stage';

SELECT name, physical_name, type_desc      -- the MDF is the primary data file
FROM sys.database_files;
GO

/* ===== ALTER : add column ===== */
ALTER TABLE dbo.Customers ADD Phone VARCHAR(15);
GO
SELECT CustomerID, CustomerName, Phone FROM dbo.Customers;   -- Phone is NULL, no data lost
GO

/* ===== ALTER : modify column ===== */
ALTER TABLE dbo.Customers ALTER COLUMN City VARCHAR(100);
GO
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Customers' AND COLUMN_NAME = 'City';
GO

/* ===== DROP ===== */
CREATE TABLE dbo.TempSales (SaleID INT, Amount DECIMAL(10,2));
INSERT INTO dbo.TempSales VALUES (1, 500), (2, 750);
GO
DROP TABLE dbo.TempSales;
GO
BEGIN TRY
    SELECT * FROM dbo.TempSales;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS WhatSQLServerSays;   -- Invalid object name
END CATCH;
GO

/* ===== TRUNCATE ===== */
SELECT COUNT(*) AS RowsBefore,
       IDENT_CURRENT('report.Sales_Denormalized') AS LastIdentityBefore
FROM report.Sales_Denormalized;

TRUNCATE TABLE report.Sales_Denormalized;

SELECT COUNT(*) AS RowsAfter,
       IDENT_CURRENT('report.Sales_Denormalized') AS IdentityAfter
FROM report.Sales_Denormalized;
GO

/* ===== TRUNCATE inside a transaction ===== */
SELECT * INTO dbo.TruncateTest FROM dbo.Products;

BEGIN TRAN;
    TRUNCATE TABLE dbo.TruncateTest;
    SELECT COUNT(*) AS RowsInsideTransaction FROM dbo.TruncateTest;   -- 0
ROLLBACK;

SELECT COUNT(*) AS RowsAfterRollback FROM dbo.TruncateTest;           -- 7 again
DROP TABLE dbo.TruncateTest;
GO

/* ===== RENAME ===== */
EXEC sp_rename 'dbo.Customers.City', 'CustomerCity', 'COLUMN';
SELECT CustomerID, CustomerName, CustomerCity FROM dbo.Customers;
-- Put it back so later demos keep working
EXEC sp_rename 'dbo.Customers.CustomerCity', 'City', 'COLUMN';
GO

/* ################ PART 2 : DML ################ */

/* ===== INSERT ===== */
INSERT INTO dbo.Customers (CustomerName, Email, City)
VALUES ('Ravi Kumar', 'ravi@mail.com', 'Bangalore');
GO
SELECT * FROM dbo.Customers ORDER BY CustomerID DESC;
GO

/* ===== Bulk Data Loading ETL Style ===== */
INSERT INTO report.Sales_Denormalized
(OrderID, OrderDate, CustomerName, City, RegionName, ManagerEmail,
 SalespersonName, SalespersonEmail, ProductName, Category, UnitPrice, Quantity)
SELECT o.OrderID, o.OrderDate, c.CustomerName, c.City,
       r.RegionName, r.ManagerEmail,
       s.SalespersonName, s.Email,
       p.ProductName, p.Category, p.UnitPrice,
       od.Quantity
FROM dbo.Orders o
JOIN dbo.Customers c     ON o.CustomerID    = c.CustomerID
JOIN dbo.Regions r       ON c.RegionID      = r.RegionID
JOIN dbo.Salespersons s  ON o.SalespersonID = s.SalespersonID
JOIN dbo.OrderDetails od ON o.OrderID       = od.OrderID
JOIN dbo.Products p      ON od.ProductID    = p.ProductID;
GO
SELECT COUNT(*) AS TotalRows, MIN(SalesRowID) AS FirstIdentity   -- 16 rows, identity restarted at 1
FROM report.Sales_Denormalized;
GO

/* ===== UPDATE ===== */
UPDATE dbo.Customers
SET City = 'Hyderabad'
WHERE CustomerID = 3;
GO
SELECT CustomerID, CustomerName, City FROM dbo.Customers WHERE CustomerID = 3;
GO

-- Best practice: verify inside a transaction first
BEGIN TRAN;
    UPDATE dbo.Customers SET City = 'Pune' WHERE City = 'Mumbai';
    SELECT CustomerID, CustomerName, City FROM dbo.Customers;
ROLLBACK;

SELECT CustomerID, CustomerName, City FROM dbo.Customers;   -- Mumbai is back
GO

/* ===== DELETE ===== */
BEGIN TRAN;
    SELECT COUNT(*) AS OrdersBefore       FROM dbo.Orders;          -- 10
    SELECT COUNT(*) AS DetailsBefore      FROM dbo.OrderDetails;    -- 16

    DELETE FROM dbo.Orders
    WHERE OrderDate < '2023-01-01';

    SELECT COUNT(*) AS OrdersAfterDelete  FROM dbo.Orders;          -- 8
    SELECT COUNT(*) AS DetailsAfterDelete FROM dbo.OrderDetails;    -- 12 (cascade)
ROLLBACK;

SELECT COUNT(*) AS OrdersAfterRollback FROM dbo.Orders;             -- 10 again
GO

/* ===== MERGE (UPSERT) : products ===== */
INSERT INTO dbo.Products_Stage (ProductID, ProductName, Category, UnitPrice) VALUES
(101, 'Laptop',     'Electronics', 52000.00),   -- existing, price changed
(102, 'Wireless Mouse', 'Electronics', 800.00), -- existing, no change
(108, 'Monitor',    'Electronics',  9500.00),   -- new
(109, 'Stapler',    'Stationery',    150.00);   -- new
GO
SELECT * FROM dbo.Products ORDER BY ProductID;   -- BEFORE
GO
MERGE dbo.Products AS target
USING dbo.Products_Stage AS source
ON target.ProductID = source.ProductID
WHEN MATCHED THEN
    UPDATE SET target.UnitPrice = source.UnitPrice
WHEN NOT MATCHED THEN
    INSERT (ProductID, ProductName, Category, UnitPrice)
    VALUES (source.ProductID, source.ProductName, source.Category, source.UnitPrice);
GO
SELECT * FROM dbo.Products ORDER BY ProductID;   -- AFTER: laptop 52000, products 108 and 109 added
GO

/* ===== MERGE : employee master with three branches ===== */
SELECT * FROM dbo.Employee_Master ORDER BY EmployeeID;   -- BEFORE
GO
MERGE dbo.Employee_Master AS Target
USING dbo.Employee_Staging AS Source
ON Target.EmployeeID = Source.EmployeeID

WHEN MATCHED AND
(
       Target.Department <> Source.Department
    OR Target.Salary     <> Source.Salary
    OR Target.City       <> Source.City
)
THEN
UPDATE SET
    Target.Department  = Source.Department,
    Target.Designation = Source.Designation,
    Target.Salary      = Source.Salary,
    Target.City        = Source.City,
    Target.IsActive    = Source.IsActive,
    Target.LastModified = GETDATE()

WHEN NOT MATCHED BY TARGET
THEN
INSERT (EmployeeID, EmployeeName, Department, Designation, Salary, City, IsActive, LastModified)
VALUES (Source.EmployeeID, Source.EmployeeName, Source.Department, Source.Designation,
        Source.Salary, Source.City, Source.IsActive, GETDATE())

WHEN NOT MATCHED BY SOURCE
THEN
UPDATE SET
    Target.IsActive = 0,
    Target.LastModified = GETDATE();
GO
SELECT * FROM dbo.Employee_Master ORDER BY EmployeeID;
-- 102 new salary, 103 new city, 108 inactive, 109 inserted
GO

/* ################ PART 3 : DCL ################ */

/* ===== GRANT and REVOKE ===== */
CREATE USER SalesUser WITHOUT LOGIN;
GO
GRANT SELECT ON dbo.Customers TO SalesUser;
GO
EXECUTE AS USER = 'SalesUser';
    SELECT USER_NAME() AS RunningAs;
    SELECT TOP 3 CustomerName, City FROM dbo.Customers;     -- works
REVERT;
GO
REVOKE SELECT ON dbo.Customers FROM SalesUser;
GO
EXECUTE AS USER = 'SalesUser';
BEGIN TRY
    SELECT TOP 3 CustomerName, City FROM dbo.Customers;     -- fails now
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS WhatSQLServerSays;
END CATCH;
REVERT;
GO

/* ===== DENY ===== */
GRANT DELETE ON dbo.Orders TO SalesUser;
DENY  DELETE ON dbo.Orders TO SalesUser;     -- DENY beats GRANT
GO
EXECUTE AS USER = 'SalesUser';
BEGIN TRY
    DELETE FROM dbo.Orders WHERE OrderID = 1001;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS WhatSQLServerSays;
END CATCH;
REVERT;
GO
SELECT COUNT(*) AS OrdersStillThere FROM dbo.Orders;   -- 10

/* ################ PART 4 : TCL ################ */

/* ===== COMMIT vs ROLLBACK ===== */
BEGIN TRAN;
    UPDATE dbo.Customers SET City = 'Delhi' WHERE CustomerID = 1;
    SELECT CustomerID, City FROM dbo.Customers WHERE CustomerID = 1;    -- Delhi
ROLLBACK;
SELECT CustomerID, City FROM dbo.Customers WHERE CustomerID = 1;        -- Chennai again

BEGIN TRAN;
    UPDATE dbo.Customers SET City = 'Coimbatore' WHERE CustomerID = 1;
COMMIT;
SELECT CustomerID, City FROM dbo.Customers WHERE CustomerID = 1;        -- Coimbatore stays

UPDATE dbo.Customers SET City = 'Chennai' WHERE CustomerID = 1;         -- reset
GO

/* ===== SAVEPOINT (SAVE TRAN) ===== */
BEGIN TRAN;
    UPDATE dbo.Customers SET City = 'Delhi' WHERE CustomerID = 1;
    SAVE TRAN Step1;
    UPDATE dbo.Customers SET City = 'Chennai' WHERE CustomerID = 2;
    ROLLBACK TRAN Step1;
    SELECT CustomerID, City FROM dbo.Customers WHERE CustomerID IN (1, 2);
    -- customer 1 is Delhi (kept), customer 2 is Kochi (undone)
COMMIT;

UPDATE dbo.Customers SET City = 'Chennai' WHERE CustomerID = 1;         -- reset
GO

/* ===== Employee transaction with SAVE TRAN ===== */
BEGIN TRANSACTION;

------------------------------------------------
-- Step 1 : Salary Update
------------------------------------------------
UPDATE Employee_Master
SET Salary = Salary + 3000
WHERE Department = 'Finance';

SAVE TRANSACTION SalaryUpdated;

------------------------------------------------
-- Step 2 : Department Update
------------------------------------------------
UPDATE Employee_Master
SET Department = 'Accounts'
WHERE Department = 'Finance';

-- Verification
SELECT * FROM Employee_Master WHERE Department = 'Accounts';

ROLLBACK TRANSACTION SalaryUpdated;      -- only step 2 is undone

SELECT EmployeeID, EmployeeName, Department, Salary
FROM Employee_Master WHERE Department = 'Finance';   -- raises are still there

ROLLBACK TRANSACTION;                    -- undo everything, data is back to normal
GO
SELECT EmployeeID, Department, Salary FROM Employee_Master WHERE Department = 'Finance';
GO

/* ################ PART 5 : DQL ################ */

/* ===== SELECT basics and analytical query ===== */
SELECT * FROM dbo.Customers;

SELECT CustomerName, City
FROM dbo.Customers
WHERE City = 'Bangalore';

SELECT RegionName,
       SUM(UnitPrice * Quantity) AS TotalSales
FROM report.Sales_Denormalized
GROUP BY RegionName
ORDER BY TotalSales DESC;
GO

/* ===== CRUD ===== */
-- CREATE
INSERT INTO dbo.Customers (CustomerName, Email, City) VALUES ('Amit', 'amit@mail.com', 'Delhi');
-- READ
SELECT * FROM dbo.Customers WHERE CustomerName = 'Amit';
-- UPDATE
UPDATE dbo.Customers SET City = 'Pune' WHERE CustomerName = 'Amit';
-- DELETE
DELETE FROM dbo.Customers WHERE CustomerName = 'Amit';
GO


/* ################################################################
   HANDS ON EXERCISES
   Try each one yourself before looking at the solutions below.
   ################################################################

   Exercise 1 (DDL): Create dbo.Customer_Feedback with FeedbackID (primary key),
   CustomerID, Comment and Rating. Add a FeedbackDate column. Insert three rows.
   Truncate the table, then drop it.

   Exercise 2 (DML): Insert two new customers, Lakshmi Pillai from Kochi and
   Rohit Menon from Delhi. Update Lakshmi to Chennai. Delete Rohit.

   Exercise 3 (MERGE): Add two new products and one changed price to
   dbo.Products_Stage, run the MERGE, and compare Products before and after.

   Exercise 4 (DCL): Grant SELECT on dbo.Products to SalesUser and test it.
   Then deny DELETE on dbo.OrderDetails and test it.

   Exercise 5 (TCL): Begin a transaction, raise Furniture prices by 10 percent,
   save a point, delete Stationery products from the report table, roll back to
   the save point, check the result, then roll back everything.

   Exercise 6 (DQL): Find total sales by Category, and the customer who spent the most.
   ################################################################ */


/* ################ SOLUTIONS ################ */

/* ---- Exercise 1 ---- */
CREATE TABLE dbo.Customer_Feedback
(
    FeedbackID INT PRIMARY KEY,
    CustomerID INT,
    Comment    VARCHAR(200),
    Rating     INT
);
GO
ALTER TABLE dbo.Customer_Feedback ADD FeedbackDate DATE;
GO
INSERT INTO dbo.Customer_Feedback (FeedbackID, CustomerID, Comment, Rating, FeedbackDate) VALUES
(1, 1, 'Fast delivery', 5, '2024-03-01'),
(2, 3, 'Chair was fine', 4, '2024-03-02'),
(3, 6, 'Late delivery',  2, '2024-03-03');
SELECT * FROM dbo.Customer_Feedback;
TRUNCATE TABLE dbo.Customer_Feedback;
SELECT COUNT(*) AS RowsLeft FROM dbo.Customer_Feedback;
DROP TABLE dbo.Customer_Feedback;
GO

/* ---- Exercise 2 ---- */
INSERT INTO dbo.Customers (CustomerName, Email, City) VALUES
('Lakshmi Pillai', 'lakshmi@mail.com', 'Kochi'),
('Rohit Menon',    'rohit@mail.com',   'Delhi');
UPDATE dbo.Customers SET City = 'Chennai' WHERE CustomerName = 'Lakshmi Pillai';
DELETE FROM dbo.Customers WHERE CustomerName = 'Rohit Menon';
SELECT * FROM dbo.Customers ORDER BY CustomerID DESC;
GO

/* ---- Exercise 3 ---- */
TRUNCATE TABLE dbo.Products_Stage;
INSERT INTO dbo.Products_Stage VALUES
(103, 'Keyboard',    'Electronics', 1650.00),   -- price change
(110, 'Webcam',      'Electronics', 3200.00),   -- new
(111, 'Desk Lamp',   'Furniture',    900.00);   -- new
SELECT * FROM dbo.Products ORDER BY ProductID;
MERGE dbo.Products AS target
USING dbo.Products_Stage AS source
ON target.ProductID = source.ProductID
WHEN MATCHED THEN
    UPDATE SET target.UnitPrice = source.UnitPrice
WHEN NOT MATCHED THEN
    INSERT (ProductID, ProductName, Category, UnitPrice)
    VALUES (source.ProductID, source.ProductName, source.Category, source.UnitPrice);
SELECT * FROM dbo.Products ORDER BY ProductID;
GO

/* ---- Exercise 4 ---- */
GRANT SELECT ON dbo.Products TO SalesUser;
EXECUTE AS USER = 'SalesUser';
    SELECT TOP 3 * FROM dbo.Products;
REVERT;
DENY DELETE ON dbo.OrderDetails TO SalesUser;
EXECUTE AS USER = 'SalesUser';
BEGIN TRY
    DELETE FROM dbo.OrderDetails WHERE OrderID = 1001;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS WhatSQLServerSays;
END CATCH;
REVERT;
GO

/* ---- Exercise 5 ---- */
BEGIN TRAN;
    UPDATE dbo.Products SET UnitPrice = UnitPrice * 1.10 WHERE Category = 'Furniture';
    SAVE TRAN PricesRaised;
    DELETE FROM report.Sales_Denormalized WHERE Category = 'Stationery';
    ROLLBACK TRAN PricesRaised;
    SELECT Category, COUNT(*) AS ReportRows FROM report.Sales_Denormalized GROUP BY Category;  -- Stationery rows are back
    SELECT ProductName, UnitPrice FROM dbo.Products WHERE Category = 'Furniture';              -- raised prices kept
ROLLBACK;
GO

/* ---- Exercise 6 ---- */
SELECT Category, SUM(UnitPrice * Quantity) AS TotalSales
FROM report.Sales_Denormalized
GROUP BY Category
ORDER BY TotalSales DESC;

SELECT TOP 1 CustomerName, SUM(UnitPrice * Quantity) AS TotalSpent
FROM report.Sales_Denormalized
GROUP BY CustomerName
ORDER BY TotalSpent DESC;
GO

/* ---- Optional clean up ---- */
-- DROP USER SalesUser;
-- DROP TABLE dbo.Products_Stage;
