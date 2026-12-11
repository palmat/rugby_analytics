select
    {{ int_surrogate_key(['position_id']) }} as position_key,
    position_id,
    position,
    position_description,
    position_group,
    position_unit,
    shirt_number
from {{ ref('ref_position') }}
