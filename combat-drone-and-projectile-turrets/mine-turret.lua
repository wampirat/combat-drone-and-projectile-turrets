-- A mine turret throws land mines into a rectangle in front of it. The game itself never makes it shoot,
-- because its prototype has no targets: the rectangle, the count and the shots are made here.
local NEAR, DEPTH, WIDTH = 15, 8, 20 -- tiles; quality moves the far edge, as it does with the range of other turrets
local REFILL_BELOW, FULL = 12, 20 -- mines in the rectangle, more in a deeper one
local INTERVAL = 60 -- ticks between shots, not shorter than the flight, so that a mine in the air is counted before the next
local SPEED = 0.4
local SPACING = 2 -- tiles between mines
local MUZZLE = {distance = 0.44, height = -0.07} -- less the 1 tile that the game draws projectiles above their position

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

local function throw(turret, z, stack, spot)
    local surface, position = turret.surface, turret.position
    turret.energy = turret.energy - turret.prototype.energy_per_shot
    surface.create_entity{
        name = "land-mine-sabot", force = turret.force, quality = stack.quality, source = turret, speed = SPEED, target = spot,
        position = {position.x + z.ahead.x * MUZZLE.distance, position.y + z.ahead.y * MUZZLE.distance * 0.7 + MUZZLE.height}
    }
    surface.play_sound{path = "mine-turret-shot", position = position}
    stack.drain_ammo(1)
end

local function set_status(turret, key, count)
    turret.custom_status = key and {diode = defines.entity_status_diode[key == "mine-turret-full" and "green" or "yellow"], label = {"entity-status." .. key, count}} or nil
end

local function work(data)
    local turret = data.turret
    if not turret.active or turret.to_be_deconstructed() then return end
    local inventory = turret.get_inventory(defines.inventory.turret_ammo)
    local stack = inventory and not inventory.is_empty() and inventory[1]
    if not stack or turret.energy < turret.prototype.energy_per_shot then return set_status(turret) end

    local z = zone(turret.position, turret.direction, turret.quality)
    local mines = mines_in(z, turret.surface, turret.force)
    if #mines >= math.floor(FULL * z.share) then data.full = true
    elseif #mines < math.floor(REFILL_BELOW * z.share) then data.full = false end
    if data.full then return set_status(turret, "mine-turret-full", #mines) end

    local spot = free_spot(z, turret.surface, turret.force, mines)
    if not spot then return set_status(turret, "mine-turret-no-room", #mines) end
    set_status(turret)
    throw(turret, z, stack, spot)
end

function M.built(turret)
    storage.mine_turrets[turret.unit_number] = {turret = turret}
end

-- Neighbours take turns, so that they see each other's mines
function M.update(tick)
    for id, data in pairs(storage.mine_turrets) do
        if not data.turret.valid then storage.mine_turrets[id] = nil
        elseif (tick / 10 + id) % (INTERVAL / 10) == 0 then work(data) end
    end
end

-- A mine that finds no room where it lands falls on the ground as an item
function M.landed(event)
    local source, surface = event.source_entity, game.surfaces[event.surface_index]
    local force = source and source.valid and source.force or "player"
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
