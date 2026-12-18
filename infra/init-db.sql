-- Inicialización de roles y base de datos aislada para Parking Service (desarrollo local).
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'parking_migrator') THEN
        CREATE ROLE parking_migrator LOGIN PASSWORD 'parking_migrator_dev_only';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'parking_app') THEN
        CREATE ROLE parking_app LOGIN PASSWORD 'parking_app_dev_only';
    END IF;
END
$$;

SELECT 'CREATE DATABASE db_parking OWNER parking_migrator ENCODING ''UTF8'''
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'db_parking')\gexec

REVOKE CONNECT ON DATABASE db_parking FROM PUBLIC;
GRANT CONNECT ON DATABASE db_parking TO parking_migrator, parking_app;
