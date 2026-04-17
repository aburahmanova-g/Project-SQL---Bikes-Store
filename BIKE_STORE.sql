/* 
   BikeStore BI Project
    */

-- 1. CREATE DATABASE
IF DB_ID('BikeStoreDW') IS NULL
    CREATE DATABASE BikeStoreDW;
GO
USE BikeStoreDW;
GO

-- 2. CREATE SCHEMAS
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name='stg') EXEC('CREATE SCHEMA stg');
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name='production') EXEC('CREATE SCHEMA production');
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name='reporting') EXEC('CREATE SCHEMA reporting');
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name='audit') EXEC('CREATE SCHEMA audit');
GO

/* 
   3. STAGING TABLES
  */

DROP TABLE IF EXISTS stg.products;
CREATE TABLE stg.products(
 product_id INT,
 product_name VARCHAR(255),
 brand_id INT,
 category_id INT,
 model_year INT,
 list_price DECIMAL(10,2)
);

DROP TABLE IF EXISTS stg.brands;
CREATE TABLE stg.brands(
 brand_id INT,
 brand_name VARCHAR(255)
);

DROP TABLE IF EXISTS stg.categories;
CREATE TABLE stg.categories(
 category_id INT,
 category_name VARCHAR(255)
);

DROP TABLE IF EXISTS stg.customers;
CREATE TABLE stg.customers(
 customer_id INT,
 first_name VARCHAR(100),
 last_name VARCHAR(100),
 phone VARCHAR(50),
 email VARCHAR(255),
 street VARCHAR(255),
 city VARCHAR(100),
 state VARCHAR(50),
 zip_code VARCHAR(10)
);

DROP TABLE IF EXISTS stg.orders;
CREATE TABLE stg.orders(
 order_id INT,
 customer_id INT,
 order_status INT,
 order_date DATE,
 required_date DATE,
 shipped_date DATE,
 store_id INT,
 staff_id INT
);

DROP TABLE IF EXISTS stg.order_items;
CREATE TABLE stg.order_items(
 order_id INT,
 item_id INT,
 product_id INT,
 quantity INT,
 list_price DECIMAL(10,2),
 discount DECIMAL(4,2)
);

DROP TABLE IF EXISTS stg.stores;
CREATE TABLE stg.stores(
 store_id INT,
 store_name VARCHAR(255),
 phone VARCHAR(50),
 email VARCHAR(255),
 street VARCHAR(255),
 city VARCHAR(100),
 state VARCHAR(50),
 zip_code VARCHAR(10)
);

DROP TABLE IF EXISTS stg.staffs;
CREATE TABLE stg.staffs(
 staff_id INT,
 first_name VARCHAR(100),
 last_name VARCHAR(100),
 email VARCHAR(255),
 phone VARCHAR(50),
 active INT,
 store_id INT,
 manager_id INT
);

DROP TABLE IF EXISTS stg.stocks;
CREATE TABLE stg.stocks(
 store_id INT,
 product_id INT,
 quantity INT
);

GO

/* 
   4. BULK INSERT FROM CSV
    */

BULK INSERT stg.products FROM 'C:\BikeStoreData\products.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');

BULK INSERT stg.brands FROM 'C:\BikeStoreData\brands.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');

BULK INSERT stg.categories FROM 'C:\BikeStoreData\categories.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');
BULK INSERT stg.customers FROM 'C:\BikeStoreData\customers.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');

BULK INSERT stg.orders FROM 'C:\BikeStoreData\orders.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');
select * FROM stg.staffs
BULK INSERT stg.order_items FROM 'C:\BikeStoreData\order_items.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');

BULK INSERT stg.stores FROM 'C:\BikeStoreData\stores.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');

BULK INSERT stg.staffs FROM 'C:\BikeStoreData\staffs.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');

BULK INSERT stg.stocks FROM 'C:\BikeStoreData\stocks.csv'
WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='\n');


/* 
   5. PRODUCTION TABLES
    */

DROP TABLE IF EXISTS production.categories;
CREATE TABLE production.categories(
 category_id INT PRIMARY KEY,
 category_name VARCHAR(255)
);

DROP TABLE IF EXISTS production.brands;
CREATE TABLE production.brands(
 brand_id INT PRIMARY KEY,
 brand_name VARCHAR(255)
);

DROP TABLE IF EXISTS production.products;
CREATE TABLE production.products(
 product_id INT PRIMARY KEY,
 product_name VARCHAR(255),
 brand_id INT,
 category_id INT,
 model_year INT,
 list_price DECIMAL(10,2),
 FOREIGN KEY (brand_id) REFERENCES production.brands(brand_id),
 FOREIGN KEY (category_id) REFERENCES production.categories(category_id)
);

DROP TABLE IF EXISTS production.customers;
CREATE TABLE production.customers(
 customer_id INT PRIMARY KEY,
 first_name VARCHAR(100),
 last_name VARCHAR(100),
 email VARCHAR(255),
 city VARCHAR(100),
 state VARCHAR(50)
);

DROP TABLE IF EXISTS production.stores;
CREATE TABLE production.stores(
 store_id INT PRIMARY KEY,
 store_name VARCHAR(255),
 city VARCHAR(100),
 state VARCHAR(50)
);

DROP TABLE IF EXISTS production.staffs;
CREATE TABLE production.staffs(
 staff_id INT PRIMARY KEY,
 first_name VARCHAR(100),
 last_name VARCHAR(100),
 store_id INT
);

DROP TABLE IF EXISTS production.orders;
CREATE TABLE production.orders(
 order_id INT PRIMARY KEY,
 customer_id INT,
 order_date DATE,
 store_id INT,
 staff_id INT,
 FOREIGN KEY(customer_id) REFERENCES production.customers(customer_id)
);

DROP TABLE IF EXISTS production.order_items;
CREATE TABLE production.order_items(
 order_id INT,
 product_id INT,
 quantity INT,
 list_price DECIMAL(10,2),
 discount DECIMAL(4,2)
);

DROP TABLE IF EXISTS production.stocks;
CREATE TABLE production.stocks(
 store_id INT,
 product_id INT,
 quantity INT
);

GO

/* 
   6. LOAD DATA FROM STAGING
    */

INSERT INTO production.brands SELECT * FROM stg.brands;
INSERT INTO production.categories SELECT * FROM stg.categories;
INSERT INTO production.products SELECT * FROM stg.products;

INSERT INTO production.customers
SELECT customer_id,first_name,last_name,email,city,state
FROM stg.customers;

INSERT INTO production.stores
SELECT store_id,store_name,city,state
FROM stg.stores;

INSERT INTO production.staffs
SELECT staff_id,first_name,last_name,store_id
FROM stg.staffs;

INSERT INTO production.orders
SELECT order_id,customer_id,order_date,store_id,staff_id
FROM stg.orders;

INSERT INTO production.order_items
SELECT order_id,product_id,quantity,list_price,discount
FROM stg.order_items;

INSERT INTO production.stocks
SELECT * FROM stg.stocks;

GO

/* 
   7. AUDIT TABLE
    */

DROP TABLE IF EXISTS audit.etl_log;
CREATE TABLE audit.etl_log(
 log_id INT IDENTITY(1,1) PRIMARY KEY,
 load_time DATETIME DEFAULT GETDATE(),
 table_name VARCHAR(100),
 rows_loaded INT
);

GO

/* 
   8. VIEWS (BI REPORTS)
    */

CREATE OR ALTER VIEW reporting.vw_StoreSalesSummary AS
SELECT
 o.store_id,
 SUM(oi.quantity*oi.list_price*(1-oi.discount)) revenue,
 COUNT(DISTINCT o.order_id) orders_count,
 AVG(oi.quantity*oi.list_price) avg_order_value
FROM production.orders o
JOIN production.order_items oi ON o.order_id=oi.order_id
GROUP BY o.store_id;

GO

CREATE OR ALTER VIEW reporting.vw_TopSellingProducts AS
SELECT
 p.product_name,
 SUM(oi.quantity) total_sold
FROM production.order_items oi
JOIN production.products p ON oi.product_id=p.product_id
GROUP BY p.product_name;

GO

CREATE OR ALTER VIEW reporting.vw_InventoryStatus AS
SELECT *
FROM production.stocks
WHERE quantity < 10;

GO

CREATE OR ALTER VIEW reporting.vw_StaffPerformance AS
SELECT
 o.staff_id,
 COUNT(o.order_id) orders_handled,
 SUM(oi.quantity*oi.list_price) revenue
FROM production.orders o
JOIN production.order_items oi ON o.order_id=oi.order_id
GROUP BY o.staff_id;

GO

CREATE OR ALTER VIEW reporting.vw_RegionalTrends AS
SELECT
 c.state,
 SUM(oi.quantity*oi.list_price) revenue
FROM production.orders o
JOIN production.customers c ON o.customer_id=c.customer_id
JOIN production.order_items oi ON o.order_id=oi.order_id
GROUP BY c.state;

GO

CREATE OR ALTER VIEW reporting.vw_SalesByCategory AS
SELECT
 cat.category_name,
 SUM(oi.quantity*oi.list_price) revenue
FROM production.order_items oi
JOIN production.products p ON oi.product_id=p.product_id
JOIN production.categories cat ON p.category_id=cat.category_id
GROUP BY cat.category_name;

GO

/* 
   9. STORED PROCEDURES
    */

CREATE OR ALTER PROCEDURE sp_CalculateStoreKPI
@StoreID INT
AS
BEGIN
 SELECT
  SUM(oi.quantity*oi.list_price*(1-oi.discount)) revenue,
  COUNT(DISTINCT o.order_id) orders
 FROM production.orders o
 JOIN production.order_items oi ON o.order_id=oi.order_id
 WHERE o.store_id=@StoreID;
END
GO

CREATE OR ALTER PROCEDURE sp_GenerateRestockList
AS
BEGIN
 SELECT * FROM production.stocks
 WHERE quantity < 10;
END
GO

CREATE OR ALTER PROCEDURE sp_CompareSalesYearOverYear
@Year1 INT,
@Year2 INT
AS
BEGIN
 SELECT
  YEAR(o.order_date) sales_year,
  SUM(oi.quantity*oi.list_price) revenue
 FROM production.orders o
 JOIN production.order_items oi ON o.order_id=oi.order_id
 WHERE YEAR(o.order_date) IN (@Year1,@Year2)
 GROUP BY YEAR(o.order_date);
END
GO

CREATE OR ALTER PROCEDURE sp_GetCustomerProfile
@CustomerID INT
AS
BEGIN
 SELECT
  COUNT(DISTINCT o.order_id) orders_count,
  SUM(oi.quantity*oi.list_price) total_spent
 FROM production.orders o
 JOIN production.order_items oi ON o.order_id=oi.order_id
 WHERE o.customer_id=@CustomerID;
END
GO

/* 
   10. TEST QUERIES
    */

SELECT * FROM reporting.vw_StoreSalesSummary;
SELECT * FROM reporting.vw_TopSellingProducts;

EXEC sp_CalculateStoreKPI 1;
EXEC sp_GetCustomerProfile 5;

-- products → brands
ALTER TABLE production.products
ADD CONSTRAINT FK_products_brands
FOREIGN KEY (brand_id)
REFERENCES production.brands(brand_id);

-- products → categories
ALTER TABLE production.products
ADD CONSTRAINT FK_products_categories
FOREIGN KEY (category_id)
REFERENCES production.categories(category_id);

-- orders → customers
ALTER TABLE production.orders
ADD CONSTRAINT FK_orders_customers
FOREIGN KEY (customer_id)
REFERENCES production.customers(customer_id);

-- orders → stores
ALTER TABLE production.orders
ADD CONSTRAINT FK_orders_stores
FOREIGN KEY (store_id)
REFERENCES production.stores(store_id);

-- orders → staffs
ALTER TABLE production.orders
ADD CONSTRAINT FK_orders_staffs
FOREIGN KEY (staff_id)
REFERENCES production.staffs(staff_id);

-- order_items → products
ALTER TABLE production.order_items
ADD CONSTRAINT FK_orderitems_products
FOREIGN KEY (product_id)
REFERENCES production.products(product_id);

-- stocks → stores
ALTER TABLE production.stocks
ADD CONSTRAINT FK_stocks_stores
FOREIGN KEY (store_id)
REFERENCES production.stores(store_id);

-- stocks → products
ALTER TABLE production.stocks
ADD CONSTRAINT FK_stocks_products
FOREIGN KEY (product_id)
REFERENCES production.products(product_id);

-- staffs → stores
ALTER TABLE production.staffs
ADD CONSTRAINT FK_staffs_stores
FOREIGN KEY (store_id)
REFERENCES production.stores(store_id);

ALTER TABLE production.order_items
ADD CONSTRAINT FK_orderitems_orders
FOREIGN KEY (order_id)
REFERENCES production.orders(order_id);


SELECT oi.order_id
FROM production.order_items oi
LEFT JOIN production.orders o
ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

DELETE oi
FROM production.order_items oi
LEFT JOIN production.orders o
ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

SELECT oi.order_id
FROM production.order_items oi
LEFT JOIN production.orders o
ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

ALTER TABLE production.order_items
ADD CONSTRAINT FK_orderitems_orders
FOREIGN KEY (order_id)
REFERENCES production.orders(order_id);

ALTER TABLE production.order_items
ADD CONSTRAINT FK_orderitems_products
FOREIGN KEY (product_id)
REFERENCES production.products(product_id);

USE BikeStoreDW;
GO

-- удалить таблицы в правильном порядке
DROP TABLE IF EXISTS production.order_items;
DROP TABLE IF EXISTS production.orders;
DROP TABLE IF EXISTS production.stocks;
DROP TABLE IF EXISTS production.staffs;
DROP TABLE IF EXISTS production.customers;
DROP TABLE IF EXISTS production.products;
DROP TABLE IF EXISTS production.categories;
DROP TABLE IF EXISTS production.brands;
DROP TABLE IF EXISTS production.stores;


-- STORES


CREATE TABLE production.stores(
store_id INT PRIMARY KEY,
store_name VARCHAR(255),
city VARCHAR(100),
state VARCHAR(100)
);


-- BRANDS


CREATE TABLE production.brands(
brand_id INT PRIMARY KEY,
brand_name VARCHAR(255)
);


-- CATEGORIES


CREATE TABLE production.categories(
category_id INT PRIMARY KEY,
category_name VARCHAR(255)
);


-- PRODUCTS


CREATE TABLE production.products(
product_id INT PRIMARY KEY,
product_name VARCHAR(255),
brand_id INT,
category_id INT,
model_year INT,
list_price DECIMAL(10,2),

CONSTRAINT FK_products_brands
FOREIGN KEY (brand_id)
REFERENCES production.brands(brand_id),

CONSTRAINT FK_products_categories
FOREIGN KEY (category_id)
REFERENCES production.categories(category_id)
);


-- CUSTOMERS


CREATE TABLE production.customers(
customer_id INT PRIMARY KEY,
first_name VARCHAR(100),
last_name VARCHAR(100),
email VARCHAR(255),
city VARCHAR(100),
state VARCHAR(100)
);


-- STAFFS


CREATE TABLE production.staffs(
staff_id INT PRIMARY KEY,
first_name VARCHAR(100),
last_name VARCHAR(100),
store_id INT,

CONSTRAINT FK_staffs_stores
FOREIGN KEY (store_id)
REFERENCES production.stores(store_id)
);


-- ORDERS


CREATE TABLE production.orders(
order_id INT PRIMARY KEY,
customer_id INT,
order_date DATE,
store_id INT,
staff_id INT,

CONSTRAINT FK_orders_customers
FOREIGN KEY (customer_id)
REFERENCES production.customers(customer_id),

CONSTRAINT FK_orders_stores
FOREIGN KEY (store_id)
REFERENCES production.stores(store_id),

CONSTRAINT FK_orders_staffs
FOREIGN KEY (staff_id)
REFERENCES production.staffs(staff_id)
);


-- ORDER ITEMS


CREATE TABLE production.order_items(
order_id INT,
product_id INT,
quantity INT,
list_price DECIMAL(10,2),
discount DECIMAL(4,2),

CONSTRAINT PK_order_items
PRIMARY KEY(order_id, product_id),

CONSTRAINT FK_orderitems_orders
FOREIGN KEY(order_id)
REFERENCES production.orders(order_id),

CONSTRAINT FK_orderitems_products
FOREIGN KEY(product_id)
REFERENCES production.products(product_id)
);


-- STOCKS


CREATE TABLE production.stocks(
store_id INT,
product_id INT,
quantity INT,

CONSTRAINT PK_stocks
PRIMARY KEY(store_id, product_id),

CONSTRAINT FK_stocks_stores
FOREIGN KEY(store_id)
REFERENCES production.stores(store_id),

CONSTRAINT FK_stocks_products
FOREIGN KEY(product_id)
REFERENCES production.products(product_id)
);

SELECT 
    fk.name AS FK_name,
    OBJECT_NAME(fk.parent_object_id) AS table_name
FROM sys.foreign_keys fk
WHERE SCHEMA_NAME(schema_id) = 'production';