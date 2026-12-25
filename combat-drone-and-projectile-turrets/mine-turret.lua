-- A mine turret throws land mines into a rectangle in front of it. The script counts the mines there and marks the spot
-- for the next one with an invisible target. Only the turret that it is given to shoots at that: aim, recoil, sound,
-- ammo and power are up to the game. Others do not see it, because it is no military target.
-- A turret without enemies around sleeps, and only a military target wakes it. So the target is one for a moment.
-- Other turrets ignore it even then, see data-final-fixes.lua, and so do the robots of drone turrets.
local NEAR, DEPTH, WIDTH = 15, 8, 20 -- tiles; quality moves the far edge, as it does with the range of other turrets
local REFILL_BELOW, FULL = 12, 20 -- mines in the rectangle, more in a deeper one
local FLIGHT = 65 -- ticks that a mine needs at most to the far edge
local PATIENCE = 300 -- ticks after which a target that was not shot at is given up
local WAKING = 10 -- ticks
local AWAKE = 90 -- ticks after which a turret that did not shoot is woken again
local REST = 30 -- ticks from a shot to the next target. Must be longer than the cooldown, or the turret shoots without turning first
local SPACING = 2 -- tiles between mines

local M = {}

function M.init() storage.mine_turrets, storage.mine_zones = storage.mine_turrets or {}, storage.mine_zones or {} end

-- quality is the prototype of the turret's quality
local function zone(position, direction, quality)
    local angle = direction / 16 * 2 * math.pi
    local ahead, right = {x = math.sin(angle), y = -math.cos(angle)}, {x = math.cos(angle), y = math.sin(angle)}
    local far = (NEAR + DEPTH) * quality.range_multiplier
    local z = {near = NEAR, far = far, ahead = ahead, right = right, share = (far - NEAR) / DEPTH}
    function z.at(forward, aside) return {x = position.x + ahead.x * forward + right.x * aside, y = position.y + ahead.y * forward + right.y * aside} end
    function z.contains(p)
        local x, y = p.x - position.x, p.y - position.y
        local forward, aside = x * ahead.x + y * ahead.y, x * right.x + y * right.y
        return forward >= NEAR and forward <= far and math.abs(aside) <= WIDTH / 2
    end
    return z
end

-- All land mines of the force in the rectangle, also those that the player or a neighbouring turret laid
local function mines_in(z, surface, force)
    local radius = math.sqrt((z.far - z.near) ^ 2 + WIDTH ^ 2) / 2
    local mines = {}
    for _, mine in pairs(surface.find_entities_filtered{type = "land-mine", force = force, position = z.at((z.near + z.far) / 2, 0), radius = radius}) do
        if z.contains(mine.position) then mines[#mines + 1] = mine.position end
    end
    return mines
end

local function free_spot(z, surface, force, mines)
    for _ = 1, 20 do
        local spot = z.at(z.near + (z.far - z.near) * math.random(), WIDTH * (math.random() - 0.5))
        local free = surface.can_place_entity{name = "thrown-land-mine", position = spot, force = force}
        for _, mine in pairs(free and mines or {}) do
            if (mine.x - spot.x) ^ 2 + (mine.y - spot.y) ^ 2 < SPACING ^ 2 then free = false break end
        end
        if free then return spot end
    end
end

local function set_status(turret, key, count)
    turret.custom_status = key and {diode = defines.entity_status_diode[key == "mine-turret-full" and "green" or "yellow"], label = {"entity-status." .. key, count}} or nil
end

local function drop_target(data)
    if data.target and data.target.valid then data.target.destroy() end
    data.target = nil
end

local function work(data, tick)
    local turret = data.turret
    if data.target and (not data.target.valid or tick > data.until_tick) then
        data.last_shot = tick
        drop_target(data)
    end
    if not turret.active or turret.frozen or turret.to_be_deconstructed() then return drop_target(data) end
    if data.target then
        data.target.is_military_target = tick >= data.wake_tick and tick < data.wake_tick + WAKING
        if tick >= data.wake_tick + WAKING then data.wake_tick = tick + AWAKE end
        if turret.shooting_target ~= data.target then turret.shooting_target = data.target end
        return
    end
    if data.last_shot and tick < data.last_shot + REST then return end
    local inventory = turret.get_inventory(defines.inventory.turret_ammo)
    if not inventory or inventory.is_empty() or turret.energy < turret.prototype.energy_per_shot then return set_status(turret) end

    local z = zone(turret.position, turret.direction, turret.quality)
    local mines = mines_in(z, turret.surface, turret.force)
    while data.flying[1] and data.flying[1].lands <= tick do table.remove(data.flying, 1) end
    for _, mine in pairs(data.flying) do mines[#mines + 1] = mine end
    if #mines >= math.floor(FULL * z.share) then data.full = true
    elseif #mines < math.floor(REFILL_BELOW * z.share) then data.full = false end
    if data.full then return set_status(turret, "mine-turret-full", #mines) end

    local spot = free_spot(z, turret.surface, turret.force, mines)
    if not spot then return set_status(turret, "mine-turret-no-room", #mines) end
    set_status(turret)
    data.target, data.until_tick = turret.surface.create_entity{name = "mine-turret-target", position = spot, force = "enemy"}, tick + PATIENCE
    data.wake_tick = tick
    data.target.is_military_target = true
    turret.shooting_target = data.target
end

function M.built(turret)
    storage.mine_turrets[turret.unit_number] = {turret = turret, flying = {}} -- flying: mines on their way
end

function M.shot(shooter)
    local data = shooter and shooter.valid and shooter.unit_number and storage.mine_turrets[shooter.unit_number]
    if not data or not data.target or not data.target.valid then return end
    table.insert(data.flying, {x = data.target.position.x, y = data.target.position.y, lands = game.tick + FLIGHT})
    data.last_shot = game.tick
    drop_target(data)
end

-- Neighbours take turns, so that they see each other's mines
function M.update(tick)
    for id, data in pairs(storage.mine_turrets) do
        if not data.turret.valid then
            drop_target(data)
            storage.mine_turrets[id] = nil
        elseif (tick / 5 + id) % 2 == 0 then work(data, tick) end
    end
end

-- A mine that has landed is in the rectangle, so it must not count as flying too
local function arrived(turret, position)
    local data = turret and turret.valid and turret.unit_number and storage.mine_turrets[turret.unit_number]
    local nearest, best
    for i, mine in pairs(data and data.flying or {}) do
        local distance = (mine.x - position.x) ^ 2 + (mine.y - position.y) ^ 2
        if not best or distance < best then nearest, best = i, distance end
    end
    if nearest then table.remove(data.flying, nearest) end
end

-- A mine that finds no room where it lands falls on the ground as an item
function M.landed(event)
    local source, surface = event.source_entity, game.surfaces[event.surface_index]
    local force = source and source.valid and source.force or "player"
    arrived(source, event.target_position)
    local position = surface.find_non_colliding_position("thrown-land-mine", event.target_position, 2, 0.25)
    if position then surface.create_entity{name = "thrown-land-mine", position = position, force = force, quality = event.quality}
    else surface.spill_item_stack{position = event.target_position, stack = {name = "land-mine", quality = event.quality}, force = force} end
end

-- The rectangle is shown while the turret or its ghost is selected
function M.show(player)
    for _, picture in pairs(storage.mine_zones[player.index] or {}) do picture.destroy() end
    storage.mine_zones[player.index] = nil
    local entity = player.selected
    if not entity or (entity.type == "entity-ghost" and entity.ghost_name or entity.name) ~= "mine-turret" then return end
    local z, half = zone(entity.position, entity.direction, entity.quality), WIDTH / 2
    local a, b, c, d = z.at(z.near, -half), z.at(z.near, half), z.at(z.far, half), z.at(z.far, -half)
    local pictures = {rendering.draw_polygon{color = {0.05, 0.12, 0.03, 0.1}, vertices = {a, b, d, c}, surface = entity.surface, players = {player}, draw_on_ground = true}}
    for _, line in pairs{{a, b}, {b, c}, {c, d}, {d, a}} do
        pictures[#pictures + 1] = rendering.draw_line{color = {0.3, 0.8, 0.2}, width = 2, from = line[1], to = line[2], surface = entity.surface, players = {player}, draw_on_ground = true}
    end
    storage.mine_zones[player.index] = pictures
end

return M
