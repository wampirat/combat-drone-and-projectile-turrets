local util = require("util")

local function picture(name) return {{icon = "__combat-drone-and-projectile-turrets-graphics__/graphics/technology/" .. name .. ".png", icon_size = 256}} end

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

add_technology("capsule-launcher", picture("capsule-launcher"), {"military-science-pack"}, 75, 15,
    {"automation-science-pack", "logistic-science-pack", "military-science-pack"},
    {"capsule-launcher", "sabot-casing", "grenade-sabot"})
add_technology("projectile-turret", picture("projectile-turret"), {"capsule-launcher", "gun-turret"}, 100, 15,
    {"automation-science-pack", "logistic-science-pack", "military-science-pack"},
    {"projectile-turret"})
add_technology("drone-turret", picture("drone-turret"), {"projectile-turret", "defender", "robotics"}, 300, 45,
    {"automation-science-pack", "logistic-science-pack", "military-science-pack", "chemical-science-pack"},
    {"drone-turret"})

-- Encased ammo of a capsule that a vanilla technology unlocks. It costs the same science packs.
local function add_ammo_technology(name, capsule_technology, recipes)
    local packs = {}
    for _, pack in ipairs(data.raw["technology"][capsule_technology].unit.ingredients) do packs[#packs + 1] = pack[1] end
    add_technology(name, picture(name), {"capsule-launcher", capsule_technology}, 50, 30, packs, recipes)
end

add_ammo_technology("encased-capsules", "military-3", {"poison-capsule-sabot", "slowdown-capsule-sabot"})
add_ammo_technology("encased-cluster-grenade", "military-4", {"cluster-grenade-sabot"})
add_ammo_technology("encased-defender", "defender", {"defender-capsule-sabot"})
add_ammo_technology("encased-distractor", "distractor", {"distractor-capsule-sabot"})
add_ammo_technology("encased-destroyer", "destroyer", {"destroyer-capsule-sabot"})
add_ammo_technology("encased-land-mine", "land-mine", {"land-mine-sabot"})
add_technology("mine-turret", picture("mine-turret"), {"projectile-turret", "encased-land-mine"}, 150, 30,
    {"automation-science-pack", "logistic-science-pack", "military-science-pack"},
    {"mine-turret"})

-- Read by control.lua, which counts the robots
for level = 1, 4 do
    local packs = {"automation-science-pack", "logistic-science-pack", "military-science-pack", "chemical-science-pack"}
    local prerequisites = {level == 1 and "drone-turret" or "drone-turret-capacity-" .. level - 1}
    if level >= 3 then packs[#packs + 1] = "utility-science-pack" end
    if level == 3 then prerequisites[#prerequisites + 1] = "utility-science-pack" end
    local name = "drone-turret-capacity-" .. level
    add_technology(name, util.technology_icon_constant_capacity(picture("drone-turret")[1].icon), prerequisites, 100 * level, 30, packs, {})
    local technology = data.raw["technology"][name]
    technology.upgrade = true
    technology.effects = {{type = "nothing", effect_description = {"modifier-description.drone-turret-capacity", "5"}, icons = technology.icons}}
end

-- Research for shooting speed counts from the level at which it reaches rockets. With all levels everything shoots twice as fast.
for level, modifier in pairs{[3] = 0.1, [4] = 0.2, [5] = 0.3, [6] = 0.4} do
    local technology = data.raw["technology"]["weapon-shooting-speed-" .. level]
    for _, category in ipairs{"projectile-turret-ammo", "drone-turret-ammo", "mine-turret-ammo"} do
        if technology and technology.effects then table.insert(technology.effects, {type = "gun-speed", ammo_category = category, modifier = modifier}) end
    end
end
