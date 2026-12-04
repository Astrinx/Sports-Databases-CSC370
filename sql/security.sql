-- =============================================================
-- NHL Database: users, roles and a public view (Sprint 3, goal 2)
-- Run as root, after schema.sql and dml.sql:
--   mysql -u root -p -t nhl < sql/security.sql
-- Then run the two test files as the new users:
--   mysql -u fan    -pFan_Pass_2026    -t --force nhl < sql/security_fan.sql
--   mysql -u editor -pEditor_Pass_2026 -t --force nhl < sql/security_editor.sql
-- The passwords are for this demo only.
-- The script can be re-run (it drops and recreates everything).
-- =============================================================

-- -------------------------------------------------------------
-- 1. Public view: every Players column EXCEPT birth_date (private).
-- It reads one table with no DISTINCT, GROUP BY or aggregates, so
-- MySQL allows INSERTs through it (an updatable view).
-- A view is live: it shows the current Players rows every time.
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW Public_Players AS
SELECT player_id, first_name, last_name, nickname,
       height_cm, weight_kg, nationality,
       draft_year, draft_round, draft_pick
FROM Players;

-- -------------------------------------------------------------
-- 2. Roles: a role is a named bundle of privileges.
--    fan_role:    can only READ the public view
--    editor_role: can read the view and INSERT through it
-- Neither role has any privilege on the base table Players.
-- -------------------------------------------------------------
DROP USER IF EXISTS 'fan'@'localhost', 'editor'@'localhost';
DROP ROLE IF EXISTS fan_role, editor_role;

CREATE ROLE fan_role, editor_role;

GRANT SELECT         ON Public_Players TO fan_role;
GRANT SELECT, INSERT ON Public_Players TO editor_role;

-- -------------------------------------------------------------
-- 3. Users: each one gets a role, active as soon as they log in.
-- -------------------------------------------------------------
CREATE USER 'fan'@'localhost'    IDENTIFIED BY 'Fan_Pass_2026';
CREATE USER 'editor'@'localhost' IDENTIFIED BY 'Editor_Pass_2026';

GRANT fan_role    TO 'fan'@'localhost';
GRANT editor_role TO 'editor'@'localhost';

SET DEFAULT ROLE fan_role    TO 'fan'@'localhost';
SET DEFAULT ROLE editor_role TO 'editor'@'localhost';

-- -------------------------------------------------------------
-- 4. Check what each user is allowed to do.
-- Expected: fan    -> GRANT SELECT ON `nhl`.`Public_Players` (through fan_role)
--           editor -> GRANT SELECT, INSERT ON `nhl`.`Public_Players` (through editor_role)
-- -------------------------------------------------------------
SHOW GRANTS FOR 'fan'@'localhost'    USING fan_role;
SHOW GRANTS FOR 'editor'@'localhost' USING editor_role;

-- Remove the test row from a previous run of security_editor.sql
DELETE FROM Players WHERE player_id = 7;
