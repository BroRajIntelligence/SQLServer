/* SQL Server practical: SuperStore sample (small made up training data)
   Use Developer edition on a TEST machine. Run ONE section at a time.
   SQL Server Agent must be running for sections 6 and 11. */

/* ===== 0. Database, tables and data ===== */
USE master;
IF DB_ID('SuperStoreTraining') IS NULL CREATE DATABASE SuperStoreTraining;
GO
USE SuperStoreTraining;
GO
DROP TABLE IF EXISTS dbo.Orders, dbo.People, dbo.DW_Location, dbo.Employees;
GO
CREATE TABLE dbo.Orders (
  RowID INT IDENTITY(1,1) CONSTRAINT PK_Orders PRIMARY KEY,
  OrderID VARCHAR(20) NOT NULL, OrderDate DATE NOT NULL, ShipDate DATE NOT NULL,
  CustomerName VARCHAR(100), Segment VARCHAR(20),
  PostalCode VARCHAR(10), City VARCHAR(50), State VARCHAR(50),
  Country VARCHAR(50), Region VARCHAR(20),
  Category VARCHAR(30), ProductName VARCHAR(100),
  Sales DECIMAL(10,2), Profit DECIMAL(10,2), Status VARCHAR(20));
CREATE TABLE dbo.People (Person VARCHAR(30), Region VARCHAR(30), UpdatedDate DATETIME);
CREATE TABLE dbo.DW_Location (PostalCode VARCHAR(10), City VARCHAR(50),
  State VARCHAR(50), Country VARCHAR(50), Region VARCHAR(20));
CREATE TABLE dbo.Employees (EmpID INT PRIMARY KEY, EmpName VARCHAR(50), Salary DECIMAL(10,2));
INSERT dbo.Employees VALUES (1,'Alice',50000),(2,'Bob',60000);
INSERT dbo.People VALUES ('Anna','West',GETDATE()),('Chuck','East',GETDATE()),
  ('Kelly','Central',GETDATE()),('Ravi','South',GETDATE());

;WITH n AS (SELECT TOP (2000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
            FROM sys.all_objects a CROSS JOIN sys.all_objects b),
loc AS (SELECT * FROM (VALUES
 (0,'98103','Seattle','Washington','West'),(1,'90036','Los Angeles','California','West'),
 (2,'10024','New York City','New York','East'),(3,'19140','Philadelphia','Pennsylvania','East'),
 (4,'60610','Chicago','Illinois','Central'),(5,'77041','Houston','Texas','Central'),
 (6,'33180','Miami','Florida','South'),(7,'28205','Charlotte','North Carolina','South'))
 v(k,PostalCode,City,State,Region)),
prod AS (SELECT * FROM (VALUES
 (0,'Furniture','Office Chair',250),(1,'Furniture','Wooden Bookcase',180),
 (2,'Technology','Smart Phone',600),(3,'Technology','Wireless Mouse',25),
 (4,'Office Supplies','Paper Pack',12),(5,'Office Supplies','Binder Set',18))
 v(k,Category,ProductName,Price))
INSERT dbo.Orders (OrderID,OrderDate,ShipDate,CustomerName,Segment,PostalCode,City,State,
                   Country,Region,Category,ProductName,Sales,Profit,Status)
SELECT CONCAT('ORD',10000+i), d.OrderDate, DATEADD(DAY,1+i%6,d.OrderDate),
  CHOOSE(1+i%6,'Claire Gute','Darrin Huff','Sean Miller','Priya Nair','Arun Kumar','Meera Das'),
  CHOOSE(1+i%3,'Consumer','Corporate','Home Office'),
  l.PostalCode,l.City,l.State,'United States',l.Region,p.Category,p.ProductName,
  p.Price*(1+i%5), p.Price*(1+i%5)*(CASE WHEN i%7=0 THEN -0.10 ELSE 0.20 END),
  CASE WHEN i%20=0 THEN 'Pending' WHEN i%33=0 THEN 'Cancelled' ELSE 'Completed' END
FROM n
CROSS APPLY (SELECT DATEADD(DAY,(i*7)%1400,CAST('20230101' AS DATE)) AS OrderDate) d
JOIN loc l ON l.k=i%8
JOIN prod p ON p.k=(i/8)%6;
SELECT COUNT(*) AS TotalOrders FROM dbo.Orders;  -- 2000
GO

/* ===== 1. Tracing: query to watch in SQL Profiler ===== */
SELECT Region, SUM(Sales) AS TotalSales FROM dbo.Orders GROUP BY Region;
GO

/* ===== 2. Backup and restore (as a copy) ===== */
DECLARE @bak NVARCHAR(400) = CONCAT(CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(300)), N'\SuperStore.bak');
DECLARE @data NVARCHAR(400) = CONCAT(CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(300)), N'SuperStoreCopy.mdf');
DECLARE @log NVARCHAR(400) = CONCAT(CAST(SERVERPROPERTY('InstanceDefaultLogPath') AS NVARCHAR(300)), N'SuperStoreCopy.ldf');
BACKUP DATABASE SuperStoreTraining TO DISK = @bak WITH INIT, CHECKSUM;
RESTORE VERIFYONLY FROM DISK = @bak;
RESTORE DATABASE SuperStoreCopy FROM DISK = @bak WITH REPLACE,
  MOVE 'SuperStoreTraining' TO @data, MOVE 'SuperStoreTraining_log' TO @log;
GO

/* ===== 3. Bulk copy =====
   Command Prompt (not SSMS). Change server name if needed.
   bcp SuperStoreTraining.dbo.Orders out C:\Training\orders.dat -c -T -S localhost
   bcp SuperStoreTraining.dbo.OrdersBulk in C:\Training\orders.dat -c -T -S localhost -E
   Run the next line before the "in" command. */
DROP TABLE IF EXISTS dbo.OrdersBulk;
SELECT * INTO dbo.OrdersBulk FROM dbo.Orders WHERE 1=0;
GO

/* ===== 4. Linked server and synonym (loopback to the same server) ===== */
IF NOT EXISTS (SELECT 1 FROM sys.servers WHERE name='SUPERLINK')
  EXEC sp_addlinkedserver @server=N'SUPERLINK', @srvproduct=N'', @provider=N'MSOLEDBSQL',
       @datasrc=@@SERVERNAME, @provstr=N'Encrypt=yes;TrustServerCertificate=yes';
GO
SELECT TOP 5 * FROM SUPERLINK.SuperStoreTraining.dbo.Orders;
IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg');
GO
DROP SYNONYM IF EXISTS stg.RemoteOrders;
CREATE SYNONYM stg.RemoteOrders FOR SUPERLINK.SuperStoreTraining.dbo.Orders;
GO
SELECT TOP 5 * FROM stg.RemoteOrders;
GO

/* ===== 5. Staging load: only new postal codes ===== */
CREATE OR ALTER PROCEDURE dbo.LoadLocation AS
  INSERT dbo.DW_Location (PostalCode,City,State,Country,Region)
  SELECT DISTINCT o.PostalCode,o.City,o.State,o.Country,o.Region
  FROM dbo.Orders o
  LEFT JOIN dbo.DW_Location d ON d.PostalCode=o.PostalCode
  WHERE d.PostalCode IS NULL AND o.PostalCode IS NOT NULL;
GO
EXEC dbo.LoadLocation;   -- 8 rows
EXEC dbo.LoadLocation;   -- 0 rows
GO

/* ===== 6. SQL Server Agent job (SSIS packages are added in the SSMS screen) ===== */
USE msdb;
IF EXISTS (SELECT 1 FROM dbo.sysjobs WHERE name=N'Load SuperStore Locations')
  EXEC dbo.sp_delete_job @job_name=N'Load SuperStore Locations';
EXEC dbo.sp_add_job @job_name=N'Load SuperStore Locations';
EXEC dbo.sp_add_jobstep @job_name=N'Load SuperStore Locations', @step_name=N'Load',
     @subsystem=N'TSQL', @database_name=N'SuperStoreTraining', @command=N'EXEC dbo.LoadLocation;';
EXEC dbo.sp_add_jobschedule @job_name=N'Load SuperStore Locations', @name=N'Daily 1 AM',
     @freq_type=4, @freq_interval=1, @active_start_time=010000;
EXEC dbo.sp_add_jobserver @job_name=N'Load SuperStore Locations';
EXEC dbo.sp_start_job @job_name=N'Load SuperStore Locations';
WAITFOR DELAY '00:00:05';
EXEC dbo.sp_help_jobhistory @job_name=N'Load SuperStore Locations';
USE SuperStoreTraining;
GO

/* ===== 7. Locking: use TWO query windows ===== */
-- Window 1
BEGIN TRAN;
UPDATE dbo.Orders SET Status='Completed' WHERE RowID=20;
-- Window 2 (this waits)
--   USE SuperStoreTraining; SELECT * FROM dbo.Orders WHERE RowID=20;
-- Window 3
--   EXEC sp_lock;
--   SELECT session_id, blocking_session_id, wait_type FROM sys.dm_exec_requests WHERE blocking_session_id<>0;
-- Window 1
ROLLBACK;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;  -- the default, set per session
GO

/* ===== 8. Collation ===== */
DROP TABLE IF EXISTS dbo.NameTest;
CREATE TABLE dbo.NameTest (
  NameCI VARCHAR(50) COLLATE SQL_Latin1_General_CP1_CI_AS,
  NameCS VARCHAR(50) COLLATE Latin1_General_CS_AS);
INSERT dbo.NameTest VALUES ('Claire','Claire'),('CLAIRE','CLAIRE');
SELECT * FROM dbo.NameTest WHERE NameCI='claire';  -- 2 rows
SELECT * FROM dbo.NameTest WHERE NameCS='claire';  -- 0 rows
GO

/* ===== 9. Partitioning by order year ===== */
DECLARE @i INT=1, @sql NVARCHAR(MAX),
        @p NVARCHAR(300)=CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(300));
WHILE @i<=4
BEGIN
  IF FILEGROUP_ID(CONCAT('fg',@i)) IS NULL
  BEGIN
    SET @sql=CONCAT('ALTER DATABASE SuperStoreTraining ADD FILEGROUP fg',@i,';
      ALTER DATABASE SuperStoreTraining ADD FILE (NAME=SS_fg',@i,', FILENAME=''',@p,'SS_fg',@i,'.ndf'') TO FILEGROUP fg',@i,';');
    EXEC(@sql);
  END
  SET @i+=1;
END;
GO
-- 3 boundary values make 4 partitions, so we need 4 filegroups
CREATE PARTITION FUNCTION pfYear (DATE) AS RANGE RIGHT FOR VALUES ('20240101','20250101','20260101');
CREATE PARTITION SCHEME psYear AS PARTITION pfYear TO (fg1,fg2,fg3,fg4);
CREATE TABLE dbo.OrdersPartitioned (RowID INT, OrderDate DATE, Sales DECIMAL(10,2)) ON psYear(OrderDate);
INSERT dbo.OrdersPartitioned SELECT RowID,OrderDate,Sales FROM dbo.Orders;
SELECT $PARTITION.pfYear(OrderDate) AS PartitionNumber, COUNT(*) AS RowsInIt,
       MIN(OrderDate) AS FromDate, MAX(OrderDate) AS ToDate
FROM dbo.OrdersPartitioned GROUP BY $PARTITION.pfYear(OrderDate) ORDER BY 1;
GO

/* ===== 10. FILESTREAM =====
   First: SQL Server Configuration Manager > instance > Properties > FILESTREAM > enable.
   Create folder C:\Training and a file C:\Training\invoice.txt */
EXEC sp_configure 'filestream access level', 2;
RECONFIGURE;
GO
ALTER DATABASE SuperStoreTraining ADD FILEGROUP FS_FG CONTAINS FILESTREAM;
ALTER DATABASE SuperStoreTraining ADD FILE (NAME=SS_FS, FILENAME='C:\Training\SS_FileStream') TO FILEGROUP FS_FG;
GO
CREATE TABLE dbo.Files (
  DocId UNIQUEIDENTIFIER NOT NULL ROWGUIDCOL UNIQUE DEFAULT NEWID(),
  Doc VARBINARY(MAX) FILESTREAM NULL);
GO
DECLARE @doc VARBINARY(MAX);
SELECT @doc=BulkColumn FROM OPENROWSET(BULK 'C:\Training\invoice.txt', SINGLE_BLOB) AS d;
INSERT dbo.Files (Doc) VALUES (@doc);
SELECT DocId, DATALENGTH(Doc) AS Bytes, Doc.PathName() AS FilePath FROM dbo.Files;
GO

/* ===== 11. Change Data Capture ===== */
EXEC sys.sp_cdc_enable_db;
SELECT name, is_cdc_enabled FROM sys.databases WHERE name='SuperStoreTraining';
EXEC sys.sp_cdc_enable_table @source_schema=N'dbo', @source_name=N'Employees', @role_name=NULL;
GO
INSERT dbo.Employees VALUES (3,'Charlie',55000);
UPDATE dbo.Employees SET Salary=65000 WHERE EmpID=2;
DELETE dbo.Employees WHERE EmpID=1;
WAITFOR DELAY '00:00:10';
-- 1 delete, 2 insert, 3 before update, 4 after update
SELECT __$operation, EmpID, EmpName, Salary FROM cdc.dbo_Employees_CT ORDER BY __$start_lsn, __$operation;
GO
-- Cleanup, run after the demo
-- EXEC sys.sp_cdc_disable_table @source_schema=N'dbo', @source_name=N'Employees', @capture_instance=N'dbo_Employees';
-- EXEC sys.sp_cdc_disable_db;

/* ===== 12. Full text search (Full Text Search feature must be installed) ===== */
CREATE FULLTEXT CATALOG ftSuperStore AS DEFAULT;
CREATE FULLTEXT INDEX ON dbo.Orders(ProductName) KEY INDEX PK_Orders;
GO
WAITFOR DELAY '00:00:10';
SELECT TOP 10 OrderID, ProductName FROM dbo.Orders WHERE CONTAINS(ProductName,'chair');
SELECT TOP 10 OrderID, ProductName FROM dbo.Orders WHERE FREETEXT(ProductName,'wireless phones');
GO

/* ===== 13. Geometry and Geography ===== */
DECLARE @a GEOMETRY=GEOMETRY::Point(0,0,0), @b GEOMETRY=GEOMETRY::Point(3,4,0);
SELECT @a.STDistance(@b) AS FlatDistance;  -- 5
DECLARE @seattle GEOGRAPHY=GEOGRAPHY::Point(47.6062,-122.3321,4326),
        @la GEOGRAPHY=GEOGRAPHY::Point(34.0522,-118.2437,4326);
SELECT @seattle.STDistance(@la)/1000 AS DistanceKm;
GO

/* ===== 14. XML ===== */
SELECT TOP 5 OrderID, Region, Sales FROM dbo.Orders FOR XML AUTO, ELEMENTS, ROOT('Sales');
SELECT TOP 5 OrderID, Region, Sales FROM dbo.Orders FOR XML RAW, ELEMENTS, ROOT('Sales');
DECLARE @note XML='<note><to>me</to></note>';
SELECT @note.query('/note/to') AS WithTags, @note.value('(/note/to)[1]','varchar(10)') AS ValueOnly;
DECLARE @x XML=(SELECT TOP 5 RowID AS id, Sales AS total FROM dbo.Orders AS territory
                FOR XML AUTO, ELEMENTS, ROOT('sales')), @h INT;
EXEC sp_xml_preparedocument @h OUTPUT, @x;
SELECT * FROM OPENXML(@h,'/sales/territory',2) WITH (id INT, total MONEY);
EXEC sp_xml_removedocument @h;
GO

/* ===== 15. Scripting and filtered index ===== */
CREATE NONCLUSTERED INDEX IX_Orders_Pending ON dbo.Orders(Status)
  INCLUDE (OrderID, CustomerName) WHERE Status='Pending';
SELECT OrderID, CustomerName FROM dbo.Orders WHERE Status='Pending';
GO

/* ===== 16. Drop and recreate a staging table ===== */
DROP TABLE IF EXISTS stg.People;
CREATE TABLE stg.People (Person VARCHAR(30) NULL, Region VARCHAR(30) NULL, UpdatedDate DATETIME NULL);
INSERT stg.People SELECT Person,Region,GETDATE() FROM dbo.People;
SELECT * FROM stg.People;
GO

/* ===== EXERCISES (try first, then check) =====
1. Total sales and profit for each region, with the person in charge.
2. Find all pending orders from the West region.
3. Which year partition holds the most rows?
4. Export only Technology orders to XML.
ANSWERS */
SELECT p.Person, o.Region, SUM(o.Sales) Sales, SUM(o.Profit) Profit
FROM dbo.Orders o JOIN dbo.People p ON p.Region=o.Region GROUP BY p.Person,o.Region;
SELECT * FROM dbo.Orders WHERE Status='Pending' AND Region='West';
SELECT TOP 1 $PARTITION.pfYear(OrderDate) AS PartitionNumber, COUNT(*) AS RowsInIt
FROM dbo.OrdersPartitioned GROUP BY $PARTITION.pfYear(OrderDate) ORDER BY RowsInIt DESC;
SELECT * FROM dbo.Orders WHERE Category='Technology' FOR XML AUTO, ELEMENTS, ROOT('Sales');
