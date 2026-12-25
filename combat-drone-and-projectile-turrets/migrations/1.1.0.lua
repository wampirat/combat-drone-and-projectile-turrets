-- Encased ammo has moved from vanilla technologies to its own. Whoever could make it keeps it.
local MOVED = {
    ["encased-capsules"] = "military-3",
    ["encased-cluster-grenade"] = "military-4",
    ["encased-defender"] = "defender",
    ["encased-distractor"] = "distractor",
    ["encased-destroyer"] = "destroyer"
}
for _, force in pairs(game.forces) do
    local technologies = force.technologies
    for name, before in pairs(MOVED) do
        if technologies["capsule-launcher"].researched and technologies[before].researched then technologies[name].researched = true end
    end
end
