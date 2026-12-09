{{ config(severity='warn') }}

-- every player named in a team's matchday squad (stg_rugbyapi__team_stats.players,
-- a JSON array of player ids) should have a row in stg_rugbyapi__player_stats for
-- that match and team. Returns the squad players who don't.
--
-- Expected failures today (source gaps, not model bugs): five October matches
-- where the source has squads but no player stats (158 squad players).
--
-- The two pairs excluded at the bottom are rows removed on purpose in
-- stg_rugbyapi__player_stats (wrong player_id/team combinations), but the squad
-- lists still name them. Keep them in step with the exclusions in that model.

with squad as (

    select
        t.match_id,
        t.team_id,
        player_id
    from {{ ref('stg_rugbyapi__team_stats') }} as t,
        unnest(json_value_array(t.players)) as player_id

),

played as (

    select distinct
        match_id,
        team_id,
        player_id
    from {{ ref('stg_rugbyapi__player_stats') }}

)

select
    s.match_id,
    s.team_id,
    s.player_id
from squad as s
left join played as p
    on s.match_id = p.match_id
    and s.team_id = p.team_id
    and s.player_id = p.player_id
where p.player_id is null
    -- known bad player_id / team pairs excluded in staging
    and not (s.player_id = '5fbe8077' and s.team_id = '30ca1553')  -- Sam Grahamslaw tagged Northampton
    and not (s.player_id = '96ac148c' and s.team_id = '1e02b3c3')  -- Tom Jordan tagged Newcastle
    and not (s.player_id = '25e68db4' and s.team_id = 'ebd7f173')  -- Tom Willis's duplicate rows under Tomos Williams' id, tagged Saracens
