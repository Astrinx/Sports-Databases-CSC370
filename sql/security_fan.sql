-- =============================================================
-- Goal 2 test: run as the fan user, after security.sql
--   mysql -u fan -pFan_Pass_2026 -t --force nhl < sql/security_fan.sql
-- Some statements fail ON PURPOSE (that's the point), so use --force.
-- =============================================================

-- 1. The fan CAN read the public view.
SELECT player_id, first_name, last_name FROM Public_Players ORDER BY player_id;
-- Expected: 7 rows (Hughes, Pettersson, McDavid, Demko, Skinner, Matthews, Garland)

-- 2. Private data isn't in the view at all.
SELECT birth_date FROM Public_Players;
-- Expected: ERROR 1054 (42S22): Unknown column 'birth_date' in 'field list'

-- 3. The fan CAN'T read the base table.
SELECT * FROM Players;
-- Expected: ERROR 1142 (42000): SELECT command denied to user 'fan'@'localhost' for table 'Players'

-- 4. The fan CAN'T change data, not even through the view.
INSERT INTO Public_Players (player_id, first_name, last_name)
VALUES (50, 'Fan', 'Attempt');
-- Expected: ERROR 1142 (42000): INSERT command denied to user 'fan'@'localhost' for table 'Public_Players'
