-- Frost on the heads of frozen turrets. The game draws it on their bases, but it cannot turn it with the head.
local M = {}

local function can_freeze(surface) return surface.planet ~= nil and surface.planet.prototype.entities_require_heating end

function M.built(turret)
    if turret.is_freezable and can_freeze(turret.surface) then storage.frost[turret.unit_number] = {turret = turret} end
end

-- names: of the turrets. Finds those that were there before the mod could freeze them
function M.init(names)
    if storage.frost then return end
    storage.frost = {}
    for _, surface in pairs(game.surfaces) do
        if can_freeze(surface) then for _, turret in pairs(surface.find_entities_filtered{name = names}) do M.built(turret) end end
    end
end

-- A script cannot read whether the head is raised. A folded head faces one of 4 directions and has no target.
local function look(turret)
    if turret.name == "mine-turret" then return "mine-turret-frost-raised" end
    local folded = turret.orientation * 4 % 1 == 0 and not turret.shooting_target
    return turret.name .. (folded and "-frost-folded" or "-frost-raised")
end

-- Each turret every 30 ticks, a part of them in each tick
function M.update(tick)
    for id, data in pairs(storage.frost) do
        local turret = data.turret
        if (tick + id) % 30 ~= 0 then -- not its turn
        elseif not turret.valid then storage.frost[id] = nil
        else
            -- A frozen head does not move, so its picture stays the same until it thaws
            local frozen = turret.frozen
            if frozen and not data.picture then
                data.picture = rendering.draw_animation{
                    animation = look(turret), orientation = turret.orientation, animation_speed = 0, target = turret, surface = turret.surface, render_layer = "object"
                }
            elseif data.picture and not frozen then
                data.picture.destroy()
                data.picture = nil
            end
        end
    end
end

return M
