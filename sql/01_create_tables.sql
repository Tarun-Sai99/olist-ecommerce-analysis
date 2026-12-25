/*
  Step 1: create the database and its tables. SQL Server (T-SQL).

  In Visual Studio Code, with the SQL Server (mssql) extension: open this file,
  press Run (Ctrl+Shift+E), and connect to .\SQLEXPRESS with Windows
  Authentication. Use your own server name if it is different.

  Safe to run again: it drops and recreates only the tables of this project.
*/
IF DB_ID('OlistAnalysis') IS NULL
    CREATE DATABASE OlistAnalysis;
GO
USE OlistAnalysis;
GO

DROP TABLE IF EXISTS dbo.customer_segments, dbo.reviews, dbo.payments, dbo.order_items,
                     dbo.orders, dbo.sellers, dbo.products, dbo.customers;
GO

CREATE TABLE dbo.customers (
    customer_id        char(32)      NOT NULL PRIMARY KEY,  -- new for every order
    customer_unique_id char(32)      NOT NULL,              -- the real person
    zip_prefix         char(5)       NULL,
    city               nvarchar(100) NULL,
    state              char(2)       NULL
);

CREATE TABLE dbo.sellers (
    seller_id  char(32)      NOT NULL PRIMARY KEY,
    zip_prefix char(5)       NULL,
    city       nvarchar(100) NULL,
    state      char(2)       NULL
);

CREATE TABLE dbo.products (
    product_id char(32)       NOT NULL PRIMARY KEY,
    category   nvarchar(100)  NOT NULL,
    weight_g   decimal(10, 1) NULL
);

CREATE TABLE dbo.orders (
    order_id     char(32)     NOT NULL PRIMARY KEY,
    customer_id  char(32)     NOT NULL REFERENCES dbo.customers (customer_id),
    status       varchar(20)  NOT NULL,
    purchased_at datetime2(0) NOT NULL,
    approved_at  datetime2(0) NULL,
    shipped_at   datetime2(0) NULL,
    delivered_at datetime2(0) NULL,
    promised_at  datetime2(0) NOT NULL
);

CREATE TABLE dbo.order_items (
    order_id    char(32)       NOT NULL REFERENCES dbo.orders (order_id),
    item_number int            NOT NULL,
    product_id  char(32)       NOT NULL REFERENCES dbo.products (product_id),
    seller_id   char(32)       NOT NULL REFERENCES dbo.sellers (seller_id),
    price       decimal(10, 2) NOT NULL,
    freight     decimal(10, 2) NOT NULL,
    PRIMARY KEY (order_id, item_number)
);

CREATE TABLE dbo.payments (
    order_id       char(32)       NOT NULL REFERENCES dbo.orders (order_id),
    payment_number int            NOT NULL,
    type           varchar(20)    NOT NULL,
    installments   int            NOT NULL,
    value          decimal(10, 2) NOT NULL,
    PRIMARY KEY (order_id, payment_number)
);

CREATE TABLE dbo.reviews (
    order_id       char(32)     NOT NULL PRIMARY KEY REFERENCES dbo.orders (order_id),
    review_id      char(32)     NOT NULL,
    score          int          NOT NULL CHECK (score BETWEEN 1 AND 5),
    survey_sent_at datetime2(0) NULL,
    answered_at    datetime2(0) NULL
);

-- Customer groups found by k-means in the Colab notebook.
CREATE TABLE dbo.customer_segments (
    customer_unique_id char(32)    NOT NULL PRIMARY KEY,
    segment            varchar(40) NOT NULL
);

CREATE INDEX ix_customers_person ON dbo.customers (customer_unique_id);
CREATE INDEX ix_orders_customer  ON dbo.orders (customer_id);
CREATE INDEX ix_items_product    ON dbo.order_items (product_id);
GO
PRINT 'Tables created. Next: 02_load_data.sql';
