-- =============================================================
-- NHL Database: dml (run after schema.sql)
-- Sample data: names are real, stats are made up.
-- =============================================================

INSERT INTO Arenas (arena_name, city) VALUES
  ('Rogers Arena',     'Vancouver'),
  ('Rogers Place',     'Edmonton'),
  ('Scotiabank Arena', 'Toronto');

INSERT INTO Teams (team_id, name, abbreviation, arena_name) VALUES
  (1, 'Vancouver Canucks',   'VAN', 'Rogers Arena'),
  (2, 'Edmonton Oilers',     'EDM', 'Rogers Place'),
  (3, 'Toronto Maple Leafs', 'TOR', 'Scotiabank Arena');

INSERT INTO Seasons (season_year_start, season_start_date) VALUES
  (2024, '2024-10-04');

INSERT INTO Players (player_id, first_name, last_name) VALUES
  (1, 'Quinn',    'Hughes'),
  (2, 'Elias',    'Pettersson'),
  (3, 'Connor',   'McDavid'),
  (4, 'Thatcher', 'Demko'),
  (5, 'Stuart',   'Skinner'),
  (6, 'Auston',   'Matthews'),
  (8, 'Conor',    'Garland');

INSERT INTO Skaters (player_id, position, shoots) VALUES
  (1, 'D', 'L'), (2, 'C', 'L'), (3, 'C', 'L'), (6, 'C', 'L'), (8, 'RW', 'R');

INSERT INTO Goalies (player_id, catches) VALUES
  (4, 'L'), (5, 'L');

INSERT INTO Player_History (player_id, team_id, start_date) VALUES
  (1, 1, '2018-10-01'),
  (2, 1, '2018-10-01'),
  (3, 2, '2015-10-01'),
  (4, 1, '2014-10-01'),
  (5, 2, '2019-10-01'),
  (6, 3, '2016-10-01');

-- Garland was traded VAN -> TOR (made up), so he has two stints.
-- Used to test that Q3/Q4 count his points for the right team only.
INSERT INTO Player_History (player_id, team_id, start_date, end_date) VALUES
  (8, 1, '2021-10-01', '2024-10-11'),   -- VAN, ends the day before the trade
  (8, 3, '2024-10-12', NULL);           -- TOR, current stint

INSERT INTO Game_Days (game_date, season_year_start) VALUES
  ('2024-10-10', 2024),
  ('2024-10-12', 2024),
  ('2024-10-14', 2024);

-- Game 3 has not been played yet (scores are NULL)
INSERT INTO Games (game_id, game_date, home_team_id, away_team_id, home_score, away_score) VALUES
  (1, '2024-10-10', 1, 2, 3, 2),
  (2, '2024-10-12', 2, 3, 4, 1),
  (3, '2024-10-14', 3, 1, NULL, NULL);

INSERT INTO Skater_Game_Stats (player_id, game_id, goals, assists, plus_minus, pim) VALUES
  (1, 1, 1, 1,  1, 0),
  (2, 1, 1, 0,  1, 0),
  (3, 1, 1, 1, -1, 0),
  (3, 2, 2, 1,  2, 0),
  (6, 2, 1, 0, -1, 0),
  (8, 1, 1, 0, 1, 0),    -- game 1 (VAN vs EDM), playing for VAN
  (8, 2, 0, 1, -1, 0);   -- game 2 (EDM vs TOR), playing for TOR

INSERT INTO Goalie_Game_Stats (player_id, game_id, shots_against, saves, decision) VALUES
  (4, 1, 30, 28, 'W'),
  (5, 1, 28, 25, 'L'),
  (5, 2, 20, 19, 'W');

-- Playoff games (season 2024, played in April 2025): VAN vs EDM
INSERT INTO Game_Days (game_date, season_year_start) VALUES
  ('2025-04-20', 2024),
  ('2025-04-22', 2024);

INSERT INTO Games (game_id, game_date, home_team_id, away_team_id, home_score, away_score, game_type) VALUES
  (5, '2025-04-20', 1, 2, 1, 2, 'playoff'),
  (6, '2025-04-22', 2, 1, 1, 2, 'playoff');

INSERT INTO Skater_Game_Stats (player_id, game_id, goals, assists, plus_minus, pim) VALUES
  (1, 5, 0, 1, -1, 0),
  (2, 5, 1, 0, -1, 2),
  (3, 5, 2, 0,  1, 0),
  (1, 6, 1, 1,  1, 0),
  (2, 6, 1, 1,  1, 0),
  (3, 6, 1, 0, -1, 2);

INSERT INTO Goalie_Game_Stats (player_id, game_id, shots_against, saves, decision) VALUES
  (4, 5, 24, 22, 'L'),
  (5, 5, 21, 20, 'W'),
  (4, 6, 18, 17, 'W'),
  (5, 6, 25, 23, 'L');



ROLLBACK;