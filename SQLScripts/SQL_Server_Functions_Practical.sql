/* SQL Server Functions Practical
   Requires SQL Server 2016 SP1 or later because of CREATE OR ALTER.
   Run one numbered section at a time by selecting it and pressing F5. */

/* 1. Create the database */
IF DB_ID('FunctionsDemo') IS NULL
    CREATE DATABASE FunctionsDemo;
GO
USE FunctionsDemo;
GO

/* 2. Create the tables */
DROP TABLE IF EXISTS dbo.Employees;
DROP TABLE IF EXISTS dbo.Departments;
GO

CREATE TABLE dbo.Departments (
    DepartmentID   INT          NOT NULL PRIMARY KEY,
    DepartmentName VARCHAR(50)  NOT NULL
);

CREATE TABLE dbo.Employees (
    EmployeeID   INT            NOT NULL PRIMARY KEY,
    Name         VARCHAR(50)    NOT NULL,
    DepartmentID INT            NOT NULL REFERENCES dbo.Departments(DepartmentID),
    Salary       DECIMAL(10,2)  NOT NULL,   /* monthly salary */
    HireDate     DATE           NOT NULL
);
GO

/* 3. Insert the data */
INSERT INTO dbo.Departments (DepartmentID, DepartmentName) VALUES
(1, 'IT'),
(2, 'HR'),
(3, 'Finance'),
(4, 'Research');

INSERT INTO dbo.Employees (EmployeeID, Name, DepartmentID, Salary, HireDate) VALUES
(1, 'Arjun',  1, 65000, '20210315'),
(2, 'Meera',  2, 48000, '20200701'),
(3, 'Rahul',  1, 72000, '20191120'),
(4, 'Anjali', 3, 55000, '20220110'),
(5, 'Vivek',  2, 43000, '20230605'),
(6, 'Sneha',  3, 81000, '20180912'),
(7, 'Kiran',  1, 39000, '20240219'),
(8, 'Divya',  2, 60000, '20211201');
GO

SELECT * FROM dbo.Departments;
SELECT * FROM dbo.Employees;
GO

/* 4. System functions */
SELECT UPPER(Name) AS CapitalName,
       LEN(Name)   AS NameLength,
       YEAR(HireDate) AS JoiningYear
FROM dbo.Employees;

SELECT COUNT(*)    AS TotalEmployees,   /* 8 */
       SUM(Salary) AS TotalSalary,      /* 463000 */
       AVG(Salary) AS AverageSalary,    /* 57875 */
       GETDATE()   AS TodayNow
FROM dbo.Employees;
GO

/* 5. Scalar function: Square */
CREATE OR ALTER FUNCTION dbo.Square (@Number INT)
RETURNS INT
AS
BEGIN
    RETURN @Number * @Number;
END;
GO

SELECT dbo.Square(5) AS SquareOfFive;   /* 25 */
GO

/* 6. Scalar function on the table */
CREATE OR ALTER FUNCTION dbo.AnnualSalary (@MonthlySalary DECIMAL(10,2))
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN @MonthlySalary * 12;
END;
GO

SELECT Name, Salary, dbo.AnnualSalary(Salary) AS YearlySalary
FROM dbo.Employees;

/* Scalar function in WHERE: Arjun, Rahul, Sneha, Divya */
SELECT Name, Salary
FROM dbo.Employees
WHERE dbo.AnnualSalary(Salary) > 700000;
GO

/* 7. Inline table valued function */
CREATE OR ALTER FUNCTION dbo.GetEmployeesByDept (@DeptID INT)
RETURNS TABLE
AS
RETURN (
    SELECT EmployeeID, Name, DepartmentID
    FROM dbo.Employees
    WHERE DepartmentID = @DeptID
);
GO

SELECT * FROM dbo.GetEmployeesByDept(2);   /* Meera, Vivek, Divya */

SELECT * FROM dbo.GetEmployeesByDept(2)
WHERE Name LIKE 'D%';                      /* Divya */
GO

/* 8. APPLY: run the function once for every department */
SELECT d.DepartmentName, e.Name
FROM dbo.Departments AS d
CROSS APPLY dbo.GetEmployeesByDept(d.DepartmentID) AS e;   /* Research is missing */

SELECT d.DepartmentName, e.Name
FROM dbo.Departments AS d
OUTER APPLY dbo.GetEmployeesByDept(d.DepartmentID) AS e;   /* Research shows NULL */
GO

/* 9. Multi statement table valued function */
CREATE OR ALTER FUNCTION dbo.GetSalaryReport (@DeptID INT)
RETURNS @Report TABLE (
    EmployeeID INT,
    Name       VARCHAR(50),
    Salary     DECIMAL(10,2),
    SalaryBand VARCHAR(10)
)
AS
BEGIN
    INSERT INTO @Report (EmployeeID, Name, Salary, SalaryBand)
    SELECT EmployeeID, Name, Salary, 'Standard'
    FROM dbo.Employees
    WHERE DepartmentID = @DeptID;

    UPDATE @Report
    SET SalaryBand = 'High'
    WHERE Salary >= 60000;

    RETURN;
END;
GO

SELECT * FROM dbo.GetSalaryReport(1);   /* Arjun High, Rahul High, Kiran Standard */
GO

/* 10. Common mistake: a function cannot change a real table.
   Remove the comment marks to show the error to students.

CREATE OR ALTER FUNCTION dbo.RaiseSalary (@ID INT)
RETURNS INT
AS
BEGIN
    UPDATE dbo.Employees SET Salary = Salary + 1000 WHERE EmployeeID = @ID;
    RETURN 1;
END;
*/

/* ================= PRACTICE EXERCISES =================
   Q1. Create a scalar function dbo.YearlyBonus that returns 10 percent of
       the yearly salary. Show it for every employee.
   Q2. Create an inline function dbo.GetEmployeesAboveSalary that returns
       employees earning more than the given monthly salary. Test with 60000.
   Q3. Create a multi statement function dbo.GetDeptSummary that returns the
       employee count and total salary of one department. Test with 2.
   ======================================================= */

/* ===================== ANSWERS ========================= */

/* A1 */
CREATE OR ALTER FUNCTION dbo.YearlyBonus (@MonthlySalary DECIMAL(10,2))
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN dbo.AnnualSalary(@MonthlySalary) * 0.10;
END;
GO
SELECT Name, dbo.YearlyBonus(Salary) AS Bonus FROM dbo.Employees;
GO

/* A2: Arjun, Rahul, Sneha. Divya earns exactly 60000 so she is not included. */
CREATE OR ALTER FUNCTION dbo.GetEmployeesAboveSalary (@MinSalary DECIMAL(10,2))
RETURNS TABLE
AS
RETURN (
    SELECT EmployeeID, Name, Salary
    FROM dbo.Employees
    WHERE Salary > @MinSalary
);
GO
SELECT * FROM dbo.GetEmployeesAboveSalary(60000);
GO

/* A3: 3 employees, total 151000 */
CREATE OR ALTER FUNCTION dbo.GetDeptSummary (@DeptID INT)
RETURNS @Summary TABLE (
    EmployeeCount INT,
    TotalSalary   DECIMAL(12,2)
)
AS
BEGIN
    INSERT INTO @Summary (EmployeeCount, TotalSalary)
    SELECT COUNT(*), ISNULL(SUM(Salary), 0)
    FROM dbo.Employees
    WHERE DepartmentID = @DeptID;

    RETURN;
END;
GO
SELECT * FROM dbo.GetDeptSummary(2);
GO
