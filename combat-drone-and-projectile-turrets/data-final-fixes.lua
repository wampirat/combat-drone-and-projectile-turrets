-- Whatever improves thrown grenades improves the encased ones too, also when another mod changes the research
for _, technology in pairs(data.raw["technology"]) do
    local copies = {}
    for _, effect in ipairs(technology.effects or {}) do
        if effect.ammo_category == "grenade" then
            local copy = table.deepcopy(effect)
            copy.ammo_category = "projectile-turret-ammo"
            copies[#copies + 1] = copy
        end
    end
    for _, copy in ipairs(copies) do table.insert(technology.effects, copy) end
end
