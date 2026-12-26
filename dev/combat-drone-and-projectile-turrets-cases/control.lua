-- Development-only test of single rules, each on its own spot. Run it through dev/test.ps1.
-- check(name, ok, detail, bug): with a number from dev/PLAN.md as bug, a failure is reported as KNOWN and does not fail the run.
-- Remove the number when the bug is fixed.
local MOD_RECIPE = {["sabot-casing"] = true, ["capsule-launcher"] = true, ["projectile-turret"] = true, ["drone-turret"] = true, ["mine-turret"] = true}
local INV = defines.inventory
local SPACING = 150
local surface

local function check(name, ok, detail, bug)
    local result = ok and "PASS " or bug and "KNOWN " .. bug .. " " or "FAIL "
    log("CASE " .. result .. name .. (detail ~= nil and detail ~= "" and " [" .. (type(detail) == "table" and serpent.line(detail) or tostring(detail)) .. "]" or ""))
end
local function info(text) log("CASE INFO " .. text) end

local function put(name, x, y, force, quality, direction)
    local entity = surface.create_entity{name = name, direction = direction, position = {x, y}, force = force or "player", quality = quality, raise_built = true}
    if not entity then check("place " .. name, false) end
    return entity
end

-- An enemy that stands still
local function target(x, y, name)
    local biter = put(name or "behemoth-biter", x, y, "enemy")
    biter.disabled_by_script = true
    return biter
end

local function turret(name, x, ammo, count, unpowered, force, quality, direction)
    local entity = put(name, x, 0, force, quality, direction)
    if not unpowered then
        local source = put("electric-energy-interface", x - 6, 0, force)
        source.power_production, source.electric_buffer_size, source.energy = 1e7, 1e9, 1e9
        put("substation", x - 3, 0, force)
    end
    entity.get_inventory(INV.turret_ammo).insert{name = ammo, count = count, quality = quality}
    return entity
end
local function ammo_left(entity) return entity.get_inventory(INV.turret_ammo).get_item_count() end
local function robots(x) return surface.find_entities_filtered{type = "combat-robot", area = {{x - 70, -70}, {x + 70, 70}}} end

local cases = {}
local function case(name, ticks, build, finish, each) cases[#cases + 1] = {name = name, ticks = ticks, build = build, finish = finish, each = each} end

for _, ammo in ipairs{"grenade-sabot", "cluster-grenade-sabot", "poison-capsule-sabot", "slowdown-capsule-sabot"} do
    case("projectile turret fires " .. ammo, 480, function(x, c)
        c.turret, c.target = turret("projectile-turret", x, ammo, 5), target(x + 15, 0)
    end, function(c)
        check(c.name, ammo_left(c.turret) < 5, "left " .. ammo_left(c.turret))
        if ammo:find("slowdown") then check(ammo .. " slows the enemy down", c.slowed)
        else check(ammo .. " hurts the enemy", c.target.health < c.target.max_health, c.target.health .. " of " .. c.target.max_health) end
    end, function(c) if c.target.stickers then c.slowed = true end end)
end

for ammo, robot in pairs{["defender-capsule-sabot"] = "defender", ["distractor-capsule-sabot"] = "distractor", ["destroyer-capsule-sabot"] = "destroyer"} do
    case("drone turret launches " .. ammo, 480, function(x, c)
        c.turret, c.target = turret("drone-turret", x, ammo, 2), target(x + 20, 0, "big-spitter")
    end, function(c)
        check(c.name, (c.most or 0) > 0, (c.most or 0) .. " robots from " .. 2 - ammo_left(c.turret) .. " capsules")
        check(robot .. " stays near the enemy", c.near and c.near > 0.8 * c.seen, (c.near or 0) .. " of " .. (c.seen or 0) .. " looks")
        check(robot .. " attacks the enemy", not c.target.valid or c.target.health < c.target.max_health, c.track)
    end, function(c, x)
        local found = surface.find_entities_filtered{name = robot, area = {{x - 70, -70}, {x + 70, 70}}}
        c.most = math.max(c.most or 0, #found)
        for _, r in pairs(c.target.valid and found or {}) do -- they return once it is dead
            c.seen = (c.seen or 0) + 1
            if math.abs(r.position.x - x - 20) < 10 then c.near = (c.near or 0) + 1 end
        end
        if found[1] and game.tick % 60 == 0 then c.track = (c.track or "tiles from the turret:") .. string.format(" %.0f", found[1].position.x - x) end
    end)
end

-- Research for explosives must help encased grenades exactly as thrown ones, and not touch poison
for ammo, expected in pairs{["grenade-sabot"] = 2.45, ["poison-capsule-sabot"] = 1} do
    case("explosives research changes the damage of " .. ammo .. " as it should", 1500, function(x, c)
        c.targets = {}
        for i, force in ipairs{"player", "researched"} do
            local at = x + (i - 1) * 60 - 30
            turret("projectile-turret", at, ammo, 1, false, force)
            c.targets[i] = target(at + 15, 0).unit_number
        end
    end, function(c)
        local without, with = storage.damage[c.targets[1]] or 0, storage.damage[c.targets[2]] or 0
        check(c.name, without > 0 and math.abs(with / without - expected) < 0.02, without .. " without and " .. with .. " with research")
    end)
end

case("no shots without power", 480, function(x, c)
    c.turret = turret("projectile-turret", x, "grenade-sabot", 5, true); target(x + 15, 0)
end, function(c) check(c.name, ammo_left(c.turret) == 5) end)

case("projectile turret has a dead zone", 480, function(x, c)
    c.turret = turret("projectile-turret", x, "grenade-sabot", 5); target(x + 3, 0)
end, function(c) check(c.name, ammo_left(c.turret) == 5) end)

case("grenades near own buildings follow the setting", 480, function(x, c)
    c.turret, c.target = turret("projectile-turret", x, "grenade-sabot", 5), target(x + 5.6, 0)
    c.wall, c.tree = put("stone-wall", x + 4, 3), put("tree-01", x + 7, 3, "neutral")
end, function(c)
    local hurt = settings.startup["encased-grenades-friendly-fire"].value
    for _, own in pairs{c.turret, c.wall} do
        check(c.name, own.valid and (own.health < own.max_health) == hurt, "friendly fire " .. tostring(hurt) .. ", health " .. (own.valid and own.health or "destroyed"))
    end
    check("grenades still hurt trees", not c.tree.valid or c.tree.health < c.tree.max_health)
end)

case("grenades hit an enemy that runs past", 600, function(x, c)
    c.turret, c.target = turret("projectile-turret", x, "grenade-sabot", 20), put("big-biter", x + 15, -50, "enemy")
    c.target.commandable.set_command{type = defines.command.go_to_location, destination = {x + 15, 60}, distraction = defines.distraction.none}
end, function(c)
    check(c.name, c.hit, 20 - ammo_left(c.turret) .. " shots, lowest health " .. (c.lowest or 0))
end, function(c)
    if c.target.valid then
        c.lowest = math.min(c.lowest or math.huge, c.target.health)
        c.hit = c.hit or c.target.health < c.target.max_health
    else c.hit, c.lowest = true, 0 end
end)

case("robots do not pile up", 3600, function(x, c)
    c.turret, c.target, c.most = turret("drone-turret", x, "defender-capsule-sabot", 100), target(x + 20, 0), 0
end, function(c)
    check(c.name, c.most >= 8 and c.most <= 12, "up to " .. c.most .. " defenders from one turret in a minute, " .. 100 - ammo_left(c.turret) .. " capsules")
    check("a turret shoots again when its robots are gone", c.again, c.waited and "waited" or "never waited")
end, function(c, x)
    c.target.health = c.target.max_health
    if game.tick % 30 == 0 then
        c.most = math.max(c.most, #robots(x))
        if c.turret.disabled_by_script then c.waited = true elseif c.waited then c.again = true end
    end
end)

-- First an enemy in the east, then one in the west, then only one out of range
case("robots hunt in the range of the turret and return", 2400, function(x, c)
    c.turret, c.target, c.far = turret("drone-turret", x, "destroyer-capsule-sabot", 1), target(x + 20, 0), target(x, 45)
end, function(c, x)
    check("robots go for the next enemy in range", c.west ~= nil and c.west < 10, c.west)
    check("robots return when no enemy is in range", c.home ~= nil and c.home < 12, c.home)
end, function(c, x)
    if c.target.valid then c.target.health = c.target.max_health end
    c.far.health = c.far.max_health
    if game.tick == 600 then c.target.destroy(); c.target = target(x - 20, 0) end
    local function farthest(at)
        local most = 0
        for _, r in pairs(robots(x)) do most = math.max(most, math.sqrt((r.position.x - at) ^ 2 + r.position.y ^ 2)) end
        return most
    end
    if game.tick == 1400 then c.west = farthest(x - 20); c.target.destroy() end
    if game.tick == 2300 then c.home = #robots(x) > 0 and farthest(x) or nil end
end)

case("capacity research lets a turret have more robots", 2600, function(x, c)
    c.turret, c.target, c.most = turret("drone-turret", x, "defender-capsule-sabot", 100, false, "researched"), target(x + 20, 0), 0
end, function(c)
    check(c.name, c.most >= 14 and c.most <= 16, "up to " .. c.most)
end, function(c, x)
    c.target.health = c.target.max_health
    if game.tick % 30 == 0 then c.most = math.max(c.most, #robots(x)) end
end)

for _, ammo in ipairs{"grenade-sabot", "defender-capsule-sabot"} do
    case("handheld launcher fires " .. ammo, 240, function(x, c)
        c.man, c.target = put("character", x, 0), target(x + 20, 0)
        c.man.get_inventory(INV.character_guns).insert("capsule-launcher")
        c.man.get_inventory(INV.character_ammo).insert{name = ammo, count = 5}
    end, function(c)
        local left = c.man.get_inventory(INV.character_ammo).get_item_count()
        check(c.name, left < 5, "left " .. left)
    end, function(c) c.man.shooting_state = {state = defines.shooting.shooting_enemies, position = c.target.valid and c.target.position or {0, 0}} end)
end

-- Better turrets reach farther, and the script must know it. The robots are of the quality of their capsule.
-- Mine turrets: the rectangle is 15 to 23 tiles ahead and 20 wide
local function all_mines(x) return surface.find_entities_filtered{name = "thrown-land-mine", area = {{x - 70, -70}, {x + 70, 70}}} end
local function outside(x, direction, far)
    local angle, count = direction / 16 * 2 * math.pi, 0
    for _, mine in pairs(all_mines(x)) do
        local dx, dy = mine.position.x - x, mine.position.y
        local forward, aside = dx * math.sin(angle) - dy * math.cos(angle), math.abs(dx * math.cos(angle) + dy * math.sin(angle))
        if forward < 14.5 or forward > (far or 23) + 0.5 or aside > 10.5 then count = count + 1 end
    end
    return count
end
-- A field takes about 1400 ticks to fill, in one of 150 fields over 1700, because the turret waits when it finds no free spot by chance
local function mine_turret(x, direction, count, unpowered, quality)
    return turret("mine-turret", x, "land-mine-sabot", count, unpowered, nil, quality, direction)
end

-- The last one has all research for shooting speed
for _, spot in pairs{{0}, {2}, {4}, {10}, {10, "fast"}} do
    local direction, force = spot[1], spot[2]
    local label = direction .. (force and ", at full speed" or "")
    case("mine turret fills its rectangle, direction " .. label, force and 1600 or 2700, function(x, c)
        c.turret = turret("mine-turret", x, "land-mine-sabot", 40, false, force, nil, direction)
        target(x + 3, 3) -- too near, and no reason to shoot
    end, function(c, x)
        check(c.name, #all_mines(x) == 20 and outside(x, direction) == 0 and ammo_left(c.turret) == 20,
            #all_mines(x) .. " mines, " .. outside(x, direction) .. " outside, " .. ammo_left(c.turret) .. " shots left, faces " .. c.turret.direction)
        check("mine turret turns its barrel before each shot, direction " .. label, c.shots >= 20 and c.worst < 3, c.shots .. " shots, " .. c.worst .. " degrees off at most")
    end, function(c, x)
        c.seen, c.flights, c.shots, c.worst = c.seen or {}, c.flights or {}, c.shots or 0, c.worst or 0
        for _, mine in pairs(surface.find_entities_filtered{name = "land-mine-sabot", type = "projectile", area = {{x - 70, -70}, {x + 70, 70}}}) do
            local id = script.register_on_object_destroyed(mine)
            if not c.seen[id] then
                c.seen[id] = true
                c.flights[#c.flights + 1] = {mine = mine, from = mine.position, barrel = c.turret.orientation, ticks = 0}
            end
        end
        for i = #c.flights, 1, -1 do
            local flight = c.flights[i]
            flight.ticks = flight.ticks + 1
            if flight.ticks == 10 then
                local to = flight.mine.position
                local angle = math.atan2(to.x - flight.from.x, flight.from.y - to.y) / 2 / math.pi
                c.shots, c.worst = c.shots + 1, math.max(c.worst, math.abs((angle - flight.barrel + 0.5) % 1 - 0.5) * 360)
                table.remove(c.flights, i)
            end
        end
    end)
end

case("mine turret refills below 12 mines and not before", 3900, function(x, c) c.turret = mine_turret(x, 0, 60) end, function(c, x)
    check(c.name, c.at_12 == 12 and c.woke and #all_mines(x) == 20, c.at_12 .. " after 300 ticks with 12, " .. (c.woke and "starts" or "does not start") .. " within a second, " .. #all_mines(x) .. " at last")
end, function(c, x)
    local mines = all_mines(x)
    if game.tick == 2400 then for i = 1, #mines - 12 do mines[i].destroy() end end
    if game.tick == 2700 then c.at_12 = #mines; if mines[1] then mines[1].destroy() end end
    if game.tick > 2700 and game.tick <= 2760 and surface.count_entities_filtered{name = "mine-turret-target", area = {{x - 70, -70}, {x + 70, 70}}} > 0 then c.woke = true end
end)

-- The field is full, then ammo or power runs out and the mines go one by one. With both back it is filled again, but not while 12 are left.
for what, stop in pairs{
    ammo = function(c) c.turret.get_inventory(defines.inventory.turret_ammo).clear() end,
    power = function(c, x)
        for _, source in pairs(surface.find_entities_filtered{name = "electric-energy-interface", area = {{x - 70, -70}, {x + 70, 70}}}) do
            source.power_production, source.electric_buffer_size, source.energy = 0, 1, 0
        end
        c.turret.energy = 0
    end
} do
    case("mine turret without " .. what .. " survives the loss of its field", 5200, function(x, c) c.turret = mine_turret(x, 0, 60) end, function(c, x)
        local wanted = what == "ammo" and 20 or 0
        check(c.name, c.full == 20 and c.none == 0 and #all_mines(x) == wanted, c.full .. " mines before, " .. c.none .. " after, " .. #all_mines(x) .. " at last, " .. ammo_left(c.turret) .. " shots left, 20 after " .. (c.refilled or "-") .. " ticks")
    end, function(c, x)
        local tick, mines = game.tick, all_mines(x)
        if tick == 2400 then c.full = #mines; stop(c, x) end
        if tick >= 2410 and tick < 2610 and tick % 10 == 0 and mines[1] then mines[1].destroy() end
        if tick > 2650 and not c.refilled and #mines >= 20 then c.refilled = tick - 2650 end
        if tick == 2650 then
            c.none = #mines
            if what == "ammo" then c.turret.insert{name = "land-mine-sabot", count = 40} end
        end
    end)
end

case("mine turret that gets ammo back with 12 mines left does not refill", 3100, function(x, c) c.turret = mine_turret(x, 0, 60) end, function(c, x)
    check(c.name, c.full == 20 and #all_mines(x) == 12, c.full .. " mines before, " .. #all_mines(x) .. " at last")
end, function(c, x)
    local mines = all_mines(x)
    if game.tick == 2400 then
        c.full = #mines
        c.turret.get_inventory(defines.inventory.turret_ammo).clear()
        for i = 1, #mines - 12 do mines[i].destroy() end
    end
    if game.tick == 2500 then c.turret.insert{name = "land-mine-sabot", count = 40} end
end)

local function turn(entity, reverse) return remote.call("combat-drone-and-projectile-turrets", "rotate_mine_turret", entity, reverse) end

case("mine turret turns to all 8 directions and back and stays the same", 60, function(x, c)
    local t = mine_turret(x, 0, 17, false, "normal")
    local lamp = put("small-lamp", x, 4)
    local red = defines.wire_connector_id.circuit_red
    t.get_wire_connector(red, true).connect_to(lamp.get_wire_connector(red, true))
    t.get_or_create_control_behavior().read_ammo = true
    t.health, t.kills = 123, 7
    t.order_deconstruction("player")
    surface.create_entity{name = "item-request-proxy", position = {x, 0}, force = "player", target = t,
        modules = {{id = {name = "land-mine-sabot"}, items = {in_inventory = {{inventory = INV.turret_ammo, stack = 0, count = 5}}}}}}
    c.seen, c.same = {}, {}
    for i = 1, 16 do
        t = turn(t, i > 8)
        c.seen[i] = t.direction
        c.same[i] = t.health == 123 and t.kills == 7 and ammo_left(t) == 17 and t.get_control_behavior().read_ammo and #t.get_wire_connector(red, true).connections == 1
            and t.to_be_deconstructed() and surface.count_entities_filtered{name = "mine-turret", position = {x, 0}, radius = 5} == 1
    end
    c.requested = t.item_request_proxy and t.item_request_proxy.item_requests[1] and t.item_request_proxy.item_requests[1].count
    c.items = surface.count_entities_filtered{type = "item-entity", position = {x, 0}, radius = 9}
end, function(c)
    local same = c.items == 0 and c.requested == 5
    for i = 1, 16 do same = same and c.same[i] end
    check(c.name, same and table.concat(c.seen, " ") == "2 4 6 8 10 12 14 0 14 12 10 8 6 4 2 0", table.concat(c.seen, " ") .. ", same " .. tostring(same) .. ", ammo requested " .. tostring(c.requested))
end)

case("ghost of a mine turret turns", 60, function(x, c)
    c.ghost = surface.create_entity{name = "entity-ghost", inner_name = "mine-turret", position = {x, 0}, force = "player", direction = 0}
    c.ghost = turn(c.ghost)
end, function(c, x)
    check(c.name, c.ghost and c.ghost.valid and c.ghost.direction == 2 and surface.count_entities_filtered{type = "entity-ghost", position = {x, 0}, radius = 5} == 1, c.ghost and c.ghost.direction)
end)

case("turned mine turret fills its new rectangle", 5200, function(x, c) c.turret = mine_turret(x, 0, 60) end, function(c, x)
    check(c.name, c.before == 20 and #all_mines(x) - outside(x, 4) == 20 and #all_mines(x) == 40, c.before .. " mines before, " .. #all_mines(x) - outside(x, 4) .. " in the new one, " .. #all_mines(x) .. " in all")
end, function(c, x)
    if game.tick == 2400 then
        c.before = #all_mines(x)
        c.turret = turn(turn(c.turret))
    end
end)

case("mine turret that is turned while it shoots loses no mines", 1500, function(x, c) c.turret = turret("mine-turret", x, "land-mine-sabot", 40, false, "researched", nil, 0) end, function(c, x)
    local mines, foreign = all_mines(x), 0
    for _, mine in pairs(mines) do if mine.force.name ~= "researched" then foreign = foreign + 1 end end
    check(c.name, #mines > 5 and #mines + ammo_left(c.turret) == 40 and foreign == 0, #mines .. " mines, " .. foreign .. " of another force, " .. ammo_left(c.turret) .. " shots left")
end, function(c)
    if game.tick % 83 == 0 and game.tick < 1300 then c.turret = turn(c.turret) end
    if game.tick == 1300 then c.turret.disabled_by_script = true end
end)

case("mine turret does not count mines laid by hand", 2000, function(x, c)
    c.turret, c.laid = mine_turret(x, 0, 40), 0
    for forward = 16, 22, 2 do for aside = -8, 8, 4 do if put("land-mine", x + aside, -forward) then c.laid = c.laid + 1 end end end
end, function(c, x)
    check(c.name, c.laid == 20 and #all_mines(x) == 20, c.laid .. " laid by hand, " .. #all_mines(x) .. " thrown")
end)

case("thrown mines explode, hurt enemies and leave no ghosts", 1700, function(x, c)
    game.forces.player.create_ghost_on_entity_death = true
    c.turret, c.targets = mine_turret(x, 0, 10), {}
end, function(c, x)
    local ghosts = surface.count_entities_filtered{type = "entity-ghost", area = {{x - 70, -70}, {x + 70, 70}}}
    check(c.name, c.before == 10 and #all_mines(x) < 10 and c.target.health < c.target.max_health and ghosts == 0,
        c.before .. " mines before, " .. #all_mines(x) .. " after, " .. ghosts .. " ghosts, health " .. c.target.health)
    check("a mine laid by hand leaves a ghost", c.ghost)
end, function(c, x)
    if game.tick == 1000 then
        local mines = all_mines(x)
        c.before = #mines
        local at = mines[1] and mines[1].position or {x = x, y = -19}
        c.target = target(at.x, at.y)
        local own = put("land-mine", x + 40, 0); own.die("enemy")
        local ghost = surface.find_entities_filtered{type = "entity-ghost", position = {x + 40, 0}, radius = 2}[1]
        c.ghost = ghost ~= nil
        if ghost then ghost.destroy() end
    end
end)

-- Their rectangles are shifted and they do not see mines in the air of each other, so a few more than 20 are fine
case("neighbouring mine turrets share their mines", 2000, function(x, c)
    for i = 0, 2 do local t = mine_turret(x, 0, 40); t.teleport{x + i * 2 - 2, 0} end
end, function(c, x) check(c.name, #all_mines(x) >= 20 and #all_mines(x) <= 30, #all_mines(x) .. " mines from 3 turrets") end)

case("nothing else shoots at the target of a mine turret", 400, function(x, c)
    c.gun = put("gun-turret", x, 0)
    c.gun.insert{name = "firearm-magazine", count = 10}
    c.turrets = {turret("projectile-turret", x + 4, "grenade-sabot", 5), turret("drone-turret", x + 20, "defender-capsule-sabot", 5)}
    c.target = surface.create_entity{name = "mine-turret-target", position = {x + 6, 10}, force = "enemy"}
    c.target.is_military_target = true
end, function(c)
    check(c.name, c.gun.get_inventory(INV.turret_ammo).get_item_count() == 10 and ammo_left(c.turrets[1]) == 5 and ammo_left(c.turrets[2]) == 5 and c.target.health == c.target.max_health)
end)

case("mine turret needs power", 480, function(x, c) c.turret = mine_turret(x, 0, 5, true) end,
    function(c) check(c.name, ammo_left(c.turret) == 5) end)

case("mine turret spares belts and buildings", 1700, function(x, c)
    c.turret, c.walls = mine_turret(x, 0, 40), {}
    for dx = -11, 11 do for y = -24, -16 do c.walls[#c.walls + 1] = put(dx % 2 == 0 and "stone-wall" or "transport-belt", x + dx, y) end end
end, function(c, x)
    for _, wall in pairs(c.walls) do c.lost = c.lost or not wall.valid end
    check(c.name, #all_mines(x) <= 2 and not c.lost and ammo_left(c.turret) >= 38, #all_mines(x) .. " mines, " .. ammo_left(c.turret) .. " shots left")
end)

if script.active_mods["quality"] then
    case("legendary projectile turret reaches farther", 480, function(x, c)
        c.turret, c.target = turret("projectile-turret", x, "grenade-sabot", 5, false, "player", "legendary"), target(x + 32, 0)
    end, function(c)
        check(c.name, ammo_left(c.turret) < 5 and c.target.health < c.target.max_health, "health " .. c.target.health)
        info("a legendary encased grenade does " .. (storage.damage[c.target.unit_number] or 0) .. " in " .. 5 - ammo_left(c.turret) .. " shots")
    end)
    case("legendary drone turret hunts farther", 900, function(x, c)
        c.turret, c.target = turret("drone-turret", x, "destroyer-capsule-sabot", 2, false, "player", "legendary"), target(x + 40, 0)
    end, function(c)
        check(c.name, c.near, c.quality)
    end, function(c, x)
        c.target.health = c.target.max_health
        for _, r in pairs(robots(x)) do
            c.quality = r.quality.name
            if math.abs(r.position.x - x - 40) < 10 then c.near = true end
        end
    end)
end

if script.active_mods["quality"] then
    case("quality does not change the limit of robots", 2600, function(x, c)
        c.turret, c.target, c.most = turret("drone-turret", x, "defender-capsule-sabot", 100, false, "player", "legendary"), target(x + 20, 0), 0
    end, function(c)
        check(c.name, c.most >= 8 and c.most <= 12, "up to " .. c.most)
    end, function(c, x)
        c.target.health = c.target.max_health
        if game.tick % 30 == 0 then c.most = math.max(c.most, #robots(x)) end
    end)

    case("a legendary mine turret lays legendary mines in a deeper field", 3200, function(x, c)
        c.turret = mine_turret(x, 0, 100, false, "legendary")
        c.far = 23 * c.turret.quality.range_multiplier
    end, function(c, x)
        local mines, farthest = all_mines(x), 0
        for _, mine in pairs(mines) do farthest = math.max(farthest, -mine.position.y); c.other = c.other or mine.quality.name ~= "legendary" end
        check(c.name, not c.other and #mines > 20 and outside(x, 0, c.far) == 0 and farthest > 24, #mines .. " mines up to " .. farthest .. " tiles away")
    end)
end

-- On a space platform. Destroyers do not hurt asteroids, in the vanilla game either.
if script.active_mods["space-age"] then
    for name, ammo in pairs{["projectile-turret"] = "grenade-sabot", ["drone-turret"] = "defender-capsule-sabot"} do
        case("space platform: " .. name .. " shoots at asteroids", 900, function(x, c)
            local platform = game.forces.player.create_space_platform{name = name, planet = "nauvis", starter_pack = "space-platform-starter-pack"}
            platform.apply_starter_pack()
            local ground = surface
            surface = platform.surface
            local tiles = {}
            for tx = -12, 12 do for ty = -12, 12 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {tx, ty}} end end
            surface.set_tiles(tiles)
            for _, e in pairs(surface.find_entities_filtered{area = {{-12, -12}, {12, 12}}, type = {"space-platform-hub"}, invert = true}) do e.destroy() end
            c.surface = surface
            c.turret = surface.create_entity{name = name, position = {9, 0}, force = "player"}
            local source = put("electric-energy-interface", 9, 5)
            source.power_production, source.electric_buffer_size, source.energy = 1e7, 1e9, 1e9
            put("substation", 9, 8)
            c.turret.get_inventory(INV.turret_ammo).insert{name = ammo, count = 10}
            c.target = surface.create_entity{name = "small-metallic-asteroid", position = {24, 0}, force = "enemy"}
            surface = ground
        end, function(c)
            check(c.name, ammo_left(c.turret) < 10 and (not c.target.valid or c.target.health < c.target.max_health),
                10 - ammo_left(c.turret) .. " shots, asteroid " .. (c.target.valid and c.target.health .. " of " .. c.target.max_health or "destroyed"))
        end)
    end

    for _, warm in pairs{false, true} do
        case("Aquilo: turrets " .. (warm and "work when heated" or "freeze like gun turrets"), 900, function(x, c)
            c.surface = game.planets.aquilo.surface or game.planets.aquilo.create_surface()
            local ground, y = surface, warm and 60 or 0
            surface = c.surface
            surface.request_to_generate_chunks({0, y}, 2); surface.force_generate_chunk_requests()
            local tiles = {}
            for tx = -25, 25 do for ty = -25, 25 do tiles[#tiles + 1] = {name = "foundation", position = {tx, y + ty}} end end
            surface.set_tiles(tiles)
            for _, e in pairs(surface.find_entities_filtered{area = {{-25, y - 25}, {25, y + 25}}}) do e.destroy() end
            c.turrets = {}
            for i, name in ipairs{"gun-turret", "projectile-turret", "drone-turret", "mine-turret"} do
                c.turrets[i] = put(name, i * 4 - 10, y)
                if warm then local pipe = put("heat-interface", i * 4 - 8.5, y); pipe.set_heat_setting{temperature = 500, mode = "exactly"} end
            end
            c.turrets[4].insert{name = "land-mine-sabot", count = 5}
            local source = put("electric-energy-interface", -8, y + 5)
            source.power_production, source.electric_buffer_size, source.energy = 1e7, 1e9, 1e9
            put("substation", 0, y + 5)
            surface = ground
        end, function(c)
            local frozen = {}
            for i, t in ipairs(c.turrets) do frozen[i] = t.frozen end
            local same = true
            for i = 1, 4 do same = same and frozen[i] == not warm end
            check(c.name, same, frozen)
            check("Aquilo: the mine turret " .. (warm and "throws when heated" or "does not throw while frozen"), (ammo_left(c.turrets[4]) < 5) == warm, ammo_left(c.turrets[4]) .. " of 5 left")
        end, function(c)
            if game.tick == 600 then c.turrets[4] = turn(c.turrets[4]) end
        end)
    end
end

-- The demonstrations of the Factoriopedia and the tips, each on a surface of its own that passes for the map of a simulation
for _, name in ipairs{"capsule-launcher", "projectile-turret", "drone-turret", "mine-turret"} do
    local ticks, events
    case("demonstration of the " .. name .. " runs", 2000, function(_, c)
        c.surface = game.create_surface("demo-" .. name, {width = 130, height = 90, default_enable_all_autoplace_controls = false})
        c.surface.request_to_generate_chunks({0, 0}, 3); c.surface.force_generate_chunk_requests()
        for _, e in pairs(c.surface.find_entities()) do e.destroy() end
    end, function(c)
        local killed = game.forces.player.get_kill_count_statistics(c.surface).input_counts["small-biter"] or 0
        check(c.name, killed >= 8, killed .. " biters killed")
    end, function(c)
        if game.tick < 2 then return end
        if not ticks then
            ticks, events = {}, {}
            local simulation = {}
            local shown = setmetatable({simulation = simulation, surfaces = {c.surface}}, {__index = function(_, key) return game[key] end})
            local env = setmetatable({game = shown, script = {on_nth_tick = function(n, f) ticks[n] = f end, on_event = function(_, f) events[1] = f end}}, {__index = _G})
            assert(load(prototypes.mod_data["turret-cases-demos"].data[name], name, "t", env))()
            assert(simulation.camera_position and simulation.camera_zoom)
        end
        for n, f in pairs(ticks) do if game.tick % n == 0 then f{tick = game.tick, nth_tick = n} end end
        if events[1] then events[1]{tick = game.tick} end
    end)
end

-- Rules that need no fight
local function check_prototypes()
    local function ours(name) return MOD_RECIPE[name] or name:find("%-sabot$") ~= nil end
    local made_by = {}
    for name, recipe in pairs(prototypes.recipe) do
        for _, product in pairs(recipe.products) do
            made_by[product.name] = made_by[product.name] or {}
            made_by[product.name][name] = true
        end
    end
    local function known_recipes(tech, found, seen)
        if seen[tech.name] then return found end
        seen[tech.name] = true
        for _, effect in pairs(tech.effects) do if effect.type == "unlock-recipe" then found[effect.recipe] = true end end
        for _, before in pairs(tech.prerequisites) do known_recipes(before, found, seen) end
        return found
    end
    local unlocked = {}
    for _, tech in pairs(prototypes.technology) do
        for _, effect in pairs(tech.effects) do
            if effect.type == "unlock-recipe" and ours(effect.recipe) then
                unlocked[effect.recipe] = true
                local known, missing = known_recipes(tech, {}, {}), {}
                for _, ingredient in pairs(prototypes.recipe[effect.recipe].ingredients) do
                    local possible = not made_by[ingredient.name]
                    for recipe in pairs(made_by[ingredient.name] or {}) do possible = possible or known[recipe] or prototypes.recipe[recipe].enabled end
                    if not possible then missing[#missing + 1] = ingredient.name end
                end
                check(effect.recipe .. " can be made when " .. tech.name .. " unlocks it", #missing == 0, table.concat(missing, ", "))
            end
        end
    end
    for name, tech in pairs(prototypes.technology) do
        if name:find("^encased%-") then check(name .. " needs the capsule launcher", tech.prerequisites["capsule-launcher"] ~= nil) end
        for _, effect in pairs(tech.effects) do
            if effect.type == "unlock-recipe" and effect.recipe:find("%-sabot$") and name ~= "recycling" then
                check(effect.recipe .. " is unlocked by an own technology", name == "capsule-launcher" or name:find("^encased%-") ~= nil, name)
            end
        end
    end
    for name in pairs(prototypes.recipe) do if ours(name) then check(name .. " is unlocked by a technology", unlocked[name] ~= nil) end end

    local force = game.forces["researched"]
    for _, category in pairs{"projectile-turret-ammo", "drone-turret-ammo", "mine-turret-ammo"} do
        local bonus = game.forces["fast"].get_gun_speed_modifier(category)
        check("shooting speed research doubles the speed of " .. category, math.abs(bonus - 1) < 0.001, bonus)
    end
    check("explosives research improves encased grenades", force.get_ammo_damage_modifier("projectile-turret-ammo") > 0,
        "thrown " .. force.get_ammo_damage_modifier("grenade") .. ", encased " .. force.get_ammo_damage_modifier("projectile-turret-ammo"))
    if script.active_mods["recycler"] then
        local recipe = prototypes.recipe["drone-turret-recycling"]
        check("the drone turret can be recycled", recipe ~= nil)
    end
end

script.on_init(function()
    surface = game.create_surface("cases", {width = 0, height = 260, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}, tile = {treat_missing_as_default = false, settings = {["dirt-4"] = {}}}}})
    storage.surface, storage.damage = surface, {}
    local force = game.create_force("researched")
    force.technologies["drone-turret-capacity-1"].researched = true
    for name, tech in pairs(force.technologies) do if name:find("^stronger%-explosives") then tech.researched = true end end
    local fast = game.create_force("fast")
    for name, tech in pairs(fast.technologies) do if name:find("^weapon%-shooting%-speed") then tech.researched = true end end
    game.map_settings.enemy_expansion.enabled = false
    for i = 1, #cases do surface.request_to_generate_chunks({i * SPACING, 0}, 3) end
    surface.force_generate_chunk_requests()
    check_prototypes()
    storage.state = {}
    for i, c in ipairs(cases) do
        local state = {name = c.name}
        c.build(i * SPACING, state)
        storage.state[i] = state
    end
end)
script.on_event(defines.events.on_entity_damaged, function(event)
    local id = event.entity.unit_number
    if id then storage.damage[id] = (storage.damage[id] or 0) + event.original_damage_amount end
end, {{filter = "type", type = "unit"}})
script.on_load(function() surface = storage.surface end)

script.on_event(defines.events.on_tick, function(event)
    local last = 0
    for i, c in ipairs(cases) do
        if event.tick < c.ticks and c.each then c.each(storage.state[i], i * SPACING) end
        if event.tick == c.ticks then c.finish(storage.state[i], i * SPACING) end
        last = math.max(last, c.ticks)
    end
    if event.tick == last + 1 then log("CASE DONE") end
end)
