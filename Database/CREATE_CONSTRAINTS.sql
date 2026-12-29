-- =====================================================
-- FOREIGN KEY, UNIQUE, CHECK та індекси
-- =====================================================
USE Excursions_DB;
GO

-- ---------- 1. FOREIGN KEY ----------
ALTER TABLE dbo.Buses      ADD CONSTRAINT FK_Buses_Model       FOREIGN KEY (ModelID)     REFERENCES dbo.BusModels(ModelID);
ALTER TABLE dbo.Customers  ADD CONSTRAINT FK_Customers_City    FOREIGN KEY (CityID)      REFERENCES dbo.Cities(CityID);
ALTER TABLE dbo.Routes     ADD CONSTRAINT FK_Routes_StartCity  FOREIGN KEY (StartCityID) REFERENCES dbo.Cities(CityID);
ALTER TABLE dbo.Routes     ADD CONSTRAINT FK_Routes_EndCity    FOREIGN KEY (EndCityID)   REFERENCES dbo.Cities(CityID);
ALTER TABLE dbo.Excursions ADD CONSTRAINT FK_Excursions_Route    FOREIGN KEY (RouteID)    REFERENCES dbo.Routes(RouteID);
ALTER TABLE dbo.Excursions ADD CONSTRAINT FK_Excursions_Bus      FOREIGN KEY (BusID)      REFERENCES dbo.Buses(BusID);
ALTER TABLE dbo.Excursions ADD CONSTRAINT FK_Excursions_Driver   FOREIGN KEY (DriverID)   REFERENCES dbo.Drivers(DriverID);
ALTER TABLE dbo.Excursions ADD CONSTRAINT FK_Excursions_Customer FOREIGN KEY (CustomerID) REFERENCES dbo.Customers(CustomerID);
ALTER TABLE dbo.ExcursionParticipants ADD CONSTRAINT FK_Participants_Excursion FOREIGN KEY (ExcursionID) REFERENCES dbo.Excursions(ExcursionID);
ALTER TABLE dbo.Invoices   ADD CONSTRAINT FK_Invoices_Excursion FOREIGN KEY (ExcursionID) REFERENCES dbo.Excursions(ExcursionID);
ALTER TABLE dbo.Payments   ADD CONSTRAINT FK_Payments_Invoice  FOREIGN KEY (InvoiceID)   REFERENCES dbo.Invoices(InvoiceID);
ALTER TABLE dbo.Payments   ADD CONSTRAINT FK_Payments_Method   FOREIGN KEY (MethodID)    REFERENCES dbo.PaymentMethods(MethodID);
GO

-- ---------- 2. UNIQUE ----------
ALTER TABLE dbo.Cities         ADD CONSTRAINT UQ_Cities_Name_Region UNIQUE (CityName, Region);
ALTER TABLE dbo.PaymentMethods ADD CONSTRAINT UQ_PaymentMethods_Name UNIQUE (MethodName);
ALTER TABLE dbo.Buses          ADD CONSTRAINT UQ_Buses_Plate UNIQUE (PlateNumber);
ALTER TABLE dbo.Drivers        ADD CONSTRAINT UQ_Drivers_License UNIQUE (LicenseNumber);
ALTER TABLE dbo.Invoices       ADD CONSTRAINT UQ_Invoices_Excursion UNIQUE (ExcursionID);  -- 1 екскурсія = 1 рахунок
GO

-- ---------- 3. CHECK ----------
ALTER TABLE dbo.BusModels ADD CONSTRAINT CK_BusModels_Capacity CHECK (Capacity BETWEEN 8 AND 80);
ALTER TABLE dbo.BusModels ADD CONSTRAINT CK_BusModels_Class    CHECK (ComfortClass IN (N'Economy', N'Standard', N'Comfort', N'Luxury'));
ALTER TABLE dbo.Buses     ADD CONSTRAINT CK_Buses_Year   CHECK (ManufactureYear BETWEEN 1990 AND 2030);
ALTER TABLE dbo.Buses     ADD CONSTRAINT CK_Buses_Status CHECK (Status IN (N'Active', N'Maintenance', N'Retired'));
ALTER TABLE dbo.Drivers   ADD CONSTRAINT CK_Drivers_Category CHECK (LicenseCategory IN (N'D', N'D1', N'DE'));
ALTER TABLE dbo.Drivers   ADD CONSTRAINT CK_Drivers_Exp      CHECK (ExperienceYears BETWEEN 0 AND 60);
ALTER TABLE dbo.Customers ADD CONSTRAINT CK_Customers_Type   CHECK (CustomerType IN (N'Individual', N'Organization', N'School'));
ALTER TABLE dbo.Routes    ADD CONSTRAINT CK_Routes_Distance  CHECK (DistanceKm > 0);
ALTER TABLE dbo.Routes    ADD CONSTRAINT CK_Routes_Duration  CHECK (DurationHours > 0);
ALTER TABLE dbo.Routes    ADD CONSTRAINT CK_Routes_Price     CHECK (BasePrice > 0);
ALTER TABLE dbo.Excursions ADD CONSTRAINT CK_Excursions_Dates  CHECK (EndDateTime > StartDateTime);
ALTER TABLE dbo.Excursions ADD CONSTRAINT CK_Excursions_People CHECK (PeopleCount > 0);
ALTER TABLE dbo.Excursions ADD CONSTRAINT CK_Excursions_Price  CHECK (TotalPrice >= 0);
ALTER TABLE dbo.Excursions ADD CONSTRAINT CK_Excursions_Status CHECK (Status IN (N'Planned', N'Completed', N'Cancelled'));
ALTER TABLE dbo.ExcursionParticipants ADD CONSTRAINT CK_Participants_Age    CHECK (Age BETWEEN 0 AND 120);
ALTER TABLE dbo.ExcursionParticipants ADD CONSTRAINT CK_Participants_Ticket CHECK (TicketType IN (N'Adult', N'Child', N'Student', N'Senior'));
ALTER TABLE dbo.ExcursionParticipants ADD CONSTRAINT CK_Participants_Price  CHECK (TicketPrice >= 0);
ALTER TABLE dbo.Invoices ADD CONSTRAINT CK_Invoices_Amount CHECK (Amount > 0);
ALTER TABLE dbo.Invoices ADD CONSTRAINT CK_Invoices_Due    CHECK (DueDate >= InvoiceDate);
ALTER TABLE dbo.Invoices ADD CONSTRAINT CK_Invoices_Status CHECK (Status IN (N'Issued', N'PartiallyPaid', N'Paid', N'Overdue'));
ALTER TABLE dbo.Payments ADD CONSTRAINT CK_Payments_Amount CHECK (Amount > 0);
GO

-- ---------- 4. ІНДЕКСИ (запускати після генерації даних) ----------
-- Унікальний e-mail, але допускаємо багато NULL
CREATE UNIQUE NONCLUSTERED INDEX UX_Customers_Email ON dbo.Customers(Email) WHERE Email IS NOT NULL;
CREATE NONCLUSTERED INDEX IX_Customers_City ON dbo.Customers(CityID);

CREATE NONCLUSTERED INDEX IX_Excursions_Start    ON dbo.Excursions(StartDateTime) INCLUDE (RouteID, CustomerID, TotalPrice, Status);
CREATE NONCLUSTERED INDEX IX_Excursions_Bus      ON dbo.Excursions(BusID, StartDateTime, EndDateTime);
CREATE NONCLUSTERED INDEX IX_Excursions_Driver   ON dbo.Excursions(DriverID, StartDateTime, EndDateTime);
CREATE NONCLUSTERED INDEX IX_Excursions_Customer ON dbo.Excursions(CustomerID);
CREATE NONCLUSTERED INDEX IX_Excursions_Route    ON dbo.Excursions(RouteID);

CREATE NONCLUSTERED INDEX IX_Participants_Excursion ON dbo.ExcursionParticipants(ExcursionID) INCLUDE (TicketType, TicketPrice);

CREATE NONCLUSTERED INDEX IX_Invoices_Status_Due ON dbo.Invoices(Status, DueDate);
CREATE NONCLUSTERED INDEX IX_Payments_Invoice    ON dbo.Payments(InvoiceID) INCLUDE (Amount, PaymentDate);
CREATE NONCLUSTERED INDEX IX_Payments_Date       ON dbo.Payments(PaymentDate) INCLUDE (Amount, MethodID);
GO
