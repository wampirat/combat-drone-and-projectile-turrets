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
    if trigger.type == "projectile" and trigger.projectile == "grenade" then trigger.projectile = "grenade-sabot" end
    for _, part in pairs(trigger) do adapt(part) end
end

for _, entry in ipairs(ammo) do
    local capsule = data.raw["capsule"][entry.capsule]
    local name = entry.capsule .. "-sabot"

    local icons = table.deepcopy(capsule.icons) or {{icon = capsule.icon, icon_size = capsule.icon_size or 64, shift = {0, 0}}}
    for _, layer in ipairs(table.deepcopy(data.raw["item"]["sabot-casing"].icons)) do
        layer.scale, layer.shift = 0.25, {8, 8}
        icons[#icons + 1] = layer
    end

    local projectile = table.deepcopy(data.raw["projectile"][entry.capsule])
    projectile.name = name
    adapt(projectile.action)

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
    item.icon = nil
    item.icon_size = nil
    item.icons = icons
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
