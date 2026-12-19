/* SQL Server Window Functions - setup and demo queries */
IF DB_ID('WindowDemo') IS NULL CREATE DATABASE WindowDemo;
GO
USE WindowDemo;
GO
DROP TABLE IF EXISTS Orders; DROP TABLE IF EXISTS StarStaging; DROP TABLE IF EXISTS Star;
GO
CREATE TABLE Star (StarID INT PRIMARY KEY, StarName VARCHAR(30), Gender CHAR(1), Dept VARCHAR(20), Salary INT);
INSERT INTO Star VALUES
(1,'Asha','F','Sales',90000),(2,'Ravi','M','Sales',90000),(3,'Meera','F','Sales',75000),
(4,'Arjun','M','IT',120000),(5,'Divya','F','IT',100000),(6,'Kiran','M','IT',100000),(7,'Nisha','F','IT',80000),
(8,'Suresh','M','HR',60000),(9,'Latha','F','HR',70000),(10,'Vijay','M','HR',60000);

CREATE TABLE Orders (OrderID INT PRIMARY KEY, CustomerID VARCHAR(5), StarID INT REFERENCES Star(StarID), OrderDate DATE, Amount INT);
INSERT INTO Orders VALUES
(1,'C1',1,'2026-01-05',500),(2,'C1',2,'2026-02-10',700),(3,'C2',1,'2026-01-20',300),(4,'C2',3,'2026-03-02',900),
(5,'C2',1,'2026-03-15',400),(6,'C3',2,'2026-02-25',1200),(7,'C3',3,'2026-03-20',800),(8,'C4',1,'2026-03-28',600);

CREATE TABLE StarStaging (StarID INT, StarName VARCHAR(30), Salary INT);   -- no key, duplicates allowed
INSERT INTO StarStaging VALUES (1,'Asha',90000),(1,'Asha',90000),(2,'Ravi',90000),(3,'Meera',75000),(3,'Meera',75000),(3,'Meera',75000);
GO

-- 1 Window function versus GROUP BY
SELECT CustomerID, SUM(Amount) AS Total FROM Orders GROUP BY CustomerID;            -- rows collapse
SELECT OrderID, CustomerID, Amount, ROW_NUMBER() OVER (ORDER BY OrderDate) AS RowNum FROM Orders;  -- rows stay

-- 2 OVER clause
SELECT StarName, Salary, MAX(Salary) OVER () AS TopSalary FROM Star;

-- 3 ROW_NUMBER with tie breaker
SELECT StarName, Salary, ROW_NUMBER() OVER (ORDER BY Salary DESC, StarName) AS RN FROM Star;

-- 4 Alias trap: this fails
-- SELECT StarName, ROW_NUMBER() OVER (ORDER BY Salary DESC) AS rw FROM Star WHERE rw = 1;
SELECT * FROM (SELECT StarName, Salary, ROW_NUMBER() OVER (ORDER BY Salary DESC, StarName) AS rw FROM Star) E WHERE rw = 1;

-- 5 Duplicates: preview then delete
WITH cte AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY StarID ORDER BY StarID) AS rn FROM StarStaging)
SELECT * FROM cte;
WITH cte AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY StarID ORDER BY StarID) AS rn FROM StarStaging)
DELETE FROM cte WHERE rn > 1;
SELECT * FROM StarStaging;

-- 6 Latest order per customer
SELECT * FROM (SELECT OrderID, CustomerID, OrderDate,
  ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY OrderDate DESC) AS RN FROM Orders) t WHERE RN = 1;

-- 7 RANK and DENSE_RANK
SELECT StarName, Salary,
  RANK() OVER (ORDER BY Salary DESC) AS SalaryRank,
  DENSE_RANK() OVER (ORDER BY Salary DESC) AS DenseRnk
FROM Star;

-- 8 Second highest salary
SELECT * FROM (SELECT StarName, Salary, DENSE_RANK() OVER (ORDER BY Salary DESC) AS dr FROM Star) x WHERE dr = 2;

-- 9 Partition by: top earner per department and rank by gender
SELECT Dept, StarName, Salary, ROW_NUMBER() OVER (PARTITION BY Dept ORDER BY Salary DESC, StarName) AS rw FROM Star;
SELECT Gender, StarName, Salary, DENSE_RANK() OVER (PARTITION BY Gender ORDER BY Salary DESC) AS SalaryRank FROM Star;

-- 10 Top 2 salaries per department
SELECT * FROM (SELECT Dept, StarName, Salary, DENSE_RANK() OVER (PARTITION BY Dept ORDER BY Salary DESC) AS dr FROM Star) x WHERE dr <= 2;

-- 11 Pagination (rows 4 to 6)
SELECT * FROM (SELECT StarName, Salary, ROW_NUMBER() OVER (ORDER BY StarID) AS rn FROM Star) p WHERE rn BETWEEN 4 AND 6;

-- 12 NTILE
SELECT StarName, Salary, NTILE(4) OVER (ORDER BY Salary DESC, StarName) AS SalaryQuartile FROM Star;
SELECT CustomerID, SUM(Amount) AS TotalSales, NTILE(4) OVER (ORDER BY SUM(Amount) DESC) AS SalesTier FROM Orders GROUP BY CustomerID;

-- 13 CUME_DIST and PERCENT_RANK
SELECT StarName, Salary,
  CUME_DIST() OVER (ORDER BY Salary) AS CumeDist,
  PERCENT_RANK() OVER (ORDER BY Salary) AS PctRank
FROM Star;

-- 14 Median (no MEDIAN function in SQL Server)
SELECT DISTINCT
  PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Salary) OVER () AS MedianCont,
  PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY Salary) OVER () AS MedianDisc
FROM Star;
SELECT DISTINCT Dept, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Salary) OVER (PARTITION BY Dept) AS DeptMedian FROM Star;

-- Exercises (try before looking at solutions)
-- E1 Second highest salary per department
SELECT * FROM (SELECT Dept, StarName, Salary, DENSE_RANK() OVER (PARTITION BY Dept ORDER BY Salary DESC) AS dr FROM Star) x WHERE dr = 2;
-- E2 Top 2 orders by amount per customer
SELECT * FROM (SELECT CustomerID, OrderID, Amount, ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY Amount DESC) AS rn FROM Orders) o WHERE rn <= 2;
-- E3 Three groups with NTILE and count per group
SELECT g, COUNT(*) AS People FROM (SELECT NTILE(3) OVER (ORDER BY Salary DESC, StarName) AS g FROM Star) n GROUP BY g;
-- E4 CUME_DIST for Arjun
SELECT * FROM (SELECT StarName, Salary, CUME_DIST() OVER (ORDER BY Salary) AS cd FROM Star) c WHERE StarName = 'Arjun';
-- E5 Rank salespeople by total sales
SELECT s.StarName, SUM(o.Amount) AS TotalSales, RANK() OVER (ORDER BY SUM(o.Amount) DESC) AS SalesRank
FROM Orders o JOIN Star s ON s.StarID = o.StarID GROUP BY s.StarName;
