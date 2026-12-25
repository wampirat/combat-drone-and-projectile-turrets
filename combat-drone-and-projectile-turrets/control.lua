-- Robots of a drone turret stay where they were sent instead of circling the turret, and a turret waits
-- when enough of its robots are alive.
local MAX_ROBOTS, PER_LEVEL, LEVELS = 10, 5, 4 -- the levels are in prototypes/technology.lua

-- storage.robots: living robots of each turret, by its unit number. storage.waiting: turrets that wait
local function init()
    storage.robots = storage.robots or {}
    storage.waiting = storage.waiting or {}
end
script.on_init(init)
script.on_configuration_changed(init)

local function limit(force)
    local level = 0
    for i = 1, LEVELS do if force.technologies["drone-turret-capacity-" .. i].researched then level = i end end
    return MAX_ROBOTS + level * PER_LEVEL
end

local function count_robots(id)
    local robots, alive = storage.robots[id], {}
    for _, robot in pairs(robots or {}) do if robot.valid then alive[#alive + 1] = robot end end
    storage.robots[id] = #alive > 0 and alive or nil
    return #alive
end

script.on_event(defines.events.on_trigger_created_entity, function(event)
    local robot, turret = event.entity, event.source
    if not (robot.valid and robot.type == "combat-robot" and turret and turret.valid and turret.name == "drone-turret") then return end
    robot.combat_robot_owner = nil
    local id = turret.unit_number
    storage.robots[id] = storage.robots[id] or {}
    table.insert(storage.robots[id], robot)
    local most = limit(turret.force)
    if not storage.waiting[id] and count_robots(id) >= most then
        storage.waiting[id] = turret
        turret.disabled_by_script = true
        turret.custom_status = {diode = defines.entity_status_diode.yellow, label = {"entity-status.drone-turret-waits", most}}
    end
end)

script.on_nth_tick(60, function()
    for id, turret in pairs(storage.waiting) do
        if not turret.valid then storage.waiting[id], storage.robots[id] = nil, nil
        elseif count_robots(id) < limit(turret.force) then
            storage.waiting[id] = nil
            turret.disabled_by_script = false
            turret.custom_status = nil
        end
    end
end)
