-- ============================================================
-- Master Setup Script for Oracle SQL*Plus / SQLcl
-- Run from inside the database/oracle/ directory:
--   sqlplus user/password@localhost/XEPDB1 @setup_all.sql
-- ============================================================

SET SQLBLANKLINES ON

PROMPT Creating tables and sequences...
@@01_schema.sql

PROMPT Inserting seed data...
@@02_seed_data.sql

PROMPT Creating triggers...
@@03_triggers.sql

PROMPT Creating standalone functions and procedures...
@@04_procedures.sql

PROMPT Creating PL/SQL packages...
@@05_packages.sql

PROMPT Setup complete!
