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
    ps.match_id,
    {{ int_surrogate_key(['ps.player_id']) }} AS player_key,
    {{ int_surrogate_key(['t.team_id']) }} AS team_key,
    cast(ps.game_date AS int64) AS date_key,
    -- recorded position if there is one, else the player's primary position,
    -- else the unknown row
    coalesce(
        {{ int_surrogate_key(['rp.position_id']) }},
        dpl.primary_position_key,
        {{ int_surrogate_key(['-1']) }}
    ) AS position_key,
    (rp.position_id IS NULL) AS is_position_imputed,
    ps.carries,
    ps.carries_per_minute,
    ps.metres_carried,
    --   meters_run as metres_run,
    --   runs,
    ps.line_breaks,
    --   clean_breaks,
    ps.defenders_beaten,
    ps.offloads,
    ps.passes,
    ps.try_assists,
    ps.tries,
    ps.points,
    ps.kicks,
    --   kick_percent_success,
    --   kicks_from_hand,
    ps.conversion_goals,
    ps.penalty_goals,
    ps.drop_goals_converted,
    --   tackles,
    ps.tackles_made,
    ps.tackles_completed,
    ps.tackles_missed,
    --   missed_tackles,
    ps.dominant_tackles,
    ps.total_tackles_per_minute,
    ps.lineouts_won,
    --   lineout_won_steal,
    --   total_lineouts,
    --   mauls_won,
    --   rucks_won,
    ps.ruck_turnovers,
    ps.turnovers_won,
    ps.turnovers_lost,
    --   turnovers_conceded,
    --   turnover_knock_on,
    ps.penalties_conceded,
    --   total_free_kicks_conceded,
    ps.yellow_cards,
    ps.red_cards,
    'Y' AS has_stats
FROM {{ ref('stg_rugbyapi__player_stats') }} AS ps
LEFT JOIN {{ ref('ref_team') }} AS t
    ON ps.team_id = t.source_team_id
LEFT JOIN {{ ref('ref_position') }} AS rp
    ON nullif(ps.position, '') = rp.position
LEFT JOIN {{ ref('dim_player') }} AS dpl
    ON {{ int_surrogate_key(['ps.player_id']) }} = dpl.player_key
UNION ALL
SELECT
    tsp.match_id,
    {{ int_surrogate_key(['tsp.player_id']) }} AS player_key,
    {{ int_surrogate_key(['t.team_id']) }} AS team_key,
    cast(tsp.game_date AS int64) AS date_key,
    -- squad-only rows have no recorded position: always the player's primary
    coalesce(dpl.primary_position_key, {{ int_surrogate_key(['-1']) }}) AS position_key,
    TRUE AS is_position_imputed,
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
    tsp.has_stats
FROM team_stats_players AS tsp
LEFT JOIN {{ ref('ref_team') }} AS t
    ON tsp.team_id = t.source_team_id
LEFT JOIN {{ ref('dim_player') }} AS dpl
    ON {{ int_surrogate_key(['tsp.player_id']) }} = dpl.player_key
WHERE NOT EXISTS (
    SELECT 1
    FROM {{ ref('stg_rugbyapi__player_stats') }} AS st
    WHERE
        st.match_id = tsp.match_id
        AND st.team_id = tsp.team_id
        AND st.player_id = tsp.player_id
)
