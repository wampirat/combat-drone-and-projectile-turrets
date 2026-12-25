local sounds = require("prototypes.sounds")
local source = data.raw["gun"]["rocket-launcher"]

data:extend{
    {
        type = "gun",
        name = "capsule-launcher",
        subgroup = "gun",
        order = "b[capsule-launcher]",
        stack_size = 5,
        icons = {{icon = source.icon, icon_size = source.icon_size, tint = {r = 0.7, g = 0.7, b = 1.0, a = 1.0}}},
        attack_parameters = {
            type = "projectile",
            ammo_categories = {"projectile-turret-ammo", "drone-turret-ammo"},
            cooldown = 30,
            movement_slow_down_factor = 0.1,
            projectile_creation_distance = 0.6,
            range = 35,
            sound = sounds.launch
        }
    },
    {
        type = "recipe",
        name = "capsule-launcher",
        enabled = false,
        energy_required = 15,
        ingredients = {
            {type = "item", name = "iron-plate", amount = 10},
            {type = "item", name = "steel-plate", amount = 5},
            {type = "item", name = "electronic-circuit", amount = 5}
        },
        results = {{type = "item", name = "capsule-launcher", amount = 1}}
    }
}
