USE TeachingSales;
GO

/* ============================================================
   Answers for the exercises
   ============================================================ */

/* Answer 1: Total sales amount for each category, highest first */
SELECT Category, SUM(UnitPrice * Quantity) AS TotalSales
FROM Sales_Denormalized
GROUP BY Category
ORDER BY TotalSales DESC;
GO

/* Answer 2: Top 3 customers by amount spent, keeping ties */
SELECT TOP 3 WITH TIES CustomerName, SUM(UnitPrice * Quantity) AS TotalAmountSpent
FROM Sales_Denormalized
GROUP BY CustomerName
ORDER BY TotalAmountSpent DESC;
GO

/* Answer 3: Customers who spent more than 20000 */
SELECT CustomerName, SUM(UnitPrice * Quantity) AS TotalAmountSpent
FROM Sales_Denormalized
GROUP BY CustomerName
HAVING SUM(UnitPrice * Quantity) > 20000
ORDER BY TotalAmountSpent DESC;
GO

/* Answer 4: Salesperson with the highest total sales */
SELECT TOP 1 WITH TIES SalespersonName, SUM(UnitPrice * Quantity) AS TotalSales
FROM Sales_Denormalized
GROUP BY SalespersonName
ORDER BY TotalSales DESC;
GO

/* Answer 5: Products that have never been ordered */
SELECT p.ProdName
FROM Prod AS p
WHERE NOT EXISTS (
    SELECT 1 FROM Orders AS o WHERE o.ProdCode = p.ProdCode
);
GO

/* Answer 6: Salespersons whose name ends with a */
SELECT DISTINCT SalespersonName
FROM Sales_Denormalized
WHERE SalespersonName LIKE '%a';
GO
