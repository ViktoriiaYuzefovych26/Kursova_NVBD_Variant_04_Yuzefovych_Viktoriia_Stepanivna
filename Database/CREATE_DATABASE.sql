-- =====================================================
-- Створення бази даних
-- =====================================================
USE master;
GO

IF DB_ID(N'Excursions_DB') IS NULL
    CREATE DATABASE Excursions_DB;
GO

ALTER DATABASE Excursions_DB SET RECOVERY SIMPLE;
GO

USE Excursions_DB;
GO
