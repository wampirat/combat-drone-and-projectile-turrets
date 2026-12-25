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

-- Only mine turrets shoot at their targets
for _, type in pairs{"ammo-turret", "electric-turret", "fluid-turret", "artillery-turret", "turret"} do
    for name, turret in pairs(data.raw[type] or {}) do
        if name ~= "mine-turret" then
            turret.ignore_target_mask = turret.ignore_target_mask or {}
            table.insert(turret.ignore_target_mask, "mine-turret-target")
        end
    end
end
