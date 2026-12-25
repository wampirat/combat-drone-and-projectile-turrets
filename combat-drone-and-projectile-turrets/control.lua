-- Robots of a drone turret hunt enemies in the range of the turret and return to it when there are none.
-- A turret waits when enough of its robots are alive.
-- The technologies are in prototypes/technology.lua.
local mine_turret = require("mine-turret")
local frost = require("frost")

local HUNT = 30 -- ticks: each squad is led anew that often, a part of the squads in each tick, so that not all work falls into one
local JOINING = 10 -- robots that join their squads in one tick, more if very many wait
local CASINGS = 30 -- that open in one tick at most, or many turrets shooting at once would slow the game down
local MAX_ROBOTS, PER_TECHNOLOGY, TECHNOLOGIES = 10, 5, 4

-- storage.squads: for each turret with living robots, by its unit number: turret, robots, range, waiting, phase
local function init()
    storage.squads = storage.squads or {}
    mine_turret.init()
    frost.init{"projectile-turret", "drone-turret", "mine-turret"}
end
script.on_init(init)
script.on_configuration_changed(init)

local function limit(turret)
    local level = 0
    for i = 1, TECHNOLOGIES do if turret.force.technologies["drone-turret-capacity-" .. i].researched then level = i end end
    return MAX_ROBOTS + level * PER_TECHNOLOGY
end

local function remove_dead(squad)
    local robots = squad.robots
    for i = #robots, 1, -1 do
        if not robots[i].valid then
            robots[i] = robots[#robots]
            robots[#robots] = nil
        end
    end
end

local function set_waiting(squad, most)
    local turret = squad.turret
    squad.waiting = most ~= nil
    turret.disabled_by_script = squad.waiting
    turret.custom_status = most and {diode = defines.entity_status_diode.yellow, label = {"entity-status.drone-turret-waits", most}} or nil
end

local function distance_squared(a, b) return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 end

-- A robot circles its owner and shoots what is near, so its prey becomes its owner. Distractors cannot move.
-- Enemies are searched only for robots that have none.
local function hunt(squad)
    local turret = squad.turret
    local surface, force, position, range = turret.surface, turret.force, turret.position, squad.range
    local function in_range(enemy) return distance_squared(enemy.position, position) <= range * range end
    local searched, nearest = false, nil
    local checked, good -- the prey of the robot before, often the same
    for _, robot in pairs(squad.robots) do
        local owner = robot.combat_robot_owner
        if owner ~= checked or not checked then checked, good = owner, owner and owner.valid and owner ~= turret and in_range(owner) end
        if not good then
            if not searched then
                searched, nearest = true, surface.find_nearest_enemy{position = position, max_distance = range, force = force}
                if nearest and nearest.name == "mine-turret-target" then return end
            end
            local prey = turret
            if nearest then
                prey = surface.find_nearest_enemy{position = robot.position, max_distance = range, force = force}
                if not (prey and prey.name ~= "mine-turret-target" and in_range(prey)) then prey = nearest end
            end
            if owner ~= prey then robot.combat_robot_owner = prey end
        end
    end
end

-- storage.new_robots: pairs of robot and turret that wait for their squad. When many turrets shoot in the same tick, they get it in the next ones.
script.on_event(defines.events.on_trigger_created_entity, function(event)
    local robot, turret = event.entity, event.source
    if not (turret and turret.valid and turret.name == "drone-turret" and robot.valid and robot.type == "combat-robot") then return end
    storage.new_robots = storage.new_robots or {}
    table.insert(storage.new_robots, {robot, turret})
end)

local function join_squad(robot, turret)
    local squad = storage.squads[turret.unit_number]
    if not squad then
        squad = {turret = turret, robots = {}, range = turret.prototype.attack_parameters.range * turret.quality.range_multiplier, phase = math.random(0, HUNT - 1)}
        storage.squads[turret.unit_number] = squad
    end
    remove_dead(squad)
    table.insert(squad.robots, robot)
    -- The turret has just shot at an enemy, so nothing has to be searched
    local prey = turret.shooting_target
    if prey and prey.valid then robot.combat_robot_owner = prey end
    if not squad.waiting and #squad.robots >= MAX_ROBOTS then
        local most = limit(turret)
        if #squad.robots >= most then set_waiting(squad, most) end
    end
end

local function welcome_robots()
    local new = storage.new_robots
    if not new or #new == 0 then return end
    for _ = 1, math.min(#new, math.max(JOINING, math.ceil(#new / 20))) do
        local robot, turret = table.unpack(table.remove(new))
        if robot.valid and turret.valid then join_squad(robot, turret) end
    end
end

local function lead_squads(tick)
    for id, squad in pairs(storage.squads) do
        if (tick + (squad.phase or id)) % HUNT == 0 then
            remove_dead(squad)
            if not squad.turret.valid then storage.squads[id] = nil
            else
                if squad.waiting and #squad.robots < limit(squad.turret) then set_waiting(squad) end
                if #squad.robots == 0 then storage.squads[id] = nil else hunt(squad) end
            end
        end
    end
end

-- The casing of a shot opens: its halves fly on in the same direction, slower than the load, and drift to the left and right
local opened, opened_tick = 0, nil -- counted anew in each tick, so they need not be saved
local function open_casing(load, tick)
    if not (load and load.valid) then return end
    if opened_tick ~= tick then opened, opened_tick = 0, tick end
    opened = opened + 1
    if opened > CASINGS then return end
    local angle, position, surface = load.orientation * 2 * math.pi, load.position, load.surface
    local ahead, right = {x = math.sin(angle), y = -math.cos(angle)}, {x = math.cos(angle), y = math.sin(angle)}
    for side = -1, 1, 2 do
        local forward, aside, start = 0.1 + 0.12 * math.random(), side * (0.015 + 0.055 * math.random()), side * 0.06
        surface.create_particle{
            name = "sabot-half",
            position = {position.x + right.x * start, position.y + right.y * start},
            movement = {ahead.x * forward + right.x * aside, ahead.y * forward + right.y * aside},
            height = 1,
            vertical_speed = 0.01 + 0.04 * math.random(),
            frame_speed = 0.2 + 0.6 * math.random()
        }
    end
end

script.on_event(defines.events.on_script_trigger_effect, function(event)
    if event.effect_id == "sabot-opens" then open_casing(event.source_entity, event.tick)
    elseif event.effect_id == "mine-lands" then mine_turret.landed(event)
    elseif event.effect_id == "mine-shot" then mine_turret.shot(event.source_entity)
    elseif event.effect_id == "turret-built" then
        local turret = event.source_entity or event.target_entity
        if not (turret and turret.valid) then return end
        frost.built(turret)
        if turret.name == "mine-turret" then mine_turret.built(turret) end
    end
end)

script.on_event(defines.events.on_tick, function(event)
    welcome_robots()
    lead_squads(event.tick)
    mine_turret.update(event.tick)
    frost.update(event.tick)
end)

local function show_zone(event) mine_turret.show(game.get_player(event.player_index)) end
script.on_event(defines.events.on_selected_entity_changed, show_zone)

-- The keys that rotate things in the game turn a mine turret by 45 degrees
local function rotate(event)
    local player = game.get_player(event.player_index)
    local turret = player.selected
    if not turret or (turret.type == "entity-ghost" and turret.ghost_name or turret.name) ~= "mine-turret" then return end
    if not player.is_cursor_empty() or turret.force ~= player.force or not player.permission_group.allows_action(defines.input_action.rotate_entity) then return end
    if player.controller_type == defines.controllers.character and not player.can_reach_entity(turret) then return end
    local position = turret.position
    turret = mine_turret.rotate(turret, event.input_name == "mine-turret-reverse-rotate")
    if not turret then return end
    player.selected = turret
    mine_turret.show(player)
    player.play_sound{path = "entity-rotated/gun-turret", position = position}
end
script.on_event({"mine-turret-rotate", "mine-turret-reverse-rotate"}, rotate)

-- For other mods and the tests. The turret that was passed is gone afterwards, the new one is returned
remote.add_interface("combat-drone-and-projectile-turrets", {rotate_mine_turret = function(turret, reverse) return mine_turret.rotate(turret, reverse) end})
script.on_event(defines.events.on_object_destroyed, function(event) mine_turret.mine_gone(event.registration_number) end)
