-- Robots of a drone turret hunt enemies in the range of the turret and return to it when there are none.
-- A turret waits when enough of its robots are alive.
local MAX_ROBOTS, PER_LEVEL, LEVELS = 10, 5, 4 -- the levels are in prototypes/technology.lua

-- storage.squads: for each turret with living robots, by its unit number: turret, robots, range, waiting
local function init() storage.squads = storage.squads or {} end
script.on_init(init)
script.on_configuration_changed(init)

local function limit(force)
    local level = 0
    for i = 1, LEVELS do if force.technologies["drone-turret-capacity-" .. i].researched then level = i end end
    return MAX_ROBOTS + level * PER_LEVEL
end

local function remove_dead(squad)
    local alive = {}
    for _, robot in pairs(squad.robots) do if robot.valid then alive[#alive + 1] = robot end end
    squad.robots = alive
end

local function set_waiting(squad, most)
    local turret = squad.turret
    squad.waiting = most ~= nil
    turret.disabled_by_script = squad.waiting
    turret.custom_status = most and {diode = defines.entity_status_diode.yellow, label = {"entity-status.drone-turret-waits", most}} or nil
end

local function distance_squared(a, b) return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 end

-- A robot circles its owner and shoots what is near, so its prey becomes its owner. Distractors cannot move.
local function hunt(squad)
    local turret = squad.turret
    local surface, force, position, range = turret.surface, turret.force, turret.position, squad.range
    local nearest = surface.find_nearest_enemy{position = position, max_distance = range, force = force}
    for _, robot in pairs(squad.robots) do
        local prey = robot.combat_robot_owner
        if not nearest then prey = turret
        elseif not (prey and prey.valid and prey ~= turret and distance_squared(prey.position, position) <= range * range) then
            prey = surface.find_nearest_enemy{position = robot.position, max_distance = range, force = force}
            if not (prey and distance_squared(prey.position, position) <= range * range) then prey = nearest end
        end
        if robot.combat_robot_owner ~= prey then robot.combat_robot_owner = prey end
    end
end

script.on_event(defines.events.on_trigger_created_entity, function(event)
    local robot, turret = event.entity, event.source
    if not (robot.valid and robot.type == "combat-robot" and turret and turret.valid and turret.name == "drone-turret") then return end
    local squad = storage.squads[turret.unit_number]
    if not squad then
        squad = {turret = turret, robots = {}, range = turret.prototype.attack_parameters.range * turret.quality.range_multiplier}
        storage.squads[turret.unit_number] = squad
    end
    remove_dead(squad)
    table.insert(squad.robots, robot)
    hunt(squad)
    local most = limit(turret.force)
    if not squad.waiting and #squad.robots >= most then set_waiting(squad, most) end
end)

script.on_nth_tick(30, function()
    for id, squad in pairs(storage.squads) do
        remove_dead(squad)
        if not squad.turret.valid then storage.squads[id] = nil
        else
            if squad.waiting and #squad.robots < limit(squad.turret.force) then set_waiting(squad) end
            if #squad.robots == 0 then storage.squads[id] = nil else hunt(squad) end
        end
    end
end)
