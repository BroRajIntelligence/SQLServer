/* =====================================================================
   KEYS AND CONSTRAINTS - SQL SERVER PRACTICAL
   Run each section one at a time while teaching.
   ===================================================================== */

/* ---------- SECTION 1 : DATABASE ---------- */
USE master;
GO
IF DB_ID('KeysDemoDB') IS NOT NULL
BEGIN
    ALTER DATABASE KeysDemoDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE KeysDemoDB;
END
GO
CREATE DATABASE KeysDemoDB;
GO
USE KeysDemoDB;
GO

/* ---------- SECTION 2 : SALES DATASET ----------
   Customers -> Orders -> OrderDetails -> Products                      */

-- Primary key (single column, natural style)
CREATE TABLE Customers
(
    CustomerID   INT PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    Email        VARCHAR(100),
    City         VARCHAR(50)
);

-- Unique constraint added afterwards
ALTER TABLE Customers
ADD CONSTRAINT UQ_Customers_Email UNIQUE (Email);

CREATE TABLE Products
(
    ProductID   INT PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    UnitPrice   DECIMAL(10,2) NOT NULL,
    CONSTRAINT CK_Products_Price CHECK (UnitPrice >= 0)
);

-- Foreign key with a clear name
CREATE TABLE Orders
(
    OrderID    INT PRIMARY KEY,
    CustomerID INT NOT NULL,
    OrderDate  DATE NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_Orders_Customers
        FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID)
);

-- Composite primary key + cascade from Orders
CREATE TABLE OrderDetails
(
    OrderID   INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity  INT NOT NULL CHECK (Quantity > 0),
    CONSTRAINT PK_OrderDetails PRIMARY KEY (OrderID, ProductID),
    CONSTRAINT FK_OrderDetails_Orders
        FOREIGN KEY (OrderID) REFERENCES Orders(OrderID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_OrderDetails_Products
        FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

INSERT INTO Customers (CustomerID, CustomerName, Email, City) VALUES
(1, 'Ravi Kumar',  'ravi@example.com',  'Bangalore'),
(2, 'Anita Joseph','anita@example.com', 'Kochi'),
(3, 'Suresh Nair', 'suresh@example.com','Hyderabad'),
(4, 'Meera Das',   NULL,                'Chennai');

INSERT INTO Products (ProductID, ProductName, UnitPrice) VALUES
(101, 'Laptop',   55000.00),
(102, 'Mouse',      499.00),
(103, 'Keyboard',  1299.00),
(104, 'Monitor',  11999.00);

INSERT INTO Orders (OrderID, CustomerID, OrderDate) VALUES
(5001, 1, '2026-01-10'),
(5002, 1, '2026-02-15'),
(5003, 2, '2026-03-05'),
(5004, 3, '2026-03-20');

INSERT INTO OrderDetails (OrderID, ProductID, Quantity) VALUES
(5001, 101, 1), (5001, 102, 2),
(5002, 103, 1),
(5003, 101, 1), (5003, 104, 2),
(5004, 102, 5);
GO

SELECT * FROM Customers;
SELECT * FROM Products;
SELECT * FROM Orders;
SELECT * FROM OrderDetails;
GO

/* ---------- SECTION 3 : SCHOOL DATASET ---------- */
CREATE TABLE Instructor
(
    InstructorID   INT PRIMARY KEY,
    InstructorName VARCHAR(100) NOT NULL
);

CREATE TABLE Student
(
    StudentID   INT PRIMARY KEY,
    StudentName VARCHAR(100) NOT NULL
);

CREATE TABLE Course
(
    CourseCode   VARCHAR(10) PRIMARY KEY,
    CourseName   VARCHAR(100) NOT NULL,
    InstructorID INT UNIQUE,
    Credits      INT CHECK (Credits BETWEEN 1 AND 6),
    FOREIGN KEY (InstructorID) REFERENCES Instructor(InstructorID)
);

CREATE TABLE Enrollment
(
    EnrollmentID INT PRIMARY KEY IDENTITY(1,1),
    StudentID    INT NOT NULL,
    CourseCode   VARCHAR(10) NOT NULL,
    EnrolledDate DATE NOT NULL DEFAULT GETDATE(),
    Grade        CHAR(1) CHECK (Grade IN ('A','B','C','D','F')),
    FOREIGN KEY (StudentID)  REFERENCES Student(StudentID),
    FOREIGN KEY (CourseCode) REFERENCES Course(CourseCode),
    CONSTRAINT UC_Enrollment UNIQUE (StudentID, CourseCode)
);

-- Composite key table and a foreign key that references it
CREATE TABLE StudentCourse
(
    StudentID      INT,
    CourseID       VARCHAR(10),
    EnrollmentDate DATE,
    PRIMARY KEY (StudentID, CourseID)
);

CREATE TABLE Grades
(
    StudentID INT,
    CourseID  VARCHAR(10),
    Grade     CHAR(1),
    CONSTRAINT FK_Grades_StudentCourse
        FOREIGN KEY (StudentID, CourseID)
        REFERENCES StudentCourse(StudentID, CourseID)
);

INSERT INTO Instructor VALUES (1,'Dr. Menon'), (2,'Prof. Iyer'), (3,'Ms. Thomas');
INSERT INTO Student    VALUES (1,'Asha'), (2,'Binu'), (3,'Charan');
INSERT INTO Course (CourseCode, CourseName, InstructorID, Credits) VALUES
('SQL101','SQL Fundamentals',1,4),
('BI201','Power BI Basics',2,3),
('DW301','Data Warehousing',3,5);
INSERT INTO Enrollment (StudentID, CourseCode, Grade) VALUES
(1,'SQL101','A'), (1,'BI201','B'), (2,'SQL101','C');
INSERT INTO StudentCourse VALUES (1,'SQL101','2026-01-05'), (2,'SQL101','2026-01-06');
INSERT INTO Grades VALUES (1,'SQL101','A');
GO

SELECT * FROM Enrollment;
GO

/* ---------- SECTION 4 : SURROGATE KEY DEMO ----------
   Two sources with different enrollment number styles                  */
CREATE TABLE StagingStudents
(
    SurID        INT IDENTITY(1,1) PRIMARY KEY,   -- surrogate key
    EnrNo        VARCHAR(10) NOT NULL,            -- business value
    StudentName  VARCHAR(100)
);
INSERT INTO StagingStudents (EnrNo, StudentName) VALUES
('101','Asha'), ('102','Binu'), ('103','Charan'),
('AC101','Dev'), ('AC102','Elsa'), ('AC103','Farid');
SELECT * FROM StagingStudents;
GO

/* ---------- SECTION 5 : IDENTITY CONTROL ---------- */
CREATE TABLE Salespersons
(
    SalespersonID INT IDENTITY(1,1) PRIMARY KEY,
    SalesName     VARCHAR(100) NOT NULL
);
INSERT INTO Salespersons (SalesName) VALUES ('Arun'), ('Bindu'), ('Cyril');

-- Insert a value manually
SET IDENTITY_INSERT Salespersons ON;
INSERT INTO Salespersons (SalespersonID, SalesName) VALUES (100, 'Manual Entry');
SET IDENTITY_INSERT Salespersons OFF;

INSERT INTO Salespersons (SalesName) VALUES ('Next Automatic');  -- gets 101
SELECT * FROM Salespersons;

-- Reset the counter
DELETE FROM Salespersons;
DBCC CHECKIDENT ('Salespersons', RESEED, 0);
INSERT INTO Salespersons (SalesName) VALUES ('Fresh Start');     -- gets 1
SELECT * FROM Salespersons;
GO

/* ---------- SECTION 6 : BREAK THE RULES (each one fails on purpose) ---------- */

-- 6.1 Duplicate primary key
BEGIN TRY
    INSERT INTO Customers VALUES (1,'Duplicate Person','dup@example.com','Delhi');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.2 NULL primary key
BEGIN TRY
    INSERT INTO Customers VALUES (NULL,'No Id','noid@example.com','Delhi');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.3 Duplicate unique email
BEGIN TRY
    INSERT INTO Customers VALUES (9,'Same Email','ravi@example.com','Pune');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.4 UNIQUE allows ONE null (customer 4 already has NULL), second NULL fails
BEGIN TRY
    INSERT INTO Customers VALUES (10,'Second Null',NULL,'Pune');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.5 Foreign key: customer 999 does not exist
BEGIN TRY
    INSERT INTO Orders (OrderID, CustomerID) VALUES (6000, 999);
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.6 Foreign key: delete a customer who has orders (NO ACTION)
BEGIN TRY
    DELETE FROM Customers WHERE CustomerID = 1;
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.7 Composite key duplicate
BEGIN TRY
    INSERT INTO OrderDetails VALUES (5001, 101, 3);
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.8 CHECK: negative price
BEGIN TRY
    INSERT INTO Products VALUES (105,'Faulty Item',-10.00);
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.9 CHECK: invalid grade
BEGIN TRY
    INSERT INTO Enrollment (StudentID, CourseCode, Grade) VALUES (3,'SQL101','Z');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.10 Duplicate enrollment (table level unique)
BEGIN TRY
    INSERT INTO Enrollment (StudentID, CourseCode, Grade) VALUES (1,'SQL101','B');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.11 NOT NULL violation
BEGIN TRY
    INSERT INTO Enrollment (StudentID, CourseCode) VALUES (NULL,'SQL101');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;

-- 6.12 DEFAULT in action (EnrolledDate is filled automatically)
INSERT INTO Enrollment (StudentID, CourseCode, Grade) VALUES (3,'DW301','A');
SELECT * FROM Enrollment WHERE StudentID = 3;

-- 6.13 Foreign key referencing a composite key (no matching pair)
BEGIN TRY
    INSERT INTO Grades VALUES (2,'BI201','A');
END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS ErrNo, ERROR_MESSAGE() AS ErrMsg; END CATCH;
GO

/* ---------- SECTION 7 : REFERENTIAL ACTIONS ---------- */
-- ON DELETE CASCADE : deleting an order removes its detail lines
BEGIN TRAN;
    SELECT * FROM OrderDetails WHERE OrderID = 5001;   -- 2 rows
    DELETE FROM Orders WHERE OrderID = 5001;
    SELECT * FROM OrderDetails WHERE OrderID = 5001;   -- 0 rows
ROLLBACK;                                              -- undo the demo
SELECT * FROM OrderDetails WHERE OrderID = 5001;       -- rows are back
GO

-- SET NULL demo with a small separate pair of tables
CREATE TABLE Dept (DeptID INT PRIMARY KEY, DeptName VARCHAR(50));
CREATE TABLE Emp
(
    EmpID  INT PRIMARY KEY,
    EmpName VARCHAR(50),
    DeptID INT NULL,
    CONSTRAINT FK_Emp_Dept FOREIGN KEY (DeptID)
        REFERENCES Dept(DeptID) ON DELETE SET NULL
);
INSERT INTO Dept VALUES (1,'Sales'), (2,'Finance');
INSERT INTO Emp  VALUES (1,'Arun',1), (2,'Bindu',1), (3,'Cyril',2);
DELETE FROM Dept WHERE DeptID = 1;
SELECT * FROM Emp;          -- Arun and Bindu now have DeptID NULL
GO

/* ---------- SECTION 8 : METADATA ---------- */
SELECT name, type_desc, parent_object_id, OBJECT_NAME(parent_object_id) AS TableName
FROM sys.key_constraints;

SELECT name, OBJECT_NAME(parent_object_id) AS ChildTable,
       OBJECT_NAME(referenced_object_id) AS ParentTable,
       delete_referential_action_desc, is_disabled
FROM sys.foreign_keys;

SELECT name, OBJECT_NAME(parent_object_id) AS TableName, definition
FROM sys.check_constraints;
GO

/* ---------- SECTION 9 : DISABLE AND RE ENABLE A FOREIGN KEY (ETL case) ---------- */
ALTER TABLE Orders NOCHECK CONSTRAINT FK_Orders_Customers;
INSERT INTO Orders (OrderID, CustomerID) VALUES (7000, 777);   -- bad row gets in
SELECT name, is_disabled FROM sys.foreign_keys WHERE name = 'FK_Orders_Customers';

-- Remove the bad row, then validate while re enabling
DELETE FROM Orders WHERE OrderID = 7000;
ALTER TABLE Orders WITH CHECK CHECK CONSTRAINT FK_Orders_Customers;
SELECT name, is_disabled, is_not_trusted FROM sys.foreign_keys
WHERE name = 'FK_Orders_Customers';
GO

/* ---------- SECTION 10 : EXERCISE ANSWER KEY ---------- */
-- Exercise 1
CREATE TABLE Suppliers
(
    SupplierID    INT IDENTITY(1,1) PRIMARY KEY,
    SupplierName  VARCHAR(100) NOT NULL,
    SupplierEmail VARCHAR(100) UNIQUE,
    Rating        INT CHECK (Rating BETWEEN 1 AND 5)
);
INSERT INTO Suppliers (SupplierName, SupplierEmail, Rating)
VALUES ('Tech Source','sales@techsource.com',4);

-- Exercise 2
ALTER TABLE Products ADD SupplierID INT NULL;
ALTER TABLE Products
ADD CONSTRAINT FK_Products_Suppliers FOREIGN KEY (SupplierID)
    REFERENCES Suppliers(SupplierID) ON DELETE SET NULL;
UPDATE Products SET SupplierID = 1 WHERE ProductID IN (101,102);

-- Exercise 3 (predictions)
--   a) duplicate OrderID + ProductID  -> primary key violation
--   b) negative price                 -> CHECK violation
--   c) delete customer with orders    -> foreign key conflict

-- Exercise 4
ALTER TABLE Orders NOCHECK CONSTRAINT FK_Orders_Customers;
ALTER TABLE Orders WITH CHECK CHECK CONSTRAINT FK_Orders_Customers;
GO

/* ---------- OPTIONAL CLEAN UP ---------- */
-- USE master; ALTER DATABASE KeysDemoDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE KeysDemoDB;
