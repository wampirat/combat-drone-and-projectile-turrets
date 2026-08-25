-- 1. AMMO CATEGORIES
data:extend{
    {
        type = "ammo-category",
        name = "projectile-turret-ammo"
    },
    {
        type = "ammo-category",
        name = "drone-turret-ammo"
    }
}

-- Safe Icon Copy Helper
local function set_item_icon(dest, source_type, source_name)
    local src = data.raw[source_type] and data.raw[source_type][source_name]
    if src then
        if src.icon then
            dest.icon = src.icon
            dest.icon_size = src.icon_size
            dest.icon_mipmaps = src.icon_mipmaps
        elseif src.icons then
            dest.icons = table.deepcopy(src.icons)
        end
    end
end

-- Compose a stacked icon from the base ammo/capsule and the sabot casing.
-- The base icon stays centered; the sabot icon is layered in the lower-right.
local function set_sabot_stacked_icon(dest, base, sabot)
    local function get_icon_layers(source)
        if not source then
            return {}
        end

        if source.icons then
            return table.deepcopy(source.icons)
        elseif source.icon then
            return {{
                icon = source.icon,
                icon_size = source.icon_size or 64,
                icon_mipmaps = source.icon_mipmaps
            }}
        end

        return {}
    end

    local base_layers = get_icon_layers(base)
    local sabot_layers = get_icon_layers(sabot)

    if #base_layers == 0 and #sabot_layers == 0 then
        return
    end

    -- Keep the original projectile/drone icon as the full-size base layer.
    for _, layer in ipairs(base_layers) do
        layer.shift = layer.shift or {0, 0}
    end

    -- Put the sabot casing directly over the base icon, centered.
    for _, layer in ipairs(sabot_layers) do
        layer.shift = {0, 0}
    end

    dest.icon = nil
    dest.icon_size = nil
    dest.icon_mipmaps = nil
    dest.icons = {}

    for _, layer in ipairs(base_layers) do
        table.insert(dest.icons, layer)
    end
    for _, layer in ipairs(sabot_layers) do
        table.insert(dest.icons, layer)
    end
end

-- 2. SABOT CASING ITEM & RECIPE (Tinted Item Icon using a safe item source like gun-magazine or iron-plate)
local base_icon_source = data.raw["item"]["gun-magazine"] or data.raw["item"]["iron-plate"]
local sabot_casing_item = {
    type = "item",
    name = "sabot-casing",
    subgroup = "ammo",
    order = "a[sabot-casing]",
    stack_size = 100,
    icons = {
        {
            icon = base_icon_source.icon,
            icon_size = base_icon_source.icon_size,
            tint = {r = 1.0, g = 0.6, b = 0.2, a = 1.0} -- Orange-gold metallic tint
        }
    }
}

local sabot_casing_recipe = {
    type = "recipe",
    name = "sabot-casing",
    enabled = false,
    ingredients = {
        {type = "item", name = "iron-plate", amount = 1},
        {type = "item", name = "copper-cable", amount = 2}
    },
    results = {{type = "item", name = "sabot-casing", amount = 1}}
}

-- 3. SABOT ENCASING HELPER
local function create_sabot_ammo(item_name, ammo_category, projectile_name, speed, tech_unlock)
    local cap = data.raw["capsule"][item_name]
    if cap then
        -- Encased Ammo variant
        local ammo_item = table.deepcopy(cap)
        ammo_item.name = item_name .. "-sabot"
        ammo_item.type = "ammo"
        ammo_item.ammo_category = ammo_category
        ammo_item.order = (cap.order or "a") .. "[sabot]"

        -- Stack the original projectile/drone icon with the sabot casing icon.
        local sabot_casing = data.raw["item"]["sabot-casing"]
        set_sabot_stacked_icon(ammo_item, cap, sabot_casing)

        ammo_item.ammo_type = {
            category = ammo_category,
            target_type = "position",
            action = {
                type = "direct",
                action_delivery = {
                    type = "projectile",
                    projectile = projectile_name,
                    starting_speed = speed or 0.4
                }
            }
        }

        -- Crafting Recipe combining base item + sabot casing
        local sabot_recipe = {
            type = "recipe",
            name = item_name .. "-sabot",
            enabled = false,
            energy_required = 0.5,
            ingredients = {
                {type = "item", name = item_name, amount = 1},
                {type = "item", name = "sabot-casing", amount = 1}
            },
            results = {{type = "item", name = item_name .. "-sabot", amount = 1}}
        }

        data:extend{ammo_item, sabot_recipe}

        -- Append recipe unlock to corresponding technology
        if tech_unlock then
            local tech = data.raw["technology"][tech_unlock]
            if tech then
                tech.effects = tech.effects or {}
                table.insert(tech.effects, {type = "unlock-recipe", recipe = item_name .. "-sabot"})
            end
        end
    end
end

-- Sprite Tinting Helper
local function apply_tint(turret, color)
    local anims = {"folded_animation", "preparing_animation", "prepared_animation", "attacking_animation", "folding_animation"}
    for _, anim_name in ipairs(anims) do
        if turret[anim_name] and turret[anim_name].layers then
            for _, layer in pairs(turret[anim_name].layers) do
                if not layer.draw_as_shadow then
                    layer.tint = color
                end
            end
        end
    end
end

-- 4. HANDHELD CAPSULE LAUNCHER (LONG RANGE) with Tinted Icon
local capsule_launcher = {
    type = "gun",
    name = "capsule-launcher",
    subgroup = "gun",
    order = "b[capsule-launcher]",
    attack_parameters = {
        type = "projectile",
        ammo_categories = {"projectile-turret-ammo", "drone-turret-ammo"},
        cooldown = 30,
        movement_slow_down_factor = 0.1,
        projectile_creation_distance = 0.6,
        range = 35
    },
    stack_size = 5
}
capsule_launcher.icons = {
    {
        icon = data.raw["gun"]["rocket-launcher"].icon,
        icon_size = data.raw["gun"]["rocket-launcher"].icon_size,
        tint = {r = 0.7, g = 0.7, b = 1.0, a = 1.0} -- Light steel blue tint
    }
}

local capsule_launcher_recipe = {
    type = "recipe",
    name = "capsule-launcher",
    enabled = false,
    ingredients = {
        {type = "item", name = "iron-plate", amount = 10},
        {type = "item", name = "steel-plate", amount = 5},
        {type = "item", name = "electronic-circuit", amount = 5}
    },
    results = {{type = "item", name = "capsule-launcher", amount = 1}}
}

-- 5. PROJECTILE TURRET (RED) - Electric Powered
local projectile_turret = table.deepcopy(data.raw["ammo-turret"]["gun-turret"])
projectile_turret.name = "projectile-turret"
projectile_turret.minable.result = "projectile-turret"
projectile_turret.automated_ammo_count = 10
apply_tint(projectile_turret, {r=0.85, g=0.2, b=0.2, a=1})

-- Add electric energy consumption (idle drain + per shot cost)
projectile_turret.energy_source = {
    type = "electric",
    buffer_capacity = "200kJ",
    input_flow_limit = "50kW",
    drain = "5kW",
    usage_priority = "secondary-input"
}
projectile_turret.energy_per_shot = "20kJ"

projectile_turret.attack_parameters = {
    type = "projectile",
    ammo_category = "projectile-turret-ammo",
    cooldown = 60,
    projectile_creation_distance = 1,
    range = 25,
    min_range = 5
}

local projectile_turret_item = table.deepcopy(data.raw["item"]["gun-turret"])
projectile_turret_item.name = "projectile-turret"
projectile_turret_item.place_result = "projectile-turret"
projectile_turret_item.icons = {
    {
        icon = data.raw["item"]["gun-turret"].icon,
        icon_size = data.raw["item"]["gun-turret"].icon_size,
        tint = {r = 0.85, g = 0.2, b = 0.2, a = 1}
    }
}

local projectile_turret_recipe = {
    type = "recipe",
    name = "projectile-turret",
    enabled = false,
    ingredients = {
        {type = "item", name = "capsule-launcher", amount = 1},
        {type = "item", name = "gun-turret", amount = 1},
        {type = "item", name = "steel-plate", amount = 10},
        {type = "item", name = "electronic-circuit", amount = 5}
    },
    results = {{type = "item", name = "projectile-turret", amount = 1}}
}

-- 6. COMBAT DRONE TURRET (BLACK) - Electric Powered
local drone_turret = table.deepcopy(data.raw["ammo-turret"]["gun-turret"])
drone_turret.name = "drone-turret"
drone_turret.minable.result = "drone-turret"
drone_turret.automated_ammo_count = 10
apply_tint(drone_turret, {r=0.15, g=0.15, b=0.15, a=1})

-- Add electric energy consumption (idle drain + per shot cost)
drone_turret.energy_source = {
    type = "electric",
    buffer_capacity = "300kJ",
    input_flow_limit = "80kW",
    drain = "10kW",
    usage_priority = "secondary-input"
}
drone_turret.energy_per_shot = "40kJ"

drone_turret.attack_parameters = {
    type = "projectile",
    ammo_category = "drone-turret-ammo",
    cooldown = 90,
    projectile_creation_distance = 1,
    range = 30,
    min_range = 0
}

local drone_turret_item = table.deepcopy(data.raw["item"]["gun-turret"])
drone_turret_item.name = "drone-turret"
drone_turret_item.place_result = "drone-turret"
drone_turret_item.icons = {
    {
        icon = data.raw["item"]["gun-turret"].icon,
        icon_size = data.raw["item"]["gun-turret"].icon_size,
        tint = {r = 0.25, g = 0.25, b = 0.25, a = 1}
    }
}

local drone_turret_recipe = {
    type = "recipe",
    name = "drone-turret",
    enabled = false,
    ingredients = {
        {type = "item", name = "capsule-launcher", amount = 1},
        {type = "item", name = "gun-turret", amount = 2},
        {type = "item", name = "processing-unit", amount = 5},
        {type = "item", name = "flying-robot-frame", amount = 2}
    },
    results = {{type = "item", name = "drone-turret", amount = 1}}
}

-- 7. TECHNOLOGIES
local capsule_launcher_tech = {
    type = "technology",
    name = "capsule-launcher",
    prerequisites = {"military-2"},
    unit = {
        count = 75,
        time = 15,
        ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"military-science-pack", 1}
        }
    },
    effects = {
        {type = "unlock-recipe", recipe = "capsule-launcher"},
        {type = "unlock-recipe", recipe = "sabot-casing"}
    }
}
set_item_icon(capsule_launcher_tech, "technology", "military-2")

local projectile_turret_tech = {
    type = "technology",
    name = "projectile-turret",
    prerequisites = {"capsule-launcher", "gun-turret"},
    unit = {
        count = 100,
        time = 15,
        ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"military-science-pack", 1}
        }
    },
    effects = {
        {type = "unlock-recipe", recipe = "projectile-turret"}
    }
}
set_item_icon(projectile_turret_tech, "technology", "military-2")

local drone_turret_tech = {
    type = "technology",
    name = "drone-turret",
    prerequisites = {"projectile-turret", "defender"},
    unit = {
        count = 300,
        time = 45,
        ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"military-science-pack", 1},
            {"chemical-science-pack", 1},
            {"utility-science-pack", 1}
        }
    },
    effects = {
        {type = "unlock-recipe", recipe = "drone-turret"}
    }
}
set_item_icon(drone_turret_tech, "technology", "defender")

-- Register main entities
data:extend{
    sabot_casing_item,
    sabot_casing_recipe,
    capsule_launcher,
    capsule_launcher_recipe,
    capsule_launcher_tech,
    projectile_turret,
    projectile_turret_item,
    projectile_turret_recipe,
    projectile_turret_tech,
    drone_turret,
    drone_turret_item,
    drone_turret_recipe,
    drone_turret_tech
}

-- Create Sabot variants and attach recipe unlocks directly to respective technologies
create_sabot_ammo("grenade", "projectile-turret-ammo", "grenade", 0.4, "capsule-launcher")
create_sabot_ammo("cluster-grenade", "projectile-turret-ammo", "cluster-grenade", 0.4, "military-3")
create_sabot_ammo("poison-capsule", "projectile-turret-ammo", "poison-capsule", 0.4, "military-3")
create_sabot_ammo("slowdown-capsule", "projectile-turret-ammo", "slowdown-capsule", 0.4, "military-3")

create_sabot_ammo("defender-capsule", "drone-turret-ammo", "defender-capsule", 0.3, "defender")
create_sabot_ammo("distractor-capsule", "drone-turret-ammo", "distractor-capsule", 0.3, "distractor")
create_sabot_ammo("destroyer-capsule", "drone-turret-ammo", "destroyer-capsule", 0.3, "destroyer")