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

-- The casing is closed around its load when it leaves the muzzle and opens in flight after OPENS_AFTER ticks.
-- The two halves that fall off then are made by control.lua, because only a script can throw them in the direction of flight.
local OPENS_AFTER = 7
local LOAD_SIZE = 0.55 -- of a thrown capsule, so that it fits into the casing, and the casing into the barrels
local FLIGHT = 255 -- ticks, the most that the game allows and longer than any shot flies, because the animation starts again after them

local function shrink(layer)
    for _, part in ipairs(layer.layers or {}) do shrink(part) end
    if layer.filename then layer.scale = (layer.scale or 1) * LOAD_SIZE end
end

-- Changes a layer of the load's animation: nothing at first, then its own frames. Empty frames come from the casing's sheet.
local function appears_later(layer)
    if layer.layers then
        for _, part in ipairs(layer.layers) do appears_later(part) end
        return
    end
    local count, speed = layer.frame_count or 1, layer.animation_speed or 1
    local in_line = (layer.line_length or 0) > 0 and layer.line_length or count
    layer.stripes = {}
    for first = 0, count - 1, in_line do
        table.insert(layer.stripes, {filename = layer.filename, y = first / in_line * layer.height, width_in_frames = math.min(in_line, count - first), height_in_frames = 1})
    end
    table.insert(layer.stripes, {filename = "__combat-drone-and-projectile-turrets-graphics__/graphics/particle/sabot-closed.png", x = 64, width_in_frames = 1, height_in_frames = 1})
    layer.frame_sequence = {}
    for tick = 1, FLIGHT do layer.frame_sequence[tick] = tick <= OPENS_AFTER and count + 1 or math.floor(tick * speed) % count + 1 end
    layer.frame_count, layer.animation_speed = count + 1, 1
    layer.filename, layer.line_length = nil, nil
end

local function encased(animation)
    appears_later(animation)
    local closed = {
        filename = "__combat-drone-and-projectile-turrets-graphics__/graphics/particle/sabot-closed.png",
        width = 64, height = 64, scale = 0.25, frame_count = 2, line_length = 2, frame_sequence = {}
    }
    for tick = 1, FLIGHT do closed.frame_sequence[tick] = tick <= OPENS_AFTER and 1 or 2 end
    local layers = animation.layers or {animation}
    table.insert(layers, closed)
    return {layers = layers}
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
        delay = OPENS_AFTER,
        action = {
            type = "direct",
            action_delivery = {type = "instant", source_effects = {type = "script", effect_id = "sabot-opens"}}
        }
    }
}

for _, entry in ipairs(ammo) do
    local capsule = data.raw["capsule"][entry.capsule]
    local name = entry.capsule .. "-sabot"

    local projectile = table.deepcopy(data.raw["projectile"][entry.capsule])
    projectile.name = name
    adapt(projectile.action)
    shrink(projectile.animation)
    shrink(projectile.shadow)
    projectile.animation = encased(projectile.animation)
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
    item.icon = "__combat-drone-and-projectile-turrets-graphics__/graphics/icons/" .. name .. ".png"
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

-- Land mines are no capsules. Whoever shoots them, control.lua places the mine where it lands.
-- It looks different from a mine laid by hand, because it leaves no ghost and mine turrets count only thrown ones.
local graphics = "__combat-drone-and-projectile-turrets-graphics__/graphics/"
local mine = table.deepcopy(data.raw["land-mine"]["land-mine"])
mine.name = "thrown-land-mine"
mine.localised_description = {"entity-description.land-mine"}
mine.icon = graphics .. "icons/thrown-land-mine.png"
mine.icon_size = 64
mine.picture_safe.filename = graphics .. "entity/thrown-land-mine/mine.png"
mine.picture_set.filename = graphics .. "entity/thrown-land-mine/mine-set.png"
mine.create_ghost_on_death = false
mine.hidden_in_factoriopedia = true
table.insert(mine.flags, "not-blueprintable")

local thrown = table.deepcopy(data.raw["projectile"]["grenade"])
thrown.name = "land-mine-sabot"
thrown.action = {{type = "direct", action_delivery = {type = "instant", target_effects = {{type = "script", effect_id = "mine-lands"}}}}}
thrown.animation = table.deepcopy(mine.picture_safe)
shrink(thrown.animation)
shrink(thrown.shadow)
thrown.animation = encased(thrown.animation)
thrown.created_effect = {type = "direct", action_delivery = {type = "delayed", delayed_trigger = "sabot-opens"}}

local shot = table.deepcopy(data.raw["capsule"]["grenade"].capsule_action.attack_parameters.ammo_type.action)
for _, part in ipairs(shot) do
    local delivery = part.action_delivery
    if delivery.type == "projectile" then delivery.projectile, delivery.starting_speed = thrown.name, 0.4 end
end
table.insert(shot, {type = "direct", action_delivery = {type = "instant", source_effects = {type = "script", effect_id = "mine-shot"}}})

local item = table.deepcopy(data.raw["item"]["land-mine"])
item.type = "ammo"
item.name = thrown.name
item.place_result = nil
item.icon = "__combat-drone-and-projectile-turrets-graphics__/graphics/icons/land-mine-sabot.png"
item.icon_size = 64
item.order = item.order .. "[sabot]"
item.ammo_category = "mine-turret-ammo"
item.ammo_type = {target_type = "position", action = shot}

data:extend{
    mine,
    thrown,
    item,
    {
        type = "recipe",
        name = item.name,
        enabled = false,
        energy_required = 0.5,
        ingredients = {
            {type = "item", name = "land-mine", amount = 1},
            {type = "item", name = "sabot-casing", amount = 1}
        },
        results = {{type = "item", name = item.name, amount = 1}}
    }
}
