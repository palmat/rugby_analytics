# Rugby Analytics

An end-to-end analytics project built on Premiership Rugby data: Python ingestion into BigQuery, then a dbt dimensional model on top. The goal is a set of marts that can answer real coaching and scouting questions, and eventually a Claude API layer that writes scouting reports from them.

I built it to keep my own hands-on skills current (Python, dbt, BigQuery) after years of leading data teams, and because I wanted a data set I actually care about. It's a work in progress, and this README says honestly what exists and what doesn't yet.

## Stack

- **Ingestion:** Python (pandas, requests, google-cloud-bigquery), reading the rugbypy v3 parquet files
- **Warehouse:** Google BigQuery (EU), datasets `raw` and `rugby_dbt`
- **Transformation:** dbt-core with dbt-bigquery and dbt_utils
- **Planned:** Claude API for generated scouting reports

## How the data flows

```mermaid
flowchart LR
    A[rugbypy v3 parquet files] -->|Python extract| B[(BigQuery raw)]
    B --> C[staging views<br/>stg_rugbyapi__*]
    S[seeds<br/>ref_* reference data] --> D
    C --> D[intermediate<br/>int_team_match_stats]
    D --> E[marts: fact_team_match]
    S --> F[dims: dim_team, dim_player,<br/>dim_stadium, dim_position, dim_date]
    E --> G[Visualisation Layer: Power BI currently]
    F --> G
```

## Scope

The extract is deliberately limited to one competition and one season: the Premiership, 2025/26. That keeps runs fast and the data small enough to check by eye. Widening it is mostly a change to three constants in the extract script.

## The model

**Fact**

- `fact_team_match`, where the grain is **one row per team per match**. Each fixture produces two rows, one from each side's point of view, with an `is_home` / `is_away` flag and that team's stats (tries, carries, tackles, ruck speed, set piece, discipline and so on). I chose this grain over one row per match because most questions are about a team's performance ("how does Saints' ruck speed change away from home?"), and it avoids pairs of `home_x` / `away_x` columns everywhere.

**Dimensions**

- `dim_team`: club reference data, linked to the home stadium
- `dim_player`: players, with their most frequent position worked out from match appearances
- `dim_stadium`: home grounds plus the marquee-match venues. I first tried a full many-to-many between teams and grounds, but it added complexity nothing actually needed, so I simplified it.
- `dim_position`: positions 1–23, grouped into units (forwards and backs) and position groups
- `dim_date`: a standard calendar dimension

Surrogate keys come from a small adapter-dispatched macro (`int_surrogate_key`), with implementations for BigQuery and Redshift, so the models aren't tied to one warehouse.

## Data quality problems solved in the model

The source data is messy, and most of the interesting work is in `int_team_match_stats`:

- **Inconsistent team names and IDs.** The same club appears as "Northampton" and "Northampton Saints", sometimes under more than one ID. The `ref_team_name_mapping` seed resolves them to one team.
- **Wrong home and away labels.** The source's own home team label isn't always right. The true home side is resolved in priority order: a manual override for known one-off fixtures, then the venue's usual home club, then the source label.
- **Duplicate fixtures.** Some matches are ingested twice under different IDs, occasionally with the team names swapped but the scores left in place. Duplicates are found on date, teams and score pair, and only the self-consistent record is kept.
- **Sparse team stats.** The source's per-team files only hold a handful of this season's matches for each club. Player stats are much more complete. This is a limitation of the source, so some team-level metrics are thin for now.

## Known gaps in the source data

These are limits of the source, not bugs in the models. Nothing in the repo can recover them.

- **Five league fixtures have scores but no stats.** Leicester v Harlequins (4 Oct), Gloucester v Bristol (17 Oct), Newcastle v Leicester (28 Nov), Sale v Exeter (28 Nov) and Saracens v Bath (30 Nov) have no `team_stats` and no `player_stats` rows. With no tries, the try bonus point is 0 for those ten team-matches, so `total_points` is short against the official table: Leicester by 2, and Bath, Saracens, Bristol and Gloucester by 1 each (6 points in all). Compared with the final 2025/26 table for rounds 1-18, points for, wins and draws match for every team, so match points and scores are right and only the bonus points are affected. These fixtures also have no rows in `fact_player_match`.
- **No player data for the play-offs.** The two semi-finals (12 and 13 June) and the final (20 June) are in `match_details` with scores, but have no player rows.
- **No positions for the last rounds.** For the ten matches played between 29 May and 6 June every player's `position` is blank (446 rows), plus about 50 scattered blanks elsewhere.
- **Sparse team stats.** See above: `team_stats` only holds a rolling window per club.

Reference seeds have dbt tests (unique, not null, accepted values), and columns are documented with `{% docs %}` blocks.

## Design decisions

- **Added a `ref_rounds` seed** so `dim_date` can show which round (and competition/round type) each date falls in, without joining out to match data just to answer "what round was this?".

## Status

**Done**

- [x] Python extract into BigQuery `raw`
- [x] Staging models and reference seeds with tests
- [x] Dimensions for team, player, stadium, position and date
- [x] `fact_team_match`, checked against the official final table (see known gaps above)

**Next**

- [ ] A player-per-match fact
- [ ] dbt tests on the marts (key uniqueness, relationships)
- [ ] dbt tests on the intermediate layer, starting with `int_team_match_points`: unique `match_id` + `team_id` on `stg_rugbyapi__team_stats` (avoids join fan-out), not null on keys, and a check for matches with no team stats row
- [ ] Move the one-off corrections in `scripts/Data_Fixes.sql` into the model, so raw data stays untouched
- [ ] Claude API scouting report layer

**Future enhancements**

- [ ] Replace the inline player/team exclusions in `stg_rugbyapi__player_stats` with a `ref_player_team_exclusion` seed (`player_id`, `team_id`, `reason`). Staging, the squad intermediate model and the squad-versus-stats test would all read the same list, so a new bad pairing is one row in a CSV and not an edit in three places. The name corrections in staging would stay where they are, and the Tom Jordan exclusion would need rewriting as a player and team pair.

## Running it

```bash
python -m venv .venv && source .venv/bin/activate
pip install dbt-bigquery pandas pyarrow requests google-cloud-bigquery
python scripts/extract_rugbypy_to_bigquery.py   # load raw
dbt deps && dbt seed && dbt build
```

You'll need your own GCP project and a dbt `profiles.yml` pointing at it. Credentials aren't committed.

## Credits

The data comes from the [rugbypy](https://github.com/seanyboi/rugbypy) project ([rugbydata](https://github.com/seanyboi/rugbydata)).
