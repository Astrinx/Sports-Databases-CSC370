-- =============================================================
-- Goal 2 test: run as the editor user, after security.sql
--   mysql -u editor -pEditor_Pass_2026 -t --force nhl < sql/security_editor.sql
-- Then, as root, check that the row reached the base table:
--   mysql -u root -p -t nhl -e "SELECT player_id, first_name, last_name, birth_date FROM Players WHERE player_id = 7;"
--   Expected: 1 row (7, Brock, Boeser, NULL)
-- =============================================================

-- 1. The editor CAN insert through the view.
INSERT INTO Public_Players (player_id, first_name, last_name, nationality)
VALUES (7, 'Brock', 'Boeser', 'USA');

-- 2. The new player shows up in the view.
SELECT player_id, first_name, last_name, nationality
FROM Public_Players
WHERE player_id = 7;
-- Expected: 1 row (7, Brock, Boeser, USA)

-- 3. The editor still CAN'T read the base table (no birth dates).
SELECT * FROM Players;
-- Expected: ERROR 1142 (42000): SELECT command denied to user 'editor'@'localhost' for table 'Players'
