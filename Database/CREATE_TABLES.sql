-- =====================================================
-- Створення таблиць (первинні ключі)
-- Зовнішні ключі, CHECK, UNIQUE та індекси: CREATE_CONSTRAINTS.sql
-- =====================================================
USE Excursions_DB;
GO

-- ---------- Довідники ----------
CREATE TABLE dbo.Cities (
    CityID      INT IDENTITY(1,1) NOT NULL,
    CityName    NVARCHAR(100) NOT NULL,
    Region      NVARCHAR(100) NOT NULL,
    Country     NVARCHAR(100) NOT NULL DEFAULT N'Україна',
    CONSTRAINT PK_Cities PRIMARY KEY (CityID)
);

CREATE TABLE dbo.PaymentMethods (
    MethodID    TINYINT IDENTITY(1,1) NOT NULL,
    MethodName  NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_PaymentMethods PRIMARY KEY (MethodID)
);

CREATE TABLE dbo.BusModels (
    ModelID      INT IDENTITY(1,1) NOT NULL,
    ModelName    NVARCHAR(100) NOT NULL,
    Manufacturer NVARCHAR(100) NOT NULL,
    Capacity     SMALLINT NOT NULL,
    ComfortClass NVARCHAR(20) NOT NULL DEFAULT N'Standard',
    CONSTRAINT PK_BusModels PRIMARY KEY (ModelID)
);

CREATE TABLE dbo.Buses (
    BusID           INT IDENTITY(1,1) NOT NULL,
    PlateNumber     NVARCHAR(15) NOT NULL,
    ModelID         INT NOT NULL,
    ManufactureYear SMALLINT NOT NULL,
    Status          NVARCHAR(20) NOT NULL DEFAULT N'Active',
    CONSTRAINT PK_Buses PRIMARY KEY (BusID)
);

CREATE TABLE dbo.Drivers (
    DriverID        INT IDENTITY(1,1) NOT NULL,
    FullName        NVARCHAR(150) NOT NULL,
    LicenseNumber   NVARCHAR(20) NOT NULL,
    LicenseCategory NVARCHAR(5) NOT NULL DEFAULT N'D',
    HireDate        DATE NOT NULL,
    ExperienceYears TINYINT NOT NULL DEFAULT 0,
    Phone           NVARCHAR(20) NULL,
    IsActive        BIT NOT NULL DEFAULT 1,
    CONSTRAINT PK_Drivers PRIMARY KEY (DriverID)
);

CREATE TABLE dbo.Customers (
    CustomerID     INT IDENTITY(1,1) NOT NULL,
    CustomerType   NVARCHAR(20) NOT NULL,          -- Individual / Organization / School
    CustomerName   NVARCHAR(200) NOT NULL,
    Phone          NVARCHAR(20) NULL,
    Email          NVARCHAR(150) NULL,
    CityID         INT NOT NULL,
    RegisteredAt   DATE NOT NULL,
    CONSTRAINT PK_Customers PRIMARY KEY (CustomerID)
);

CREATE TABLE dbo.Routes (
    RouteID        INT IDENTITY(1,1) NOT NULL,
    RouteName      NVARCHAR(200) NOT NULL,
    StartCityID    INT NOT NULL,
    EndCityID      INT NOT NULL,
    DistanceKm     DECIMAL(8,1) NOT NULL,
    DurationHours  DECIMAL(5,1) NOT NULL,
    BasePrice      DECIMAL(10,2) NOT NULL,         -- ціна за 1 особу
    CONSTRAINT PK_Routes PRIMARY KEY (RouteID)
);

-- ---------- Операційні таблиці ----------
CREATE TABLE dbo.Excursions (
    ExcursionID    INT IDENTITY(1,1) NOT NULL,
    RouteID        INT NOT NULL,
    BusID          INT NOT NULL,
    DriverID       INT NOT NULL,
    CustomerID     INT NOT NULL,
    StartDateTime  DATETIME2(0) NOT NULL,
    EndDateTime    DATETIME2(0) NOT NULL,
    PeopleCount    SMALLINT NOT NULL,
    TotalPrice     DECIMAL(12,2) NOT NULL,
    Status         NVARCHAR(20) NOT NULL DEFAULT N'Planned',
    CONSTRAINT PK_Excursions PRIMARY KEY (ExcursionID)
);

CREATE TABLE dbo.ExcursionParticipants (
    ParticipantID  BIGINT IDENTITY(1,1) NOT NULL,
    ExcursionID    INT NOT NULL,
    FullName       NVARCHAR(150) NOT NULL,
    Age            TINYINT NOT NULL,
    TicketType     NVARCHAR(20) NOT NULL,          -- Adult / Child / Student / Senior
    TicketPrice    DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_ExcursionParticipants PRIMARY KEY (ParticipantID)
);

CREATE TABLE dbo.Invoices (
    InvoiceID      INT IDENTITY(1,1) NOT NULL,
    ExcursionID    INT NOT NULL,
    InvoiceDate    DATE NOT NULL,
    Amount         DECIMAL(12,2) NOT NULL,
    DueDate        DATE NOT NULL,
    Status         NVARCHAR(20) NOT NULL DEFAULT N'Issued',
    CONSTRAINT PK_Invoices PRIMARY KEY (InvoiceID)
);

CREATE TABLE dbo.Payments (
    PaymentID      INT IDENTITY(1,1) NOT NULL,
    InvoiceID      INT NOT NULL,
    PaymentDate    DATE NOT NULL,
    Amount         DECIMAL(12,2) NOT NULL,
    MethodID       TINYINT NOT NULL,
    CONSTRAINT PK_Payments PRIMARY KEY (PaymentID)
);
GO
