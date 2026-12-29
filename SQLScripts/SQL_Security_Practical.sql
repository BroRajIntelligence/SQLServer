/* SQL Server Security practical. Use a PRACTICE server only (2016 SP1 or later).
   Run one STEP at a time as a sysadmin. Server must use Mixed Mode authentication
   for SQL logins to connect. */

-- STEP 1: Database
USE master;
GO
IF DB_ID(N'SecurityDemo') IS NULL CREATE DATABASE SecurityDemo;
GO

-- STEP 2: Logins (server level)
CREATE LOGIN mylogin WITH PASSWORD = '123', CHECK_POLICY = OFF;  -- weak, demo only
CREATE LOGIN ManagerLogin WITH PASSWORD = 'Str0ng#Manager1';
CREATE LOGIN ArjunLogin   WITH PASSWORD = 'Str0ng#Arjun1';
CREATE LOGIN DivyaLogin   WITH PASSWORD = 'Str0ng#Divya1';
GO

-- STEP 3: Changing the sa login (optional, uncomment on a practice server)
-- ALTER LOGIN sa WITH PASSWORD = 'Str0ng#SaPass1';
-- ALTER LOGIN sa ENABLE;

-- STEP 4: Login information
SELECT name, type_desc, is_disabled, create_date FROM sys.server_principals
WHERE type IN ('S','U','G') ORDER BY name;
SELECT name, is_disabled, is_policy_checked, modify_date FROM sys.sql_logins;
GO

-- STEP 5: Dataset
USE SecurityDemo;
GO
CREATE TABLE dbo.Sales (
    SaleID        int IDENTITY(1,1) PRIMARY KEY,
    SalesRep      sysname       NOT NULL,
    Region        varchar(20)   NOT NULL,
    Product       varchar(30)   NOT NULL,
    Amount        decimal(10,2) NOT NULL,
    CustomerPhone varchar(15)   NOT NULL,
    Profit        decimal(10,2) NOT NULL
);
INSERT INTO dbo.Sales (SalesRep, Region, Product, Amount, CustomerPhone, Profit) VALUES
(N'Arjun','South','Laptop',  55000,'9000000001',8000),
(N'Arjun','South','Monitor', 12000,'9000000002',2000),
(N'Arjun','South','Keyboard', 1500,'9000000003', 300),
(N'Divya','North','Laptop',  62000,'9000000004',9500),
(N'Divya','North','Printer',  9000,'9000000005',1200),
(N'Divya','North','Mouse',     800,'9000000006', 150);
GO

-- STEP 6: Users (database level)
CREATE USER MyUser  FOR LOGIN mylogin;
CREATE USER Manager FOR LOGIN ManagerLogin;
CREATE USER Arjun   FOR LOGIN ArjunLogin;
CREATE USER Divya   FOR LOGIN DivyaLogin;
GO

-- STEP 7: Where user names are stored
SELECT name, type_desc, create_date FROM sys.database_principals
WHERE type IN ('S','U','R') ORDER BY type_desc, name;
SELECT dp.name AS UserName, sp.name AS LoginName
FROM sys.database_principals dp
JOIN sys.server_principals sp ON dp.sid = sp.sid;
GO

-- STEP 8: Permissions (run batch by batch)
GRANT SELECT ON dbo.Sales TO MyUser;
GO
EXECUTE AS USER = 'MyUser';
SELECT * FROM dbo.Sales;          -- works
GO
REVERT;
GO
DENY SELECT ON dbo.Sales TO MyUser;
GO
EXECUTE AS USER = 'MyUser';
SELECT * FROM dbo.Sales;          -- error: permission denied
GO
REVERT;
REVOKE SELECT ON dbo.Sales TO MyUser;   -- removes the GRANT or DENY entry
GO

-- STEP 9: Roles
CREATE ROLE SalesTeam;
ALTER ROLE SalesTeam ADD MEMBER Arjun;
ALTER ROLE SalesTeam ADD MEMBER Divya;
GRANT SELECT, INSERT ON dbo.Sales TO SalesTeam;
GRANT UPDATE ON dbo.Sales (Amount) TO SalesTeam;
GRANT SELECT ON dbo.Sales TO Manager;
GO

-- STEP 10: Row Level Security
CREATE SCHEMA Security;
GO
CREATE FUNCTION Security.fn_SalesFilter (@SalesRep AS sysname)
RETURNS TABLE WITH SCHEMABINDING
AS
RETURN SELECT 1 AS allowed
       WHERE @SalesRep = USER_NAME() OR USER_NAME() = N'Manager';
GO
CREATE SECURITY POLICY Security.SalesPolicy
ADD FILTER PREDICATE Security.fn_SalesFilter(SalesRep) ON dbo.Sales,
ADD BLOCK  PREDICATE Security.fn_SalesFilter(SalesRep) ON dbo.Sales AFTER INSERT,
ADD BLOCK  PREDICATE Security.fn_SalesFilter(SalesRep) ON dbo.Sales AFTER UPDATE
WITH (STATE = ON);
GO

-- STEP 11: Test Row Level Security
EXECUTE AS USER = 'Arjun';
SELECT * FROM dbo.Sales;          -- 3 rows
GO
REVERT;
EXECUTE AS USER = 'Divya';
SELECT * FROM dbo.Sales;          -- 3 rows
GO
REVERT;
EXECUTE AS USER = 'Manager';
SELECT * FROM dbo.Sales;          -- 6 rows
GO
REVERT;
SELECT * FROM dbo.Sales;          -- 0 rows, even for dbo
GO
EXECUTE AS USER = 'Arjun';
INSERT INTO dbo.Sales (SalesRep, Region, Product, Amount, CustomerPhone, Profit)
VALUES (N'Divya','North','Webcam',2500,'9000000007',400);   -- blocked
GO
REVERT;
GO

-- STEP 12: Column level security
REVOKE SELECT ON dbo.Sales FROM SalesTeam;
GRANT SELECT ON dbo.Sales (SaleID, SalesRep, Region, Product, Amount, CustomerPhone) TO SalesTeam;
GO
EXECUTE AS USER = 'Arjun';
SELECT SaleID, Product, Amount FROM dbo.Sales;   -- works
GO
SELECT * FROM dbo.Sales;                         -- error: Profit denied
GO
REVERT;
GO

-- STEP 13: EXERCISE
-- 1. Create login NehaLogin and user Neha, and add Neha to SalesTeam.
-- 2. As Neha, insert two sales of her own.
-- 3. Hide CustomerPhone from Neha only.
-- 4. Predict the row count seen by Neha, Arjun and Manager, then test.

/* ---------- ANSWER ----------
USE master;
CREATE LOGIN NehaLogin WITH PASSWORD = 'Str0ng#Neha1';
GO
USE SecurityDemo;
CREATE USER Neha FOR LOGIN NehaLogin;
ALTER ROLE SalesTeam ADD MEMBER Neha;
GO
EXECUTE AS USER = 'Neha';
INSERT INTO dbo.Sales (SalesRep, Region, Product, Amount, CustomerPhone, Profit) VALUES
(N'Neha','East','Tablet',22000,'9000000008',3000),
(N'Neha','East','Router', 3000,'9000000009', 500);
GO
REVERT;
DENY SELECT ON dbo.Sales (CustomerPhone) TO Neha;
-- Result: Neha 2 rows, Arjun 3 rows, Manager 8 rows
*/

/* ---------- CLEANUP (practice server only) ----------
USE master;
ALTER DATABASE SecurityDemo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE SecurityDemo;
DROP LOGIN mylogin; DROP LOGIN ManagerLogin; DROP LOGIN ArjunLogin; DROP LOGIN DivyaLogin;
-- DROP LOGIN NehaLogin;
*/
