/* ============================================================
   01_Setup_Dataset.sql
   sales tables, reporting table
   and employee tables. Run this file once before the session.
   Safe to re run: it drops and rebuilds SQLTeachingDB.
   ============================================================ */
USE master;
GO
IF DB_ID('SQLTeachingDB') IS NOT NULL
BEGIN
    ALTER DATABASE SQLTeachingDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SQLTeachingDB;
END
GO
CREATE DATABASE SQLTeachingDB;
GO
USE SQLTeachingDB;
GO
CREATE SCHEMA report;
GO

/* ---------- Core sales tables ---------- */
CREATE TABLE dbo.Regions
(
    RegionID     INT PRIMARY KEY,
    RegionName   VARCHAR(50),
    ManagerEmail VARCHAR(100)
);

CREATE TABLE dbo.Customers
(
    CustomerID   INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    Email        VARCHAR(100),
    City         VARCHAR(50),
    RegionID     INT NULL REFERENCES dbo.Regions(RegionID)
);

CREATE TABLE dbo.Salespersons
(
    SalespersonID   INT PRIMARY KEY,
    SalespersonName VARCHAR(100),
    Email           VARCHAR(100)
);

CREATE TABLE dbo.Products
(
    ProductID   INT PRIMARY KEY,
    ProductName VARCHAR(100),
    Category    VARCHAR(50),
    UnitPrice   DECIMAL(10,2)
);

CREATE TABLE dbo.Orders
(
    OrderID       INT PRIMARY KEY,
    OrderDate     DATE,
    CustomerID    INT REFERENCES dbo.Customers(CustomerID),
    SalespersonID INT REFERENCES dbo.Salespersons(SalespersonID)
);

CREATE TABLE dbo.OrderDetails
(
    OrderDetailID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID       INT NOT NULL REFERENCES dbo.Orders(OrderID) ON DELETE CASCADE,
    ProductID     INT NOT NULL REFERENCES dbo.Products(ProductID),
    Quantity      INT NOT NULL
);

/* ---------- Reporting (denormalized) table with identity ---------- */
CREATE TABLE report.Sales_Denormalized
(
    SalesRowID      INT IDENTITY(1,1) PRIMARY KEY,
    OrderID         INT,
    OrderDate       DATE,
    CustomerName    VARCHAR(100),
    City            VARCHAR(100),
    RegionName      VARCHAR(50),
    ManagerEmail    VARCHAR(100),
    SalespersonName VARCHAR(100),
    SalespersonEmail VARCHAR(100),
    ProductName     VARCHAR(100),
    Category        VARCHAR(50),
    UnitPrice       DECIMAL(10,2),
    Quantity        INT
);

/* ---------- Employee tables (MERGE and transaction demos) ---------- */
CREATE TABLE dbo.Employee_Master
(
    EmployeeID   INT PRIMARY KEY,
    EmployeeName VARCHAR(100),
    Department   VARCHAR(50),
    Designation  VARCHAR(50),
    Salary       DECIMAL(10,2),
    City         VARCHAR(50),
    IsActive     BIT,
    LastModified DATETIME
);

CREATE TABLE dbo.Employee_Staging
(
    EmployeeID   INT PRIMARY KEY,
    EmployeeName VARCHAR(100),
    Department   VARCHAR(50),
    Designation  VARCHAR(50),
    Salary       DECIMAL(10,2),
    City         VARCHAR(50),
    IsActive     BIT
);
GO

/* ---------- Sample data ---------- */
INSERT INTO dbo.Regions (RegionID, RegionName, ManagerEmail) VALUES
(1, 'South', 'south.manager@company.com'),
(2, 'North', 'north.manager@company.com'),
(3, 'East',  'east.manager@company.com'),
(4, 'West',  'west.manager@company.com');

INSERT INTO dbo.Customers (CustomerName, Email, City, RegionID) VALUES
('Anita Sharma',  'anita@mail.com',   'Chennai',   1),
('Suresh Nair',   'suresh@mail.com',  'Kochi',     1),
('Meena Iyer',    'meena@mail.com',   'Mumbai',    4),
('Arjun Das',     'arjun@mail.com',   'Kolkata',   3),
('Priya Singh',   'priya@mail.com',   'Delhi',     2),
('Karthik Rao',   'karthik@mail.com', 'Bangalore', 1),
('Neha Gupta',    'neha@mail.com',    'Mumbai',    4),
('Divya Menon',   'divya@mail.com',   'Bangalore', 1);

INSERT INTO dbo.Salespersons (SalespersonID, SalespersonName, Email) VALUES
(1, 'Rahul Verma',  'rahul@company.com'),
(2, 'Sneha Pillai', 'sneha@company.com'),
(3, 'Vikram Joshi', 'vikram@company.com');

INSERT INTO dbo.Products (ProductID, ProductName, Category, UnitPrice) VALUES
(101, 'Laptop',         'Electronics', 55000.00),
(102, 'Wireless Mouse', 'Electronics',   800.00),
(103, 'Keyboard',       'Electronics',  1500.00),
(104, 'Office Chair',   'Furniture',    7500.00),
(105, 'Study Desk',     'Furniture',   12000.00),
(106, 'Notebook',       'Stationery',    120.00),
(107, 'Gel Pen',        'Stationery',     25.00);

INSERT INTO dbo.Orders (OrderID, OrderDate, CustomerID, SalespersonID) VALUES
(1001, '2022-11-15', 1, 1),
(1002, '2022-12-20', 3, 2),
(1003, '2023-02-10', 2, 1),
(1004, '2023-03-05', 4, 3),
(1005, '2023-04-18', 5, 2),
(1006, '2023-06-22', 6, 1),
(1007, '2023-08-09', 7, 3),
(1008, '2023-09-30', 8, 2),
(1009, '2024-01-12', 3, 1),
(1010, '2024-02-25', 1, 3);

INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity) VALUES
(1001, 101, 1), (1001, 102, 2),
(1002, 104, 2),
(1003, 103, 3), (1003, 106, 10),
(1004, 105, 1),
(1005, 101, 1), (1005, 104, 1),
(1006, 102, 5), (1006, 107, 20),
(1007, 105, 2),
(1008, 106, 25),
(1009, 103, 2), (1009, 105, 1),
(1010, 104, 1), (1010, 101, 1);

INSERT INTO report.Sales_Denormalized
(OrderID, OrderDate, CustomerName, City, RegionName, ManagerEmail,
 SalespersonName, SalespersonEmail, ProductName, Category, UnitPrice, Quantity)
SELECT o.OrderID, o.OrderDate, c.CustomerName, c.City, r.RegionName, r.ManagerEmail,
       s.SalespersonName, s.Email, p.ProductName, p.Category, p.UnitPrice, od.Quantity
FROM dbo.Orders o
JOIN dbo.Customers c     ON o.CustomerID    = c.CustomerID
JOIN dbo.Regions r       ON c.RegionID      = r.RegionID
JOIN dbo.Salespersons s  ON o.SalespersonID = s.SalespersonID
JOIN dbo.OrderDetails od ON o.OrderID       = od.OrderID
JOIN dbo.Products p      ON od.ProductID    = p.ProductID;

INSERT INTO dbo.Employee_Master
(EmployeeID, EmployeeName, Department, Designation, Salary, City, IsActive, LastModified) VALUES
(101, 'Arun Kumar',   'Finance', 'Accountant', 45000, 'Chennai',   1, GETDATE()),
(102, 'Bala Murugan', 'Finance', 'Analyst',    52000, 'Bangalore', 1, GETDATE()),
(103, 'Chitra Devi',  'Finance', 'Manager',    78000, 'Chennai',   1, GETDATE()),
(104, 'Deepak Raj',   'IT',      'Developer',  65000, 'Hyderabad', 1, GETDATE()),
(105, 'Esha Nair',    'IT',      'Tester',     48000, 'Kochi',     1, GETDATE()),
(106, 'Farhan Ali',   'HR',      'Executive',  40000, 'Mumbai',    1, GETDATE()),
(107, 'Gita Rao',     'HR',      'Manager',    70000, 'Pune',      1, GETDATE()),
(108, 'Harish Babu',  'IT',      'Architect',  95000, 'Bangalore', 1, GETDATE());

/* Staging: 102 salary changed, 103 city changed, 108 missing, 109 is new */
INSERT INTO dbo.Employee_Staging
(EmployeeID, EmployeeName, Department, Designation, Salary, City, IsActive) VALUES
(101, 'Arun Kumar',   'Finance', 'Accountant', 45000, 'Chennai',   1),
(102, 'Bala Murugan', 'Finance', 'Analyst',    56000, 'Bangalore', 1),
(103, 'Chitra Devi',  'Finance', 'Manager',    78000, 'Hyderabad', 1),
(104, 'Deepak Raj',   'IT',      'Developer',  65000, 'Hyderabad', 1),
(105, 'Esha Nair',    'IT',      'Tester',     48000, 'Kochi',     1),
(106, 'Farhan Ali',   'HR',      'Executive',  40000, 'Mumbai',    1),
(107, 'Gita Rao',     'HR',      'Manager',    70000, 'Pune',      1),
(109, 'Ishaan Verma', 'IT',      'Developer',  60000, 'Chennai',   1);
GO

/* ---------- Verification ---------- */
SELECT 'Regions' AS TableName, COUNT(*) AS TotalRows FROM dbo.Regions
UNION ALL SELECT 'Customers',       COUNT(*) FROM dbo.Customers
UNION ALL SELECT 'Salespersons',    COUNT(*) FROM dbo.Salespersons
UNION ALL SELECT 'Products',        COUNT(*) FROM dbo.Products
UNION ALL SELECT 'Orders',          COUNT(*) FROM dbo.Orders
UNION ALL SELECT 'OrderDetails',    COUNT(*) FROM dbo.OrderDetails
UNION ALL SELECT 'Sales_Denormalized', COUNT(*) FROM report.Sales_Denormalized
UNION ALL SELECT 'Employee_Master', COUNT(*) FROM dbo.Employee_Master
UNION ALL SELECT 'Employee_Staging',COUNT(*) FROM dbo.Employee_Staging;
-- Expected: 4, 8, 3, 7, 10, 16, 16, 8, 8
