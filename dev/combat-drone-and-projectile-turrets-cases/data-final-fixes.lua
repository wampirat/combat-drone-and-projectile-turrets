-- The code of the demonstrations, so that control.lua can run it: errors in a real simulation are easy to miss
local code = {}
for name, prototype in pairs{["capsule-launcher"] = data.raw["gun"]["capsule-launcher"], ["projectile-turret"] = data.raw["ammo-turret"]["projectile-turret"],
    ["drone-turret"] = data.raw["ammo-turret"]["drone-turret"], ["mine-turret"] = data.raw["ammo-turret"]["mine-turret"]} do
    code[name] = prototype.factoriopedia_simulation.init
end
data:extend{{type = "mod-data", name = "turret-cases-demos", data = code}}
