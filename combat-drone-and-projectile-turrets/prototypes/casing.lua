local icon = "__combat-drone-and-projectile-turrets-graphics__/graphics/icons/sabot-casing.png"

local function half(changes)
    local sheet = {filename = "__combat-drone-and-projectile-turrets-graphics__/graphics/particle/sabot-half.png", width = 64, height = 64, frame_count = 16, line_length = 8, variation_count = 1, scale = 0.25}
    for key, value in pairs(changes) do sheet[key] = value end
    return sheet
end

data:extend{
    {
        type = "item",
        name = "sabot-casing",
        subgroup = "ammo",
        order = "a[sabot-casing]",
        stack_size = 100,
        icon = icon
    },
    {
        type = "recipe",
        name = "sabot-casing",
        enabled = false,
        ingredients = {
            {type = "item", name = "iron-plate", amount = 1},
            {type = "item", name = "copper-cable", amount = 2}
        },
        results = {{type = "item", name = "sabot-casing", amount = 1}}
    },
    {type = "ammo-category", name = "projectile-turret-ammo", icon = icon},
    {type = "ammo-category", name = "drone-turret-ammo", icon = icon},
    {type = "ammo-category", name = "mine-turret-ammo", icon = icon},
    {
        -- Half of a casing that falls off behind the muzzle, see ammo.lua
        type = "optimized-particle",
        name = "sabot-half",
        life_time = 60 * 6,
        fade_away_duration = 60,
        movement_modifier_when_on_ground = 0.2,
        render_layer = "projectile",
        render_layer_when_on_ground = "lower-object-above-shadow",
        pictures = {sheet = half{}},
        shadows = {sheet = half{tint = {0, 0, 0, 0.5}, shift = {0.05, 0.05}}}
    }
}
