CREATE DATABASE StringClass;
GO
USE StringClass;
GO
CREATE TABLE Customers(CustomerID INT PRIMARY KEY, CustomerName VARCHAR(50), City VARCHAR(30), Email VARCHAR(60));
INSERT INTO Customers VALUES
(1,'rajesh','Chennai','rajesh@sql.com'),
(2,'ANITA','Kochi','anita@sql.com'),
(3,'   arun   ',NULL,'arun@mail.com'),
(4,'Meera','Palakkad','meera@sql.com'),
(5,'usha','Mumbai',NULL);
CREATE TABLE emp(EmpID INT PRIMARY KEY, firstname VARCHAR(30), Salary INT, AccountNo VARCHAR(20));
INSERT INTO emp VALUES
(1,'amit',45000,'12345678'),(2,'priya',52000,'87654321'),(3,'kiran',61000,'45671234');
CREATE TABLE products(ProductID INT PRIMARY KEY, name VARCHAR(40));
INSERT INTO products VALUES (1,'Laptop'),(2,'Keyboard'),(3,'Monitor');
GO

-- Demo queries

-- CONCAT
SELECT CONCAT(CustomerName,' - ',City)
FROM Customers;

SELECT 'Raj' + NULL;
SELECT CONCAT('Raj', NULL);

-- LEFT and RIGHT
SELECT LEFT(CustomerName,3),
       RIGHT(CustomerName,3)
FROM Customers;

-- SUBSTRING
SELECT SUBSTRING('SQLServer',4,6);
SELECT SUBSTRING('SQL',1,2);

-- CHARINDEX
SELECT CustomerName,
  CHARINDEX('a',CustomerName)
FROM Customers;

SELECT CHARINDEX('@',Email,1)
FROM Customers;

-- PATINDEX
SELECT CustomerName FROM Customers
WHERE PATINDEX('[AEIOU]%',
      LTRIM(CustomerName)) > 0;

SELECT PATINDEX('%raj%','Hello Rajesh');

-- REVERSE
SELECT REVERSE(name) FROM products;

SELECT RIGHT('Raj Kumar',
 CHARINDEX(' ',REVERSE('Raj Kumar'))-1);

-- UPPER and LOWER
SELECT UPPER(CustomerName),
       LOWER(CustomerName)
FROM Customers;

-- Proper Case
SELECT CONCAT(
 UPPER(LEFT(CustomerName,1)),
 LOWER(SUBSTRING(CustomerName,2,
       LEN(CustomerName))))
FROM Customers;

-- LTRIM RTRIM and TRIM
SELECT LTRIM('   Raj'),
       RTRIM('Raj   '),
       TRIM('  Raj  ');

-- LEN and DATALENGTH
SELECT LEN('Raj   '),
       DATALENGTH('Raj   ');

-- ASCII
SELECT CustomerName,
  ASCII(LEFT(CustomerName,1))
FROM Customers;

-- REPLACE
SELECT REPLACE(CustomerName,'a','@')
FROM Customers;

SELECT REPLACE('I love my country',
  'country','India');

-- STUFF and Masking
SELECT STUFF('hello',2,4,'i');
SELECT STUFF('SQLServer',4,6,' DB');
SELECT STUFF(AccountNo,3,4,
  REPLICATE('*',4)) FROM emp;

-- SPACE and REPLICATE
SELECT 'Raj' + SPACE(5) + 'Kumar';
SELECT REPLICATE('*',10);
SELECT REPLICATE('raj',4);

-- Counting Occurrences
SELECT (DATALENGTH('Raj Raj Raj') -
 DATALENGTH(REPLACE('Raj Raj Raj',
  'Raj',''))) / DATALENGTH('Raj');

-- CAST and CONVERT
SELECT CAST('123' AS INT);
SELECT CONVERT(INT,'123');
SELECT CONVERT(VARCHAR,GETDATE(),103);
SELECT TRY_CAST('abc' AS INT);

-- VARCHAR and NVARCHAR
CREATE TABLE Users(
 Name VARCHAR(100),
 GlobalName NVARCHAR(100));

SELECT DATALENGTH('Raj'),
       DATALENGTH(N'Raj');

-- Clean the Data
BEGIN TRAN;
UPDATE Customers SET CustomerName =
 CONCAT(UPPER(LEFT(TRIM(CustomerName),1)),
 LOWER(SUBSTRING(TRIM(CustomerName),2,50)));
SELECT * FROM Customers;
ROLLBACK; -- COMMIT to keep

-- Exercise answers
-- Show each customer name and city as one value
SELECT CONCAT_WS(' - ', CustomerName, City) FROM Customers;
-- Show the first three letters of every product
SELECT LEFT(name,3) FROM products;
-- Find the domain of each email
SELECT SUBSTRING(Email, CHARINDEX('@',Email)+1, LEN(Email)) FROM Customers;
-- List customers whose name starts with a vowel
SELECT CustomerName FROM Customers WHERE PATINDEX('[AEIOU]%', LTRIM(CustomerName)) > 0;
-- Mask the middle four digits of every account
SELECT STUFF(AccountNo,3,4,REPLICATE('*',4)) FROM emp;
-- Clean the customer names and apply proper case
SELECT CONCAT(UPPER(LEFT(TRIM(CustomerName),1)), LOWER(SUBSTRING(TRIM(CustomerName),2,50))) FROM Customers;
-- Count the letter a in every customer name
SELECT CustomerName, DATALENGTH(CustomerName)-DATALENGTH(REPLACE(CustomerName,'a','')) AS CountA FROM Customers;
-- Show salary with two decimal places
SELECT firstname, CAST(Salary AS DECIMAL(16,2)) FROM emp;
