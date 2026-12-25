-- The base game run tests the default, the Space Age run the other choice
if mods["space-age"] then data.raw["bool-setting"]["encased-grenades-friendly-fire"].default_value = false end
