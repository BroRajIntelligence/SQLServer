/* Transactions and Errors : practical script (SQL Server 2017 or later)
   Run one section at a time (select the block and press F5). */

---------------- 0. SETUP (run again any time to reset) ----------------
IF DB_ID('TeachingDemo') IS NULL CREATE DATABASE TeachingDemo;
GO
USE TeachingDemo;
GO
IF @@TRANCOUNT > 0 ROLLBACK;
DROP TABLE IF EXISTS Contacts, BankAccounts, TryDemo, CountrySales, RegionSales, Sales, tab;
GO
CREATE TABLE BankAccounts (
    AccountNumber INT PRIMARY KEY,
    HolderName    VARCHAR(50),
    Balance       DECIMAL(10,2) CONSTRAINT CK_Balance CHECK (Balance >= 0)
);
INSERT INTO BankAccounts VALUES (1001,'Alice',1000.00), (1002,'Bob',500.00);

CREATE TABLE Contacts (
    AccountNumber INT PRIMARY KEY REFERENCES BankAccounts(AccountNumber),
    Mobile VARCHAR(20), HomePhone VARCHAR(20), Email VARCHAR(50)
);
INSERT INTO Contacts VALUES (1001,'9000000001',NULL,'alice@mail.com'), (1002,NULL,NULL,'bob@mail.com');

CREATE TABLE TryDemo (id INT PRIMARY KEY);

CREATE TABLE CountrySales (country VARCHAR(20), region VARCHAR(20), sales INT);
INSERT INTO CountrySales VALUES ('US','NA',1000), ('UK','Europe',2000), ('Canada','NA',200);

CREATE TABLE Sales (SaleID INT IDENTITY(1,1) PRIMARY KEY, Product VARCHAR(20), [Month] VARCHAR(3), Amount INT);
INSERT INTO Sales (Product,[Month],Amount) VALUES
('Laptop','Jan',500), ('Laptop','Feb',700), ('Mouse','Jan',50), ('Mouse','Feb',80);

CREATE TABLE tab (name VARCHAR(10), id INT);
INSERT INTO tab VALUES ('A',1), ('A',2), ('B',3), ('A',4), ('B',5);
GO

---------------- 1. TRANSACTION SYNTAX ----------------
BEGIN TRANSACTION;
    UPDATE BankAccounts SET Balance = Balance + 100 WHERE AccountNumber = 1001;
    SELECT @@TRANCOUNT AS OpenTransactions;
    SELECT * FROM BankAccounts;   -- Alice shows 1100
ROLLBACK;
SELECT * FROM BankAccounts;       -- back to 1000
GO

---------------- 2. MONEY TRANSFER: BEGIN / COMMIT / ROLLBACK ----------------
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE BankAccounts SET Balance = Balance - 200 WHERE AccountNumber = 1001;
    IF @@ROWCOUNT = 0 THROW 50010, 'Sender account not found', 1;
    UPDATE BankAccounts SET Balance = Balance + 200 WHERE AccountNumber = 1002;
    IF @@ROWCOUNT = 0 THROW 50011, 'Receiver account not found', 1;
    COMMIT;
    PRINT 'Transaction Successful';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'Transaction Failed: ' + ERROR_MESSAGE();
END CATCH;
SELECT * FROM BankAccounts;       -- 800 and 700
GO
-- Failure demo: Bob is credited first, then the CHECK constraint stops the debit
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE BankAccounts SET Balance = Balance + 5000 WHERE AccountNumber = 1002;
    UPDATE BankAccounts SET Balance = Balance - 5000 WHERE AccountNumber = 1001;
    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'Transaction Failed: ' + ERROR_MESSAGE();
END CATCH;
SELECT * FROM BankAccounts;       -- unchanged
GO

---------------- 3. ISOLATION (needs two query windows) ----------------
-- Window 1:  BEGIN TRAN; UPDATE BankAccounts SET Balance = Balance + 1 WHERE AccountNumber = 1001;
-- Window 2:  USE TeachingDemo; SELECT * FROM BankAccounts WHERE AccountNumber = 1001;
--            (waits under default locking READ COMMITTED)
-- Window 1:  ROLLBACK;   -- Window 2 now returns

---------------- 4. TRY CATCH ----------------
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO TryDemo VALUES (1);
    INSERT INTO TryDemo VALUES (1);   -- duplicate key
    COMMIT TRAN;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Num, ERROR_SEVERITY() AS Severity,
           ERROR_STATE() AS State, ERROR_LINE() AS Line, ERROR_MESSAGE() AS Message;
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
END CATCH;
SELECT * FROM TryDemo;            -- empty
GO

---------------- 5. @@ERROR ----------------
INSERT INTO TryDemo VALUES (1);
GO
DECLARE @err INT;
INSERT INTO TryDemo VALUES (1);   -- fails on purpose
SET @err = @@ERROR;
IF @err = 0 PRINT 'Success';
ELSE PRINT 'Failed with error ' + CAST(@err AS VARCHAR(10));
GO

---------------- 6. RAISERROR AND CUSTOM MESSAGES ----------------
RAISERROR ('statement failed custom message', 16, 1);
GO
BEGIN TRY
    SELECT 1;
    RAISERROR ('Custom error', 16, 1);
END TRY
BEGIN CATCH
    PRINT ERROR_MESSAGE();
END CATCH;
GO
-- Needs sysadmin or serveradmin permission
EXEC sp_addmessage @msgnum = 50001, @severity = 16,
     @msgtext = 'Insufficient balance in account %d', @replace = 'replace';
GO
RAISERROR (50001, 16, 1, 1001);
GO

---------------- 7. ISNULL, COALESCE, IIF ----------------
SELECT AccountNumber, ISNULL(Mobile,'No mobile') AS Mobile,
       COALESCE(Mobile, HomePhone, Email) AS BestContact
FROM Contacts;
SELECT IIF(5 < 10, 5, 10) AS NumberResult, IIF(5 < 10, 'yes', 'no') AS TextResult;
GO

---------------- 8. PIVOT ----------------
SELECT country, [NA], [Europe]
FROM (SELECT country, region, sales FROM CountrySales) AS s
PIVOT (SUM(sales) FOR region IN ([NA],[Europe])) AS pvt;

SELECT *
FROM (SELECT Product, [Month], Amount FROM Sales) AS SourceTable
PIVOT (SUM(Amount) FOR [Month] IN ([Jan],[Feb])) AS PivotTable;
GO

---------------- 9. DYNAMIC PIVOT ----------------
DECLARE @columns NVARCHAR(MAX), @sql NVARCHAR(MAX);
SELECT @columns = STRING_AGG(CAST(QUOTENAME([Month]) AS NVARCHAR(MAX)), ',')
                  WITHIN GROUP (ORDER BY FirstID)
FROM (SELECT [Month], MIN(SaleID) AS FirstID FROM Sales GROUP BY [Month]) AS m;

SET @sql = N'SELECT Product, ' + @columns + N'
FROM (SELECT Product, [Month], Amount FROM Sales) AS s
PIVOT (SUM(Amount) FOR [Month] IN (' + @columns + N')) AS p;';
PRINT @sql;
EXEC sp_executesql @sql;
GO

---------------- 10. PIVOT WITH COUNT ----------------
SELECT *
FROM (SELECT name, id FROM tab) AS t
PIVOT (COUNT(id) FOR name IN ([A],[B])) AS pivot_tab;
GO

---------------- 11. UNPIVOT ----------------
DROP TABLE IF EXISTS RegionSales;
SELECT country, [NA], [Europe] INTO RegionSales
FROM (SELECT country, region, sales FROM CountrySales) AS s
PIVOT (SUM(sales) FOR region IN ([NA],[Europe])) AS pvt;

SELECT country, region, sales
FROM RegionSales
UNPIVOT (sales FOR region IN ([NA],[Europe])) AS u;
GO

---------------- 12. EXERCISE ANSWERS ----------------
-- Q1 Transfer 100 from Bob to Alice
BEGIN TRY
    BEGIN TRAN;
    UPDATE BankAccounts SET Balance = Balance - 100 WHERE AccountNumber = 1002;
    UPDATE BankAccounts SET Balance = Balance + 100 WHERE AccountNumber = 1001;
    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT ERROR_MESSAGE();
END CATCH;
GO
-- Q2 Transfer 5000 and handle the error
BEGIN TRY
    BEGIN TRAN;
    UPDATE BankAccounts SET Balance = Balance - 5000 WHERE AccountNumber = 1001;
    UPDATE BankAccounts SET Balance = Balance + 5000 WHERE AccountNumber = 1002;
    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT ERROR_MESSAGE();
END CATCH;
GO
-- Q3 First available contact
SELECT b.HolderName, COALESCE(c.Mobile, c.HomePhone, c.Email, 'No contact') AS Contact
FROM BankAccounts b LEFT JOIN Contacts c ON c.AccountNumber = b.AccountNumber;
-- Q4 High or Low
SELECT HolderName, Balance, IIF(Balance >= 700, 'High', 'Low') AS Level FROM BankAccounts;
-- Q5 Countries per region
SELECT [NA], [Europe]
FROM (SELECT country, region FROM CountrySales) AS s
PIVOT (COUNT(country) FOR region IN ([NA],[Europe])) AS p;
-- Q6 Back to rows
SELECT country, region, sales FROM RegionSales
UNPIVOT (sales FOR region IN ([NA],[Europe])) AS u;
GO
