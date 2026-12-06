# Query plans for Q1 (Sprint 3, goal 4)

Q1 lists the scoring leaders of the 2024 regular season. `sql/query_plans.sql` writes it three ways. All three return the same 5 rows as Q1 in `sql/queries.sql`:

| Player | GP | G | A | PTS |
|--------|----|---|---|-----|
| McDavid | 2 | 3 | 2 | 5 |
| Garland | 2 | 1 | 1 | 2 |
| Hughes | 1 | 1 | 1 | 2 |
| Matthews | 1 | 1 | 0 | 1 |
| Pettersson | 1 | 1 | 0 | 1 |

Notation: S = Skater_Game_Stats, P = Players, G = Games, D = Game_Days, σ = selection (WHERE), ⋈ = join, γ = grouping (GROUP BY + aggregates + HAVING).
Row counts are on our sample data (13 stat lines, 5 games, 5 game days).

## Plan A: straight from the SQL
γ( σ[season = 2024 ∧ type = regular]( S ⋈ P ⋈ G ⋈ D ) )

| Step | Rows out |
|------|----------|
| S ⋈ P | 13 |
| … ⋈ G | 13 |
| … ⋈ D | 13 |
| σ (season, type) | 7 |
| γ (group by player, HAVING points > 0) | 5 |

Every stat line, playoffs included, goes through all three joins. The 6 playoff lines are thrown away only at the end. **Rows passed between joins: 39.**

## Plan B: push the selections down
γ( S ⋈ P ⋈ σ[type = regular](G) ⋈ σ[season = 2024](D) )

A selection can move onto a table when every column it uses belongs to that table: game_type is a column of Games only, and season_year_start of Game_Days only. So each one is applied before any join:

| Step | Rows out |
|------|----------|
| σ[type = regular](G) | 3 of 5 games |
| σ[season = 2024](D) | 5 of 5 days |
| S ⋈ σ(G) | 7 |
| … ⋈ σ(D) | 7 |
| … ⋈ P | 7 |
| γ | 5 |

Only the 7 regular-season stat lines reach the joins. **Rows passed between joins: 21.**
(The season filter removes nothing on our data, since every game day belongs to 2024. With several seasons it would cut the joins down further.)

## Plan C: push the selections down and group before joining Players
( γ( S ⋈ σ[type = regular](G) ⋈ σ[season = 2024](D) ) ) ⋈ P

Players only adds the names. Grouping first can't change the answer, because:
- player_id is the key of Players, so each group joins to exactly one Players row (no copies);
- every stat line's player_id exists in Players (foreign key), so no group is lost.

| Step | Rows out |
|------|----------|
| S ⋈ σ(G) | 7 |
| … ⋈ σ(D) | 7 |
| γ | 5 |
| … ⋈ P | 5 |

Players is joined to 5 rows (one per skater) instead of 7. **Rows passed between joins: 19.**

## Comparison

| Plan | Rows passed between joins | Same 5 rows as Q1? |
|------|---------------------------|--------------------|
| A: SQL as written | 39 | ✅ |
| B: selections pushed down | 21 | ✅ |
| C: selections pushed down + group before joining Players | 19 | ✅ |

The rule behind it: **filter and shrink as early as possible, so every join works on fewer rows.** Plan C does the least work. On 13 stat lines the difference is tiny, but a full season has about 1,312 games × ~36 skaters ≈ 47,000 stat lines, and the gap grows with the data.

MySQL's optimizer usually pushes selections down by itself, so in practice Plans A and B tend to run the same way. Writing the plans out shows *why* they're equivalent and which order does the least work.
