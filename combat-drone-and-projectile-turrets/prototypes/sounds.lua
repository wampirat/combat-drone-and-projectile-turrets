local sounds = {}

-- A dull thump, quieter and higher than the tank cannon it is made from
sounds.launch = {
    category = "weapon",
    variations = {}
}
for i = 1, 5 do
    sounds.launch.variations[i] = {filename = "__base__/sound/fight/tank-cannon-" .. i .. ".ogg", volume = 0.35, min_speed = 1.3, max_speed = 1.45}
end

return sounds
