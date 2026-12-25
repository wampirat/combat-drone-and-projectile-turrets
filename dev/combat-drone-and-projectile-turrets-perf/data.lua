-- An enemy that stands still and cannot be shot down, so that a fight lasts as long as the measurement
local enemy = table.deepcopy(data.raw["unit"]["behemoth-biter"])
enemy.name, enemy.max_health, enemy.healing_per_tick = "perf-enemy", 1e9, 0
data:extend{enemy}
