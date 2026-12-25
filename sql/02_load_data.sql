/*
  Step 2: load the cleaned CSV files made by the Colab notebook.

  If the project is not in C:\olist-project, change @folder below. Keep the
  backslash at the end. Safe to run again: the tables are emptied first.
*/
USE OlistAnalysis;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @folder nvarchar(200) = N'C:\olist-project\data\clean\';

BEGIN TRANSACTION;

-- Tables that point to others are emptied first.
DELETE FROM dbo.customer_segments;
DELETE FROM dbo.reviews;
DELETE FROM dbo.payments;
DELETE FROM dbo.order_items;
DELETE FROM dbo.orders;
DELETE FROM dbo.sellers;
DELETE FROM dbo.products;
DELETE FROM dbo.customers;

-- BULK INSERT does not accept a variable as file name, so each command is
-- built as text. Order matters: customers must exist before their orders.
DECLARE @tables TABLE (step int IDENTITY, name sysname);
INSERT INTO @tables (name)
VALUES ('customers'), ('sellers'), ('products'), ('orders'),
       ('order_items'), ('payments'), ('reviews'), ('customer_segments');

DECLARE @step int = 1, @name sysname, @sql nvarchar(max);
WHILE @step <= (SELECT MAX(step) FROM @tables)
BEGIN
    SELECT @name = name FROM @tables WHERE step = @step;
    SET @sql = N'BULK INSERT dbo.' + QUOTENAME(@name)
             + N' FROM ''' + REPLACE(@folder + @name, '''', '''''') + N'.csv'''
             + N' WITH (FIRSTROW = 2, FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'','
             + N' CHECK_CONSTRAINTS, MAXERRORS = 0, TABLOCK);';
    EXEC sys.sp_executesql @sql;
    SET @step += 1;
END;

COMMIT TRANSACTION;

-- Every line should say OK.
SELECT t.name AS table_name, t.loaded, t.expected,
       CASE WHEN t.loaded = t.expected THEN 'OK' ELSE 'CHECK' END AS result
FROM (VALUES
    ('customers',         (SELECT COUNT(*) FROM dbo.customers),          99441),
    ('sellers',           (SELECT COUNT(*) FROM dbo.sellers),             3095),
    ('products',          (SELECT COUNT(*) FROM dbo.products),           32951),
    ('orders',            (SELECT COUNT(*) FROM dbo.orders),             99441),
    ('order_items',       (SELECT COUNT(*) FROM dbo.order_items),       112650),
    ('payments',          (SELECT COUNT(*) FROM dbo.payments),          103886),
    ('reviews',           (SELECT COUNT(*) FROM dbo.reviews),            98673),
    ('customer_segments', (SELECT COUNT(*) FROM dbo.customer_segments),  94983)
) AS t (name, loaded, expected);
