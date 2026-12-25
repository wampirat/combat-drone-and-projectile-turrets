-- Rows of 50 turrets, 10 tiles apart, all facing south. This mod does nothing after the start, so all script time is that of the turrets.
local scene = require("scene")
local AMMO = {["gun-turret"] = "firearm-magazine", ["projectile-turret"] = "grenade-sabot", ["drone-turret"] = "defender-capsule-sabot", ["mine-turret"] = "land-mine-sabot"}

local function flat_surface()
    local settings = game.surfaces.nauvis.map_gen_settings
    for name in pairs(settings.autoplace_controls) do settings.autoplace_controls[name] = {frequency = 1, size = 0, richness = 1} end
    settings.cliff_settings = {name = "cliff", cliff_elevation_0 = 1024}
    settings.width, settings.height = 640, 640
    return game.create_surface("perf", settings)
end

script.on_init(function()
    local frozen = script.active_mods["space-age"] ~= nil
    local surface = frozen and game.planets.aquilo.create_surface() or flat_surface()
    surface.request_to_generate_chunks({0, 0}, 10)
    surface.force_generate_chunk_requests()
    local tiles = {}
    for x = -300, 300 do for y = -170, 170 do tiles[#tiles + 1] = {name = frozen and "snow-flat" or "grass-1", position = {x, y}} end end
    surface.set_tiles(tiles)
    for _, entity in pairs(surface.find_entities()) do entity.destroy() end

    local function put(name, x, y, force, direction) return surface.create_entity{name = name, position = {x, y}, force = force or "player", direction = direction, raise_built = true} end
    local built = 0
    for i = 0, scene.count - 1 do
        local x, y = i % 50 * 10 - 250, math.floor(i / 50) * 70 - 130
        if i % 50 == 0 then
            local source = put("electric-energy-interface", x - 8, y)
            source.power_production, source.electric_buffer_size, source.energy = 1e9, 1e11, 1e11
            put("substation", x - 6, y + 2)
        end
        put("substation", x + 4, y + 2)
        local turret = put(scene.turret, x, y, nil, 8)
        if turret then
            built = built + 1
            turret.insert{name = AMMO[scene.turret], count = 200}
        end
        if scene.turret == "mine-turret" and not scene.busy then
            for forward = 16, 22, 2 do for aside = -4, 4, 2 do put("thrown-land-mine", x + aside, y + forward) end end
        elseif scene.turret ~= "mine-turret" and scene.busy then put("perf-enemy", x, y + 20, "enemy").disabled_by_script = true end
    end
    log("PERF built " .. built .. " " .. scene.turret)
end)

script.on_event(defines.events.on_tick, function()
    script.on_event(defines.events.on_tick, nil)
    -- One turret is turned by 45 degrees in each tick
    if scene.turned then
        local turrets, i = game.surfaces[2].find_entities_filtered{name = "mine-turret"}, 0
        script.on_event(defines.events.on_tick, function(event)
            if event.tick < 299 then return end
            i = i % #turrets + 1
            turrets[i] = remote.call("combat-drone-and-projectile-turrets", "rotate_mine_turret", turrets[i])
        end)
    end
    local turret = game.surfaces[2].find_entities_filtered{name = scene.turret, limit = 1}[1]
    if turret then log("PERF frozen " .. tostring(turret.frozen) .. " energy " .. turret.energy) end
end)
