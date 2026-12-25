-- Development-only scene. Run it through dev/shoot.ps1, which joins the pictures of a turret into one sheet.
-- Each turret stands alone: 8 of each kind shoot in 8 directions, 4 of each kind are folded. The items lie on the ground.
local TURRETS = {["projectile-turret"] = "grenade-sabot", ["drone-turret"] = "defender-capsule-sabot"}
local options = require("options")
local STEP, SIZE = 80, 8

script.on_init(function()
    local surface = game.create_surface("shots", {width = 1200, height = 700, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}, tile = {treat_missing_as_default = false, settings = {["dirt-4"] = {}}}}})
    surface.always_day = true
    storage.surface, storage.views, storage.items = surface, {}, {}
    local function spot(x, y) surface.request_to_generate_chunks({x, y}, 1) end
    local row = 0
    for name, ammo in pairs(TURRETS) do
        row = row + 1
        for k = 0, 11 do
            local x, y = -440 + k * STEP, -200 + row * STEP
            spot(x, y); surface.force_generate_chunk_requests()
            local shooting = k < 8
            local entity = surface.create_entity{name = name, position = {x, y}, force = "player", direction = shooting and 0 or (k - 8) * 4}
            if not entity then log("SHOT FAIL no " .. name) return end
            if shooting then
                surface.create_entity{name = "substation", position = {x - 6, y + 6}, force = "player"}
                local source = surface.create_entity{name = "electric-energy-interface", position = {x - 9, y + 6}, force = "player"}
                source.power_production, source.electric_buffer_size, source.energy = 1e7, 1e9, 1e9
                entity.get_inventory(defines.inventory.turret_ammo).insert{name = ammo, count = 10}
                local angle = k / 8 * 2 * math.pi
                surface.create_entity{name = "behemoth-biter", position = {x + 16 * math.sin(angle), y - 16 * math.cos(angle)}, force = "enemy"}.disabled_by_script = true
            end
            storage.views[#storage.views + 1] = {string.format("%s/%02d", name, k), {x, y - 0.5}}
        end
    end
    spot(0, 250); surface.force_generate_chunk_requests()
    local names = {"sabot-casing", "capsule-launcher", "projectile-turret", "drone-turret"}
    for name in pairs(prototypes.item) do if name:find("%-sabot$") then names[#names + 1] = name end end
    for i, name in ipairs(names) do
        surface.create_entity{name = "item-on-ground", position = {i - #names / 2 - 0.5, 250}, stack = {name = name}}
    end
end)

script.on_event(defines.events.on_tick, function(event)
    if event.tick == options.at then
        for _, view in pairs(storage.views) do
            game.take_screenshot{surface = storage.surface, position = view[2], zoom = options.zoom, path = view[1] .. ".png",
                resolution = {SIZE * 32 * options.zoom, SIZE * 32 * options.zoom}, show_entity_info = false, force_render = true, daytime = 0}
        end
        game.take_screenshot{surface = storage.surface, position = {0, 250}, zoom = 4, path = "items.png", resolution = {1536, 256}, show_entity_info = false, force_render = true, daytime = 0}
        game.set_wait_for_screenshots_to_finish()
    elseif event.tick == options.at + 60 then
        log("SHOT DONE")
    end
end)
