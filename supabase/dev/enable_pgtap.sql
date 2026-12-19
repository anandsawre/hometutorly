-- Home Tutorly — Development / Local Testing Only: pgTAP Extension Setup
-- IMPORTANT: Intentionally excluded from 0001_extensions_and_enums.sql so Production
--            migrations do not install test harnesses unnecessarily.
-- Usage: Run against local Docker Supabase or the isolated Development project
--        ONLY when preparing to execute supabase/tests/database/*.test.sql.

CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
