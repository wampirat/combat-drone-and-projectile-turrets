-- Encased ammo: a vanilla capsule in a sabot casing. The capsule and the projectile it throws have the same name,
-- and so do the encased ammo and its own copy of that projectile.
local ammo = {
    {capsule = "grenade", category = "projectile-turret-ammo", speed = 0.4},
    {capsule = "cluster-grenade", category = "projectile-turret-ammo", speed = 0.4},
    {capsule = "poison-capsule", category = "projectile-turret-ammo", speed = 0.4},
    {capsule = "slowdown-capsule", category = "projectile-turret-ammo", speed = 0.4},
    {capsule = "defender-capsule", category = "drone-turret-ammo", speed = 0.3},
    {capsule = "distractor-capsule", category = "drone-turret-ammo", speed = 0.3},
    {capsule = "destroyer-capsule", category = "drone-turret-ammo", speed = 0.3}
}

local friendly_fire = settings.startup["encased-grenades-friendly-fire"].value

-- Changes the trigger of an own projectile: explosions can spare the shooter's side, and the script hears of new robots
local function adapt(trigger)
    if type(trigger) ~= "table" then return end
    if trigger.type == "area" and not friendly_fire then trigger.force = "not-same" end
    if trigger.type == "create-entity" and data.raw["combat-robot"][trigger.entity_name] then trigger.trigger_created_entity = true end
    if trigger.type == "projectile" and trigger.projectile == "grenade" then trigger.projectile = "cluster-grenade-sabot-part" end
    for _, part in pairs(trigger) do adapt(part) end
end

-- The casing opens in flight, a few ticks after the shot. Each half breaks away at a slightly different place and speed.
local function half_falls_off(side)
    return {
        type = "create-particle",
        particle_name = "sabot-half",
        offsets = {{side * 0.2, -0.7}},
        offset_deviation = {{-0.3, -0.3}, {0.3, 0.3}}, -- the game does not turn this box
        rotate_offsets = true,
        initial_height = 1,
        initial_height_deviation = 0.1,
        initial_vertical_speed = 0.03,
        initial_vertical_speed_deviation = 0.025,
        movement_multiplier = 0.5, -- of the speed of the load
        speed_from_center = 0.07, -- away from the point in "offsets", so in a random direction
        speed_from_center_deviation = 0.04,
        frame_speed = 0.5,
        frame_speed_deviation = 0.35
    }
end

-- What a cluster grenade scatters: grenades that follow the same rules, but have no casing to lose
local part = table.deepcopy(data.raw["projectile"]["grenade"])
part.name = "cluster-grenade-sabot-part"
adapt(part.action)

data:extend{
    part,
    {
        type = "delayed-active-trigger",
        name = "sabot-opens",
        delay = 6,
        action = {
            type = "direct",
            action_delivery = {type = "instant", source_effects = {half_falls_off(-1), half_falls_off(1)}}
        }
    }
}

for _, entry in ipairs(ammo) do
    local capsule = data.raw["capsule"][entry.capsule]
    local name = entry.capsule .. "-sabot"

    local projectile = table.deepcopy(data.raw["projectile"][entry.capsule])
    projectile.name = name
    adapt(projectile.action)
    projectile.created_effect = {type = "direct", action_delivery = {type = "delayed", delayed_trigger = "sabot-opens"}}

    -- What throwing the capsule does, with its sounds, only faster
    local action = table.deepcopy(capsule.capsule_action.attack_parameters.ammo_type.action)
    for _, part in ipairs(action) do
        local delivery = part.action_delivery
        if delivery.type == "projectile" then delivery.projectile, delivery.starting_speed = name, entry.speed end
    end

    local item = table.deepcopy(capsule)
    item.type = "ammo"
    item.name = name
    item.capsule_action = nil
    item.icons = nil
    item.icon = "__combat-drone-and-projectile-turrets__/graphics/icons/" .. name .. ".png"
    item.icon_size = 64
    item.order = capsule.order .. "[sabot]"
    item.ammo_category = entry.category
    item.ammo_type = {
        target_type = "position",
        action = action
    }

    data:extend{
        projectile,
        item,
        {
            type = "recipe",
            name = name,
            enabled = false,
            energy_required = 0.5,
            ingredients = {
                {type = "item", name = entry.capsule, amount = 1},
                {type = "item", name = "sabot-casing", amount = 1}
            },
            results = {{type = "item", name = name, amount = 1}}
        }
    }
end
