/* SQL Server 2016 SP1 or later. Run Part 1 once, then run Part 2 block by block in SSMS. */
IF DB_ID(N'ViewsClassDB') IS NULL CREATE DATABASE ViewsClassDB;
GO
USE ViewsClassDB;
GO
IF SCHEMA_ID(N'HR') IS NULL EXEC(N'CREATE SCHEMA HR AUTHORIZATION dbo');
IF SCHEMA_ID(N'Sales') IS NULL EXEC(N'CREATE SCHEMA Sales AUTHORIZATION dbo');
GO
/* ===== PART 1: SETUP (safe to rerun) ===== */
DROP VIEW IF EXISTS Sales.vw_CustomerOrders, Sales.vw_TotalSales, Sales.vw_IndexedSales,
    HR.vw_Employees, HR.vw_Employee_Public, HR.vw_HR_Employees, HR.vw_Employees_Secure,
    Sales.vw_BigOrders, HR.vw_DelhiEmployees, HR.vw_DeptCount;
DROP TABLE IF EXISTS dbo.Orders, dbo.Customers, dbo.Employees, dbo.Departments;
GO
CREATE TABLE dbo.Departments (
    DepartmentID INT PRIMARY KEY,
    DepartmentName NVARCHAR(50) NOT NULL);
CREATE TABLE dbo.Employees (
    EmployeeID INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeName NVARCHAR(50) NOT NULL,
    City NVARCHAR(50) NULL,
    DepartmentID INT NULL REFERENCES dbo.Departments(DepartmentID),
    JoinDate DATE NULL,
    Salary DECIMAL(10,2) NULL,
    Email NVARCHAR(100) NULL,
    ManagerID INT NULL);
CREATE TABLE dbo.Customers (
    CustomerID INT PRIMARY KEY,
    CustomerName NVARCHAR(50) NOT NULL UNIQUE);
CREATE TABLE dbo.Orders (
    OrderID INT IDENTITY(101,1) PRIMARY KEY,
    OrderDate DATE NOT NULL,
    CustomerID INT NOT NULL REFERENCES dbo.Customers(CustomerID),
    Amount DECIMAL(10,2) NOT NULL);
GO
INSERT INTO dbo.Departments VALUES (1,N'HR'),(2,N'IT'),(3,N'Sales');
INSERT INTO dbo.Employees (EmployeeName,City,DepartmentID,JoinDate,Salary,Email,ManagerID) VALUES
 (N'Anita',N'Delhi',1,'2020-03-15',85000,N'anita@example.com',NULL),
 (N'Vikram',N'Mumbai',2,'2019-07-01',95000,N'vikram@example.com',NULL),
 (N'Priya',N'Kochi',2,'2022-01-10',60000,N'priya@example.com',2),
 (N'Arun',N'Delhi',3,'2021-11-22',52000,N'arun@example.com',1),
 (N'Meera',N'Chennai',2,'2023-06-05',48000,N'meera@example.com',2),
 (N'Suresh',N'Delhi',1,'2024-02-19',45000,N'suresh@example.com',1);
INSERT INTO dbo.Customers VALUES (1,N'Rajesh'),(2,N'Lakshmi'),(3,N'John'),(4,N'Fathima');
INSERT INTO dbo.Orders (OrderDate,CustomerID,Amount) VALUES
 ('2026-01-05',1,10000),('2026-02-11',1,15000),('2026-03-20',1,25000),
 ('2026-04-02',2,8000),('2026-05-14',3,12500),('2026-06-30',4,30000),('2026-07-08',2,4500);
GO
IF DATABASE_PRINCIPAL_ID(N'AnalystRole') IS NULL CREATE ROLE AnalystRole;
IF USER_ID(N'analyst_user') IS NULL CREATE USER analyst_user WITHOUT LOGIN;
IF USER_ID(N'manager_user') IS NULL CREATE USER manager_user WITHOUT LOGIN;
IF USER_ID(N'admin_user') IS NULL CREATE USER admin_user WITHOUT LOGIN;
ALTER ROLE AnalystRole ADD MEMBER analyst_user;
GO
/* ===== PART 2: DEMOS ===== */
-- 1. Basic view
CREATE VIEW Sales.vw_CustomerOrders AS
SELECT o.OrderID, o.OrderDate, c.CustomerName, o.Amount
FROM dbo.Orders o JOIN dbo.Customers c ON o.CustomerID = c.CustomerID;
GO
SELECT * FROM Sales.vw_CustomerOrders;
SELECT * FROM Sales.vw_CustomerOrders ORDER BY OrderDate DESC;
-- Error demo (remove the dashes and run alone):
-- CREATE VIEW dbo.vw_Test AS SELECT * FROM dbo.Orders ORDER BY OrderDate;
GO
-- 2. Updatable view
CREATE VIEW HR.vw_Employees AS
SELECT EmployeeID, EmployeeName, City FROM dbo.Employees;
GO
INSERT INTO HR.vw_Employees (EmployeeName, City) VALUES (N'Ramesh', N'Delhi');
UPDATE HR.vw_Employees SET City = N'Mumbai' WHERE EmployeeID = 1;
SELECT * FROM dbo.Employees;
GO
-- 3. Non updatable view
CREATE VIEW Sales.vw_TotalSales AS
SELECT c.CustomerName, SUM(o.Amount) AS TotalSales
FROM dbo.Orders o JOIN dbo.Customers c ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerName;
GO
SELECT * FROM Sales.vw_TotalSales;
-- Error demo:
-- UPDATE Sales.vw_TotalSales SET TotalSales = 60000 WHERE CustomerName = N'Rajesh';
GO
-- 4. INSTEAD OF trigger
CREATE TRIGGER Sales.trg_InsertCustomerOrder
ON Sales.vw_CustomerOrders INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE NOT EXISTS
               (SELECT 1 FROM dbo.Customers c WHERE c.CustomerName = i.CustomerName))
        THROW 50001, 'Unknown customer name.', 1;
    INSERT INTO dbo.Orders (OrderDate, CustomerID, Amount)
    SELECT i.OrderDate, c.CustomerID, i.Amount
    FROM inserted i JOIN dbo.Customers c ON c.CustomerName = i.CustomerName;
END;
GO
INSERT INTO Sales.vw_CustomerOrders (OrderDate, CustomerName, Amount)
VALUES ('2026-08-01', N'John', 7000);
SELECT * FROM Sales.vw_CustomerOrders;
GO
-- 5. Column security
CREATE VIEW HR.vw_Employee_Public AS
SELECT EmployeeID, EmployeeName, City FROM dbo.Employees;
GO
GRANT SELECT ON HR.vw_Employee_Public TO AnalystRole;
DENY SELECT ON dbo.Employees TO AnalystRole;
GO
EXECUTE AS USER = 'analyst_user';
SELECT * FROM HR.vw_Employee_Public;   -- works
-- SELECT * FROM dbo.Employees;        -- permission denied
REVERT;
GO
-- 6. HR view
CREATE VIEW HR.vw_HR_Employees AS
SELECT e.EmployeeID, e.EmployeeName, d.DepartmentName, e.JoinDate
FROM dbo.Employees e JOIN dbo.Departments d ON e.DepartmentID = d.DepartmentID;
GO
SELECT * FROM HR.vw_HR_Employees;   -- Ramesh is missing: he has no department yet
GO
-- 7. Row and column security
CREATE VIEW HR.vw_Employees_Secure AS
SELECT EmployeeID, EmployeeName,
    CASE WHEN USER_NAME() = N'admin_user' THEN CAST(Salary AS VARCHAR(20))
         ELSE 'Confidential' END AS Salary
FROM dbo.Employees
WHERE ManagerID = CAST(SESSION_CONTEXT(N'CurrentUserID') AS INT)
   OR USER_NAME() = N'admin_user';
GO
GRANT SELECT ON HR.vw_Employees_Secure TO manager_user, admin_user;
GO
EXEC sp_set_session_context @key = N'CurrentUserID', @value = 2;  -- Vikram
EXECUTE AS USER = 'manager_user';
SELECT * FROM HR.vw_Employees_Secure;
REVERT;
EXECUTE AS USER = 'admin_user';
SELECT * FROM HR.vw_Employees_Secure;
REVERT;
GO
-- 8. Indexed view
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO
CREATE VIEW Sales.vw_IndexedSales WITH SCHEMABINDING AS
SELECT CustomerID, SUM(Amount) AS TotalSales, COUNT_BIG(*) AS OrderCount
FROM dbo.Orders GROUP BY CustomerID;
GO
CREATE UNIQUE CLUSTERED INDEX IX_IndexedSales ON Sales.vw_IndexedSales (CustomerID);
SELECT * FROM Sales.vw_IndexedSales WITH (NOEXPAND);
GO
/* ===== PART 3: EXERCISE ANSWERS ===== */
CREATE VIEW Sales.vw_BigOrders AS
SELECT OrderID, OrderDate, CustomerID, Amount FROM dbo.Orders WHERE Amount > 10000;
GO
CREATE VIEW HR.vw_DelhiEmployees AS
SELECT EmployeeID, EmployeeName, City FROM dbo.Employees WHERE City = N'Delhi'
WITH CHECK OPTION;
GO
-- This fails because the row would leave the view:
-- UPDATE HR.vw_DelhiEmployees SET City = N'Mumbai' WHERE EmployeeName = N'Arun';
GO
CREATE VIEW HR.vw_DeptCount AS
SELECT d.DepartmentName, COUNT(e.EmployeeID) AS EmployeeCount
FROM dbo.Departments d LEFT JOIN dbo.Employees e ON e.DepartmentID = d.DepartmentID
GROUP BY d.DepartmentName;
GO
SELECT * FROM Sales.vw_BigOrders;
SELECT * FROM HR.vw_DeptCount;
SELECT * FROM Sales.vw_TotalSales ORDER BY TotalSales DESC;
