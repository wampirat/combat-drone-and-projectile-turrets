-- Both turrets are gun turrets that need power and take encased ammo.
local sounds = require("prototypes.sounds")
local ANIMATIONS = {"folded_animation", "preparing_animation", "prepared_animation", "attacking_animation", "folding_animation"}

local function add_turret(spec)
    local entity = table.deepcopy(data.raw["ammo-turret"]["gun-turret"])
    entity.name = spec.name
    entity.minable.result = spec.name
    entity.energy_source = spec.energy_source
    entity.energy_per_shot = spec.energy_per_shot
    entity.attack_parameters = spec.attack_parameters
    for _, name in ipairs(ANIMATIONS) do
        for _, layer in ipairs(entity[name].layers) do
            if not layer.draw_as_shadow then layer.tint = spec.tint end
        end
    end

    local item = table.deepcopy(data.raw["item"]["gun-turret"])
    item.name = spec.name
    item.place_result = spec.name
    item.icons = {{icon = item.icon, icon_size = item.icon_size, tint = spec.icon_tint}}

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
    tint = {r = 0.85, g = 0.2, b = 0.2, a = 1},
    icon_tint = {r = 0.85, g = 0.2, b = 0.2, a = 1},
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
        projectile_creation_distance = 1,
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
    tint = {r = 0.15, g = 0.15, b = 0.15, a = 1},
    icon_tint = {r = 0.25, g = 0.25, b = 0.25, a = 1},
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
        projectile_creation_distance = 1,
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
