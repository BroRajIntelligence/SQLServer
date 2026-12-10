/* =====================================================================
   SQL SERVER DATABASE OPERATIONS : SalesDB TEACHING SCRIPT
   Run part by part while teaching. Every part starts with a comment.
   Tested design: SQL Server 2016 or later (SSMS or Azure Data Studio).
   Dataset: SalesDB
     dbo.Customers            customers of a small snack and gift shop
     dbo.Products             products sold
     sales.Orders             one row per order
     sales.OrderItems         one row per product in an order
     report.Sales_Denormalized  one wide table built for reporting
   ===================================================================== */


/* ---------------------------------------------------------------------
   PART 0 : CLEAN START (safe to run again and again)
   --------------------------------------------------------------------- */
USE master;
GO
IF DB_ID('SalesDB') IS NOT NULL
BEGIN
    ALTER DATABASE SalesDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SalesDB;
END
GO


/* ---------------------------------------------------------------------
   PART 1 : CREATE DATABASE
   --------------------------------------------------------------------- */

-- 1A. Basic syntax (shown on the slide). Run ONE of 1A or 1B, not both.
-- CREATE DATABASE SalesDB;
-- GO

-- 1B. Advanced syntax with explicit files, sizes and growth.
-- This version reads the default folders of your own server, so it works
-- on any machine without needing a D: drive.
DECLARE @DataPath NVARCHAR(260) = CONVERT(NVARCHAR(260), SERVERPROPERTY('InstanceDefaultDataPath'));
DECLARE @LogPath  NVARCHAR(260) = CONVERT(NVARCHAR(260), SERVERPROPERTY('InstanceDefaultLogPath'));
DECLARE @sql NVARCHAR(MAX) = N'
CREATE DATABASE SalesDB
ON PRIMARY
(
    NAME = SalesDB_Data,
    FILENAME = ''' + @DataPath + N'SalesDB.mdf'',
    SIZE = 200MB,
    FILEGROWTH = 50MB
)
LOG ON
(
    NAME = SalesDB_Log,
    FILENAME = ''' + @LogPath + N'SalesDB.ldf'',
    SIZE = 100MB,
    FILEGROWTH = 25MB
);';
EXEC sys.sp_executesql @sql;
GO

/* 1C. Reference only: the same statement with fixed folders, as on the slide.
CREATE DATABASE SalesDB
ON PRIMARY
(
    NAME = SalesDB_Data,
    FILENAME = 'D:\SQLData\SalesDB.mdf',
    SIZE = 200MB,
    FILEGROWTH = 50MB
)
LOG ON
(
    NAME = SalesDB_Log,
    FILENAME = 'D:\SQLLog\SalesDB.ldf',
    SIZE = 100MB,
    FILEGROWTH = 25MB
);
*/


/* ---------------------------------------------------------------------
   PART 2 : VERIFY THE DATABASE
   --------------------------------------------------------------------- */

-- 2A. Does it exist, is it ONLINE, which recovery model?
SELECT database_id, name, state_desc, recovery_model_desc, create_date
FROM sys.databases
WHERE name = 'SalesDB';

-- 2B. Where are the physical files? (size is stored in 8 KB pages)
SELECT name, physical_name, type_desc,
       size * 8 / 1024 AS SizeMB,
       growth * 8 / 1024 AS GrowthMB
FROM SalesDB.sys.database_files;

-- 2C. Health check: allocation, page corruption, index integrity.
DBCC CHECKDB ('SalesDB');
GO


/* ---------------------------------------------------------------------
   PART 3 : SWITCHING CONTEXT WITH USE
   --------------------------------------------------------------------- */

-- 3A. Before USE we are still inside master.
SELECT DB_NAME() AS CurrentDatabase;
GO

-- 3B. Switch context.
USE SalesDB;
GO
SELECT DB_NAME() AS CurrentDatabase;
GO

-- 3C. Three part name works from any database.
-- Example (run it after Part 6 has created the data):
-- SELECT * FROM SalesDB.dbo.Customers;
GO


/* ---------------------------------------------------------------------
   PART 4 : SCHEMAS
   CREATE SCHEMA must be the only statement in its batch, so we use GO.
   --------------------------------------------------------------------- */
USE SalesDB;
GO
CREATE SCHEMA sales;
GO
CREATE SCHEMA report;
GO
CREATE SCHEMA Finance AUTHORIZATION dbo;   -- dbo owns every object inside
GO
CREATE SCHEMA hr;                          -- used to show name conflicts
GO

-- See all schemas and their owners.
SELECT s.schema_id, s.name AS SchemaName, p.name AS OwnerName
FROM sys.schemas AS s
JOIN sys.database_principals AS p ON p.principal_id = s.principal_id
WHERE s.name IN ('dbo', 'sales', 'report', 'Finance', 'hr');
GO


/* ---------------------------------------------------------------------
   PART 5 : TABLES (structure first, data comes in Part 6)
   --------------------------------------------------------------------- */
USE SalesDB;
GO

-- 5A. Customers, exactly as on the slide.
CREATE TABLE dbo.Customers
(
    CustomerID   INT IDENTITY(1,1),
    CustomerName VARCHAR(100) NOT NULL,
    Email        VARCHAR(150) UNIQUE,
    City         VARCHAR(50),
    CreatedDate  DATETIME DEFAULT GETDATE(),
    CONSTRAINT PK_Customers PRIMARY KEY (CustomerID)
);
GO

-- 5B. Products.
CREATE TABLE dbo.Products
(
    ProductID   INT IDENTITY(1,1),
    ProductName VARCHAR(100) NOT NULL,
    Category    VARCHAR(50),
    UnitPrice   DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_Products PRIMARY KEY (ProductID)
);
GO

-- 5C. Orders under the sales schema, exactly as on the slide.
CREATE TABLE sales.Orders
(
    OrderID    INT PRIMARY KEY,
    OrderDate  DATE,
    CustomerID INT
);
GO

-- Link every order to a customer.
ALTER TABLE sales.Orders
ADD CONSTRAINT FK_Orders_Customers
    FOREIGN KEY (CustomerID) REFERENCES dbo.Customers (CustomerID);
GO

-- 5D. Order items.
CREATE TABLE sales.OrderItems
(
    OrderItemID INT IDENTITY(1,1),
    OrderID     INT NOT NULL,
    ProductID   INT NOT NULL,
    Quantity    INT NOT NULL,
    UnitPrice   DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_OrderItems PRIMARY KEY (OrderItemID),
    CONSTRAINT FK_OrderItems_Orders   FOREIGN KEY (OrderID)   REFERENCES sales.Orders (OrderID),
    CONSTRAINT FK_OrderItems_Products FOREIGN KEY (ProductID) REFERENCES dbo.Products (ProductID)
);
GO

-- 5E. Denormalized reporting table (customer and product details repeated on purpose).
CREATE TABLE report.Sales_Denormalized
(
    SaleID       INT IDENTITY(1,1),
    OrderID      INT,
    OrderDate    DATE,
    CustomerID   INT,
    CustomerName VARCHAR(100),
    City         VARCHAR(50),
    ProductName  VARCHAR(100),
    Category     VARCHAR(50),
    Quantity     INT,
    UnitPrice    DECIMAL(10,2),
    LineTotal    DECIMAL(12,2),
    CONSTRAINT PK_Sales_Denormalized PRIMARY KEY (SaleID)
);
GO

-- 5F. Same table name in two schemas: no conflict.
CREATE TABLE hr.Customers (EmployeeCustomerID INT, Note VARCHAR(50));
GO
SELECT 'dbo and hr' AS Demo, s.name AS SchemaName, t.name AS TableName
FROM sys.tables AS t
JOIN sys.schemas AS s ON s.schema_id = t.schema_id
WHERE t.name = 'Customers';
GO
DROP TABLE hr.Customers;   -- tidy up the demo table
GO

-- 5G. Detailed structure of one table.
EXEC sp_help 'dbo.Customers';
GO


/* ---------------------------------------------------------------------
   PART 6 : SAMPLE DATA
   --------------------------------------------------------------------- */
USE SalesDB;
GO

INSERT INTO dbo.Customers (CustomerName, Email, City) VALUES
('Anita Menon',   'anita.menon@example.com',   'Kochi'),
('Rahul Nair',    'rahul.nair@example.com',    'Thiruvananthapuram'),
('Priya Sharma',  'priya.sharma@example.com',  'Mumbai'),
('Arjun Reddy',   'arjun.reddy@example.com',   'Bangalore'),
('Fatima Rahman', 'fatima.rahman@example.com', 'Kozhikode'),
('Vikram Singh',  'vikram.singh@example.com',  'Delhi'),
('Meera Iyer',    'meera.iyer@example.com',    'Chennai'),
('Suresh Kumar',  'suresh.kumar@example.com',  'Coimbatore'),
('Divya Pillai',  'divya.pillai@example.com',  'Kochi'),
('Imran Khan',    'imran.khan@example.com',    'Delhi');
GO

INSERT INTO dbo.Products (ProductName, Category, UnitPrice) VALUES
('Cashew Nuts',         'Snacks',    650.00),
('Filter Coffee Powder','Beverages', 420.00),
('Masala Tea',          'Beverages', 280.00),
('Banana Chips',        'Snacks',    180.00),
('Spice Gift Box',      'Gifts',     950.00),
('Forest Honey Jar',    'Gifts',     520.00);
GO

INSERT INTO sales.Orders (OrderID, OrderDate, CustomerID) VALUES
(1001, '2026-01-05', 1),
(1002, '2026-01-09', 3),
(1003, '2026-01-15', 2),
(1004, '2026-01-20', 6),
(1005, '2026-02-02', 4),
(1006, '2026-02-07', 1),
(1007, '2026-02-14', 5),
(1008, '2026-02-19', 8),
(1009, '2026-03-01', 10),
(1010, '2026-03-05', 7),
(1011, '2026-03-12', 9),
(1012, '2026-03-18', 3),
(1013, '2026-03-25', 2),
(1014, '2026-04-02', 6),
(1015, '2026-04-09', 4);
GO

-- Price is copied from Products at the time of sale.
INSERT INTO sales.OrderItems (OrderID, ProductID, Quantity, UnitPrice)
SELECT v.OrderID, v.ProductID, v.Quantity, p.UnitPrice
FROM (VALUES
    (1001,1,2),(1001,3,1),
    (1002,5,1),
    (1003,2,2),(1003,4,3),
    (1004,6,1),(1004,1,1),
    (1005,3,4),
    (1006,4,2),(1006,2,1),
    (1007,5,2),
    (1008,1,3),
    (1009,6,2),(1009,3,2),
    (1010,2,1),
    (1011,4,5),
    (1012,1,1),(1012,5,1),
    (1013,3,2),
    (1014,2,2),(1014,6,1),
    (1015,5,1),(1015,4,2)
) AS v (OrderID, ProductID, Quantity)
JOIN dbo.Products AS p ON p.ProductID = v.ProductID;
GO

-- Build the denormalized table from the normalized ones.
INSERT INTO report.Sales_Denormalized
    (OrderID, OrderDate, CustomerID, CustomerName, City,
     ProductName, Category, Quantity, UnitPrice, LineTotal)
SELECT o.OrderID, o.OrderDate, c.CustomerID, c.CustomerName, c.City,
       p.ProductName, p.Category, oi.Quantity, oi.UnitPrice,
       oi.Quantity * oi.UnitPrice
FROM sales.OrderItems AS oi
JOIN sales.Orders     AS o ON o.OrderID    = oi.OrderID
JOIN dbo.Customers    AS c ON c.CustomerID = o.CustomerID
JOIN dbo.Products     AS p ON p.ProductID  = oi.ProductID;
GO

-- Quick look at all three main tables.
SELECT * FROM dbo.Customers;
SELECT * FROM sales.Orders;
SELECT * FROM report.Sales_Denormalized;
-- Same question answered both ways: revenue per city.
-- Normalized (needs joins)
SELECT c.City, SUM(oi.Quantity * oi.UnitPrice) AS Revenue
FROM dbo.Customers AS c
JOIN sales.Orders AS o      ON o.CustomerID = c.CustomerID
JOIN sales.OrderItems AS oi ON oi.OrderID   = o.OrderID
GROUP BY c.City ORDER BY Revenue DESC;
-- Denormalized (no joins)
SELECT City, SUM(LineTotal) AS Revenue
FROM report.Sales_Denormalized
GROUP BY City ORDER BY Revenue DESC;
GO


/* ---------------------------------------------------------------------
   PART 6B : VIEW LEVEL OF ABSTRACTION
   A view hides the Email column from analysts.
   --------------------------------------------------------------------- */
CREATE VIEW report.vw_CustomerPublic
AS
SELECT CustomerID, CustomerName, City
FROM dbo.Customers;
GO
SELECT * FROM report.vw_CustomerPublic;
GO


/* ---------------------------------------------------------------------
   PART 7 : OBJECT IDs
   --------------------------------------------------------------------- */
USE SalesDB;
GO

-- 7A. The object_id of Customers.
SELECT object_id, name, type, type_desc
FROM sys.objects
WHERE name = 'Customers';

SELECT OBJECT_ID('dbo.Customers') AS CustomersObjectID;

-- 7B. Three ways to list tables.
SELECT object_id, name, create_date FROM sys.tables;                -- user tables only
SELECT object_id, name, type, type_desc FROM sys.objects;           -- every object
SELECT TABLE_SCHEMA, TABLE_NAME, TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES;                                     -- ANSI standard

-- 7C. How SQL Server tells objects apart: the type column.
--     U = user table, V = view, P = stored procedure, S = system table
SELECT SCHEMA_NAME(schema_id) AS SchemaName, name, type, type_desc
FROM sys.objects
WHERE type = 'U'
ORDER BY SchemaName, name;

SELECT type, type_desc, COUNT(*) AS HowMany
FROM sys.objects
GROUP BY type, type_desc
ORDER BY HowMany DESC;

-- 7D. Physical metadata: rows, index id (0 = heap, 1 = clustered), storage type.
SELECT *
FROM sys.partitions
WHERE object_id = OBJECT_ID('dbo.Customers');

-- Rows per table in one view of the database.
SELECT SCHEMA_NAME(t.schema_id) AS SchemaName, t.name AS TableName,
       SUM(p.rows) AS TotalRows
FROM sys.tables AS t
JOIN sys.partitions AS p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.schema_id, t.name
ORDER BY SchemaName, TableName;

-- 7E. Indexes of Customers (heap or clustered?).
SELECT name, index_id, type_desc, is_unique, is_primary_key
FROM sys.indexes
WHERE object_id = OBJECT_ID('dbo.Customers');

-- 7F. Pages that belong to Customers: each page knows its owner object.
SELECT allocated_page_file_id AS FileID,
       allocated_page_page_id AS PageID,
       page_type_desc, object_id, index_id
FROM sys.dm_db_database_page_allocations
     (DB_ID(), OBJECT_ID('dbo.Customers'), NULL, NULL, 'DETAILED')
WHERE is_allocated = 1;

-- 7G. Names can change, IDs stay constant.
SELECT OBJECT_ID('dbo.Products') AS IdBeforeRename;
EXEC sp_rename 'dbo.Products', 'Products_Renamed';
SELECT OBJECT_ID('dbo.Products_Renamed') AS IdAfterRename;   -- same number
EXEC sp_rename 'dbo.Products_Renamed', 'Products';           -- put it back
GO

/* Optional deep dive, page contents (undocumented command, learning only):
DBCC TRACEON (3604);
DBCC PAGE (SalesDB, 1, <PageID from 7F>, 3);
*/


/* ---------------------------------------------------------------------
   PART 8 : EXERCISES (answers are below each task)
   --------------------------------------------------------------------- */
USE SalesDB;
GO

-- Exercise 1. Verify: which files belong to SalesDB and how large are they?
SELECT name, physical_name, size * 8 / 1024 AS SizeMB
FROM sys.database_files;

-- Exercise 2. Create a schema called Marketing and a table Marketing.Campaigns.
CREATE SCHEMA Marketing;
GO
CREATE TABLE Marketing.Campaigns
(
    CampaignID   INT IDENTITY(1,1) PRIMARY KEY,
    CampaignName VARCHAR(100) NOT NULL,
    StartDate    DATE
);
GO

-- Exercise 3. Find the object_id and type of Marketing.Campaigns.
SELECT OBJECT_ID('Marketing.Campaigns') AS CampaignsObjectID;
SELECT object_id, name, type, type_desc FROM sys.objects WHERE name = 'Campaigns';

-- Exercise 4. List every user table with its schema (type U).
SELECT SCHEMA_NAME(schema_id) AS SchemaName, name
FROM sys.objects WHERE type = 'U' ORDER BY SchemaName, name;

-- Exercise 5. Row counts for Orders and Sales_Denormalized. Why do they differ?
-- Answer: Orders holds one row per order, Sales_Denormalized holds one row per order line.
SELECT 'sales.Orders' AS TableName, COUNT(*) AS TotalRows FROM sales.Orders
UNION ALL
SELECT 'report.Sales_Denormalized', COUNT(*) FROM report.Sales_Denormalized;
GO


/* ---------------------------------------------------------------------
   PART 9 : OPTIONAL, WATCH AUTO GROWTH HAPPEN
   A deliberately tiny database grows again and again during a large insert.
   --------------------------------------------------------------------- */
USE master;
GO
IF DB_ID('GrowthDemo') IS NOT NULL
BEGIN
    ALTER DATABASE GrowthDemo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE GrowthDemo;
END
GO
DECLARE @DataPath NVARCHAR(260) = CONVERT(NVARCHAR(260), SERVERPROPERTY('InstanceDefaultDataPath'));
DECLARE @LogPath  NVARCHAR(260) = CONVERT(NVARCHAR(260), SERVERPROPERTY('InstanceDefaultLogPath'));
DECLARE @sql NVARCHAR(MAX) = N'
CREATE DATABASE GrowthDemo
ON PRIMARY (NAME = GrowthDemo_Data, FILENAME = ''' + @DataPath + N'GrowthDemo.mdf'', SIZE = 8MB, FILEGROWTH = 1MB)
LOG ON     (NAME = GrowthDemo_Log,  FILENAME = ''' + @LogPath  + N'GrowthDemo.ldf'', SIZE = 8MB, FILEGROWTH = 1MB);';
EXEC sys.sp_executesql @sql;
GO
USE GrowthDemo;
GO
SELECT name, size * 8 / 1024 AS SizeMB_Before FROM sys.database_files;
GO
CREATE TABLE dbo.BigOrders (OrderID INT, Filler CHAR(200));
GO
;WITH n AS
(
    SELECT TOP (200000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS rn
    FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.BigOrders (OrderID, Filler)
SELECT rn, 'x' FROM n;
GO
SELECT name, size * 8 / 1024 AS SizeMB_After FROM sys.database_files;
GO
-- Compare with SalesDB, which was pre sized and did not need to grow.
USE master;
GO
-- DROP DATABASE GrowthDemo;   -- run when finished


/* ---------------------------------------------------------------------
   PART 10 : CLEAN UP AT THE END OF THE CLASS (optional)
   --------------------------------------------------------------------- */
-- USE master;
-- GO
-- ALTER DATABASE SalesDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
-- DROP DATABASE SalesDB;
-- GO
