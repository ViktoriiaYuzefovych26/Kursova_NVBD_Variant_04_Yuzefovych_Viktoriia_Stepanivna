-- =====================================================
-- Тригери для складних бізнес-правил
-- =====================================================
USE Excursions_DB;
GO

-- Правило 1 і 2: автобус/шофер не можуть бути на двох екскурсіях одночасно;
--                кількість осіб <= місткості автобуса
CREATE OR ALTER TRIGGER dbo.trg_Excursions_Validate
ON dbo.Excursions
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Excursions e
          ON e.ExcursionID <> i.ExcursionID
         AND e.Status <> N'Cancelled'
         AND i.Status <> N'Cancelled'
         AND (e.BusID = i.BusID OR e.DriverID = i.DriverID)
         AND e.StartDateTime < i.EndDateTime
         AND e.EndDateTime   > i.StartDateTime
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, N'Автобус або шофер вже зайняті на цей час.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Buses b      ON b.BusID = i.BusID
        JOIN dbo.BusModels m  ON m.ModelID = b.ModelID
        WHERE i.PeopleCount > m.Capacity
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, N'Кількість осіб перевищує місткість автобуса.', 1;
    END;
END;
GO

-- Правило 3: кількість зареєстрованих учасників <= місткості автобуса
CREATE OR ALTER TRIGGER dbo.trg_Participants_Capacity
ON dbo.ExcursionParticipants
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT DISTINCT ExcursionID FROM inserted) x
        JOIN dbo.Excursions e ON e.ExcursionID = x.ExcursionID
        JOIN dbo.Buses b      ON b.BusID = e.BusID
        JOIN dbo.BusModels m  ON m.ModelID = b.ModelID
        WHERE (SELECT COUNT(*) FROM dbo.ExcursionParticipants p
               WHERE p.ExcursionID = x.ExcursionID) > m.Capacity
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50003, N'Кількість учасників перевищує місткість автобуса.', 1;
    END;
END;
GO

-- Правило 4: сума платежів <= суми рахунку; дата платежу >= дата рахунку;
--            автоматичне оновлення статусу рахунку
CREATE OR ALTER TRIGGER dbo.trg_Payments_Validate
ON dbo.Payments
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Invoices inv ON inv.InvoiceID = i.InvoiceID
        WHERE i.PaymentDate < inv.InvoiceDate
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50004, N'Дата платежу раніше за дату виставлення рахунку.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM (SELECT DISTINCT InvoiceID FROM inserted) x
        JOIN dbo.Invoices inv ON inv.InvoiceID = x.InvoiceID
        WHERE (SELECT SUM(p.Amount) FROM dbo.Payments p
               WHERE p.InvoiceID = x.InvoiceID) > inv.Amount
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50005, N'Сума платежів перевищує суму рахунку.', 1;
    END;

    UPDATE inv
    SET Status = CASE
                    WHEN paid.Total >= inv.Amount THEN N'Paid'
                    WHEN paid.Total > 0           THEN N'PartiallyPaid'
                    ELSE inv.Status
                 END
    FROM dbo.Invoices inv
    JOIN (SELECT p.InvoiceID, SUM(p.Amount) AS Total
          FROM dbo.Payments p
          WHERE p.InvoiceID IN (SELECT InvoiceID FROM inserted)
          GROUP BY p.InvoiceID) paid
      ON paid.InvoiceID = inv.InvoiceID;
END;
GO
