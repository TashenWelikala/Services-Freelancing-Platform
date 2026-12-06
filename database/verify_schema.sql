/*
    Read-only post-install verification for the 13-table clean schema.
    This script reports schema metadata only; it does not read application data.
*/
USE FreelanceDB;
GO

IF (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0) <> 13
    THROW 53010, 'Expected exactly 13 user tables in FreelanceDB.', 1;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'FK_Clients_Users'
      AND parent_object_id = OBJECT_ID(N'dbo.Clients')
      AND referenced_object_id = OBJECT_ID(N'dbo.Users')
)
    THROW 53011, 'Clients.UserID foreign key to Users is missing.', 1;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = N'FK_Freelancers_Users'
      AND parent_object_id = OBJECT_ID(N'dbo.Freelancers')
      AND referenced_object_id = OBJECT_ID(N'dbo.Users')
)
    THROW 53012, 'Freelancers.UserID foreign key to Users is missing.', 1;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.key_constraints
    WHERE type = 'UQ'
      AND name = N'UQ_Clients_UserID'
      AND parent_object_id = OBJECT_ID(N'dbo.Clients')
)
    THROW 53013, 'Clients.UserID unique constraint is missing.', 1;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.key_constraints
    WHERE type = 'UQ'
      AND name = N'UQ_Freelancers_UserID'
      AND parent_object_id = OBJECT_ID(N'dbo.Freelancers')
)
    THROW 53014, 'Freelancers.UserID unique constraint is missing.', 1;
GO

SELECT N'FreelanceDB schema verification passed.' AS VerificationResult;
GO
