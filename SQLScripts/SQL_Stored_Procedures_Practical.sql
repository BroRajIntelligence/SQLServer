/* SQL Server Stored Procedures practical. Needs SQL Server 2016 SP1 or later.
   Run setup first, then run each demo block one at a time. */
IF DB_ID('SPTraining') IS NULL CREATE DATABASE SPTraining;
GO
USE SPTraining;
GO
IF SCHEMA_ID('hr') IS NULL EXEC('CREATE SCHEMA hr');
GO
DROP TABLE IF EXISTS dbo.Customers, dbo.DWCustomers, dbo.Products, dbo.Users, dbo.salestable;
CREATE TABLE dbo.Customers (CustomerID INT PRIMARY KEY, CustomerName VARCHAR(100), City VARCHAR(50), Status VARCHAR(20));
CREATE TABLE dbo.DWCustomers (CustomerID INT PRIMARY KEY, CustomerName VARCHAR(100), City VARCHAR(50));
CREATE TABLE dbo.Products (ProductID INT PRIMARY KEY, ProductName VARCHAR(100), Price DECIMAL(10,2));
CREATE TABLE dbo.Users (UserID INT PRIMARY KEY, Username VARCHAR(50), Name VARCHAR(100));
CREATE TABLE dbo.salestable (SaleID INT IDENTITY PRIMARY KEY, countrycode CHAR(2), region VARCHAR(30), sales DECIMAL(12,2));

INSERT dbo.Customers VALUES (1,'Rajesh','Bengaluru','Active'),(2,'Priya','Chennai','Active'),
 (3,'John','Mumbai','Inactive'),(4,'Meena','Bengaluru','Active'),(10,'Rajesh','Hyderabad','Inactive'),
 (22,'Arjun','Pune','Active');
INSERT dbo.Products VALUES (1,'50%',10),(2,'50% Off Combo',499),(3,'500 ml Bottle',99),(4,'Notebook',60);
INSERT dbo.Users VALUES (1,'A_B','Rajesh'),(2,'AXB','Priya'),(3,'TEAM_A_B','John');
INSERT dbo.salestable (countrycode, region, sales) VALUES
 ('IN','South',125000),('IN','North',98000),('US','East',210000),('US','West',175000),('GB','London',88000);
GO
/* 1. First procedures and calling */
CREATE OR ALTER PROCEDURE hr.sp @name NVARCHAR(100) AS
BEGIN SET NOCOUNT ON; SELECT * FROM dbo.Customers WHERE CustomerName = @name; END;
GO
CREATE OR ALTER PROCEDURE dbo.spname @p1 NVARCHAR(50), @p2 NVARCHAR(50) AS
BEGIN SELECT @p1 AS FirstValue, @p2 AS SecondValue; END;
GO
CREATE OR ALTER PROCEDURE dbo.Refresh_DWCustomers AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    DELETE FROM dbo.DWCustomers;
    INSERT dbo.DWCustomers SELECT CustomerID, CustomerName, City FROM dbo.Customers;
    COMMIT;
    RETURN 0;
END;
GO
EXECUTE hr.sp N'Rajesh';
EXECUTE dbo.spname N'1para', N'2para';
DECLARE @RC INT;
EXECUTE @RC = dbo.Refresh_DWCustomers;
SELECT @RC AS ReturnCode;
GO
/* 2. Input, positional, named and default parameters */
CREATE OR ALTER PROCEDURE dbo.GetCustomerDetails @id INT, @name VARCHAR(100) AS
BEGIN SELECT * FROM dbo.Customers WHERE CustomerID = @id AND CustomerName = @name; END;
GO
EXEC dbo.GetCustomerDetails 10, 'Rajesh';
EXEC dbo.GetCustomerDetails @name = 'Rajesh', @id = 10;
GO
CREATE OR ALTER PROCEDURE dbo.GreetUser @para1 VARCHAR(20) = 'rajesh' AS
BEGIN PRINT 'Hello ' + @para1; END;
GO
EXEC dbo.GreetUser;
EXEC dbo.GreetUser @para1 = 'John';
GO
/* 3. Output parameter and return value */
CREATE OR ALTER PROCEDURE dbo.GetCustomerName @id INT, @out VARCHAR(100) OUTPUT AS
BEGIN SELECT @out = CustomerName FROM dbo.Customers WHERE CustomerID = @id; END;
GO
DECLARE @result VARCHAR(100);
EXEC dbo.GetCustomerName @id = 2, @out = @result OUTPUT;
SELECT @result AS CustomerName;
GO
CREATE OR ALTER PROC dbo.ReturnDemo AS RETURN 12;
GO
DECLARE @out INT;
EXEC @out = dbo.ReturnDemo;
SELECT @out AS ReturnValue;   -- 12
GO
/* 4. Types and metadata */
CREATE PROCEDURE #LocalProc AS SELECT 'Visible to this session' AS Info;
GO
CREATE PROCEDURE ##GlobalProc AS SELECT 'Visible to all sessions' AS Info;
GO
EXEC #LocalProc; EXEC ##GlobalProc;
EXEC sp_help 'dbo.Customers';
SELECT name, type_desc FROM sys.objects WHERE type = 'P';
SELECT OBJECT_NAME(object_id) AS ObjectName, definition
FROM sys.sql_modules WHERE object_id = OBJECT_ID('dbo.GreetUser');
GO
/* 5. CREATE, ALTER and version comments */
/* Procedure : GetCustomer   Version : 1.0   Author : Rajesh */
CREATE OR ALTER PROCEDURE dbo.GetCustomer AS SELECT * FROM dbo.Customers;
GO
/* Procedure : GetCustomer   Version : 2.0   Date : 26-Dec-2026
   Author : Rajesh   Change : Show active customers only */
ALTER PROCEDURE dbo.GetCustomer AS
SELECT CustomerID, CustomerName FROM dbo.Customers WHERE Status = 'Active';
GO
EXEC dbo.GetCustomer;
GO
/* 6. Recursion, recompile, NOCOUNT */
CREATE OR ALTER PROCEDURE dbo.CountDown @Number INT AS
BEGIN
    PRINT @Number;
    IF @Number > 1
    BEGIN
        DECLARE @next INT = @Number - 1;
        EXEC dbo.CountDown @Number = @next;
    END
END;
GO
EXEC dbo.CountDown @Number = 5;
-- EXEC dbo.CountDown @Number = 33;  -- fails with error 217
GO
EXEC dbo.GetCustomerDetails @id = 22, @name = 'Arjun' WITH RECOMPILE;
GO
CREATE OR ALTER PROCEDURE dbo.UpdateCustomer @id INT AS
BEGIN SET NOCOUNT ON; UPDATE dbo.Customers SET Status = 'Active' WHERE CustomerID = @id; END;
GO
EXEC dbo.UpdateCustomer @id = 10;
GO
/* 7. Dynamic SQL */
DECLARE @x VARCHAR(100) = 'SELECT * FROM dbo.Customers';
EXEC(@x);
DECLARE @sqlstring VARCHAR(2000) = 'SELECT countrycode, region, ';
SET @sqlstring = @sqlstring + 'sales FROM dbo.salestable';
EXEC(@sqlstring);
GO
/* 8. SQL injection: unsafe and safe */
DECLARE @userInput NVARCHAR(100) = N''' OR 1=1 --';
DECLARE @bad NVARCHAR(500) = N'SELECT * FROM dbo.Users WHERE Name = ''' + @userInput + N'''';
EXEC(@bad);   -- returns every row
EXEC sp_executesql N'SELECT * FROM dbo.Users WHERE Name = @n',
     N'@n NVARCHAR(100)', @n = @userInput;   -- returns no row
GO
/* 9. ESCAPE in LIKE */
SELECT * FROM dbo.Products WHERE ProductName LIKE '50#%' ESCAPE '#';   -- exactly 50%
SELECT * FROM dbo.Products WHERE ProductName LIKE '50#%%' ESCAPE '#';  -- starts with 50%
SELECT * FROM dbo.Users WHERE Username LIKE 'A#_B' ESCAPE '#';         -- exactly A_B
SELECT * FROM dbo.Users WHERE Username LIKE '%A#_B%' ESCAPE '#';       -- contains A_B
GO
/* 10. Variables */
DECLARE @n AS INT = 1;
PRINT @n;
DECLARE @id INT, @cname VARCHAR(100);
SET @id = 2;
SELECT @cname = CustomerName, @id = CustomerID FROM dbo.Customers WHERE CustomerID = @id;
PRINT @cname;
GO
/* EXERCISES
   1. List customers of a city. Default city is Bengaluru.
   2. Return total sales of a country through an OUTPUT parameter.
   3. Return 0 if a customer exists, otherwise 1.
   4. Search users by name safely with sp_executesql.          */

/* ANSWERS */
CREATE OR ALTER PROCEDURE dbo.Ex1 @City VARCHAR(50) = 'Bengaluru' AS
SELECT * FROM dbo.Customers WHERE City = @City;
GO
CREATE OR ALTER PROCEDURE dbo.Ex2 @Code CHAR(2), @Total DECIMAL(12,2) OUTPUT AS
SELECT @Total = SUM(sales) FROM dbo.salestable WHERE countrycode = @Code;
GO
CREATE OR ALTER PROCEDURE dbo.Ex3 @id INT AS
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerID = @id) RETURN 0;
    RETURN 1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Ex4 @Name NVARCHAR(100) AS
EXEC sp_executesql N'SELECT * FROM dbo.Users WHERE Name = @n', N'@n NVARCHAR(100)', @n = @Name;
GO
EXEC dbo.Ex1;
DECLARE @t DECIMAL(12,2); EXEC dbo.Ex2 'IN', @t OUTPUT; SELECT @t AS TotalSales;  -- 223000
DECLARE @r INT; EXEC @r = dbo.Ex3 99; SELECT @r AS Result;                        -- 1
EXEC dbo.Ex4 N'Priya';
