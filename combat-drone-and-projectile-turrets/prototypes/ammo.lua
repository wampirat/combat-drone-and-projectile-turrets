-- Encased ammo: a vanilla capsule in a sabot casing. The capsule and the projectile it throws have the same name.
local ammo = {
    {capsule = "grenade", category = "projectile-turret-ammo", speed = 0.4, technology = "capsule-launcher"},
    {capsule = "cluster-grenade", category = "projectile-turret-ammo", speed = 0.4, technology = "military-4"},
    {capsule = "poison-capsule", category = "projectile-turret-ammo", speed = 0.4, technology = "military-3"},
    {capsule = "slowdown-capsule", category = "projectile-turret-ammo", speed = 0.4, technology = "military-3"},
    {capsule = "defender-capsule", category = "drone-turret-ammo", speed = 0.3, technology = "defender"},
    {capsule = "distractor-capsule", category = "drone-turret-ammo", speed = 0.3, technology = "distractor"},
    {capsule = "destroyer-capsule", category = "drone-turret-ammo", speed = 0.3, technology = "destroyer"}
}

for _, entry in ipairs(ammo) do
    local capsule = data.raw["capsule"][entry.capsule]
    local name = entry.capsule .. "-sabot"

    local icons = table.deepcopy(capsule.icons) or {{icon = capsule.icon, icon_size = capsule.icon_size or 64, shift = {0, 0}}}
    for _, layer in ipairs(table.deepcopy(data.raw["item"]["sabot-casing"].icons)) do
        layer.shift = {0, 0}
        icons[#icons + 1] = layer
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
        category = entry.category,
        target_type = "position",
        action = {
            type = "direct",
            action_delivery = {type = "projectile", projectile = entry.capsule, starting_speed = entry.speed}
        }
    }

    data:extend{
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

return ammo
