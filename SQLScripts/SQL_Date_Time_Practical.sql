/* =====================================================================
   SQL Server Date and Time : Practical Script
   Needs SQL Server 2016 or later. Run Part 0 once, then run each block
   on its own while teaching. Block names match the slide titles.
   ===================================================================== */

/* ---------- PART 0 : database, tables and data ---------- */
IF DB_ID('DateDemoDB') IS NULL
    CREATE DATABASE DateDemoDB;
GO
USE DateDemoDB;
GO
SET LANGUAGE us_english;          -- keeps date text reading the same way
GO
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.RawImportTable;
GO
CREATE TABLE dbo.Orders
(
    OrderID      INT IDENTITY(101,1) PRIMARY KEY,
    CustomerName VARCHAR(50)   NULL,
    DOB          DATE          NULL,
    OrderDate    DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    Amount       DECIMAL(10,2) NULL,
    Status       VARCHAR(10)   NOT NULL DEFAULT 'Pending',
    CreatedAt    DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    UpdatedAt    DATETIME2     NULL
);
CREATE INDEX IX_Orders_OrderDate ON dbo.Orders (OrderDate);

CREATE TABLE dbo.RawImportTable
(
    RawID        INT IDENTITY(1,1) PRIMARY KEY,
    RawOrderDate VARCHAR(30) NULL
);
GO

-- Fixed rows (used for the January 2026 range examples)
INSERT INTO dbo.Orders (CustomerName, DOB, OrderDate, Amount, Status) VALUES
('Anu',    '1995-03-12', '2026-01-05 10:25:15', 1200.00, 'Closed'),
('Binu',   '1988-12-31', '2026-01-18 16:40:00',  850.00, 'Closed'),
('Catherine','2000-02-29','2026-01-31 23:45:00', 2300.00, 'Closed'),
('Deepak', '1992-07-08', '2026-02-01 00:00:00',  640.00, 'Closed'),
('Elsa',   '1999-11-20', '2026-02-14 12:00:00',  990.00, 'Closed');

-- Rows built around the day you run the script, so "today" queries always work
DECLARE @Today DATETIME2 = CAST(CAST(GETDATE() AS DATE) AS DATETIME2);

INSERT INTO dbo.Orders (CustomerName, DOB, OrderDate, Amount, Status) VALUES
('Farhan', '1996-05-17', DATEADD(MINUTE,    1, @Today),  450.00, 'Pending'),
('Geetha', '1985-09-02', DATEADD(MINUTE,  555, @Today), 1750.00, 'Pending'),
('Hari',   '2001-01-25', DATEADD(MINUTE,  690, @Today),  300.00, 'Pending'),
('Indu',   '1993-04-30', DATEADD(MINUTE,   -1, @Today),  780.00, 'Pending'),  -- yesterday 23:59
('Jacob',  '1990-10-10', DATEADD(DAY,  -10, @Today),    1100.00, 'Pending'),
('Kavya',  '1998-06-06', DATEADD(DAY,  -45, @Today),     520.00, 'Closed'),
('Leena',  '1987-08-15', DATEADD(DAY, -100, @Today),    2100.00, 'Closed');

INSERT INTO dbo.RawImportTable (RawOrderDate) VALUES
('2026-01-15'), ('2026-02-30'), ('ABC'), ('2026-03-10'), ('2026-04-31'), ('');
GO

SELECT * FROM dbo.Orders ORDER BY OrderID;
SELECT * FROM dbo.RawImportTable;
GO

/* ---------- GETDATE ---------- */
SELECT GETDATE() AS CurrentDateTime;
SELECT CURRENT_TIMESTAMP AS SameThing;
GO

/* ---------- SYSDATETIME and comparison ---------- */
SELECT GETDATE() AS CurrentDateTime, SYSDATETIME() AS HighPrecisionDateTime;
GO

/* ---------- Date without time ---------- */
SELECT CAST(GETDATE() AS DATE) AS UsingCast;
SELECT CONVERT(DATE, GETDATE()) AS UsingConvert;
GO

/* ---------- The equals GETDATE trap ---------- */
SELECT * FROM dbo.Orders WHERE OrderDate = GETDATE();          -- no rows

/* ---------- Today's orders, the right way ---------- */
SELECT * FROM dbo.Orders
WHERE OrderDate >= CAST(GETDATE() AS DATE)
  AND OrderDate <  DATEADD(DAY, 1, CAST(GETDATE() AS DATE));   -- 3 rows
GO

/* ---------- DATEDIFF ---------- */
SELECT OrderID, OrderDate, DATEDIFF(DAY, OrderDate, GETDATE()) AS Days_Old
FROM dbo.Orders;

SELECT OrderID, DATEDIFF(MONTH, OrderDate, GETDATE()) AS Months_Old
FROM dbo.Orders;
GO

/* ---------- Age in months and years ---------- */
SELECT CustomerName, DOB,
       DATEDIFF(MONTH, DOB, GETDATE()) AS MonthBoundaries,
       DATEDIFF(YEAR,  DOB, GETDATE())
         - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, DOB, GETDATE()), DOB)
                     > CAST(GETDATE() AS DATE)
                THEN 1 ELSE 0 END  AS CompletedAge
FROM dbo.Orders;
-- Note: for 29 February birthdays this counts 28 February in common years.
GO

/* ---------- DATEDIFF boundary trap ---------- */
SELECT DATEDIFF(DAY,   '2026-01-01 23:59', '2026-01-02 00:01') AS DaysCounted;   -- 1
SELECT DATEDIFF(MONTH, '2026-01-31', '2026-02-01')             AS MonthsCounted; -- 1
GO

/* ---------- DATEADD ---------- */
SELECT OrderID, OrderDate, DATEADD(DAY, 30, OrderDate) AS ExpectedDate
FROM dbo.Orders;

SELECT DATEADD(MONTH, -1, GETDATE())  AS LastMonthSameDay,
       DATEADD(MONTH,  1, GETDATE())  AS NextMonthSameDay,
       DATEADD(DAY,  -10, GETDATE())  AS TenDaysAgo,
       DATEADD(YEAR,   1, GETDATE())  AS NextYear;

SELECT DATEADD(MONTH, 1, CAST('2026-01-31' AS DATE)) AS ShortMonth;  -- 2026-02-28
GO

/* ---------- EOMONTH ---------- */
SELECT EOMONTH(GETDATE())     AS CurrentMonthEnd,
       EOMONTH(GETDATE(), -1) AS PreviousMonthEnd,
       EOMONTH(GETDATE(),  1) AS NextMonthEnd;

SELECT OrderID, OrderDate, EOMONTH(OrderDate) AS MonthEnd FROM dbo.Orders;
GO

/* ---------- FORMAT ---------- */
SELECT OrderID, FORMAT(OrderDate, 'yyyy-MM') AS YearMonth FROM dbo.Orders;

SELECT FORMAT(GETDATE(), 'yyyy') AS YearText,
       FORMAT(GETDATE(), 'MM')   AS MonthNumber,
       FORMAT(GETDATE(), 'MMMM') AS MonthName,
       FORMAT(GETDATE(), 'dd')   AS DayNumber;

/* ---------- Capital M and small m ---------- */
SELECT FORMAT(GETDATE(), 'MMMM') AS CapitalM_Month,
       FORMAT(GETDATE(), 'mm')   AS SmallM_Minutes,
       FORMAT(GETDATE(), 'mmmm') AS SmallMMMM_AlsoMinutes;
GO

/* ---------- DATEPART and DAY MONTH YEAR ---------- */
SELECT OrderID,
       DATEPART(DAY,   OrderDate) AS DayNo,
       DATEPART(MONTH, OrderDate) AS MonthNo,
       DATEPART(YEAR,  OrderDate) AS YearNo
FROM dbo.Orders;

SELECT DAY(GETDATE()) AS DayNo, MONTH(GETDATE()) AS MonthNo, YEAR(GETDATE()) AS YearNo;
SELECT DATEPART(DD, GETDATE()) AS DayNo,
       DATEPART(QUARTER, GETDATE()) AS QuarterNo,
       DATEPART(WEEKDAY, GETDATE()) AS WeekdayNo;   -- depends on DATEFIRST
GO

/* ---------- DATENAME ---------- */
SELECT OrderID,
       DATENAME(MONTH, OrderDate)   AS MonthName,
       DATENAME(WEEKDAY, OrderDate) AS DayName
FROM dbo.Orders;
GO

/* ---------- Timestamp and audit columns ---------- */
INSERT INTO dbo.Orders (OrderDate) VALUES (SYSDATETIME());
SELECT TOP (1) OrderID, OrderDate, CreatedAt, UpdatedAt
FROM dbo.Orders ORDER BY OrderID DESC;

UPDATE dbo.Orders
SET Status = 'Closed', UpdatedAt = SYSDATETIME()     -- the default does not do this
WHERE OrderID = (SELECT MAX(OrderID) FROM dbo.Orders);

SELECT TOP (1) OrderID, Status, CreatedAt, UpdatedAt
FROM dbo.Orders ORDER BY OrderID DESC;
GO

/* ---------- Invalid dates ---------- */
-- Run this line alone: it fails on purpose
SELECT CAST('2026-02-30' AS DATE);
GO

/* ---------- TRY_CONVERT ---------- */
SELECT TRY_CONVERT(DATE, '2026-02-30') AS BadDate,      -- NULL
       TRY_CONVERT(DATE, '')           AS EmptyText;    -- 1900-01-01
GO

/* ---------- ISDATE ---------- */
SELECT ISDATE('2026-02-30') AS Feb30,    -- 0
       ISDATE('2026-01-08') AS GoodDate, -- 1
       ISDATE('ee')         AS Letters;  -- 0
GO

/* ---------- Validate before insert ---------- */
-- Good rows
SELECT RawID, TRY_CONVERT(DATE, RawOrderDate) AS CleanDate
FROM dbo.RawImportTable
WHERE TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(RawOrderDate)), '')) IS NOT NULL;

-- Rejected rows
SELECT RawID, RawOrderDate
FROM dbo.RawImportTable
WHERE TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(RawOrderDate)), '')) IS NULL;
GO

/* ---------- Monthly sales report ---------- */
SELECT FORMAT(OrderDate, 'yyyy-MM') AS [Month], COUNT(*) AS Orders
FROM dbo.Orders
GROUP BY FORMAT(OrderDate, 'yyyy-MM')
ORDER BY [Month];

-- Usually faster on large tables
SELECT YEAR(OrderDate) AS OrderYear, MONTH(OrderDate) AS OrderMonth, COUNT(*) AS Orders
FROM dbo.Orders
GROUP BY YEAR(OrderDate), MONTH(OrderDate)
ORDER BY OrderYear, OrderMonth;
GO

/* ---------- SARGable filtering ---------- */
-- Turn on "Include Actual Execution Plan" (Ctrl+M) before running.
-- On a tiny table the optimizer may still scan; the point is that only
-- the range version is able to seek.
SELECT OrderID, OrderDate FROM dbo.Orders
WHERE FORMAT(OrderDate, 'yyyy-MM') = '2026-01';

SELECT OrderID, OrderDate FROM dbo.Orders
WHERE OrderDate >= '2026-01-01' AND OrderDate < '2026-02-01';   -- 3 rows
GO

/* ---------- Current month orders ---------- */
SELECT * FROM dbo.Orders
WHERE OrderDate >= DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)
  AND OrderDate <  DATEADD(MONTH, 1,
                   DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1));
GO

/* ---------- Time zones ---------- */
SELECT GETDATE()           AS ServerLocal,
       GETUTCDATE()        AS UtcTime,
       SYSUTCDATETIME()    AS UtcHighPrecision,
       SYSDATETIMEOFFSET() AS LocalWithOffset;
GO

/* =====================================================================
   EXERCISES  (give these to learners)
   1. Show all orders placed today.
   2. Show pending orders with the number of days each has been open.
   3. Show the last day of the previous month.
   4. Find the rows in RawImportTable that are not valid dates.
   5. Count the orders placed in January 2026 without using a function
      on OrderDate.
   ===================================================================== */

/* ---------- ANSWERS ---------- */
-- 1
SELECT * FROM dbo.Orders
WHERE OrderDate >= CAST(GETDATE() AS DATE)
  AND OrderDate <  DATEADD(DAY, 1, CAST(GETDATE() AS DATE));
-- 2
SELECT OrderID, CustomerName, DATEDIFF(DAY, OrderDate, GETDATE()) AS Days_Open
FROM dbo.Orders WHERE Status = 'Pending';
-- 3
SELECT EOMONTH(GETDATE(), -1) AS PreviousMonthEnd;
-- 4
SELECT RawID, RawOrderDate FROM dbo.RawImportTable
WHERE TRY_CONVERT(DATE, NULLIF(RawOrderDate, '')) IS NULL;      -- 4 rows
-- 5
SELECT COUNT(*) AS JanuaryOrders FROM dbo.Orders
WHERE OrderDate >= '2026-01-01' AND OrderDate < '2026-02-01';   -- 3
GO
