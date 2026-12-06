-- =============================================================
-- NHL Database: three equivalent plans for Q1 (Sprint 3, goal 4)
-- Run after schema.sql and dml.sql:
--   mysql -u <user> -p -t <database> < sql/query_plans.sql
--
-- Q1 (scoring leaders, 2024 regular season) written three ways.
-- Each version uses subqueries in FROM to spell out the order of
-- the steps in its relational algebra plan (docs/query_plans.md).
-- Expected: all three return the same 5 rows as Q1 in queries.sql:
--   McDavid  2 GP, 3 G, 2 A, 5 PTS
--   Garland  2 GP, 1 G, 1 A, 2 PTS
--   Hughes   1 GP, 1 G, 1 A, 2 PTS
--   Matthews 1 GP, 1 G, 0 A, 1 PTS
--   Pettersson 1 GP, 1 G, 0 A, 1 PTS
-- If Q1's HAVING changes, change it in all three plans too.
-- =============================================================

-- -------------------------------------------------------------
-- Plan A: straight from the SQL.
-- Join all four tables first, then select, then group.
-- gamma( sigma_{season = 2024 AND type = regular}( S x P x G x D ) )
-- All 13 stat lines (playoffs included) go through every join;
-- the selection throws 6 of them away only at the end.
-- -------------------------------------------------------------
SELECT j.first_name, j.last_name,
       COUNT(*)                  AS games_played,
       SUM(j.goals)              AS goals,
       SUM(j.assists)            AS assists,
       SUM(j.goals + j.assists)  AS points
FROM (
  SELECT s.player_id, p.first_name, p.last_name, s.goals, s.assists,
         g.game_type, d.season_year_start
  FROM Skater_Game_Stats AS s
  JOIN Players   AS p ON (p.player_id = s.player_id)
  JOIN Games     AS g ON (g.game_id   = s.game_id)
  JOIN Game_Days AS d ON (d.game_date = g.game_date)
) AS j
WHERE j.season_year_start = 2024
  AND j.game_type = 'regular'
GROUP BY j.player_id, j.first_name, j.last_name
HAVING SUM(j.goals + j.assists) > 0
ORDER BY points DESC, goals DESC, j.last_name;

-- -------------------------------------------------------------
-- Plan B: push the selections down.
-- game_type is a column of Games only and season_year_start a
-- column of Game_Days only, so each selection moves onto its own
-- table, before any join:
-- gamma( S x P x sigma_{type = regular}(G) x sigma_{season = 2024}(D) )
-- Only the 7 regular-season stat lines are joined.
-- -------------------------------------------------------------
SELECT p.first_name, p.last_name,
       COUNT(*)                  AS games_played,
       SUM(s.goals)              AS goals,
       SUM(s.assists)            AS assists,
       SUM(s.goals + s.assists)  AS points
FROM Skater_Game_Stats AS s
JOIN (SELECT game_id, game_date
      FROM Games
      WHERE game_type = 'regular') AS g   ON (g.game_id   = s.game_id)
JOIN (SELECT game_date
      FROM Game_Days
      WHERE season_year_start = 2024) AS d ON (d.game_date = g.game_date)
JOIN Players AS p ON (p.player_id = s.player_id)
GROUP BY p.player_id, p.first_name, p.last_name
HAVING SUM(s.goals + s.assists) > 0
ORDER BY points DESC, goals DESC, p.last_name;

-- -------------------------------------------------------------
-- Plan C: selections pushed down AND group before joining Players.
-- Players only adds the names. player_id is the key of Players and
-- every stat line has exactly one player (foreign key), so joining
-- Players after grouping can't add, drop or merge any group:
-- gamma( S x sigma_{type = regular}(G) x sigma_{season = 2024}(D) ) x P
-- Players is joined to 5 rows (one per skater) instead of 7.
-- -------------------------------------------------------------
SELECT p.first_name, p.last_name,
       t.games_played, t.goals, t.assists, t.points
FROM (
  SELECT s.player_id,
         COUNT(*)                  AS games_played,
         SUM(s.goals)              AS goals,
         SUM(s.assists)            AS assists,
         SUM(s.goals + s.assists)  AS points
  FROM Skater_Game_Stats AS s
  JOIN (SELECT game_id, game_date
        FROM Games
        WHERE game_type = 'regular') AS g   ON (g.game_id   = s.game_id)
  JOIN (SELECT game_date
        FROM Game_Days
        WHERE season_year_start = 2024) AS d ON (d.game_date = g.game_date)
  GROUP BY s.player_id
  HAVING SUM(s.goals + s.assists) > 0
) AS t
JOIN Players AS p ON (p.player_id = t.player_id)
ORDER BY t.points DESC, t.goals DESC, p.last_name;