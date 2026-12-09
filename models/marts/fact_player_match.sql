WITH team_stats_players AS (
    SELECT
        match_id,
        team_id,
        player_id,
        game_date,
        has_stats
    FROM {{ ref('int_player_match_squad') }}
)

SELECT
   match_id,
   {{ int_surrogate_key(['player_id']) }} as player_key,
   {{ int_surrogate_key(['t.team_id']) }} as team_key,
   cast(game_date as int64) as date_key,
   position,
   carries,
   carries_per_minute,
   metres_carried,
--   meters_run as metres_run,
--   runs,
   line_breaks,
--   clean_breaks,
   defenders_beaten,
   offloads,
   passes,
   try_assists,
   tries,
   points,
   kicks,
--   kick_percent_success,
--   kicks_from_hand,
   conversion_goals,
   penalty_goals,
   drop_goals_converted,
--   tackles,
   tackles_made,
   tackles_completed,
   tackles_missed,
--   missed_tackles,
   dominant_tackles,
   total_tackles_per_minute,
   lineouts_won,
--   lineout_won_steal,
--   total_lineouts,
--   mauls_won,
--   rucks_won,
   ruck_turnovers,
   turnovers_won,
   turnovers_lost,
--   turnovers_conceded,
--   turnover_knock_on,
   penalties_conceded,
--   total_free_kicks_conceded,
   yellow_cards,
   red_cards,
   'Y' as has_stats
FROM {{ ref('stg_rugbyapi__player_stats') }} AS ps
LEFT JOIN {{ ref('ref_team') }} AS t 
    ON t.source_team_id = ps.team_id
UNION ALL
SELECT
   match_id,
   {{ int_surrogate_key(['tsp.player_id']) }} as player_key,
   {{ int_surrogate_key(['t.team_id']) }} as team_key,
   cast(tsp.game_date as int64) as date_key,
   NULL AS position,
   NULL AS carries,
   NULL AS carries_per_minute,
   NULL AS metres_carried,
--   NULL AS metres_run,
--   NULL AS runs,
   NULL AS line_breaks,
--   NULL AS clean_breaks,
   NULL AS defenders_beaten,
   NULL AS offloads,
   NULL AS passes,
   NULL AS try_assists,
   NULL AS tries,
   NULL AS points,
   NULL AS kicks,
--   NULL AS kick_percent_success,
--   NULL AS kicks_from_hand,
   NULL AS conversion_goals,
   NULL AS penalty_goals,
   NULL AS drop_goals_converted,
--   NULL AS tackles,
   NULL AS tackles_made,
   NULL AS tackles_completed,
   NULL AS tackles_missed,
--   NULL AS missed_tackles,
   NULL AS dominant_tackles,
   NULL AS total_tackles_per_minute,
   NULL AS lineouts_won,
--   NULL AS lineout_won_steal,
--   NULL AS total_lineouts,
--   NULL AS mauls_won,
--   NULL AS rucks_won,
   NULL AS ruck_turnovers,
   NULL AS turnovers_won,
   NULL AS turnovers_lost,
--   NULL AS turnovers_conceded,
--   NULL AS turnover_knock_on,
   NULL AS penalties_conceded,
--   NULL AS total_free_kicks_conceded,
   NULL AS yellow_cards,
   NULL AS red_cards,
   has_stats
FROM team_stats_players tsp
LEFT JOIN {{ ref('ref_team') }} AS t 
    ON t.source_team_id = tsp.team_id
WHERE NOT EXISTS (
    SELECT 1
    FROM {{ ref('stg_rugbyapi__player_stats') }} as st
    WHERE st.match_id = tsp.match_id
        AND st.team_id = tsp.team_id
        AND st.player_id = tsp.player_id
)
