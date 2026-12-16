/* SQL Server practice: CASE and JOINS. Run SETUP once, then one query at a time. */
IF DB_ID('SqlTeaching') IS NULL CREATE DATABASE SqlTeaching;
GO
USE SqlTeaching;
GO
/* SETUP */
DROP TABLE IF EXISTS Orders, Customers, Employees, Departments, Products, Regions;
CREATE TABLE Customers (CustomerID INT PRIMARY KEY, CustomerName VARCHAR(50), City VARCHAR(30), Region VARCHAR(20) NULL);
/* No foreign key on purpose, so that order 108 can show an unmatched row */
CREATE TABLE Orders (OrderID INT PRIMARY KEY, CustomerID INT, OrderDate DATE);
CREATE TABLE Departments (DeptID INT PRIMARY KEY, DeptName VARCHAR(30));
CREATE TABLE Employees (EmployeeID INT PRIMARY KEY, EmployeeName VARCHAR(50), ManagerID INT NULL, DeptID INT NULL);
CREATE TABLE Products (ProductName VARCHAR(30));
CREATE TABLE Regions (RegionName VARCHAR(20));

INSERT INTO Customers VALUES (1,'Anu','Kochi','South'),(2,'Ravi','Delhi','North'),(3,'Meera','Kochi','South'),
(4,'John','Mumbai','West'),(5,'Sara','Delhi',NULL),(6,'Arun','Chennai','South');
INSERT INTO Orders VALUES (101,1,'2026-01-05'),(102,1,'2026-02-10'),(103,2,'2026-02-15'),(104,3,'2026-03-01'),
(105,4,'2026-03-12'),(106,4,'2026-04-02'),(107,4,'2026-05-20'),(108,99,'2026-06-01');
INSERT INTO Departments VALUES (1,'Sales'),(2,'IT'),(3,'HR'),(4,'Legal');
INSERT INTO Employees VALUES (1,'David',NULL,1),(2,'John',1,1),(3,'Mary',1,2),(4,'Priya',3,2),(5,'Kiran',3,NULL);
INSERT INTO Products VALUES ('Laptop'),('Phone'),('Tablet');
INSERT INTO Regions VALUES ('North'),('South'),('East'),('West');
GO

-- Query 0: view the data
SELECT * FROM Customers; SELECT * FROM Orders; SELECT * FROM Employees; SELECT * FROM Departments;

-- Query 1: CASE in SELECT
SELECT CustomerID, CustomerName,
       CASE WHEN CustomerID > 2 THEN 'High' ELSE 'Low' END AS NewID
FROM Customers;

-- Query 2: CASE with BETWEEN
SELECT CustomerID, CASE WHEN CustomerID BETWEEN 1 AND 2 THEN 'First Two' ELSE 'Others' END AS IdGroup
FROM Customers;

-- Query 3: CASE in ORDER BY (NULL region goes last)
SELECT CustomerID, CustomerName, Region FROM Customers
ORDER BY CASE WHEN Region IS NULL THEN 1 ELSE 0 END, Region, CustomerID;

-- Query 4: CASE in UPDATE (rolled back, so data stays unchanged)
BEGIN TRANSACTION;
UPDATE Customers SET Region = CASE WHEN City = 'Delhi' THEN 'North' ELSE Region END;
SELECT * FROM Customers;
ROLLBACK;

-- Query 5: CASE in GROUP BY
SELECT CASE WHEN Region = 'South' THEN 'South' ELSE 'Other' END AS Area, COUNT(*) AS Total
FROM Customers
GROUP BY CASE WHEN Region = 'South' THEN 'South' ELSE 'Other' END;

-- Query 6: CASE in HAVING
SELECT City, COUNT(*) AS Total FROM Customers GROUP BY City
HAVING SUM(CASE WHEN Region = 'South' THEN 1 ELSE 0 END) >= 2;

-- Query 7: INNER JOIN (7 rows)
SELECT o.OrderID, c.CustomerName, o.OrderDate
FROM Orders o INNER JOIN Customers c ON o.CustomerID = c.CustomerID;

-- Query 8: LEFT JOIN (9 rows)
SELECT c.CustomerName, o.OrderID
FROM Customers c LEFT JOIN Orders o ON c.CustomerID = o.CustomerID;

-- Query 9: customers without orders (Sara, Arun)
SELECT c.CustomerName
FROM Customers c LEFT JOIN Orders o ON c.CustomerID = o.CustomerID
WHERE o.OrderID IS NULL;

-- Query 10: RIGHT JOIN (8 rows)
SELECT o.OrderID, c.CustomerName
FROM Customers c RIGHT JOIN Orders o ON c.CustomerID = o.CustomerID;

-- Query 11: FULL OUTER JOIN (10 rows)
SELECT c.CustomerName, o.OrderID
FROM Customers c FULL OUTER JOIN Orders o ON c.CustomerID = o.CustomerID;

-- Query 12: SELF JOIN, employee and manager
SELECT e.EmployeeName AS Employee, m.EmployeeName AS Manager
FROM Employees e LEFT JOIN Employees m ON e.ManagerID = m.EmployeeID;

-- Query 13: SELF JOIN, same city and different customer
SELECT a.CustomerName AS Customer1, b.CustomerName AS Customer2, a.City
FROM Customers a INNER JOIN Customers b
  ON a.City = b.City AND a.CustomerID < b.CustomerID;

-- Query 14: CROSS JOIN (3 x 4 = 12 rows)
SELECT p.ProductName, r.RegionName FROM Products p CROSS JOIN Regions r;

-- Query 15: join on a true condition (6 x 4 = 24 rows). SQL Server does not accept ON TRUE.
SELECT * FROM Customers c JOIN Regions r ON 1 = 1;

-- Query 16: customers with more than one order (Anu 2, John 3)
SELECT c.CustomerName, COUNT(o.OrderID) AS OrderCount
FROM Customers c JOIN Orders o ON c.CustomerID = o.CustomerID
GROUP BY c.CustomerID, c.CustomerName
HAVING COUNT(o.OrderID) > 1;

/* EXERCISE ANSWERS (show only after students try) */
-- E1
SELECT CustomerName, CASE WHEN Region = 'South' THEN 'Home' WHEN Region IS NULL THEN 'Unknown' ELSE 'Away' END AS Zone
FROM Customers;
-- E2
SELECT e.EmployeeName FROM Employees e LEFT JOIN Departments d ON e.DeptID = d.DeptID WHERE d.DeptID IS NULL;
-- E3
SELECT d.DeptName FROM Departments d LEFT JOIN Employees e ON e.DeptID = d.DeptID WHERE e.EmployeeID IS NULL;
-- E4
SELECT c.CustomerName, COUNT(o.OrderID) AS OrderCount
FROM Customers c LEFT JOIN Orders o ON c.CustomerID = o.CustomerID
GROUP BY c.CustomerID, c.CustomerName;
