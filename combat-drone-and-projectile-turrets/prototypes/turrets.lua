-- Both turrets are gun turrets that need power and take encased ammo.
local sounds = require("prototypes.sounds")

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
    entity.folded_animation = layers("raise", {frame_sequence = {1}})
    entity.preparing_animation = layers("raise", {})
    entity.folding_animation = layers("raise", {run_mode = "backward"})
    entity.prepared_animation = layers("shoot", {frame_sequence = {1}})
    entity.attacking_animation = layers("shoot", {frame_sequence = shooting_frames})
    entity.attacking_speed = 1 / entity.attack_parameters.cooldown
    entity.graphics_set = {base_visualisation = {animation = layers("base", {direction_count = 1}, {"mask", "low-object"})}}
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

-- The robots that a drone turret can have, for each quality. control.lua counts them.
local most = {}
for name, quality in pairs(data.raw["quality"]) do most[name] = tostring(10 + quality.level) end
data.raw["ammo-turret"]["drone-turret"].custom_tooltip_fields = {
    {name = {"description.drone-turret-robots"}, value = "10", quality_values = most}
}
