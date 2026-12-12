/*
===============================================================================
 DATABASE NORMALIZATION : UNF to BCNF and Denormalization
 SQL Server practical script
 Run each PART in order while teaching. Every part can be run on its own
 after PART 1, but later parts expect earlier parts to exist.
===============================================================================
*/

/*==============================================================================
 PART 1 : CREATE THE PRACTICE DATABASE
==============================================================================*/
USE master;
GO
IF DB_ID('NormalizationDemo') IS NOT NULL
BEGIN
    ALTER DATABASE NormalizationDemo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE NormalizationDemo;
END
GO
CREATE DATABASE NormalizationDemo;
GO
USE NormalizationDemo;
GO


/*==============================================================================
 PART 2 : UNNORMALIZED FORM (UNF)
 Several products and quantities are squeezed into one column.
==============================================================================*/
CREATE TABLE Stage_UNF
(
    OrderID      INT,
    OrderDate    DATE,
    CustomerName VARCHAR(50),
    City         VARCHAR(50),
    Products     VARCHAR(200),   -- repeating group stored as text
    Quantities   VARCHAR(50)     -- repeating group stored as text
);
GO

INSERT INTO Stage_UNF (OrderID, OrderDate, CustomerName, City, Products, Quantities) VALUES
(101, '2025-01-01', 'Rajesh', 'Delhi',   'Laptop,Mouse,Keyboard', '1,2,1'),
(102, '2025-01-03', 'Priya',  'Mumbai',  'Monitor,Mouse',         '2,1'),
(103, '2025-01-05', 'Rajesh', 'Delhi',   'Headphones',            '1'),
(104, '2025-01-08', 'Anita',  'Chennai', 'Printer,Laptop',        '1,1');
GO

-- See the bad design
SELECT * FROM Stage_UNF;

-- Question: how many mice did we sell?
-- The best we can do is find the rows that mention a mouse.
-- We still cannot read the quantity without cutting both strings apart.
SELECT OrderID, Products, Quantities
FROM   Stage_UNF
WHERE  Products LIKE '%Mouse%';
GO


/*==============================================================================
 PART 3 : FIRST NORMAL FORM (1NF)
 Atomic values only. One product and one quantity per row.
==============================================================================*/
CREATE TABLE Stage_1NF
(
    OrderID      INT         NOT NULL,
    OrderDate    DATE        NOT NULL,
    CustomerName VARCHAR(50) NOT NULL,
    City         VARCHAR(50) NOT NULL,
    Product      VARCHAR(50) NOT NULL,
    Quantity     INT         NOT NULL,
    CONSTRAINT PK_Stage_1NF PRIMARY KEY (OrderID, Product)
);
GO

INSERT INTO Stage_1NF (OrderID, OrderDate, CustomerName, City, Product, Quantity) VALUES
(101, '2025-01-01', 'Rajesh', 'Delhi',   'Laptop',     1),
(101, '2025-01-01', 'Rajesh', 'Delhi',   'Mouse',      2),
(101, '2025-01-01', 'Rajesh', 'Delhi',   'Keyboard',   1),
(102, '2025-01-03', 'Priya',  'Mumbai',  'Monitor',    2),
(102, '2025-01-03', 'Priya',  'Mumbai',  'Mouse',      1),
(103, '2025-01-05', 'Rajesh', 'Delhi',   'Headphones', 1),
(104, '2025-01-08', 'Anita',  'Chennai', 'Printer',    1),
(104, '2025-01-08', 'Anita',  'Chennai', 'Laptop',     1);
GO

SELECT * FROM Stage_1NF;

-- The same question is now simple
SELECT SUM(Quantity) AS MiceSold
FROM   Stage_1NF
WHERE  Product = 'Mouse';
GO

-- Phone number example: repeating columns become a child table (1 to many)
CREATE TABLE Stage_CustomerPhone_Before
(
    CustomerID INT PRIMARY KEY,
    Name       VARCHAR(50),
    Phone1     VARCHAR(15),
    Phone2     VARCHAR(15)
);

CREATE TABLE Stage_Customer
(
    CustomerID INT PRIMARY KEY,
    Name       VARCHAR(50)
);

CREATE TABLE Stage_CustomerPhone
(
    CustomerID INT         NOT NULL REFERENCES Stage_Customer(CustomerID),
    Phone      VARCHAR(15) NOT NULL,
    PRIMARY KEY (CustomerID, Phone)
);
GO

INSERT INTO Stage_Customer VALUES (1, 'Rajesh');
INSERT INTO Stage_CustomerPhone VALUES (1, '9811100001'), (1, '9811100002'), (1, '9811100003');
SELECT c.Name, p.Phone
FROM   Stage_Customer c
JOIN   Stage_CustomerPhone p ON p.CustomerID = c.CustomerID;
GO

-- ---------------------------------------------------------------------------
-- PROBLEMS THAT STILL EXIST AFTER 1NF : ANOMALIES
-- ---------------------------------------------------------------------------

-- UPDATE ANOMALY : Rajesh moves to Gurgaon but only one row is changed
UPDATE Stage_1NF
SET    City = 'Gurgaon'
WHERE  OrderID = 101 AND Product = 'Laptop';

SELECT OrderID, CustomerName, City, Product
FROM   Stage_1NF
WHERE  CustomerName = 'Rajesh';      -- Rajesh now lives in two cities

-- Put the data back to normal
UPDATE Stage_1NF SET City = 'Delhi' WHERE CustomerName = 'Rajesh';
GO

-- DELETE ANOMALY : deleting the only order of Anita also deletes Anita
BEGIN TRAN;
    DELETE FROM Stage_1NF WHERE OrderID = 104;
    SELECT DISTINCT CustomerName FROM Stage_1NF;   -- Anita has vanished
ROLLBACK TRAN;
GO

-- INSERT ANOMALY : we cannot store a new product or customer on its own,
-- because every row needs an order. Try it and read the error.
-- INSERT INTO Stage_1NF (CustomerName, City, Product) VALUES ('Sneha', 'Kochi', 'Webcam');
GO


/*==============================================================================
 PART 4 : SECOND NORMAL FORM (2NF)
 No partial dependency on a composite key (OrderID, ProductID).
==============================================================================*/
-- Table in 1NF but NOT in 2NF
CREATE TABLE Stage_NotIn2NF
(
    OrderID      INT,
    ProductID    INT,
    OrderDate    DATE,
    CustomerName VARCHAR(50),
    ProductName  VARCHAR(50),
    Quantity     INT,
    PRIMARY KEY (OrderID, ProductID)
);
GO

INSERT INTO Stage_NotIn2NF VALUES
(101, 1, '2025-01-01', 'Rajesh', 'Laptop',   1),
(101, 2, '2025-01-01', 'Rajesh', 'Mouse',    2),
(101, 3, '2025-01-01', 'Rajesh', 'Keyboard', 1);
GO

SELECT * FROM Stage_NotIn2NF;
-- OrderDate and CustomerName depend on OrderID only   (partial dependency)
-- ProductName depends on ProductID only               (partial dependency)
-- Quantity depends on OrderID and ProductID together
GO

-- The 2NF split : Products, Orders, OrderDetails
CREATE TABLE Products
(
    ProductID   INT           NOT NULL PRIMARY KEY,
    ProductName VARCHAR(50)   NOT NULL,
    Category    VARCHAR(30)   NOT NULL,
    UnitPrice   DECIMAL(10,2) NOT NULL
);

CREATE TABLE Orders
(
    OrderID       INT  NOT NULL PRIMARY KEY,
    OrderDate     DATE NOT NULL,
    CustomerID    INT  NOT NULL,
    SalespersonID INT  NOT NULL
);

CREATE TABLE OrderDetails
(
    OrderID   INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity  INT NOT NULL,
    CONSTRAINT PK_OrderDetails PRIMARY KEY (OrderID, ProductID),
    CONSTRAINT FK_OrderDetails_Orders   FOREIGN KEY (OrderID)   REFERENCES Orders(OrderID),
    CONSTRAINT FK_OrderDetails_Products FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);
GO

INSERT INTO Products (ProductID, ProductName, Category, UnitPrice) VALUES
(1, 'Laptop',     'Electronics', 55000),
(2, 'Mouse',      'Accessories',   500),
(3, 'Keyboard',   'Accessories',  1200),
(4, 'Monitor',    'Electronics', 12000),
(5, 'Printer',    'Electronics',  8000),
(6, 'Headphones', 'Accessories',  2500),
(7, 'Webcam',     'Accessories',  3000);

INSERT INTO Orders (OrderID, OrderDate, CustomerID, SalespersonID) VALUES
(101, '2025-01-01', 1, 1),
(102, '2025-01-03', 2, 2),
(103, '2025-01-05', 1, 1),
(104, '2025-01-08', 3, 3),
(105, '2025-01-10', 4, 4),
(106, '2025-01-12', 5, 2),
(107, '2025-01-15', 6, 1),
(108, '2025-01-18', 3, 3);

INSERT INTO OrderDetails (OrderID, ProductID, Quantity) VALUES
(101, 1, 1), (101, 2, 2), (101, 3, 1),
(102, 4, 2), (102, 2, 1),
(103, 6, 1),
(104, 5, 1), (104, 1, 1),
(105, 7, 2), (105, 3, 2),
(106, 1, 2), (106, 4, 1),
(107, 3, 3), (107, 2, 3),
(108, 6, 2);
GO

SELECT * FROM Orders        WHERE OrderID = 101;   -- one row
SELECT * FROM Products      WHERE ProductID = 1;   -- laptop stored once
SELECT * FROM OrderDetails  WHERE OrderID = 101;   -- three rows

-- Changing a price is now one update on one row
BEGIN TRAN;
    UPDATE Products SET UnitPrice = 56000 WHERE ProductName = 'Laptop';
    SELECT ProductName, UnitPrice FROM Products WHERE ProductName = 'Laptop';
ROLLBACK TRAN;
GO


/*==============================================================================
 PART 5 : THIRD NORMAL FORM (3NF)
 No transitive dependency.
 CustomerID -> City -> RegionName -> ManagerEmail
==============================================================================*/
CREATE TABLE Stage_Customers_Before3NF
(
    CustomerID   INT         NOT NULL PRIMARY KEY,
    CustomerName VARCHAR(50) NOT NULL,
    City         VARCHAR(50) NOT NULL,
    RegionName   VARCHAR(30) NOT NULL,
    ManagerEmail VARCHAR(80) NOT NULL
);
GO

INSERT INTO Stage_Customers_Before3NF VALUES
(1, 'Rajesh', 'Delhi',      'North', 'arun.kumar@salesco.com'),
(2, 'Priya',  'Mumbai',     'West',  'meena.shah@salesco.com'),
(3, 'Anita',  'Chennai',    'South', 'ravi.nair@salesco.com'),
(4, 'Karthik','Bengaluru',  'South', 'ravi.nair@salesco.com'),
(5, 'Meera',  'Pune',       'West',  'meena.shah@salesco.com'),
(6, 'Vikram', 'Chandigarh', 'North', 'arun.kumar@salesco.com');
GO

SELECT * FROM Stage_Customers_Before3NF;

-- The North manager changes : several customer rows must be touched
BEGIN TRAN;
    UPDATE Stage_Customers_Before3NF
    SET    ManagerEmail = 'rohit.sharma@salesco.com'
    WHERE  RegionName = 'North';
    SELECT @@ROWCOUNT AS RowsTouched;      -- 2 here, thousands in real life
ROLLBACK TRAN;
GO

-- The 3NF split : Regions and Customers
CREATE TABLE Regions
(
    RegionID     INT         NOT NULL PRIMARY KEY,
    RegionName   VARCHAR(30) NOT NULL,
    ManagerEmail VARCHAR(80) NOT NULL
);

CREATE TABLE Customers
(
    CustomerID   INT         NOT NULL PRIMARY KEY,
    CustomerName VARCHAR(50) NOT NULL,
    City         VARCHAR(50) NOT NULL,
    RegionID     INT         NOT NULL,
    CONSTRAINT FK_Customers_Regions FOREIGN KEY (RegionID) REFERENCES Regions(RegionID)
);
GO

INSERT INTO Regions (RegionID, RegionName, ManagerEmail) VALUES
(1, 'North', 'arun.kumar@salesco.com'),
(2, 'West',  'meena.shah@salesco.com'),
(3, 'South', 'ravi.nair@salesco.com');

-- Move the data across from the old table, looking up the RegionID
INSERT INTO Customers (CustomerID, CustomerName, City, RegionID)
SELECT s.CustomerID, s.CustomerName, s.City, r.RegionID
FROM   Stage_Customers_Before3NF s
JOIN   Regions r ON r.RegionName = s.RegionName;
GO

SELECT * FROM Customers;
SELECT * FROM Regions;

-- Same manager change : now only one row is touched
BEGIN TRAN;
    UPDATE Regions
    SET    ManagerEmail = 'rohit.sharma@salesco.com'
    WHERE  RegionName = 'North';
    SELECT @@ROWCOUNT AS RowsTouched;      -- always 1
ROLLBACK TRAN;
GO


/*==============================================================================
 PART 6 : BOYCE CODD NORMAL FORM (BCNF)
 Every determinant must be a super key.
==============================================================================*/
-- Violation : RegionID -> ManagerEmail but RegionID is not a key here
CREATE TABLE Stage_SalesAssignments_Violation
(
    SalespersonID INT         NOT NULL PRIMARY KEY,
    RegionID      INT         NOT NULL,
    ManagerEmail  VARCHAR(80) NOT NULL
);
GO

INSERT INTO Stage_SalesAssignments_Violation VALUES
(1, 1, 'arun.kumar@salesco.com'),
(2, 2, 'meena.shah@salesco.com'),
(3, 3, 'ravi.nair@salesco.com'),
(4, 3, 'ravi.nair@salesco.com');     -- manager email repeated for region 3
GO

SELECT * FROM Stage_SalesAssignments_Violation;
GO

-- Fix : Regions already holds RegionID and ManagerEmail (created in PART 5).
-- SalesAssignments becomes the Salespersons table : SalespersonID and RegionID.
CREATE TABLE Salespersons
(
    SalespersonID   INT         NOT NULL PRIMARY KEY,
    SalespersonName VARCHAR(50) NOT NULL,
    RegionID        INT         NOT NULL,
    CONSTRAINT FK_Salespersons_Regions FOREIGN KEY (RegionID) REFERENCES Regions(RegionID)
);
GO

INSERT INTO Salespersons (SalespersonID, SalespersonName, RegionID) VALUES
(1, 'Suresh Patil', 1),
(2, 'Neha Gupta',   2),
(3, 'Arjun Menon',  3),
(4, 'Divya Nair',   3);
GO

SELECT sp.SalespersonID, sp.SalespersonName, r.RegionName, r.ManagerEmail
FROM   Salespersons sp
JOIN   Regions r ON r.RegionID = sp.RegionID;
GO


/*==============================================================================
 PART 7 : FINAL STRUCTURE
 Customers, Orders, OrderDetails, Products, Salespersons, Regions
==============================================================================*/
ALTER TABLE Orders ADD CONSTRAINT FK_Orders_Customers
    FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID);

ALTER TABLE Orders ADD CONSTRAINT FK_Orders_Salespersons
    FOREIGN KEY (SalespersonID) REFERENCES Salespersons(SalespersonID);
GO

-- Rebuild the original flat picture from the six tables
SELECT  o.OrderID,
        o.OrderDate,
        c.CustomerName,
        c.City,
        r.RegionName,
        sp.SalespersonName,
        p.ProductName,
        p.Category,
        p.UnitPrice,
        od.Quantity
FROM    Orders o
JOIN    Customers    c  ON c.CustomerID    = o.CustomerID
JOIN    Regions      r  ON r.RegionID      = c.RegionID
JOIN    Salespersons sp ON sp.SalespersonID = o.SalespersonID
JOIN    OrderDetails od ON od.OrderID      = o.OrderID
JOIN    Products     p  ON p.ProductID     = od.ProductID
ORDER BY o.OrderID, p.ProductName;
GO


/*==============================================================================
 PART 8 : DENORMALIZATION
 Intentional duplication to make reading faster (reporting, Power BI).
==============================================================================*/
SELECT  o.OrderID,
        o.OrderDate,
        c.CustomerName,
        c.City,
        r.RegionName,
        sp.SalespersonName,
        p.ProductName,
        p.Category,
        p.UnitPrice,
        od.Quantity
INTO    Sales_Denormalized
FROM    Orders o
JOIN    Customers    c  ON c.CustomerID    = o.CustomerID
JOIN    Regions      r  ON r.RegionID      = c.RegionID
JOIN    Salespersons sp ON sp.SalespersonID = o.SalespersonID
JOIN    OrderDetails od ON od.OrderID      = o.OrderID
JOIN    Products     p  ON p.ProductID     = od.ProductID;
GO

SELECT * FROM Sales_Denormalized ORDER BY OrderID;

-- Revenue by region : normalized tables (five joins)
SELECT  r.RegionName, SUM(od.Quantity * p.UnitPrice) AS Revenue
FROM    OrderDetails od
JOIN    Orders    o ON o.OrderID    = od.OrderID
JOIN    Customers c ON c.CustomerID = o.CustomerID
JOIN    Regions   r ON r.RegionID   = c.RegionID
JOIN    Products  p ON p.ProductID  = od.ProductID
GROUP BY r.RegionName
ORDER BY Revenue DESC;

-- Revenue by region : denormalized table (no joins)
SELECT  RegionName, SUM(Quantity * UnitPrice) AS Revenue
FROM    Sales_Denormalized
GROUP BY RegionName
ORDER BY Revenue DESC;
GO


/*==============================================================================
 PART 9 : HANDS ON EXERCISE
 A new order arrives as one flat row. Insert it into the NORMALIZED tables
 without repeating anything that already exists.

   OrderID 109, date 2025-01-20
   Customer  : Sneha from Kochi, region South
   Salesperson: Divya Nair
   Items     : 2 Webcams and 1 Printer

 Tasks
   1. Insert the order into the correct tables.
   2. Write a query that shows OrderID, CustomerName, RegionName and the
      order total.
   3. How many tables did you have to touch, and why?
==============================================================================*/
CREATE TABLE Exercise_FlatOrder
(
    OrderID         INT,
    OrderDate       DATE,
    CustomerName    VARCHAR(50),
    City            VARCHAR(50),
    RegionName      VARCHAR(30),
    SalespersonName VARCHAR(50),
    ProductName     VARCHAR(50),
    Quantity        INT
);
GO

INSERT INTO Exercise_FlatOrder VALUES
(109, '2025-01-20', 'Sneha', 'Kochi', 'South', 'Divya Nair', 'Webcam',  2),
(109, '2025-01-20', 'Sneha', 'Kochi', 'South', 'Divya Nair', 'Printer', 1);
GO

SELECT * FROM Exercise_FlatOrder;
GO

-- ---------------------------------------------------------------------------
-- SOLUTION : run only after students have tried it themselves
-- ---------------------------------------------------------------------------
-- Sneha is new, so one row in Customers (RegionID 3 is South).
INSERT INTO Customers (CustomerID, CustomerName, City, RegionID)
VALUES (7, 'Sneha', 'Kochi', 3);

-- One row in Orders (SalespersonID 4 is Divya Nair).
INSERT INTO Orders (OrderID, OrderDate, CustomerID, SalespersonID)
VALUES (109, '2025-01-20', 7, 4);

-- Two rows in OrderDetails (ProductID 7 is Webcam, 5 is Printer).
INSERT INTO OrderDetails (OrderID, ProductID, Quantity)
VALUES (109, 7, 2), (109, 5, 1);
GO

-- Regions, Salespersons and Products were not touched.
SELECT  o.OrderID,
        c.CustomerName,
        r.RegionName,
        SUM(od.Quantity * p.UnitPrice) AS OrderTotal      -- expected 14000
FROM    Orders o
JOIN    Customers    c  ON c.CustomerID = o.CustomerID
JOIN    Regions      r  ON r.RegionID   = c.RegionID
JOIN    OrderDetails od ON od.OrderID   = o.OrderID
JOIN    Products     p  ON p.ProductID  = od.ProductID
WHERE   o.OrderID = 109
GROUP BY o.OrderID, c.CustomerName, r.RegionName;
GO


/*==============================================================================
 PART 10 : COLLEGE EXAMPLE (Student, Course, Instructor)
 Same journey in a second small dataset, in its own schema called college.
==============================================================================*/
CREATE SCHEMA college;
GO

-- UNF : several values in one cell
CREATE TABLE college.StudentCourse_UNF
(
    StudentID    INT,
    StudentName  VARCHAR(50),
    Department   VARCHAR(30),
    CourseIDs    VARCHAR(50),
    CourseNames  VARCHAR(100),
    Instructors  VARCHAR(100)
);

INSERT INTO college.StudentCourse_UNF VALUES
(101, 'John',  'CSE', 'C101,C102', 'SQL,Python', 'Alice,Bob'),
(102, 'Emma',  'ECE', 'C103',      'Java',       'Chris'),
(103, 'David', 'CSE', 'C101,C104', 'SQL,C++',    'Alice,David');

SELECT * FROM college.StudentCourse_UNF;
GO

-- 1NF : one value per cell
CREATE TABLE college.StudentCourse_1NF
(
    StudentID   INT,
    StudentName VARCHAR(50),
    Department  VARCHAR(30),
    CourseID    VARCHAR(10),
    CourseName  VARCHAR(50),
    Instructor  VARCHAR(50),
    PRIMARY KEY (StudentID, CourseID)
);

INSERT INTO college.StudentCourse_1NF VALUES
(101, 'John',  'CSE', 'C101', 'SQL',    'Alice'),
(101, 'John',  'CSE', 'C102', 'Python', 'Bob'),
(102, 'Emma',  'ECE', 'C103', 'Java',   'Chris'),
(103, 'David', 'CSE', 'C101', 'SQL',    'Alice'),
(103, 'David', 'CSE', 'C104', 'C++',    'David');

SELECT * FROM college.StudentCourse_1NF;
GO

-- 2NF : Student, Course (with Instructor) and Enrollment
CREATE TABLE college.Student
(
    StudentID   INT         NOT NULL PRIMARY KEY,
    StudentName VARCHAR(50) NOT NULL,
    Department  VARCHAR(30) NOT NULL
);

CREATE TABLE college.Course_2NF
(
    CourseID   VARCHAR(10) NOT NULL PRIMARY KEY,
    CourseName VARCHAR(50) NOT NULL,
    Instructor VARCHAR(50) NOT NULL
);

INSERT INTO college.Student VALUES (101, 'John', 'CSE'), (102, 'Emma', 'ECE'), (103, 'David', 'CSE');
INSERT INTO college.Course_2NF VALUES
('C101', 'SQL',    'Alice'),
('C102', 'Python', 'Bob'),
('C103', 'Java',   'Chris'),
('C104', 'C++',    'David');
GO

-- 3NF : instructor office depends on the instructor, not the course
CREATE TABLE college.Instructor
(
    InstructorName   VARCHAR(50) NOT NULL PRIMARY KEY,
    InstructorOffice VARCHAR(30) NOT NULL
);

INSERT INTO college.Instructor VALUES
('Alice', 'Room101'), ('Bob', 'Room102'), ('Chris', 'Room201'), ('David', 'Room301');
GO

-- BCNF : each instructor teaches one course, so Instructor must be a key too
CREATE TABLE college.Course
(
    CourseID   VARCHAR(10) NOT NULL PRIMARY KEY,
    CourseName VARCHAR(50) NOT NULL
);

CREATE TABLE college.CourseInstructor
(
    CourseID   VARCHAR(10) NOT NULL PRIMARY KEY REFERENCES college.Course(CourseID),
    Instructor VARCHAR(50) NOT NULL UNIQUE      REFERENCES college.Instructor(InstructorName)
);

CREATE TABLE college.Enrollment
(
    StudentID INT         NOT NULL REFERENCES college.Student(StudentID),
    CourseID  VARCHAR(10) NOT NULL REFERENCES college.Course(CourseID),
    PRIMARY KEY (StudentID, CourseID)
);
GO

INSERT INTO college.Course (CourseID, CourseName)
SELECT CourseID, CourseName FROM college.Course_2NF;

INSERT INTO college.CourseInstructor (CourseID, Instructor)
SELECT CourseID, Instructor FROM college.Course_2NF;

INSERT INTO college.Enrollment VALUES
(101, 'C101'), (101, 'C102'), (102, 'C103'), (103, 'C101'), (103, 'C104');
GO

-- Final check : who teaches what to whom
SELECT  s.StudentName, c.CourseName, ci.Instructor, i.InstructorOffice
FROM    college.Enrollment e
JOIN    college.Student s            ON s.StudentID = e.StudentID
JOIN    college.Course c             ON c.CourseID  = e.CourseID
JOIN    college.CourseInstructor ci  ON ci.CourseID = c.CourseID
JOIN    college.Instructor i         ON i.InstructorName = ci.Instructor
ORDER BY s.StudentName, c.CourseName;
GO
