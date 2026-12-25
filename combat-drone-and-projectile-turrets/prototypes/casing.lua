local source = data.raw["ammo"]["firearm-magazine"]
local icons = {{icon = source.icon, icon_size = source.icon_size, tint = {r = 1.0, g = 0.6, b = 0.2, a = 1.0}}}

data:extend{
    {
        type = "item",
        name = "sabot-casing",
        subgroup = "ammo",
        order = "a[sabot-casing]",
        stack_size = 100,
        icons = icons
    },
    {
        type = "recipe",
        name = "sabot-casing",
        enabled = false,
        ingredients = {
            {type = "item", name = "iron-plate", amount = 1},
            {type = "item", name = "copper-cable", amount = 2}
        },
        results = {{type = "item", name = "sabot-casing", amount = 1}}
    },
    {type = "ammo-category", name = "projectile-turret-ammo", icons = icons},
    {type = "ammo-category", name = "drone-turret-ammo", icons = icons}
}
