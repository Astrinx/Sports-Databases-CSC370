# Sports-Databases-CSC370
A database of NHL seasons, the games played each season, the teams that played,
and the players on those teams, including their per-game stats.
 
## Repository layout
| Path | What it is |
|------|------------|
| `docs/ERD_NHL_database.png` | Entity Relationship Diagram |
| `docs/bcnf` | BCNF analysis |
| `docs/constraints` | Relational Algebra Constraint rule list |
| `docs/CHANGELOG.md` | Every design change and why |
| `sql/schema.sql` | SQL DDL (MySQL 8.0.16+) |
| `sql/dml.sql` | Sample data |
| `sql/queries.sql` | Queries over the stats |
| `sql/modify.sql` | Query-driven INSERT / DELETE (in a rolled-back transaction) |
| `sql/record_game.sql` | Triggers + recording a game in one transaction |
| `sql/security.sql` | Fan / editor roles and the public view (run as root) |
| `sql/security_fan.sql`, `sql/security_editor.sql` | Tests run as each user |
| `sql/query_plans.sql` | Q1 written as three equivalent plans |
| `docs/query_plans.md` | The three Q1 plans in relational algebra, with row counts at each step |
 
How to run:
 
Run in this order:
```
mysql -u <user> -p <database> < sql/schema.sql
mysql -u <user> -p <database> < sql/dml.sql
mysql -u <user> -p -t <database> < sql/queries.sql
mysql -u <user> -p -t <database> < sql/query_plans.sql
mysql -u <user> -p -t <database> < sql/modify.sql
mysql -u <user> -p -t --force <database> < sql/record_game.sql
mysql -u root -p -t <database> < sql/security.sql
mysql -u fan -pFan_Pass_2026 -t --force <database> < sql/security_fan.sql
mysql -u editor -pEditor_Pass_2026 -t --force <database> < sql/security_editor.sql
```
`--force` keeps going after an error: some statements in those scripts fail on purpose (rejected inserts, denied privileges). The fan and editor passwords are for the demo only.
 
---
 
## Sprint kick-off (done)
- Created the ERD
- Implemented it in SQL DDL
- Normalized it into BCNF
 
## Sprint 1 goals
- Check the ERD against the eight design criteria
- Compare our design in 3NF and 4NF
- Re-evaluate our weak entities
- ~~Insert and delete data based on query predicates (SQL DML)~~ (moved to Sprint 2 goals)
 
---
 
## 1. Design criteria
| Criterion | What we changed or checked |
|-----------|----------------------------|
| Completeness | Covers seasons, games, teams, arenas, players, stints, and skater/goalie stats |
| Correctness | winner now points only to Teams (a team can win many seasons); stats split by player type |
| Minimality | Removed plays_for and played_in (both could be derived); derived attributes are dashed |
| Expressiveness | Skaters and Goalies are subsets of Players, so no columns sit empty |
| Readability | Consistent notation; derived = dashed, composite = yellow |
| Self-explanation | Relationship names read as sentences (Teams plays_at Arena) |
| Extensibility | New player types or stats can be added as new subsets or relationships |
| Normality | Arena split out of Teams because arena_name → city; Game_Days split out of Games because game_date → season_year_start (see section 3) |
 
## 2. Weak entities
- **Stats (changed):** were weak entities, now many–many relationships between Skaters/Goalies and Games. A stat line is identified by (player_id, game_id), so it doesn't need to be a weak entity.
- **Player_History (kept weak):** it has no key of its own. Key = player_id + team_id + start_date. We kept it weak instead of making it a Players–Teams relationship because a relationship can only hold each (player, team) pair once, and a player can return to the same team twice.
 
## 3. Normal forms
Functional dependencies (FDs) for each table. Every left side is a key, so each table is in BCNF.
 
| Table | FDs |
|-------|-----|
| Arenas | arena_name → city |
| Teams | team_id → name, abbreviation, arena_name ; abbreviation → team_id ; name → team_id |
| Seasons | season_year_start → season_start_date, winning_team_id |
| Players | player_id → all ; (draft_year, draft_round, draft_pick) → player_id |
| Skaters | player_id → position, shoots |
| Goalies | player_id → catches |
| Player_History | (player_id, team_id, start_date) → end_date, jersey_number |
| Games | game_id → all ; (home_team_id, game_date) → game_id ; (away_team_id, game_date) → game_id ; game_date → game_type |
| Game_Days | game_date → season_year_start |
| Skater_Game_Stats | (player_id, game_id) → goals, assists, plus_minus, pim |
| Goalie_Game_Stats | (player_id, game_id) → shots_against, saves, decision |
 
- **3NF:** every BCNF table is also in 3NF, so no table changes.
- **BCNF fix (Sprint 2):** Games was not in BCNF, because game_date → season_year_start and game_date is not a key of Games (many games share a date). We moved the pair into Game_Days(game_date, season_year_start), and Games now points to it through game_date. Every table is now in BCNF.
- **4NF:** no multivalued dependencies, because each player has one nationality and one position. If we later allow several, those move to their own tables (e.g. Player_Nationality).
 
## 4. Constraints the ERD can't show
- See `docs/constraints` for the full list
 
---
 
## Sprint 2 goals
| Goal | Success criterion | Status | Evidence |
|------|-------------------|--------|----------|
| Add game_type (regular / playoff) to Games | `DESCRIBE Games` shows it; any other value is rejected | Done | schema.sql |
| Write queries over the stats | Each query returns the hand-checked result on our sample data | Done | queries.sql (Q1–Q9) |
| Insert and delete data based on query predicates | Each block's count changes as commented (0→3, 5→4, 5→4, 11→10) and is restored after ROLLBACK | Done | modify.sql |
| Teaching-team feedback: query-driven DML was missing | Same as above | Done | modify.sql |
| Teaching-team feedback: written normal forms didn't match the video | Games violation fixed with Game_Days; remaining exception stated | Done | docs/bcnf, section 3 |
 
How the queries cover this module's competencies:
- **Aggregation with WHERE and HAVING:** Q2 (WHERE keeps regular-season rows; HAVING drops goalies with no shots)
- **Subquery aggregating aggregations:** Q7 (average of each skater's average)
- **DML with complex predicates:** modify.sql (INSERT … SELECT, DELETE with IN, NOT EXISTS, GROUP BY / HAVING)
 
---
 
## Sprint 3 plan
Covers ACID Transactions, Basic Security and Analysing Query Algorithms. Each goal has an objective measure we can check at the end of the sprint.
 
| # | Goal | Competencies covered | Current limitation | Objective measure |
|---|------|----------------------|--------------------|-------------------|
| 1 | Record a game safely: one transaction, with triggers enforcing our written rules | Atomicity, Consistency, Triggers | A failure midway leaves half a game; rules 3a, 3b, 4a exist only in relational algebra | Forced error → row counts unchanged after ROLLBACK; 3 of 3 violating inserts rejected |
| 2 | User roles and a public view | Manages access, Creates views | Every user can change everything, and fans can see private data (birth dates) | fan's INSERT fails with error 1142; fan can read the view but not Players; a row inserted through the view appears in Players |
| 3 | Index player lookups and analyse the B+-tree | External memory model, Index design | Looking up a player by last name scans the whole table | EXPLAIN goes from type ALL (~5,000 rows) to ref (1 row); lookup, range and insert I/Os calculated and compared |
| 4 | Fix the known query issues and analyse our query plans | Ternary logic (NULLs), SQL to plans, Pushing selections, Simplifies queries | See Known issues below; no plan analysis yet | Add a traded player to the test data: fixed Q3/Q4 count his points for the right team only; Q9 shows Matthews with NULL; 3 equivalent plans for Q1 return identical rows; Q7 rewritten as a join with identical output |
| 5 | (stretch) Concurrency and recovery tests | Isolation, Durability | No tests of concurrent updates or data recovery | Anomaly appears at READ COMMITTED and not at REPEATABLE READ; row counts after log replay equal the counts before the drop |
 
### Known issues (found in Sprint 2, fixed in Sprint 3)
 
| Query | Issue | Fix | Status |
|-------|-------|-----|--------|
| Q3, Q4 | Player_History is joined on player_id only, so a traded player's stats would count for every team he played for. Correct on our sample data only because each player has one stint. | Match the stint whose dates cover the game date | Fixed (tested with Garland, traded VAN → TOR) |
| Q8 | DISTINCT on names would merge two different players with the same name (the NHL has two Sebastian Ahos) | Add player_id to the SELECT | Fixed |
| Q9 | The inner join drops skaters with no playoff games (Matthews) | LEFT JOIN, with NULL playoff values | Fixed (Matthews and Garland show NULL) |
| Q1 | Groups by the names too, so it doesn't rely on player_id → name, and has no HAVING | Group by player_id only + HAVING | Fixed |
| Q7 | No existential condition | Add EXISTS (playoff skaters only) | Fixed, plus Q7b: the same query as joins only |
 
---
 
## Sprint 3 results
 
| # | Goal | Status |
|---|------|--------|
| 1 | Record a game safely: one transaction, with triggers enforcing our written rules | Done |
| 2 | User roles and a public view | Done |
| 3 | Index player lookups and analyse the B+-tree | Not completed (see below) |
| 4 | Fix the known query issues and analyse our query plans | Done |
| 5 | Concurrency and recovery tests | Not completed (see below) |
 
We prioritized goals 1, 2, and 4 because they fix wrong queries (queries that give wrong answers on traded players) and unsafe SQL code handling. Goals 3 and 5 are about performance and failure handling, which only matter once the data is correct.
 
Goal 4: fixed Q1, Q3, Q4, Q7, Q8, Q9 (see Known issues), added a traded player (Garland) to dml.sql to test Q3/Q4, added Q7b (Q7 rewritten as a join), and analysed Q1 as three equivalent plans in `sql/query_plans.sql` (row counts and reasoning in `docs/query_plans.md`).
 
## Goals we did not meet
 
**Goal 3: Index player lookups and analyse the B+-tree (not completed)**
Our sample data has only 7 players, which fit in a single block. In the EM model, a table scan of one block costs 1 I/O, while an index lookup costs at least 2, so the index could not show any benefit on our data. The goal also didn't define what the B+-tree analysis should include.
Restated: After loading a full season (see short-term goals), create an index on Players(last_name, first_name). Then calculate its fan-out and height from our schema's column sizes, and compare the I/O cost of a table scan with a B+-tree lookup, range search and insert. Done when the analysis shows fewer I/Os for a name lookup than a full scan.
 
**Goal 5: Concurrency and recovery tests (not completed)**
We ran out of time for this goal, and we left it behind as we felt it was the least important of the five. Our database has no concurrent users yet, since only our group adds data, one script at a time. Its data can be rebuilt by rerunning schema.sql and dml.sql, so there is nothing a crash could permanently lose. MySQL also provides isolation (REPEATABLE READ by default) and crash recovery through its logs without any work from us, while goals 1, 2 and 4 fixed problems in our own design.
Restated: On a local MySQL server, run two tests. (1) Lost update: two sessions read the same stat line, both add to it, and one write overwrites the other; done when we show one update being lost, and that locking the row with SELECT … FOR UPDATE prevents it. (2) Crash recovery: commit one game, start a second without committing, then kill the server; done when, after restart, the committed game is present and the uncommitted one is gone, matching undo/redo logging.
 
---
 
## Where we go from here: what our platform could look like
 
The database would sit behind a small web app for hockey fans. Each part uses something we built this sprint:
 
| Who | What they can do | Built on |
|-----|------------------|----------|
| Fans | Read public views only: leaderboards, team pages, player pages. No birth dates or other private data. | Goal 2 (fan role + public view) |
| Scorekeepers / import job | Record games. Each game goes in through one transaction, so it is either fully recorded or not at all, and triggers reject rows that break our written rules (a player with no active stint, a game before the season starts). | Goal 1 |
| Editors | Fix details the import doesn't cover, such as corrections or player information. | Goal 2 (inserts through the view) |
| Analysts | Run heavy queries (career totals, multi-season comparisons) on a read-only copy, so they don't slow down game recording. | Goal 4's fixed queries; the read-only copy is future work |
 
A typical night: games end → an import job pulls the box scores from a public NHL stats feed into staging tables → each game is moved in with one transaction → the public views (which always read the live tables) show the new data → fans see the new standings and leaders.
 
## Short-term goals
 
| Goal | Why | Done when |
|------|-----|-----------|
| Load a full season of real data | Our 7 players can't show indexing (goal 3), and a small hand-made data set hides bugs like the traded-player issue in Q3/Q4 (we only caught it by adding a traded player by hand) | Data from one full regular season is imported from the NHL's public stats, and the counts match the NHL's (32 teams, 1,312 games per season) |
| Finish goals 3 and 5 | Both are now clearly defined and only need real data and a local server | Each meets its restated "done when" above |
| Add team stats | Fans can compare players but not teams; we store team names and scores, but not stats like shots or power plays | Every game has a stats row for both teams, and each team's goals match the game's final score |
| Record each goal | We only store per-game totals, so fans can't see who scored or assisted on a specific goal, or in which period | A Goals table stores the scorer, up to two assisters, the goalie in the net, and the period and time; for every game, the goals and assists it adds up to match Skater_Game_Stats |
 
## Long-term goals
 
| Goal | Why it matters | What it would take |
|------|----------------|--------------------|
| Full history back to 1917 | Fans could look up and compare players from any era, not just recent seasons | Rule 1a already allows seasons from 1917. Teams have moved and been renamed (the Hartford Whalers became the Carolina Hurricanes), but Teams holds one name and one arena. A Team_History table with start and end dates would track this, the same way Player_History tracks stints |
| Play-by-play data | Fans and analysts could see every shot, hit and faceoff, not just per-game totals | Event tables would hold millions of rows per season, so indexing (goal 3) becomes essential, and events would be split up by season to keep them manageable |
| Live updates during games | Fans see stats as games happen instead of after they end | Many imports and edits writing at once makes goal 5's concurrency work a requirement, such as locking stat rows so updates aren't lost |
| More leagues (AHL, PWHL, international) | Fans could follow players across leagues, such as prospects moving from the AHL to the NHL | A League table, with Seasons identified by league and year; Player_History stints could then cross leagues |
 
---
 
## Use of AI
We used Claude (Anthropic) to review our ERD and queries and to explain our errors. Our team made every design decision (Game_Days, game_type, which queries to write), and we ran and checked all SQL ourselves.
 
 
