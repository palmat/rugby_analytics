{{ config(severity='warn') }}

-- every player in dim_player should have a recorded primary position, i.e. a
-- primary_position_key that is not the unknown row (position_id = -1).
-- not_null can't catch this because unknown is a real row in dim_position.
--
-- Expected failures today (source gap, not a model bug): 11 players whose only
-- appearances have a blank position in player_stats (late-season rows).

select
    d.player_id,
    d.name
from {{ ref('dim_player') }} as d
inner join {{ ref('dim_position') }} as p
    on d.primary_position_key = p.position_key
where p.position_id = -1
