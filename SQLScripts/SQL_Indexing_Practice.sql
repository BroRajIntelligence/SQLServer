/* SQL Server indexing practice. Run one step at a time in SSMS.
   Press Ctrl+M first to include the actual execution plan. */

-- STEP 1: database, tables and data
IF DB_ID('IndexDemo') IS NULL CREATE DATABASE IndexDemo;
GO
USE IndexDemo;
GO
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
DROP TABLE IF EXISTS dbo.Employees, dbo.Orders, dbo.EmployeesNoIndex, dbo.EmployeesFrag;
GO
CREATE TABLE dbo.Employees (
    EmployeeID INT NOT NULL,
    FirstName  VARCHAR(30) NOT NULL,
    LastName   VARCHAR(30) NOT NULL,
    Department VARCHAR(20) NOT NULL,
    DOJ        DATE NULL,
    Phone      VARCHAR(15) NOT NULL,
    Age        INT NOT NULL
);
;WITH N AS (
    SELECT TOP (100000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO dbo.Employees
SELECT n,
       CHOOSE(n % 5 + 1, 'Raj','Pappu','Anu','Meera','John'),
       CASE WHEN n % 2000 = 0 THEN 'Sharma'
            ELSE CHOOSE(n % 4 + 1, 'Nair','Menon','Khan','Das') END,
       CASE WHEN n % 10000 = 0 THEN 'Legal'
            ELSE CHOOSE(n % 3 + 1, 'HR','Finance','Sales') END,
       CASE WHEN n % 50 = 0 THEN NULL
            ELSE DATEADD(DAY, n % 2000, '2019-01-01') END,
       CAST(9000000000 + n AS VARCHAR(15)),
       21 + n % 35
FROM N
ORDER BY NEWID();   -- shuffled, so the heap has no order

CREATE TABLE dbo.Orders (
    PO INT NOT NULL PRIMARY KEY,
    EmployeeID INT NOT NULL,
    OrderDate DATE NOT NULL,
    Amount DECIMAL(10,2) NOT NULL
);
INSERT INTO dbo.Orders
SELECT TOP (20000) EmployeeID,
       EmployeeID % 500 + 1,
       DATEADD(DAY, EmployeeID % 700, '2025-01-01'),
       (EmployeeID % 997) * 12.50
FROM dbo.Employees
ORDER BY EmployeeID;
GO
SELECT TOP (10) * FROM dbo.Employees;
GO

-- STEP 2: heap and table scan
SET STATISTICS IO ON;
EXEC sp_helpindex 'dbo.Employees';          -- no indexes yet
SELECT * FROM dbo.Employees WHERE EmployeeID = 22;
GO

-- STEP 3: clustered index
CREATE UNIQUE CLUSTERED INDEX CIX_Employees_ID ON dbo.Employees (EmployeeID ASC);
EXEC sp_helpindex 'dbo.Employees';
SELECT * FROM dbo.Employees WHERE EmployeeID = 22;   -- Clustered Index Seek
GO

-- STEP 4: non clustered index, key lookup, covering index
CREATE NONCLUSTERED INDEX IX_Employees_LastName ON dbo.Employees (LastName);
SELECT FirstName, LastName FROM dbo.Employees WHERE LastName = 'Sharma';  -- Seek + Key Lookup
GO
CREATE NONCLUSTERED INDEX IX_Employees_LastName ON dbo.Employees (LastName)
INCLUDE (FirstName) WITH (DROP_EXISTING = ON);
SELECT FirstName, LastName FROM dbo.Employees WHERE LastName = 'Sharma';  -- Seek only
GO

-- STEP 5: seek versus scan
CREATE NONCLUSTERED INDEX IX_Employees_Department ON dbo.Employees (Department);
SELECT * FROM dbo.Employees WHERE Department = 'Legal';                    -- Seek
SELECT * FROM dbo.Employees WHERE Department IN ('HR','Finance','Sales');  -- Clustered Index Scan
SELECT LastName FROM dbo.Employees WHERE LastName LIKE '%arma';            -- Index Scan
GO

-- STEP 6: filtered index
CREATE NONCLUSTERED INDEX IX_Employees_Legal ON dbo.Employees (DOJ)
INCLUDE (LastName) WHERE Department = 'Legal';
SELECT LastName, DOJ FROM dbo.Employees WHERE Department = 'Legal';
-- Another form of filter
CREATE NONCLUSTERED INDEX IX_Employees_DOJ ON dbo.Employees (DOJ) WHERE DOJ IS NOT NULL;
GO

-- STEP 7: execution plan (Ctrl+L estimated, Ctrl+M actual)
SELECT * FROM dbo.Orders WHERE EmployeeID = 123 ORDER BY Amount;   -- Scan + Sort
GO
CREATE NONCLUSTERED INDEX IX_Orders_Emp ON dbo.Orders (EmployeeID, Amount);
SELECT * FROM dbo.Orders WHERE EmployeeID = 123 ORDER BY Amount;   -- Seek + Key Lookup
GO

-- STEP 8: fragmentation
SELECT * INTO dbo.EmployeesFrag FROM dbo.Employees;
CREATE CLUSTERED INDEX CIX_Frag ON dbo.EmployeesFrag (EmployeeID);
GO
SELECT avg_fragmentation_in_percent, avg_page_space_used_in_percent, page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.EmployeesFrag'), 1, NULL, 'DETAILED')
WHERE index_level = 0;
DELETE FROM dbo.EmployeesFrag WHERE EmployeeID % 2 = 0;
SELECT avg_fragmentation_in_percent, avg_page_space_used_in_percent, page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.EmployeesFrag'), 1, NULL, 'DETAILED')
WHERE index_level = 0;
ALTER INDEX CIX_Frag ON dbo.EmployeesFrag REBUILD;      -- or REORGANIZE
SELECT avg_fragmentation_in_percent, avg_page_space_used_in_percent, page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.EmployeesFrag'), 1, NULL, 'DETAILED')
WHERE index_level = 0;
GO

-- STEP 9: update statistics
UPDATE STATISTICS dbo.Employees WITH FULLSCAN;
GO

-- STEP 10: OPTION clause
SELECT * FROM dbo.Employees WHERE Department = 'Legal' OPTION (RECOMPILE);
SELECT Department, COUNT(*) AS Total FROM dbo.Employees GROUP BY Department OPTION (MAXDOP 1);
GO

-- STEP 11: check and drop an index
EXEC sp_helpindex 'dbo.Employees';
DROP INDEX IX_Employees_DOJ ON dbo.Employees;
EXEC sp_helpindex 'dbo.Employees';
GO

-- STEP 12: exercise
SELECT * INTO dbo.EmployeesNoIndex FROM dbo.Employees;
GO
-- Q1
SELECT * FROM dbo.EmployeesNoIndex WHERE EmployeeID = 1100;
GO
-- Answers for Q2 and Q3 (show after students try)
CREATE CLUSTERED INDEX CIX_NoIndex ON dbo.EmployeesNoIndex (EmployeeID);
SELECT * FROM dbo.EmployeesNoIndex WHERE EmployeeID = 1100;
CREATE NONCLUSTERED INDEX IX_NoIndex_Phone ON dbo.EmployeesNoIndex (Phone);
SELECT EmployeeID, Phone FROM dbo.EmployeesNoIndex WHERE Phone = '9000001100';
GO
