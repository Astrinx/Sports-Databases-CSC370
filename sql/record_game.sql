-- =============================================================
-- NHL Database: record a game safely (Sprint 3, goal 1)
-- Run after schema.sql and dml.sql. Some statements fail ON PURPOSE,
-- so run it with --force (keeps going after an error):
--   mysql -u <user> -p -t --force <database> < sql/record_game.sql
--
-- Part 1: triggers that enforce rules 3a, 3b and 4a (docs/constraints)
-- Part 2: one game recorded in a single transaction; a bad row
--         makes it fail, ROLLBACK undoes everything (atomicity)
-- Part 3: one violating insert per rule (3 of 3 rejected) and one
--         valid insert that still goes in
-- The script cleans up after itself, so it can be re-run.
-- =============================================================

DROP TRIGGER IF EXISTS stats_need_active_stint;
DROP TRIGGER IF EXISTS game_not_before_season;
DROP TRIGGER IF EXISTS one_active_stint;

DELIMITER //

-- -------------------------------------------------------------
-- Rule 3a: a skater can only get stats in a game if, on that
-- game's date, he had a stint with the home or the away team.
-- BEFORE INSERT: the row isn't stored yet, so SIGNAL rejects it.
-- -------------------------------------------------------------
CREATE TRIGGER stats_need_active_stint
BEFORE INSERT ON Skater_Game_Stats
FOR EACH ROW
BEGIN
  IF NOT EXISTS (
      SELECT *
      FROM Games g
      JOIN Player_History ph
        ON (ph.team_id IN (g.home_team_id, g.away_team_id))
      WHERE g.game_id = NEW.game_id
        AND ph.player_id = NEW.player_id
        AND ph.start_date <= g.game_date
        AND (ph.end_date IS NULL OR ph.end_date >= g.game_date)
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Rule 3a: skater had no stint with either team on the game date';
  END IF;
END //

-- -------------------------------------------------------------
-- Rule 3b: no game can be played before its season's start date.
-- The season is found through Game_Days (game_date -> season).
-- If the date isn't in Game_Days, v_start stays NULL, the IF is
-- skipped (UNKNOWN), and the foreign key rejects the row instead.
-- -------------------------------------------------------------
CREATE TRIGGER game_not_before_season
BEFORE INSERT ON Games
FOR EACH ROW
BEGIN
  DECLARE v_start DATE;

  SELECT s.season_start_date INTO v_start
  FROM Game_Days gd
  JOIN Seasons s ON (s.season_year_start = gd.season_year_start)
  WHERE gd.game_date = NEW.game_date;

  IF NEW.game_date < v_start THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Rule 3b: game is before its season start date';
  END IF;
END //

-- -------------------------------------------------------------
-- Rule 4a: a player can't have two active stints (end_date NULL)
-- at the same time. The trigger only READS Player_History, which
-- MySQL allows (it is only changing its own table that gives 1442).
-- -------------------------------------------------------------
CREATE TRIGGER one_active_stint
BEFORE INSERT ON Player_History
FOR EACH ROW
BEGIN
  IF NEW.end_date IS NULL AND EXISTS (
      SELECT *
      FROM Player_History ph
      WHERE ph.player_id = NEW.player_id
        AND ph.end_date IS NULL
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Rule 4a: player already has an active stint';
  END IF;
END //

DELIMITER ;


-- =============================================================
-- Part 2: record a game in ONE transaction
-- Game 4: EDM hosts TOR. McDavid (EDM) and Matthews (TOR) get stats,
-- but Hughes (VAN) is added by mistake -> rule 3a rejects that row.
-- MySQL only undoes the failed statement, so the script then runs
-- ROLLBACK to undo the whole game: it is recorded fully or not at all.
-- Expected: the counts are the same before and after.
-- =============================================================
SELECT (SELECT COUNT(*) FROM Game_Days)         AS game_days_before,
       (SELECT COUNT(*) FROM Games)             AS games_before,
       (SELECT COUNT(*) FROM Skater_Game_Stats) AS skater_stats_before;
-- Expected: 5, 5, 13

START TRANSACTION;

INSERT INTO Game_Days (game_date, season_year_start) VALUES ('2024-10-16', 2024);

INSERT INTO Games (game_id, game_date, home_team_id, away_team_id, home_score, away_score)
VALUES (4, '2024-10-16', 2, 3, 3, 1);

INSERT INTO Skater_Game_Stats (player_id, game_id, goals, assists, plus_minus, pim)
VALUES (3, 4, 2, 1, 2, 0),    -- McDavid (EDM): accepted
       (6, 4, 1, 0, -2, 0);   -- Matthews (TOR): accepted

-- Halfway through, the game is partly recorded:
SELECT COUNT(*) AS games_inside_transaction FROM Games;
-- Expected: 6

INSERT INTO Skater_Game_Stats (player_id, game_id, goals, assists, plus_minus, pim)
VALUES (1, 4, 0, 1, 0, 0);    -- Hughes (VAN) wasn't in this game
-- Expected: ERROR 1644 (45000): Rule 3a: skater had no stint with either team on the game date

ROLLBACK;

SELECT (SELECT COUNT(*) FROM Game_Days)         AS game_days_after,
       (SELECT COUNT(*) FROM Games)             AS games_after,
       (SELECT COUNT(*) FROM Skater_Game_Stats) AS skater_stats_after;
-- Expected: 5, 5, 13 (same as before: no half-recorded game)


-- =============================================================
-- Part 3: one violating insert per rule. Each one is rejected.
-- =============================================================

-- Rule 3a: Matthews (TOR) in game 1, which was VAN vs EDM
INSERT INTO Skater_Game_Stats (player_id, game_id, goals, assists, plus_minus, pim)
VALUES (6, 1, 0, 0, 0, 0);
-- Expected: ERROR 1644 (45000): Rule 3a: skater had no stint with either team on the game date

-- Rule 3b: a game on 2024-09-15, but the 2024 season starts on 2024-10-04
INSERT INTO Game_Days (game_date, season_year_start) VALUES ('2024-09-15', 2024);
INSERT INTO Games (game_id, game_date, home_team_id, away_team_id)
VALUES (7, '2024-09-15', 1, 3);
-- Expected: ERROR 1644 (45000): Rule 3b: game is before its season start date
DELETE FROM Game_Days WHERE game_date = '2024-09-15';   -- clean up

-- Rule 4a: McDavid already has an active stint with EDM
INSERT INTO Player_History (player_id, team_id, start_date, end_date, jersey_number)
VALUES (3, 1, '2025-01-01', NULL, 97);
-- Expected: ERROR 1644 (45000): Rule 4a: player already has an active stint

-- A valid insert still goes in: Matthews (TOR) in game 3 (TOR hosts VAN)
INSERT INTO Skater_Game_Stats (player_id, game_id, goals, assists, plus_minus, pim)
VALUES (6, 3, 0, 0, 0, 0);
SELECT COUNT(*) AS matthews_game3_rows
FROM Skater_Game_Stats WHERE player_id = 6 AND game_id = 3;
-- Expected: 1
DELETE FROM Skater_Game_Stats WHERE player_id = 6 AND game_id = 3;   -- clean up

-- Final check: the data is back to the sample data
SELECT (SELECT COUNT(*) FROM Game_Days)         AS game_days,
       (SELECT COUNT(*) FROM Games)             AS games,
       (SELECT COUNT(*) FROM Skater_Game_Stats) AS skater_stats,
       (SELECT COUNT(*) FROM Player_History)    AS stints;
-- Expected: 5, 5, 13, 8
