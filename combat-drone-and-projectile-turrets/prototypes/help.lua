-- Animated demonstrations in the Factoriopedia, and tips with the same scenes.
-- The scenes run as console commands in a small map of their own, with control.lua of this mod.
local START = [[
    local surface = game.surfaces[1]
    game.simulation.camera_position = {%s, %s}
    game.simulation.camera_zoom = %s
    surface.build_checkerboard{{-60, -40}, {60, 40}}

    local function put(name, x, y, force, direction)
        return surface.create_entity{name = name, position = {x, y}, force = force or "player", direction = direction, raise_built = true}
    end
    -- A turret that nothing destroys. Its source of power is out of sight.
    local function turret(name, x, ammo, count)
        local entity = put(name, x, 0, "player", defines.direction.east)
        entity.destructible = false
        local poles = {put("medium-electric-pole", x - 2.5, 0.5), put("substation", x - 9, 0), put("substation", x - 26, 0), put("electric-energy-interface", x - 26, 4)}
        for _, pole in pairs(poles) do pole.destructible = false end
        script.on_nth_tick(60, function() if entity.get_item_count(ammo) < count then entity.insert{name = ammo, count = count} end end)
        return entity
    end
    -- Biters walk to x on the left
    local function wave(count, from, to)
        for i = 1, count do
            local biter = put("small-biter", from + (i %% 3) * 1.5, (i - (count + 1) / 2) * 1.6, "enemy")
            biter.commandable.set_command{type = defines.command.go_to_location, destination = {to, biter.position.y / 3}, radius = 2, distraction = defines.distraction.none}
        end
    end
    local function clean(x)
        for _, biter in pairs(surface.find_entities_filtered{type = "unit"}) do if biter.position.x < x then biter.destroy() end end
        for _, corpse in pairs(surface.find_entities_filtered{type = "corpse"}) do corpse.destroy() end
    end
]]

-- The window of the Factoriopedia is small, so everything is shown smaller there
local function scene(x, y, zoom, code)
    return function(share) return {init = START:format(x, y, zoom * share) .. code, mods = {"combat-drone-and-projectile-turrets"}, mute_alert_sounds = true} end
end

local scenes = {
    ["capsule-launcher"] = scene(1, 0, 1, [[
    local shooter = put("character", -10, 0, "player", defines.direction.east)
    shooter.destructible = false
    shooter.insert{name = "capsule-launcher"}
    shooter.insert{name = "grenade-sabot", count = 100}
    wave(5, 11, -4)
    script.on_nth_tick(400, function() clean(100) wave(5, 11, -4) shooter.insert{name = "grenade-sabot", count = 10} end)
    script.on_event(defines.events.on_tick, function()
        local enemy = surface.find_nearest_enemy{position = shooter.position, max_distance = 20, force = "player"}
        shooter.shooting_state = {state = enemy and defines.shooting.shooting_enemies or defines.shooting.not_shooting, position = enemy and enemy.position or {10, 0}}
    end)
]]),
    ["projectile-turret"] = scene(1, 0, 1, [[
    turret("projectile-turret", -9, "grenade-sabot", 10)
    wave(6, 15, -3)
    script.on_nth_tick(360, function() clean(100) wave(6, 15, -3) end)
]]),
    ["drone-turret"] = scene(0, 0, 0.9, [[
    turret("drone-turret", -10, "defender-capsule-sabot", 5)
    wave(6, 16, -4)
    script.on_nth_tick(420, function() clean(100) wave(6, 16, -4) end)
]]),
    -- The rectangle is the one that the script of the mod shows for a selected turret. Two mines in three are there from the start.
    ["mine-turret"] = scene(0, 0, 0.75, [[
    turret("mine-turret", -14, "land-mine-sabot", 5)
    local corners = {{1, -10}, {9, -10}, {9, 10}, {1, 10}}
    rendering.draw_polygon{color = {0.05, 0.12, 0.03, 0.1}, vertices = {corners[1], corners[2], corners[4], corners[3]}, surface = surface, draw_on_ground = true}
    for i = 1, 4 do rendering.draw_line{color = {0.3, 0.8, 0.2}, width = 2, from = corners[i], to = corners[i % 4 + 1], surface = surface, draw_on_ground = true} end
    for i = 0, 11 do put("thrown-land-mine", 2 + i % 3 * 3 + i % 2 * 0.6, -8 + math.floor(i / 3) * 5 + i % 3) end
    script.on_nth_tick(480, function(event) clean(0) if event.tick > 0 then wave(4, 18, -5) end end)
]])
}

data.raw["gun"]["capsule-launcher"].factoriopedia_simulation = scenes["capsule-launcher"](0.8)
data:extend{{type = "tips-and-tricks-item-category", name = "sabot-turrets", order = "l-[sabot-turrets]"}}
for i, name in ipairs{"capsule-launcher", "projectile-turret", "drone-turret", "mine-turret"} do
    if i > 1 then data.raw["ammo-turret"][name].factoriopedia_simulation = scenes[name](name == "mine-turret" and 0.55 or 0.8) end
    data:extend{{
        type = "tips-and-tricks-item",
        name = "sabot-turrets-" .. name,
        category = "sabot-turrets",
        order = string.char(96 + i),
        tag = "[item=" .. name .. "]",
        is_title = i == 1,
        indent = i > 1 and 1 or 0,
        trigger = {type = "research", technology = name},
        simulation = scenes[name](1)
    }}
end
