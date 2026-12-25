local sounds = require("prototypes.sounds")

data:extend{
    {
        type = "gun",
        name = "capsule-launcher",
        subgroup = "gun",
        order = "b[capsule-launcher]",
        stack_size = 5,
        icon = "__combat-drone-and-projectile-turrets-graphics__/graphics/icons/capsule-launcher.png",
        attack_parameters = {
            type = "projectile",
            ammo_categories = {"projectile-turret-ammo", "drone-turret-ammo", "mine-turret-ammo"},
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
