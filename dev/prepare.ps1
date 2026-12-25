# Links the mod into .factorio-dev\mods, so F5 in VS Code starts Factorio with it only.
# Your mods in %APPDATA%\Factorio\mods stay as they are. Edit mod-list.json there to add Space Age.
$ErrorActionPreference = 'Stop'
$name = 'combat-drone-and-projectile-turrets'
$root = Split-Path $PSScriptRoot -Parent
$mods = Join-Path $root '.factorio-dev\mods'
New-Item -ItemType Directory -Force $mods | Out-Null
if (Test-Path "$mods\$name") { (Get-Item "$mods\$name").Delete() } # link of the last run
New-Item -ItemType Junction -Path "$mods\$name" -Target "$root\$name" | Out-Null
if (-not (Test-Path "$mods\mod-list.json")) {
    $list = @(@{name = 'base'; enabled = $true }, @{name = $name; enabled = $true })
    foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { $list += @{name = $m; enabled = $false } }
    [IO.File]::WriteAllText("$mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
}
Write-Output "Ready: $mods"
