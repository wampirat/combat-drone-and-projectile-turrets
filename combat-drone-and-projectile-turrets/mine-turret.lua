-- A mine turret throws land mines into a rectangle in front of it. The script counts the mines there and marks the spot
-- for the next one with an invisible target. Only the turret that it is given to shoots at that: aim, recoil, sound,
-- ammo and power are up to the game. Others do not see it, because it is no military target.
-- A turret without enemies around sleeps, and only a military target wakes it. So the target is one for a moment.
-- Other turrets ignore it even then, see data-final-fixes.lua, and so do the robots of drone turrets.
-- A turret with a full field rests. The game reports each mine that is gone, and the turret counts again when too few are left.
local NEAR, DEPTH, WIDTH = 15, 8, 20 -- tiles; quality moves the far edge, as it does with the range of other turrets
local REFILL_BELOW, FULL = 12, 20 -- mines in the rectangle, more in a deeper one
local FLIGHT = 70 -- ticks that a mine needs at most to the far edge
local PATIENCE = 300 -- ticks after which a target that was not shot at is given up
local WAKING = 10 -- ticks
local AWAKE = 90 -- ticks after which a turret that did not shoot is woken again
local REST = 30 -- ticks from a shot to the next target. Must be longer than the cooldown, or the turret shoots without turning first
local PAUSE = 60 -- ticks until a turret without ammo or power, or a frozen one, is looked at again
local LOOKS = 4 -- turrets that count their mines in one tick at most, the others wait for the next tick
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

-- Different for each turret, so that those built together do not all work in the same tick
local function about(seconds) return 5 * math.random(9 * seconds, 15 * seconds) end

-- All thrown land mines of the force in the rectangle, also those of a neighbouring turret. Mines laid by hand do not count.
-- Searched by area: a search by radius takes about 50 times as long. Returns their positions, and the mines themselves.
local function mines_in(z, surface, force)
    local middle, forward, aside = z.at((z.near + z.far) / 2, 0), (z.far - z.near) / 2, WIDTH / 2
    local x = math.abs(z.ahead.x) * forward + math.abs(z.right.x) * aside
    local y = math.abs(z.ahead.y) * forward + math.abs(z.right.y) * aside
    local mines, entities = {}, {}
    for _, mine in pairs(surface.find_entities_filtered{name = "thrown-land-mine", force = force, area = {{middle.x - x, middle.y - y}, {middle.x + x, middle.y + y}}}) do
        local position = mine.position
        if z.contains(position) then mines[#mines + 1], entities[#entities + 1] = position, mine end
    end
    return mines, entities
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

-- status and count: what is shown now. The rules use full and left instead, because a turret without ammo shows nothing.
local function set_status(data, key, count)
    if data.status == key and data.count == count then return end
    data.status, data.count = key, count
    data.turret.custom_status = key and {diode = defines.entity_status_diode[key == "mine-turret-full" and "green" or "yellow"], label = {"entity-status." .. key, count}} or nil
end

-- storage.mines: by the registration number of a mine, the turrets that rest because of it, with the direction in which they count it
local function watch(data, mines)
    storage.mines = storage.mines or {}
    local turret = data.turret
    for _, mine in pairs(mines) do
        local number = script.register_on_object_destroyed(mine)
        storage.mines[number] = storage.mines[number] or {}
        storage.mines[number][turret.unit_number] = turret.direction
    end
end

function M.mine_gone(number)
    local turrets = storage.mines and storage.mines[number]
    if not turrets then return end
    storage.mines[number] = nil
    for id, direction in pairs(turrets) do
        local data = storage.mine_turrets[id]
        if data and data.full and data.turret.valid and data.turret.direction == direction then
            data.left = (data.left or 0) - 1
            if data.left < (data.refill_below or REFILL_BELOW) then data.full, data.next = false, 0
            elseif data.status == "mine-turret-full" then set_status(data, data.status, data.left) end
        end
    end
end

local function drop_target(data)
    if data.target and data.target.valid then data.target.destroy() end
    data.target = nil
end

-- Returns the ticks until the turret needs the script again, and true if it counted its mines, which takes time
local function work(data, tick)
    local turret = data.turret
    if data.target and (not data.target.valid or tick > data.until_tick) then
        data.last_shot = tick
        drop_target(data)
    end
    if not turret.active or turret.frozen or turret.to_be_deconstructed() then
        drop_target(data)
        return PAUSE
    end
    if data.target then
        -- WAKING ticks visible, then AWAKE ticks not
        local waking = tick >= data.wake_tick + WAKING + AWAKE
        if waking then data.wake_tick = tick end
        data.target.is_military_target = waking
        if turret.shooting_target ~= data.target then turret.shooting_target = data.target end
        return waking and WAKING or AWAKE
    end
    if data.last_shot and tick < data.last_shot + REST then return data.last_shot + REST - tick end
    local inventory = turret.get_inventory(defines.inventory.turret_ammo)
    if not inventory or inventory.is_empty() or turret.energy < turret.prototype.energy_per_shot then
        set_status(data)
        return PAUSE
    end

    local z = zone(turret.position, turret.direction, turret.quality)
    local mines, entities = mines_in(z, turret.surface, turret.force)
    while data.flying[1] and data.flying[1].lands <= tick do table.remove(data.flying, 1) end
    for _, mine in pairs(data.flying) do mines[#mines + 1] = mine end
    if #mines >= math.floor(FULL * z.share) then data.full = true
    elseif #mines < math.floor(REFILL_BELOW * z.share) then data.full = false end
    if data.full then
        set_status(data, "mine-turret-full", #mines)
        data.left, data.refill_below = #mines, math.floor(REFILL_BELOW * z.share)
        if #data.flying > 0 then return FLIGHT, true end
        watch(data, entities)
        return about(300), true -- the mines report when they are gone, this is only for the unforeseen
    end

    local spot = free_spot(z, turret.surface, turret.force, mines)
    if not spot then
        set_status(data, "mine-turret-no-room", #mines)
        return about(2), true
    end
    set_status(data)
    data.target, data.until_tick = turret.surface.create_entity{name = "mine-turret-target", position = spot, force = "enemy"}, tick + PATIENCE
    data.wake_tick = tick
    data.target.is_military_target = true
    turret.shooting_target = data.target
    return WAKING, true
end

-- flying: mines on their way, next: tick in which the turret needs the script again
function M.built(turret)
    storage.mine_turrets[turret.unit_number] = {turret = turret, flying = {}, next = game.tick + 5 * math.random(0, 11)}
end

function M.rotated(turret)
    local data = storage.mine_turrets[turret.unit_number]
    if data then data.next = 0 end
end

-- A turret that is awake sometimes shoots at the target of its neighbour. That mine is on its way too
function M.shot(shooter)
    local data = shooter and shooter.valid and shooter.unit_number and storage.mine_turrets[shooter.unit_number]
    if not data then return end
    local target = data.target and data.target.valid and data.target or shooter.shooting_target
    local spot = target and target.valid and target.position
    if spot then table.insert(data.flying, {x = spot.x, y = spot.y, lands = game.tick + FLIGHT}) end
    data.last_shot = game.tick
    data.next = data.last_shot + REST
    drop_target(data)
end

function M.update(tick)
    local looks = 0
    for id, data in pairs(storage.mine_turrets) do
        if (not data.next or tick >= data.next) and (looks < LOOKS or data.target) then
            if data.turret.valid then
                local pause, looked = work(data, tick)
                data.next = tick + pause
                if looked then looks = looks + 1 end
            else
                drop_target(data)
                storage.mine_turrets[id] = nil
            end
        end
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
