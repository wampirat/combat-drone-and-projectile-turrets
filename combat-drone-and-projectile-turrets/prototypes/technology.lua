local ammo = require("prototypes.ammo")

local function add_technology(name, icons, prerequisites, count, time, packs, recipes)
    local ingredients, effects = {}, {}
    for _, pack in ipairs(packs) do ingredients[#ingredients + 1] = {pack, 1} end
    for _, recipe in ipairs(recipes) do effects[#effects + 1] = {type = "unlock-recipe", recipe = recipe} end
    data:extend{{
        type = "technology",
        name = name,
        icons = icons,
        prerequisites = prerequisites,
        unit = {count = count, time = time, ingredients = ingredients},
        effects = effects
    }}
end

add_technology("capsule-launcher", data.raw["gun"]["capsule-launcher"].icons, {"military-science-pack"}, 75, 15,
    {"automation-science-pack", "logistic-science-pack", "military-science-pack"},
    {"capsule-launcher", "sabot-casing"})
add_technology("projectile-turret", data.raw["item"]["projectile-turret"].icons, {"capsule-launcher", "gun-turret"}, 100, 15,
    {"automation-science-pack", "logistic-science-pack", "military-science-pack"},
    {"projectile-turret"})
add_technology("drone-turret", data.raw["item"]["drone-turret"].icons, {"projectile-turret", "defender", "chemical-science-pack"}, 300, 45,
    {"automation-science-pack", "logistic-science-pack", "military-science-pack", "chemical-science-pack"},
    {"drone-turret"})

for _, entry in ipairs(ammo) do
    table.insert(data.raw["technology"][entry.technology].effects, {type = "unlock-recipe", recipe = entry.capsule .. "-sabot"})
end
