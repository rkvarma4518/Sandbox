-- Run once after the first deployment, as a member of the SQL admin group,
-- while connected to the appdb database (not master). Safe to run again.

IF OBJECT_ID('dbo.visits') IS NULL
CREATE TABLE dbo.visits (
    id INT IDENTITY PRIMARY KEY,
    message NVARCHAR(100) NOT NULL,
    created_at DATETIME2 DEFAULT SYSUTCDATETIME());

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'id-app')
    CREATE USER [id-app] FROM EXTERNAL PROVIDER;

GRANT SELECT, INSERT ON dbo.visits TO [id-app];
