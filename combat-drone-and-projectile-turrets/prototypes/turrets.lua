-- The turrets are gun turrets that need power and take encased ammo.
local sounds = require("prototypes.sounds")
local util = require("util")

-- Sheets of dev/render: base, raise (8 frames) and shoot (at rest, 3 of recoil, more where a drum turns)
local function own_graphics(entity, shooting_frames)
    local folder = "__combat-drone-and-projectile-turrets-graphics__/graphics/entity/" .. entity.name .. "/"
    local sheets = require("__combat-drone-and-projectile-turrets-graphics__.graphics.entity." .. entity.name .. ".sheets")
    local function layers(sheet, changes, mask_flags)
        local result = {}
        for i, suffix in ipairs{"", "-mask", "-shadow"} do
            local layer = table.deepcopy(sheets[sheet .. suffix])
            layer.filename = folder .. sheet .. suffix .. ".png"
            layer.priority = "medium"
            if i == 2 then layer.flags, layer.apply_runtime_tint = mask_flags or {"mask"}, true end
            if i == 3 then layer.draw_as_shadow = true end
            for key, value in pairs(changes) do layer[key] = value end
            result[i] = layer
        end
        return {layers = result}
    end
    entity.prepared_animation = layers("shoot", {frame_sequence = {1}})
    entity.attacking_animation = layers("shoot", {frame_sequence = shooting_frames})
    entity.attacking_speed = 1 / entity.attack_parameters.cooldown
    if sheets["raise"] then
        entity.folded_animation = layers("raise", {frame_sequence = {1}})
        entity.preparing_animation = layers("raise", {})
        entity.folding_animation = layers("raise", {run_mode = "backward"})
    else -- does not fold
        entity.folded_animation = entity.prepared_animation
        entity.preparing_animation, entity.folding_animation = nil, nil
    end
    entity.graphics_set = {base_visualisation = {{animation = layers("base", {direction_count = 1}, {"mask", "low-object"})}}}
    if not feature_flags["freezing"] then return end

    -- Frost: the game draws it on the base of a frozen turret, frost.lua on the head
    local function frost(sheet)
        local layer = table.deepcopy(sheets[sheet])
        layer.filename = folder .. sheet .. ".png"
        return layer
    end
    table.insert(entity.graphics_set.base_visualisation, {animation = frost("basefrost"), draw_when_not_frozen = false, render_layer = "object", secondary_draw_order = -1}) -- over the shadow of the head
    for sheet, look in pairs{foldedfrost = "folded", shootfrost = "raised"} do
        if sheets[sheet] then
            local animation = frost(sheet)
            animation.type, animation.name = "rotated-animation", entity.name .. "-frost-" .. look
            data:extend{animation}
        end
    end
end

local function add_remnants(name, icon)
    local folder = "__combat-drone-and-projectile-turrets-graphics__/graphics/entity/" .. name .. "/"
    local sheets = require("__combat-drone-and-projectile-turrets-graphics__.graphics.entity." .. name .. ".sheets")
    local pictures = {}
    for i = 1, sheets.wreck.frame_count do
        local layers = {}
        for k, sheet in ipairs{"wreck", "wreck-mask"} do
            local frame = sheets[sheet]
            layers[k] = {filename = folder .. sheet .. ".png", width = frame.width, height = frame.height, x = frame.width * (i - 1),
                scale = frame.scale, shift = frame.shift, direction_count = 1, apply_runtime_tint = k == 2 or nil}
        end
        pictures[i] = {layers = layers}
    end
    local corpse = table.deepcopy(data.raw["corpse"]["gun-turret-remnants"])
    corpse.name = name .. "-remnants"
    corpse.icon = icon
    corpse.localised_name = {"remnant-name", {"entity-name." .. name}}
    corpse.animation = pictures
    data:extend{corpse}
end

local function add_turret(spec)
    local entity = table.deepcopy(data.raw["ammo-turret"]["gun-turret"])
    entity.name = spec.name
    entity.icon = "__combat-drone-and-projectile-turrets-graphics__/graphics/icons/" .. spec.name .. ".png"
    entity.corpse = spec.name .. "-remnants"
    entity.minable.result = spec.name
    entity.energy_source = spec.energy_source
    entity.energy_per_shot = spec.energy_per_shot
    entity.attack_parameters = spec.attack_parameters
    entity.created_effect = {type = "direct", action_delivery = {type = "instant", source_effects = {type = "script", effect_id = "turret-built"}}}
    own_graphics(entity, spec.shooting_frames)

    add_remnants(spec.name, entity.icon)

    local item = table.deepcopy(data.raw["item"]["gun-turret"])
    item.name = spec.name
    item.place_result = spec.name
    item.icon = entity.icon

    data:extend{
        entity,
        item,
        {
            type = "recipe",
            name = spec.name,
            enabled = false,
            energy_required = spec.crafting_time,
            ingredients = spec.ingredients,
            results = {{type = "item", name = spec.name, amount = 1}}
        }
    }
end

add_turret{
    name = "projectile-turret",
    shooting_frames = {2, 3, 4, 1, 1, 1, 5, 6, 7, 1, 1, 1},
    energy_source = {
        type = "electric",
        buffer_capacity = "200kJ",
        input_flow_limit = "50kW",
        drain = "5kW",
        usage_priority = "secondary-input"
    },
    energy_per_shot = "20kJ",
    attack_parameters = {
        type = "projectile",
        ammo_category = "projectile-turret-ammo",
        cooldown = 60,
        projectile_center = {0, -0.12}, -- the muzzle, less the 1 tile that the game draws projectiles above their position
        projectile_creation_distance = 0.86,
        range = 25,
        min_range = 5,
        lead_target_for_projectile_speed = 0.4,
        sound = sounds.launch
    },
    crafting_time = 12,
    ingredients = {
        {type = "item", name = "capsule-launcher", amount = 1},
        {type = "item", name = "gun-turret", amount = 1},
        {type = "item", name = "steel-plate", amount = 10},
        {type = "item", name = "electronic-circuit", amount = 5}
    }
}

add_turret{
    name = "drone-turret",
    shooting_frames = {2, 3, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1},
    energy_source = {
        type = "electric",
        buffer_capacity = "300kJ",
        input_flow_limit = "80kW",
        drain = "10kW",
        usage_priority = "secondary-input"
    },
    energy_per_shot = "40kJ",
    attack_parameters = {
        type = "projectile",
        ammo_category = "drone-turret-ammo",
        cooldown = 90,
        projectile_center = {0, -0.1},
        projectile_creation_distance = 0.23,
        range = 30,
        sound = sounds.launch
    },
    crafting_time = 16,
    ingredients = {
        {type = "item", name = "capsule-launcher", amount = 1},
        {type = "item", name = "gun-turret", amount = 1},
        {type = "item", name = "advanced-circuit", amount = 5},
        {type = "item", name = "flying-robot-frame", amount = 2}
    }
}

-- Faces one of 8 directions and shoots only at the targets that mine-turret.lua puts into the rectangle in front of it.
-- The range and the arc are what the game shows while the turret is placed. They end at the far corners of that rectangle.
add_turret{
    name = "mine-turret",
    shooting_frames = {1}, -- the recoil is below
    energy_source = {
        type = "electric",
        buffer_capacity = "200kJ",
        input_flow_limit = "50kW",
        drain = "5kW",
        usage_priority = "secondary-input"
    },
    energy_per_shot = "20kJ",
    attack_parameters = {
        type = "projectile",
        ammo_category = "mine-turret-ammo",
        cooldown = 20, -- the pause in mine-turret.lua and turning come on top, together a shot in about 70 ticks
        projectile_center = {0, -0.07},
        projectile_creation_distance = 0.44,
        min_range = 15,
        range = 25.2,
        turn_range = 0.19,
        sound = sounds.launch
    },
    crafting_time = 12,
    ingredients = {
        {type = "item", name = "capsule-launcher", amount = 1},
        {type = "item", name = "gun-turret", amount = 1},
        {type = "item", name = "steel-plate", amount = 10},
        {type = "item", name = "electronic-circuit", amount = 10}
    }
}

local turret = data.raw["ammo-turret"]["mine-turret"]
table.insert(turret.flags, "building-direction-8-way")
turret.turret_base_has_direction = true
turret.attack_target_mask = {"mine-turret-target"}
turret.alert_when_attacking = false
-- It leaves the attack with each shot, as mine-turret.lua takes the target away. So it recoils then, not while it attacks.
turret.ending_attack_animation = table.deepcopy(turret.attacking_animation)
for _, layer in pairs(turret.ending_attack_animation.layers) do layer.frame_sequence = {2, 3, 4, 1} end
turret.ending_attack_speed = 1 / 20
local connector = turret.circuit_connector and turret.circuit_connector[1]
if connector then
    turret.circuit_connector = {}
    for i = 1, 8 do turret.circuit_connector[i] = connector end
end

data:extend{
    {type = "trigger-target-type", name = "mine-turret-target"},
    {
        type = "simple-entity-with-force",
        name = "mine-turret-target",
        icon = turret.icon,
        hidden = true,
        flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable"},
        selectable_in_game = false,
        is_military_target = false,
        allow_run_time_change_of_is_military_target = true,
        trigger_target_mask = {"mine-turret-target"},
        max_health = 1000,
        collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
        collision_mask = {layers = {}},
        picture = util.empty_sprite()
    }
}

-- control.lua turns the turret with the keys that rotate things in the game
for _, name in pairs{"rotate", "reverse-rotate"} do
    data:extend{{type = "custom-input", name = "mine-turret-" .. name, key_sequence = "", linked_game_control = name, action = "lua"}}
end
