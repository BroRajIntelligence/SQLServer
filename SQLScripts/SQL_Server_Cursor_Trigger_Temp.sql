/* =====================================================================
   SQL SERVER PRACTICAL
   Temp Tables, Table Variables, Computed Columns, Cursors,
   Magic Tables and Triggers
   Needs SQL Server 2016 SP1 or later. Run in SSMS.
   Run SETUP once, then run one section at a time.
   Use a practice server, not a production server.
   ===================================================================== */

/* ---------------- 0. SETUP ---------------- */
IF DB_ID('SqlTeachingDemo') IS NULL
    CREATE DATABASE SqlTeachingDemo;
GO
USE SqlTeachingDemo;
GO
/* Remove the database level trigger if an earlier run left it behind */
IF EXISTS (SELECT 1 FROM sys.triggers WHERE name = 'trg_BlockCreateTable' AND parent_class = 0)
    DROP TRIGGER trg_BlockCreateTable ON DATABASE;
GO
DROP TABLE IF EXISTS dbo.AccountPay, dbo.AccountBalance, dbo.BalanceAudit,
                     dbo.Students, dbo.Invoices, dbo.AuditLog,
                     dbo.Employees, dbo.DeletedEmployeesLog, dbo.Person;
DROP TABLE IF EXISTS HumanResources.Shift;
GO
IF SCHEMA_ID('HumanResources') IS NULL
    EXEC('CREATE SCHEMA HumanResources');
GO

CREATE TABLE dbo.AccountBalance (AcNo INT PRIMARY KEY, Balance DECIMAL(10,2) NOT NULL);
CREATE TABLE dbo.AccountPay
(
    PaymentID INT IDENTITY(1,1) PRIMARY KEY,
    PayDate   DATE NOT NULL,
    AcNo      INT NOT NULL,
    Payment   DECIMAL(10,2) NOT NULL
);
CREATE TABLE dbo.Students (StudentID INT PRIMARY KEY, Name VARCHAR(50), Marks INT);
CREATE TABLE dbo.Invoices
(
    InvoiceID INT PRIMARY KEY, CustomerName VARCHAR(100),
    Amount DECIMAL(10,2), Status VARCHAR(50)
);
CREATE TABLE dbo.AuditLog
(
    LogID INT IDENTITY(1,1) PRIMARY KEY, InvoiceID INT,
    OldStatus VARCHAR(50), NewStatus VARCHAR(50),
    ChangedAt DATETIME DEFAULT GETDATE()
);
CREATE TABLE dbo.Employees (EmployeeID INT PRIMARY KEY, Name VARCHAR(50), Department VARCHAR(50));
CREATE TABLE dbo.DeletedEmployeesLog
(
    LogID INT IDENTITY(1,1) PRIMARY KEY, EmployeeID INT,
    Name VARCHAR(50), Department VARCHAR(50), DeletedAt DATETIME
);
CREATE TABLE HumanResources.Shift
(
    ShiftID INT IDENTITY(1,1) PRIMARY KEY, Name VARCHAR(30),
    StartTime TIME(0), EndTime TIME(0)
);
GO

INSERT INTO dbo.AccountBalance VALUES (1, 100), (2, 150);
INSERT INTO dbo.AccountPay (PayDate, AcNo, Payment)
VALUES ('20210206', 1, 50), ('20210206', 2, 25), ('20210206', 2, 125);
INSERT INTO dbo.Students VALUES (1, 'Alice', 80), (2, 'Bob', 70), (3, 'Charlie', 90);
INSERT INTO dbo.Invoices VALUES
(1, 'Customer A',  8000, 'Pending'), (2, 'Customer B', 15000, 'Pending'),
(3, 'Customer C',  9500, 'Pending'), (4, 'Customer D', 12000, 'Pending');
INSERT INTO dbo.Employees VALUES (1, 'Asha', 'HR'), (2, 'Ravi', 'IT'), (3, 'Meera', 'Sales');
INSERT INTO HumanResources.Shift (Name, StartTime, EndTime)
VALUES ('Day', '07:00', '15:00'), ('Evening', '15:00', '23:00'), ('Night', '23:00', '07:00');
GO

/* ---------------- 1. LOCAL TEMP TABLE ---------------- */
DROP TABLE IF EXISTS #TempTable;
CREATE TABLE #TempTable (ID INT, Name VARCHAR(50));
INSERT INTO #TempTable VALUES (1, 'Alice'), (2, 'Bob');
SELECT * FROM #TempTable;

/* It is stored in tempdb */
SELECT name FROM tempdb.sys.tables WHERE name LIKE '#TempTable%';

/* Create and fill in one step */
DROP TABLE IF EXISTS #Balances;
SELECT * INTO #Balances FROM dbo.AccountBalance;
CREATE NONCLUSTERED INDEX IX_Balances ON #Balances (Balance);
ALTER TABLE #Balances ADD Remarks VARCHAR(50) NULL;
SELECT * FROM #Balances;
GO

/* ---------------- 2. GLOBAL TEMP TABLE ---------------- */
DROP TABLE IF EXISTS ##SharedStudents;
SELECT * INTO ##SharedStudents FROM dbo.Students;
GO
/* Now open a NEW query window and run both lines:
       SELECT * FROM ##SharedStudents;   works
       SELECT * FROM #TempTable;         fails, it belongs to the first window
*/

/* ---------------- 3. TABLE VARIABLE (run the whole block) ---------------- */
DECLARE @TempTable TABLE (ID INT PRIMARY KEY, Name VARCHAR(50));
INSERT INTO @TempTable VALUES (1, 'Alice'), (2, 'Bob');
SELECT * FROM @TempTable;
GO
/* The variable is gone after GO. This line gives an error on purpose. */
SELECT * FROM @TempTable;
GO

/* ---------------- 4. ROLLBACK DIFFERENCE (run the whole block) ---------------- */
DROP TABLE IF EXISTS #T;
CREATE TABLE #T (ID INT);
DECLARE @T TABLE (ID INT);

BEGIN TRANSACTION;
    INSERT INTO #T VALUES (1);
    INSERT INTO @T VALUES (1);
ROLLBACK TRANSACTION;

SELECT COUNT(*) AS TempTableRows     FROM #T;   -- 0
SELECT COUNT(*) AS TableVariableRows FROM @T;   -- 1
GO

/* ---------------- 5. COMPUTED COLUMN ---------------- */
CREATE TABLE dbo.Person
(
    PersonID  INT IDENTITY(1,1) PRIMARY KEY,
    FirstName VARCHAR(50),
    LastName  VARCHAR(50),
    FullName  AS (CONCAT(FirstName, ' ', LastName))
);
INSERT INTO dbo.Person (FirstName, LastName) VALUES ('Anu', 'Nair'), ('John', 'Mathew');
SELECT * FROM dbo.Person;

UPDATE dbo.Person SET LastName = 'Thomas' WHERE PersonID = 2;
SELECT * FROM dbo.Person;   -- FullName changes by itself
GO

/* ---------------- 6. FIRST CURSOR: PRINT NAMES ---------------- */
DECLARE @StudentName VARCHAR(50);
DECLARE student_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT Name FROM dbo.Students ORDER BY StudentID;

OPEN student_cursor;
FETCH NEXT FROM student_cursor INTO @StudentName;
WHILE @@FETCH_STATUS = 0
BEGIN
    PRINT 'Student Name: ' + @StudentName;
    FETCH NEXT FROM student_cursor INTO @StudentName;
END;
CLOSE student_cursor;
DEALLOCATE student_cursor;
GO

/* ---------------- 7. CURSOR: BONUS MARKS ---------------- */
DECLARE @StudentID INT, @CurrentMarks INT;
DECLARE bonus_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT StudentID, Marks FROM dbo.Students;

OPEN bonus_cursor;
FETCH NEXT FROM bonus_cursor INTO @StudentID, @CurrentMarks;
WHILE @@FETCH_STATUS = 0
BEGIN
    UPDATE dbo.Students SET Marks = @CurrentMarks + 5 WHERE StudentID = @StudentID;
    FETCH NEXT FROM bonus_cursor INTO @StudentID, @CurrentMarks;
END;
CLOSE bonus_cursor;
DEALLOCATE bonus_cursor;
SELECT * FROM dbo.Students;   -- 85, 75, 95
/* Same result without a cursor:  UPDATE dbo.Students SET Marks = Marks + 5; */
GO

/* ---------------- 8. THE PAYMENT PROBLEM ---------------- */
SELECT * FROM dbo.AccountBalance;
SELECT * FROM dbo.AccountPay;

BEGIN TRANSACTION;
    UPDATE b SET b.Balance = b.Balance - p.Payment
    FROM dbo.AccountBalance AS b
    JOIN dbo.AccountPay AS p ON p.AcNo = b.AcNo;

    /* Account 2 is updated only once. Usually shows 125.
       Which payment row gets used is not guaranteed. */
    SELECT * FROM dbo.AccountBalance;
ROLLBACK TRANSACTION;
GO

/* ---------------- 9. FIX WITH A CURSOR ---------------- */
DECLARE @AcNo INT, @Pay DECIMAL(10,2);
DECLARE pay_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT AcNo, Payment FROM dbo.AccountPay ORDER BY PaymentID;

OPEN pay_cursor;
FETCH NEXT FROM pay_cursor INTO @AcNo, @Pay;
WHILE @@FETCH_STATUS = 0
BEGIN
    UPDATE dbo.AccountBalance SET Balance = Balance - @Pay WHERE AcNo = @AcNo;
    FETCH NEXT FROM pay_cursor INTO @AcNo, @Pay;
END;
CLOSE pay_cursor;
DEALLOCATE pay_cursor;
SELECT * FROM dbo.AccountBalance;   -- account 1 = 50, account 2 = 0
GO

/* ---------------- 10. FIX WITHOUT A CURSOR (preferred) ---------------- */
UPDATE dbo.AccountBalance SET Balance = CASE AcNo WHEN 1 THEN 100 ELSE 150 END;

UPDATE b SET b.Balance = b.Balance - t.TotalPaid
FROM dbo.AccountBalance AS b
JOIN (SELECT AcNo, SUM(Payment) AS TotalPaid
      FROM dbo.AccountPay GROUP BY AcNo) AS t ON t.AcNo = b.AcNo;
SELECT * FROM dbo.AccountBalance;   -- account 1 = 50, account 2 = 0
GO

/* ---------------- 11. CURSOR IN A STORED PROCEDURE ---------------- */
CREATE OR ALTER PROCEDURE dbo.ProcessPendingInvoices
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InvoiceID INT, @Amount DECIMAL(10,2),
            @OldStatus VARCHAR(50), @NewStatus VARCHAR(50);

    DECLARE invoice_cursor CURSOR LOCAL STATIC FOR
        SELECT InvoiceID, Amount, Status FROM dbo.Invoices WHERE Status = 'Pending';

    OPEN invoice_cursor;
    FETCH NEXT FROM invoice_cursor INTO @InvoiceID, @Amount, @OldStatus;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @Amount > 10000
            SET @NewStatus = 'Requires Approval';
        ELSE
            SET @NewStatus = 'Approved';

        UPDATE dbo.Invoices SET Status = @NewStatus WHERE InvoiceID = @InvoiceID;

        INSERT INTO dbo.AuditLog (InvoiceID, OldStatus, NewStatus)
        VALUES (@InvoiceID, @OldStatus, @NewStatus);

        FETCH NEXT FROM invoice_cursor INTO @InvoiceID, @Amount, @OldStatus;
    END;
    CLOSE invoice_cursor;
    DEALLOCATE invoice_cursor;
END;
GO
EXEC dbo.ProcessPendingInvoices;
SELECT * FROM dbo.Invoices;
SELECT * FROM dbo.AuditLog;
GO

/* ---------------- 12. MAGIC TABLES ---------------- */
CREATE OR ALTER TRIGGER dbo.trg_ShowMagic ON dbo.Students
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SELECT 'inserted' AS MagicTable, * FROM inserted;
    SELECT 'deleted'  AS MagicTable, * FROM deleted;
END;
GO
INSERT INTO dbo.Students VALUES (4, 'Diya', 88);          -- inserted only
UPDATE dbo.Students SET Marks = 92 WHERE StudentID = 4;   -- both
DELETE FROM dbo.Students WHERE StudentID = 4;             -- deleted only
GO
DROP TRIGGER dbo.trg_ShowMagic;
GO

/* ---------------- 13. AUDIT TRIGGER ON DELETE ---------------- */
CREATE OR ALTER TRIGGER dbo.trg_LogDeletedEmployee ON dbo.Employees
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.DeletedEmployeesLog (EmployeeID, Name, Department, DeletedAt)
    SELECT EmployeeID, Name, Department, GETDATE() FROM deleted;
END;
GO
DELETE FROM dbo.Employees WHERE EmployeeID IN (2, 3);
SELECT * FROM dbo.DeletedEmployeesLog;   -- two rows from one DELETE
GO

/* ---------------- 14. TRIGGER THAT BLOCKS INSERT ---------------- */
CREATE OR ALTER TRIGGER HumanResources.trg_BlockShiftInsert ON HumanResources.Shift
AFTER INSERT
AS
BEGIN
    PRINT 'Insert not allowed';
    ROLLBACK TRANSACTION;
END;
GO
/* This raises an error on purpose */
INSERT INTO HumanResources.Shift (Name, StartTime, EndTime) VALUES ('Extra', '10:00', '18:00');
GO
SELECT * FROM HumanResources.Shift;   -- still 3 rows
GO

/* ---------------- 15. BUSINESS RULE: REJECT ABOVE 1 MILLION ---------------- */
CREATE OR ALTER TRIGGER dbo.trg_RejectLargeInvoice ON dbo.Invoices
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE Amount > 1000000)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Amount above 1 million is rejected', 1;
    END
END;
GO
/* This raises an error on purpose */
INSERT INTO dbo.Invoices VALUES (5, 'Customer E', 1500000, 'Pending');
GO
/* Email on threshold needs Database Mail to be configured first. Inside a trigger:
   EXEC msdb.dbo.sp_send_dbmail @profile_name = 'YourProfile',
        @recipients = 'manager@example.com', @subject = 'Large invoice', @body = 'Please review';
*/

/* ---------------- 16. DATABASE LEVEL (DDL) TRIGGER ---------------- */
CREATE TRIGGER trg_BlockCreateTable ON DATABASE
FOR CREATE_TABLE
AS
BEGIN
    PRINT 'Table creation is not allowed';
    ROLLBACK TRANSACTION;
END;
GO
/* This raises an error on purpose */
CREATE TABLE dbo.TestBlocked (ID INT);
GO

/* ---------------- 17. LIST THE TRIGGERS (run before removing the DDL trigger) ---------------- */
SELECT name, type_desc FROM sys.objects WHERE type = 'TR';         -- table triggers only
SELECT name, parent_class_desc, is_disabled FROM sys.triggers;     -- includes database triggers
GO
DROP TRIGGER trg_BlockCreateTable ON DATABASE;                     -- important
GO

/* =====================================================================
   EXERCISES  (try first, answers below)
   1. Reset the balances. Put the total payment of each account into a
      temp table, then update the balances from it.
   2. Add account 3 with balance 500 and payments 100, 150 and 50.
      Run the cursor for account 3. What is the balance?
   3. Write a trigger that records old and new balance on every update.
      Reset account 2 to 150 and run the cursor for account 2.
      How many audit rows do you get?
   ===================================================================== */

/* ---------------- ANSWER 1 ---------------- */
UPDATE dbo.AccountBalance SET Balance = CASE AcNo WHEN 1 THEN 100 ELSE 150 END;
DROP TABLE IF EXISTS #Totals;
SELECT AcNo, SUM(Payment) AS TotalPaid INTO #Totals FROM dbo.AccountPay GROUP BY AcNo;
UPDATE b SET b.Balance = b.Balance - t.TotalPaid
FROM dbo.AccountBalance AS b JOIN #Totals AS t ON t.AcNo = b.AcNo;
SELECT * FROM dbo.AccountBalance;   -- 50 and 0
GO

/* ---------------- ANSWER 2 ---------------- */
INSERT INTO dbo.AccountBalance VALUES (3, 500);
INSERT INTO dbo.AccountPay (PayDate, AcNo, Payment)
VALUES ('20210206', 3, 100), ('20210206', 3, 150), ('20210206', 3, 50);

DECLARE @Pay DECIMAL(10,2);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT Payment FROM dbo.AccountPay WHERE AcNo = 3 ORDER BY PaymentID;
OPEN c;
FETCH NEXT FROM c INTO @Pay;
WHILE @@FETCH_STATUS = 0
BEGIN
    UPDATE dbo.AccountBalance SET Balance = Balance - @Pay WHERE AcNo = 3;
    FETCH NEXT FROM c INTO @Pay;
END;
CLOSE c;
DEALLOCATE c;
SELECT * FROM dbo.AccountBalance WHERE AcNo = 3;   -- 200
GO

/* ---------------- ANSWER 3 ---------------- */
CREATE TABLE dbo.BalanceAudit
(
    LogID INT IDENTITY(1,1) PRIMARY KEY, AcNo INT,
    OldBalance DECIMAL(10,2), NewBalance DECIMAL(10,2), ChangedAt DATETIME
);
GO
UPDATE dbo.AccountBalance SET Balance = 150 WHERE AcNo = 2;
GO
CREATE OR ALTER TRIGGER dbo.trg_BalanceAudit ON dbo.AccountBalance
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.BalanceAudit (AcNo, OldBalance, NewBalance, ChangedAt)
    SELECT d.AcNo, d.Balance, i.Balance, GETDATE()
    FROM deleted AS d JOIN inserted AS i ON i.AcNo = d.AcNo;
END;
GO
DECLARE @Pay DECIMAL(10,2);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT Payment FROM dbo.AccountPay WHERE AcNo = 2 ORDER BY PaymentID;
OPEN c;
FETCH NEXT FROM c INTO @Pay;
WHILE @@FETCH_STATUS = 0
BEGIN
    UPDATE dbo.AccountBalance SET Balance = Balance - @Pay WHERE AcNo = 2;
    FETCH NEXT FROM c INTO @Pay;
END;
CLOSE c;
DEALLOCATE c;
SELECT * FROM dbo.BalanceAudit;   -- 2 rows: 150 to 125, then 125 to 0
GO
