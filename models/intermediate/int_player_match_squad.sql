SELECT
    match_id,
    team_id,
    player_id,
    game_date,
    'N' AS has_stats
FROM {{ ref('stg_rugbyapi__team_stats') }}
CROSS JOIN UNNEST(JSON_VALUE_ARRAY(players)) AS player_id
WHERE
    NOT (player_id = '5fbe8077' AND team_id = '30ca1553')
    AND NOT (player_id = '96ac148c' AND team_id = '1e02b3c3')
    AND NOT (player_id = '25e68db4' AND team_id = 'ebd7f173')
