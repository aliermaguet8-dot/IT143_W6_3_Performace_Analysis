/*******************************************************************************
 IT 143 - Deliverable W6.3: Performance Analysis
 Author:   David Alier Maguet Alier
 Purpose:  Generate poorly performing queries on non-indexed character columns,
           capture the Missing Index recommendation from the execution plan,
           create the recommended index, and compare Estimated Subtree Cost
           and logical reads before and after.

 HOW TO USE
   1. In SSMS, pick your AdventureWorks database in the toolbar dropdown
      (no USE statement here, so the script works whatever your copy is named).
   2. Turn on "Include Actual Execution Plan" (Ctrl+M).
   3. Run each BEFORE query, note the green "Missing Index" text and the
      Estimated Subtree Cost (hover over the SELECT operator).
   4. Right-click the plan > Missing Index Details to see the recommendation,
      then run the CREATE INDEX step.
   5. Re-run the query and compare cost, logical reads and elapsed time.

 CLEAN START: each exercise first drops any user-created nonclustered index
 that leads with the filtered column, so the BEFORE query really is unindexed
 (even if you earlier created an index with a different name).
*******************************************************************************/

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

/*==============================================================================
 EXERCISE 1: Person.Address filtered by City (unindexed character column)
==============================================================================*/

-- Clean start
DECLARE @sql nvarchar(max) = N'';
SELECT @sql += N'DROP INDEX ' + QUOTENAME(i.name) + N' ON Person.Address;'
FROM   sys.indexes i
JOIN   sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.key_ordinal = 1
JOIN   sys.columns c        ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE  i.object_id = OBJECT_ID('Person.Address')
  AND  i.type = 2 AND i.is_unique = 0 AND i.is_primary_key = 0
  AND  c.name = 'City';
EXEC sys.sp_executesql @sql;
GO

-- 1A. BEFORE
SELECT  pa.AddressID, pa.AddressLine1, pa.City, pa.PostalCode
FROM    Person.Address AS pa
WHERE   pa.City = 'Bothell';
GO
-- Expect: Clustered Index Scan + Missing Index warning. Record Estimated Subtree Cost.

-- 1B. CREATE the recommended index
CREATE NONCLUSTERED INDEX IX_Address_City
ON Person.Address (City)
INCLUDE (AddressLine1, PostalCode);
GO

-- 1C. AFTER
SELECT  pa.AddressID, pa.AddressLine1, pa.City, pa.PostalCode
FROM    Person.Address AS pa
WHERE   pa.City = 'Bothell';
GO
-- Expect: Index Seek, no warning, lower cost.


/*==============================================================================
 EXERCISE 2: Sales.SalesOrderHeader filtered by PurchaseOrderNumber
 (replaces the Person.LastName example, because AdventureWorks already ships
  an index on LastName, so no missing index recommendation appears there)
==============================================================================*/

-- Clean start
DECLARE @sql nvarchar(max) = N'';
SELECT @sql += N'DROP INDEX ' + QUOTENAME(i.name) + N' ON Sales.SalesOrderHeader;'
FROM   sys.indexes i
JOIN   sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.key_ordinal = 1
JOIN   sys.columns c        ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE  i.object_id = OBJECT_ID('Sales.SalesOrderHeader')
  AND  i.type = 2 AND i.is_unique = 0 AND i.is_primary_key = 0
  AND  c.name = 'PurchaseOrderNumber';
EXEC sys.sp_executesql @sql;
GO

-- 2A. BEFORE
SELECT  soh.SalesOrderID, soh.OrderDate, soh.PurchaseOrderNumber, soh.TotalDue
FROM    Sales.SalesOrderHeader AS soh
WHERE   soh.PurchaseOrderNumber = 'PO522145787';
GO

-- 2B. CREATE the recommended index
CREATE NONCLUSTERED INDEX IX_SalesOrderHeader_PurchaseOrderNumber
ON Sales.SalesOrderHeader (PurchaseOrderNumber)
INCLUDE (OrderDate, TotalDue);
GO

-- 2C. AFTER
SELECT  soh.SalesOrderID, soh.OrderDate, soh.PurchaseOrderNumber, soh.TotalDue
FROM    Sales.SalesOrderHeader AS soh
WHERE   soh.PurchaseOrderNumber = 'PO522145787';
GO


/*==============================================================================
 EXERCISE 3: Production.Product filtered by Color
==============================================================================*/

-- Clean start
DECLARE @sql nvarchar(max) = N'';
SELECT @sql += N'DROP INDEX ' + QUOTENAME(i.name) + N' ON Production.Product;'
FROM   sys.indexes i
JOIN   sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.key_ordinal = 1
JOIN   sys.columns c        ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE  i.object_id = OBJECT_ID('Production.Product')
  AND  i.type = 2 AND i.is_unique = 0 AND i.is_primary_key = 0
  AND  c.name = 'Color';
EXEC sys.sp_executesql @sql;
GO

-- 3A. BEFORE
SELECT  pr.ProductID, pr.Name, pr.Color, pr.ListPrice
FROM    Production.Product AS pr
WHERE   pr.Color = 'Black';
GO

-- 3B. CREATE the recommended index
CREATE NONCLUSTERED INDEX IX_Product_Color
ON Production.Product (Color)
INCLUDE (Name, ListPrice);
GO

-- 3C. AFTER
SELECT  pr.ProductID, pr.Name, pr.Color, pr.ListPrice
FROM    Production.Product AS pr
WHERE   pr.Color = 'Black';
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/*==============================================================================
 OPTIONAL CLEAN-UP (uncomment to remove the practice indexes)
==============================================================================*/
-- DROP INDEX IX_Address_City                         ON Person.Address;
-- DROP INDEX IX_SalesOrderHeader_PurchaseOrderNumber ON Sales.SalesOrderHeader;
-- DROP INDEX IX_Product_Color                        ON Production.Product;
