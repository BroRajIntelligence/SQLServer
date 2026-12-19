/* SQL Server demo script for the Set Operations lesson */
USE master;
GO
IF DB_ID('SetOpsDemo') IS NOT NULL
BEGIN
    ALTER DATABASE SetOpsDemo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SetOpsDemo;
END
GO
CREATE DATABASE SetOpsDemo;
GO
USE SetOpsDemo;
GO

/* ---------- TABLES ---------- */
CREATE TABLE Customers   (CustomerID INT PRIMARY KEY, CustomerName VARCHAR(50), City VARCHAR(50) NULL);
CREATE TABLE Salespersons(SalespersonID INT PRIMARY KEY, SalespersonName VARCHAR(50));
CREATE TABLE Regions     (RegionID INT PRIMARY KEY, RegionName VARCHAR(50) NULL);
CREATE TABLE Student     (StudentID INT PRIMARY KEY, StudentName VARCHAR(50));
CREATE TABLE Exam        (ExamID INT PRIMARY KEY, StudentID INT, Subject VARCHAR(30));
CREATE TABLE Person      (PersonID INT PRIMARY KEY, PersonName VARCHAR(50));
CREATE TABLE VaccineRecord(RecordID INT PRIMARY KEY, PersonID INT, VaccineName VARCHAR(30));
CREATE TABLE Tab1(Col1 INT, Col2 VARCHAR(20));
CREATE TABLE Tab2(Col1 INT, Col2 VARCHAR(20), Col3 VARCHAR(20));
CREATE TABLE Tab3(Col1 INT, Col2 VARCHAR(20), Col3 VARCHAR(20), Col4 VARCHAR(20));
GO

/* ---------- DATA ---------- */
INSERT INTO Customers VALUES
(1,'Arun Kumar','Kochi'),(2,'Meera Nair','Kochi'),(3,'Rahul Das','Chennai'),(4,'Farhan Ali','Chennai'),
(5,'Sneha Rao','Bengaluru'),(6,'Vikram Singh','Delhi'),(7,'Anita Joseph','Mumbai'),(8,'Divya Menon',NULL);

INSERT INTO Salespersons VALUES
(1,'Rahul Das'),(2,'Meera Nair'),(3,'Kiran Raj'),(4,'Lakshmi Pillai'),(5,'Joseph Mathew');

INSERT INTO Regions VALUES
(1,'Kochi'),(2,'Chennai'),(3,'Bengaluru'),(4,'Hyderabad'),(5,'Pune'),(6,NULL);

INSERT INTO Student VALUES (101,'Asha'),(102,'Bilal'),(103,'Charu'),(104,'Dev'),(105,'Esha');
INSERT INTO Exam VALUES (1,101,'Maths'),(2,101,'Science'),(3,102,'Maths'),(4,104,'English');

INSERT INTO Person VALUES (1,'Nisha'),(2,'Omar'),(3,'Pooja'),(4,'Qadir'),(5,'Riya'),(6,'Sam');
INSERT INTO VaccineRecord VALUES (1,1,'Flu'),(2,2,'Flu'),(3,2,'Covid'),(4,4,'Flu'),(5,5,'Covid');

INSERT INTO Tab1 VALUES (1,'A1'),(2,'A2');
INSERT INTO Tab2 VALUES (3,'B1','B1x'),(4,'B2','B2x');
INSERT INTO Tab3 VALUES (5,'C1','C1x','C1y'),(6,'C2','C2x','C2y');
GO

/* ---------- 1. UNION ---------- */
-- 11 unique names (Rahul Das and Meera Nair appear once)
SELECT CustomerName AS Name FROM Customers
UNION
SELECT SalespersonName FROM Salespersons;

/* ---------- 2. UNION ALL ---------- */
-- 8 + 6 = 14 rows, duplicates and NULLs kept
SELECT City FROM Customers
UNION ALL
SELECT RegionName FROM Regions;

-- Same names query with UNION ALL returns 13 rows
SELECT CustomerName AS Name FROM Customers
UNION ALL
SELECT SalespersonName FROM Salespersons;

-- Compare the plans: turn on Include Actual Execution Plan (Ctrl+M) and run both.
-- UNION shows a Sort or Hash Match (Aggregate) operator, UNION ALL shows only Concatenation.
SET STATISTICS IO, TIME ON;
SELECT City FROM Customers UNION SELECT RegionName FROM Regions;
SELECT City FROM Customers UNION ALL SELECT RegionName FROM Regions;
SET STATISTICS IO, TIME OFF;

/* ---------- 3. Three tables with different columns ---------- */
SELECT Col1, Col2, NULL AS Col3, NULL AS Col4 FROM Tab1
UNION ALL
SELECT Col1, Col2, Col3, NULL FROM Tab2
UNION ALL
SELECT Col1, Col2, Col3, Col4 FROM Tab3;

/* ---------- 4. INTERSECT ---------- */
-- Bengaluru, Chennai, Kochi and NULL
SELECT City FROM Customers
INTERSECT
SELECT RegionName FROM Regions;

-- Student and Exam: 101, 102, 104
SELECT StudentID FROM Student
INTERSECT
SELECT StudentID FROM Exam;

-- INNER JOIN returns 101 twice
SELECT s.StudentID FROM Student s JOIN Exam e ON s.StudentID = e.StudentID;
-- DISTINCT makes it match INTERSECT
SELECT DISTINCT s.StudentID FROM Student s JOIN Exam e ON s.StudentID = e.StudentID;

-- INNER JOIN version of the city query: NULL is lost because NULL = NULL is not true
SELECT DISTINCT c.City FROM Customers c JOIN Regions r ON c.City = r.RegionName;

/* ---------- 5. EXCEPT ---------- */
-- Customer cities with no region: Delhi, Mumbai
SELECT City FROM Customers
EXCEPT
SELECT RegionName FROM Regions;

-- Reverse direction: Hyderabad, Pune
SELECT RegionName FROM Regions
EXCEPT
SELECT City FROM Customers;

-- Persons who have not taken any vaccine: 3 and 6
SELECT PersonID FROM Person
EXCEPT
SELECT PersonID FROM VaccineRecord;

-- Anti join equivalent
SELECT p.PersonID FROM Person p
LEFT JOIN VaccineRecord v ON p.PersonID = v.PersonID
WHERE v.PersonID IS NULL;

/* ---------- 6. Common records, three ways ---------- */
SELECT City FROM Customers INTERSECT SELECT RegionName FROM Regions;

SELECT DISTINCT c.City
FROM Customers c JOIN Regions r ON c.City = r.RegionName;

SELECT DISTINCT c.City
FROM Customers c
WHERE EXISTS (SELECT 1 FROM Regions r WHERE r.RegionName = c.City);

/* ---------- 7. NULL behaviour ---------- */
SELECT NULL INTERSECT SELECT NULL;      -- returns NULL
SELECT NULL EXCEPT SELECT NULL;         -- returns no rows

/* ---------- 8. ORDER BY ---------- */
/* Wrong: raises a syntax error
SELECT City FROM Customers ORDER BY City
UNION
SELECT RegionName FROM Regions;
*/
SELECT City FROM Customers
UNION
SELECT RegionName FROM Regions
ORDER BY City;

/* ---------- 9. Rule check: column count mismatch ---------- */
/* Fails with: All queries combined using a UNION, INTERSECT or EXCEPT operator
   must have an equal number of expressions in their target lists.
SELECT CustomerName, City FROM Customers
UNION
SELECT SalespersonName FROM Salespersons;
*/

/* ---------- 10. Business examples ---------- */
SELECT CustomerName AS ContactName FROM Customers
UNION ALL
SELECT SalespersonName FROM Salespersons;                 -- all people together

SELECT CustomerName FROM Customers
UNION
SELECT SalespersonName FROM Salespersons;                 -- unique contact list

/* ---------- EXERCISES ----------
1. List all cities (Customers or Regions) with no duplicates, sorted.
2. Which regions have no customers?
3. Which students have not appeared in any exam?
4. Which person names appear as both customer and salesperson?
5. Rewrite exercise 3 using LEFT JOIN and IS NULL. */
