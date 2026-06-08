-- ============================================================
-- 1. Создание базы данных (с проверкой существования)
-- ============================================================
USE master;
GO

IF EXISTS (SELECT name FROM sys.databases WHERE name = N'VelosipedDrive')
BEGIN
    ALTER DATABASE VelosipedDrive SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE VelosipedDrive;
END
GO

CREATE DATABASE VelosipedDrive;
GO

USE VelosipedDrive;
GO

-- ============================================================
-- 2. Таблицы (3 нормальная форма, ссылочная целостность)
-- ============================================================

-- Роли пользователей
CREATE TABLE Roles (
    RoleID   INT IDENTITY(1,1) PRIMARY KEY,
    RoleName NVARCHAR(50) NOT NULL UNIQUE
);

-- Клиенты (физические лица)
CREATE TABLE Customers (
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    FirstName  NVARCHAR(50)  NOT NULL,
    LastName   NVARCHAR(50)  NOT NULL,
    Email      NVARCHAR(100) NOT NULL UNIQUE,
    Phone      NVARCHAR(20)  NULL,
    Address    NVARCHAR(200) NULL,
    City       NVARCHAR(50)  NULL,
    PostalCode NVARCHAR(20)  NULL,
    Country    NVARCHAR(50)  NULL
);

-- Сотрудники (менеджеры и администраторы)
CREATE TABLE Employees (
    EmployeeID INT IDENTITY(1,1) PRIMARY KEY,
    FirstName  NVARCHAR(50)  NOT NULL,
    LastName   NVARCHAR(50)  NOT NULL,
    Title      NVARCHAR(50)  NULL,
    BirthDate  DATE          NULL,
    HireDate   DATE          NULL,
    Phone      NVARCHAR(20)  NULL,
    Email      NVARCHAR(100) NULL UNIQUE
);

-- Пользователи системы (для входа)
CREATE TABLE Users (
    UserID       INT IDENTITY(1,1) PRIMARY KEY,
    Login        NVARCHAR(50)  NOT NULL UNIQUE,
    PasswordHash NVARCHAR(128) NOT NULL,   -- хеш пароля (SHA2_256)
    RoleID       INT           NOT NULL,
    CustomerID   INT           NULL,
    EmployeeID   INT           NULL,
    CONSTRAINT FK_Users_Roles FOREIGN KEY (RoleID) REFERENCES Roles(RoleID),
    CONSTRAINT FK_Users_Customers FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
    CONSTRAINT FK_Users_Employees FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID),
    CONSTRAINT CK_User_Reference CHECK (
        (RoleID = 2 AND CustomerID IS NOT NULL AND EmployeeID IS NULL) OR   -- Customer
        (RoleID IN (3,4) AND EmployeeID IS NOT NULL AND CustomerID IS NULL) OR -- Manager/Admin
        (RoleID = 1 AND CustomerID IS NULL AND EmployeeID IS NULL)          -- Guest (не используется, но для полноты)
    )
);

-- Категории товаров
CREATE TABLE Categories (
    CategoryID   INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName NVARCHAR(50)  NOT NULL,
    Description  NVARCHAR(200) NULL
);

-- Поставщики
CREATE TABLE Suppliers (
    SupplierID   INT IDENTITY(1,1) PRIMARY KEY,
    SupplierName NVARCHAR(100) NOT NULL,
    ContactName  NVARCHAR(100) NULL,
    ContactEmail NVARCHAR(100) NULL,
    Phone        NVARCHAR(20)  NULL,
    Address      NVARCHAR(200) NULL
);

-- Товары (велосипеды, аксессуары)
CREATE TABLE Products (
    ProductID     INT IDENTITY(1,1) PRIMARY KEY,
    ProductName   NVARCHAR(100)   NOT NULL,
    CategoryID    INT              NULL,
    SupplierID    INT              NULL,
    UnitPrice     DECIMAL(10,2)    NOT NULL CHECK (UnitPrice >= 0),
    UnitsInStock  SMALLINT         NOT NULL DEFAULT 0,
    ReorderLevel  SMALLINT         NOT NULL DEFAULT 10,
    Discontinued  BIT              NOT NULL DEFAULT 0,
    CONSTRAINT FK_Products_Categories FOREIGN KEY (CategoryID) REFERENCES Categories(CategoryID),
    CONSTRAINT FK_Products_Suppliers  FOREIGN KEY (SupplierID)  REFERENCES Suppliers(SupplierID)
);

-- Службы доставки
CREATE TABLE Shippers (
    ShipperID   INT IDENTITY(1,1) PRIMARY KEY,
    ShipperName NVARCHAR(100) NOT NULL,
    Phone       NVARCHAR(20)  NULL
);

-- Заказы
CREATE TABLE Orders (
    OrderID        INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID     INT               NOT NULL,
    EmployeeID     INT               NOT NULL,
    OrderDate      DATETIME2(0)      NOT NULL DEFAULT SYSDATETIME(),
    RequiredDate   DATE              NULL,
    ShippedDate    DATE              NULL,
    ShipperID      INT               NULL,
    Freight        DECIMAL(10,2)     NOT NULL DEFAULT 0,
    ShipName       NVARCHAR(100)     NULL,
    ShipAddress    NVARCHAR(200)     NULL,
    ShipCity       NVARCHAR(50)      NULL,
    ShipPostalCode NVARCHAR(20)      NULL,
    ShipCountry    NVARCHAR(50)      NULL,
    CONSTRAINT FK_Orders_Customers FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
    CONSTRAINT FK_Orders_Employees FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID),
    CONSTRAINT FK_Orders_Shippers  FOREIGN KEY (ShipperID)  REFERENCES Shippers(ShipperID)
);

-- Позиции заказа
CREATE TABLE OrderItems (
    OrderItemID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID     INT               NOT NULL,
    ProductID   INT               NOT NULL,
    Quantity    INT               NOT NULL CHECK (Quantity > 0),
    UnitPrice   DECIMAL(10,2)     NOT NULL CHECK (UnitPrice >= 0),
    Discount    DECIMAL(3,2)      NOT NULL DEFAULT 0 CHECK (Discount >= 0 AND Discount <= 1),
    CONSTRAINT FK_OrderItems_Orders  FOREIGN KEY (OrderID)   REFERENCES Orders(OrderID) ON DELETE CASCADE,
    CONSTRAINT FK_OrderItems_Products FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

-- ============================================================
-- 3. Индексы для ускорения фильтрации, сортировки, поиска
-- ============================================================
CREATE INDEX IX_Products_CategoryID ON Products(CategoryID);
CREATE INDEX IX_Products_SupplierID  ON Products(SupplierID);
CREATE INDEX IX_Products_ProductName ON Products(ProductName);
CREATE INDEX IX_Products_UnitPrice    ON Products(UnitPrice);
CREATE INDEX IX_Products_UnitsInStock ON Products(UnitsInStock);

CREATE INDEX IX_Orders_CustomerID    ON Orders(CustomerID);
CREATE INDEX IX_Orders_EmployeeID    ON Orders(EmployeeID);
CREATE INDEX IX_Orders_OrderDate     ON Orders(OrderDate);
CREATE INDEX IX_Orders_ShipperID     ON Orders(ShipperID);

CREATE INDEX IX_OrderItems_OrderID   ON OrderItems(OrderID);
CREATE INDEX IX_OrderItems_ProductID ON OrderItems(ProductID);

CREATE INDEX IX_Customers_Email      ON Customers(Email);
CREATE INDEX IX_Customers_LastName   ON Customers(LastName);
CREATE INDEX IX_Employees_LastName   ON Employees(LastName);
CREATE INDEX IX_Users_Login          ON Users(Login);
GO

-- ============================================================
-- 4. Заполнение справочных и тестовых данных
-- ============================================================

-- Роли (1-Гость, 2-Клиент, 3-Менеджер, 4-Администратор)
INSERT INTO Roles (RoleName) VALUES
('Guest'), ('Customer'), ('Manager'), ('Administrator');

-- Категории товаров
INSERT INTO Categories (CategoryName, Description) VALUES
('Горные велосипеды', 'Для бездорожья и пересечённой местности'),
('Шоссейные велосипеды', 'Для асфальтированных трасс'),
('Гибридные велосипеды', 'Универсальные модели для города и лёгкого бездорожья'),
('Аксессуары', 'Шлемы, замки, фонари и прочее');

-- Поставщики
INSERT INTO Suppliers (SupplierName, ContactName, ContactEmail, Phone) VALUES
('Velotrade GmbH', 'Hans Muller', 'h.muller@velotrade.de', '+49 30 1234567'),
('BikeComponents Ltd', 'John Smith', 'sales@bikecomp.com', '+44 20 7946 0123');

-- Товары (с разными остатками и скидками для демонстрации)
INSERT INTO Products (ProductName, CategoryID, SupplierID, UnitPrice, UnitsInStock) VALUES
('Mountain King Pro', 1, 1, 1250.00, 15),   -- скидка 0%
('Road Racer 3000', 2, 1, 2100.00, 8),     -- скидка 0%
('City Hybrid X7', 3, 2, 890.00, 12),      -- скидка 0%
('Bike Helmet Air', 4, 2, 49.99, 50),      -- скидка 0%
('Heavy Duty Lock', 4, 2, 29.99, 100),     -- скидка 0%
('Kids Balance Bike', 3, 2, 120.00, 0),    -- нет на складе (серый фон)
('Carbon Elite', 1, 1, 3500.00, 3);        -- скидка будет 20% через представление

-- Клиенты
INSERT INTO Customers (FirstName, LastName, Email, Phone, City, Country) VALUES
('Иван', 'Петров', 'ivan.petrov@example.com', '+7 123 456-78-90', 'Москва', 'Россия'),
('Maria', 'Schmidt', 'm.schmidt@example.de', '+49 151 23456789', 'Берлин', 'Германия');

-- Сотрудники (менеджер и администратор)
INSERT INTO Employees (FirstName, LastName, Title, HireDate, Email) VALUES
('Анна', 'Смирнова', 'Менеджер по продажам', '2020-01-15', 'anna.smirnova@bikeshop.com'),
('Олег', 'Админов', 'Системный администратор', '2019-05-20', 'oleg.admin@bikeshop.com');

-- Пользователи (пароль хеширован SHA2_256)
-- Логины: клиент - ivan.petrov / customer123
--         менеджер - anna.smirnova / manager123
--         администратор - oleg.admin / admin123
INSERT INTO Users (Login, PasswordHash, RoleID, CustomerID, EmployeeID) VALUES
('ivan.petrov', HASHBYTES('SHA2_256', 'customer123'), 2, 1, NULL),
('anna.smirnova', HASHBYTES('SHA2_256', 'manager123'), 3, NULL, 1),
('oleg.admin', HASHBYTES('SHA2_256', 'admin123'), 4, NULL, 2);

-- Службы доставки
INSERT INTO Shippers (ShipperName, Phone) VALUES
('DPD', '8-800-555-35-35'),
('СДЭК', '8-800-250-05-05');

-- Заказы
INSERT INTO Orders (CustomerID, EmployeeID, OrderDate, RequiredDate, ShipperID, ShipCity, ShipCountry) VALUES
(1, 1, '2025-03-10', '2025-03-20', 1, 'Москва', 'Россия'),
(2, 1, '2025-03-12', '2025-03-22', 2, 'Берлин', 'Германия');

-- Позиции заказов
INSERT INTO OrderItems (OrderID, ProductID, Quantity, UnitPrice) VALUES
(1, 1, 1, 1250.00),
(1, 4, 2, 49.99),
(2, 2, 1, 2100.00);
GO
