-- =====================================================
-- Функція та збережені процедури
-- =====================================================
USE Excursions_DB;
GO

-- Функція: чи вільний автобус у вказаний інтервал
CREATE OR ALTER FUNCTION dbo.fn_IsBusAvailable
(
    @BusID INT,
    @Start DATETIME2(0),
    @End   DATETIME2(0)
)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (
        SELECT 1 FROM dbo.Excursions e
        WHERE e.BusID = @BusID
          AND e.Status <> N'Cancelled'
          AND e.StartDateTime < @End
          AND e.EndDateTime   > @Start
    ) THEN 0 ELSE 1 END;
END;
GO

-- Створення екскурсії разом із рахунком (одна транзакція)
CREATE OR ALTER PROCEDURE dbo.usp_AddExcursion
    @RouteID       INT,
    @BusID         INT,
    @DriverID      INT,
    @CustomerID    INT,
    @StartDateTime DATETIME2(0),
    @PeopleCount   SMALLINT,
    @ExcursionID   INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Duration DECIMAL(5,1), @Price DECIMAL(10,2), @End DATETIME2(0), @Total DECIMAL(12,2);

    SELECT @Duration = DurationHours, @Price = BasePrice
    FROM dbo.Routes WHERE RouteID = @RouteID;

    IF @Duration IS NULL
        THROW 50010, N'Маршрут не знайдено.', 1;

    SET @End   = DATEADD(MINUTE, CAST(@Duration * 60 AS INT), @StartDateTime);
    SET @Total = @Price * @PeopleCount;

    IF dbo.fn_IsBusAvailable(@BusID, @StartDateTime, @End) = 0
        THROW 50011, N'Автобус зайнятий у вказаний час.', 1;

    BEGIN TRANSACTION;

        INSERT INTO dbo.Excursions (RouteID, BusID, DriverID, CustomerID, StartDateTime, EndDateTime, PeopleCount, TotalPrice)
        VALUES (@RouteID, @BusID, @DriverID, @CustomerID, @StartDateTime, @End, @PeopleCount, @Total);

        SET @ExcursionID = SCOPE_IDENTITY();

        INSERT INTO dbo.Invoices (ExcursionID, InvoiceDate, Amount, DueDate)
        VALUES (@ExcursionID, CAST(SYSDATETIME() AS DATE), @Total, DATEADD(DAY, 14, CAST(SYSDATETIME() AS DATE)));

    COMMIT TRANSACTION;
END;
GO

-- Реєстрація платежу
CREATE OR ALTER PROCEDURE dbo.usp_RegisterPayment
    @InvoiceID   INT,
    @Amount      DECIMAL(12,2),
    @MethodID    TINYINT,
    @PaymentDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Payments (InvoiceID, PaymentDate, Amount, MethodID)
    VALUES (@InvoiceID, ISNULL(@PaymentDate, CAST(SYSDATETIME() AS DATE)), @Amount, @MethodID);
END;
GO

-- ЗВІТ 1: список екскурсій за період з вартістю
CREATE OR ALTER PROCEDURE dbo.usp_ExcursionsByPeriod
    @DateFrom DATE,
    @DateTo   DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT e.ExcursionID, e.StartDateTime, r.RouteName, c.CustomerName,
           b.PlateNumber, d.FullName AS DriverName,
           e.PeopleCount, e.TotalPrice, e.Status
    FROM dbo.Excursions e
    JOIN dbo.Routes r    ON r.RouteID = e.RouteID
    JOIN dbo.Customers c ON c.CustomerID = e.CustomerID
    JOIN dbo.Buses b     ON b.BusID = e.BusID
    JOIN dbo.Drivers d   ON d.DriverID = e.DriverID
    WHERE e.StartDateTime >= @DateFrom
      AND e.StartDateTime <  DATEADD(DAY, 1, @DateTo)
    ORDER BY e.StartDateTime;
END;
GO

-- ЗВІТ 3: фінансовий звіт за місяць
CREATE OR ALTER PROCEDURE dbo.usp_MonthlyFinancialReport
    @Year  INT,
    @Month INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @From DATE = DATEFROMPARTS(@Year, @Month, 1);
    DECLARE @To   DATE = DATEADD(MONTH, 1, @From);

    SELECT
        (SELECT COUNT(*) FROM dbo.Excursions WHERE StartDateTime >= @From AND StartDateTime < @To AND Status <> N'Cancelled') AS ExcursionsCount,
        (SELECT ISNULL(SUM(Amount), 0) FROM dbo.Invoices WHERE InvoiceDate >= @From AND InvoiceDate < @To) AS InvoicedAmount,
        (SELECT ISNULL(SUM(Amount), 0) FROM dbo.Payments WHERE PaymentDate >= @From AND PaymentDate < @To) AS ReceivedAmount;

    SELECT pm.MethodName, SUM(p.Amount) AS Total, COUNT(*) AS PaymentsCount
    FROM dbo.Payments p
    JOIN dbo.PaymentMethods pm ON pm.MethodID = p.MethodID
    WHERE p.PaymentDate >= @From AND p.PaymentDate < @To
    GROUP BY pm.MethodName
    ORDER BY Total DESC;
END;
GO

-- ЗВІТ 4: довідка замовника (екскурсії, рахунки, оплати, борг)
CREATE OR ALTER PROCEDURE dbo.usp_CustomerStatement
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.CustomerName, e.ExcursionID, e.StartDateTime, r.RouteName,
           i.InvoiceID, i.Amount AS Invoiced,
           ISNULL(SUM(p.Amount), 0) AS Paid,
           i.Amount - ISNULL(SUM(p.Amount), 0) AS Debt
    FROM dbo.Customers c
    JOIN dbo.Excursions e ON e.CustomerID = c.CustomerID
    JOIN dbo.Routes r     ON r.RouteID = e.RouteID
    JOIN dbo.Invoices i   ON i.ExcursionID = e.ExcursionID
    LEFT JOIN dbo.Payments p ON p.InvoiceID = i.InvoiceID
    WHERE c.CustomerID = @CustomerID
    GROUP BY c.CustomerName, e.ExcursionID, e.StartDateTime, r.RouteName, i.InvoiceID, i.Amount
    ORDER BY e.StartDateTime;
END;
GO
