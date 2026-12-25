<#
Measures how much time the turrets take in the installed Factorio, without touching your normal saves,
mods or settings. Everything it writes goes to .factorio-test\. Close other heavy programs first.

  .\dev\perf.ps1                      all scenes with 200 turrets, about 2 minutes
  .\dev\perf.ps1 -Count 10
  .\dev\perf.ps1 -Only mine           only scenes with this word in their name
  .\dev\perf.ps1 -Mod <folder>        another copy of the mod, to compare

Script: milliseconds in Lua per tick, on average and in the slowest tick. Each scene runs three times
in exactly the same way, and the fastest of the three counts for each tick, so other programs do not spoil the numbers. Tick: everything that the game does in a tick. A game at full speed has 16.7 ms for a tick.
#>
param([int]$Count = 200, [string]$Only = '', [string]$Mod, [string]$FactorioExe = $env:FACTORIO_EXE, [int]$Runs = 3)
$ErrorActionPreference = 'Stop'
$name = 'combat-drone-and-projectile-turrets'
$root = Split-Path $PSScriptRoot -Parent
if (-not $FactorioExe) { $FactorioExe = 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' }
$data = (Resolve-Path (Join-Path (Split-Path $FactorioExe) '..\..\data')).Path -replace '\\', '/'
$modDir = if ($Mod) { Get-Item $Mod } else { Get-Item "$root\$name" }
$base = "$root\.factorio-test\perf"

function Start-Factorio($s, $arguments, $log) {
    $p = Start-Process $FactorioExe -PassThru -WindowStyle Hidden -RedirectStandardOutput "$($s.Dir)\$log" -RedirectStandardError "$($s.Dir)\$log.err" `
        -ArgumentList "--config `"$($s.Dir)\config.ini`" --mod-directory `"$($s.Dir)\mods`" $arguments"
    $null = $p.Handle # keeps ExitCode readable
    $s.Process = $p; $s.Log = "$($s.Dir)\$log"
}
function Wait-Factorio($s) {
    if (-not $s.Process.WaitForExit(300000)) { $s.Process.Kill(); throw "timeout, see $($s.Log)" }
    if ($s.Process.ExitCode) { Get-Content $s.Log -Tail 15; throw "exit code $($s.Process.ExitCode), see $($s.Log)" }
}

# From: first tick that counts, To: last tick
$scenes = @(foreach ($t in 'gun-turret', 'projectile-turret', 'drone-turret', 'mine-turret') {
    @{ Turret = $t; State = 'idle'; From = 300; To = 1200 }
    if ($t -eq 'mine-turret') { @{ Turret = $t; State = 'busy'; From = 100; To = 500 } } else { @{ Turret = $t; State = 'busy'; From = 900; To = 1500 } }
}) + @(@{ Turret = 'mine-turret'; State = 'turned'; From = 300; To = 500 }) + @(foreach ($t in 'gun-turret', 'projectile-turret') { @{ Turret = $t; State = 'frozen'; From = 300; To = 900 } })
$scenes = @($scenes | Where-Object { "$($_.Turret) $($_.State)" -like "*$Only*" })
foreach ($s in $scenes) {
    $s.Dir = "$base\$($s.Turret)-$($s.State)"
    New-Item -ItemType Directory -Force "$($s.Dir)\mods" | Out-Null
    Get-ChildItem "$($s.Dir)\mods" -Directory | ForEach-Object { if ($_.LinkType) { $_.Delete() } else { Remove-Item $_.FullName -Recurse } }
    foreach ($src in $modDir.FullName, "$root\$name-graphics") { New-Item -ItemType Junction -Path "$($s.Dir)\mods\$(Split-Path $src -Leaf)" -Target $src | Out-Null }
    Copy-Item "$PSScriptRoot\$name-perf" "$($s.Dir)\mods\$name-perf" -Recurse
    [IO.File]::WriteAllText("$($s.Dir)\config.ini", "[path]`nread-data=$data`nwrite-data=$($s.Dir -replace '\\', '/')`n[other]`ncache-prototype-data=true`n")
    [IO.File]::WriteAllText("$($s.Dir)\mods\$name-perf\scene.lua", "return {turret = `"$($s.Turret)`", count = $Count, busy = $("$($s.State -eq 'busy')".ToLower()), turned = $("$($s.State -eq 'turned')".ToLower())}")
    $list = @('base', $name, "$name-graphics", "$name-perf" | ForEach-Object { @{name = $_; enabled = $true } })
    foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { $list += @{name = $m; enabled = $s.State -eq 'frozen' } }
    [IO.File]::WriteAllText("$($s.Dir)\mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
}
# The maps are made three at a time. The measurements run one by one, or they would slow each other down.
for ($i = 0; $i -lt $scenes.Count; $i += 3) {
    $part = $scenes[$i..([Math]::Min($i + 2, $scenes.Count - 1))]
    foreach ($s in $part) { Start-Factorio $s "--create `"$($s.Dir)\perf.zip`"" 'create.log' }
    foreach ($s in $part) { Wait-Factorio $s; $s.Built = (Select-String -Path $s.Log 'PERF built (\d+)').Matches[0].Groups[1].Value }
}
foreach ($s in $scenes) {
    Start-Factorio $s "--benchmark `"$($s.Dir)\perf.zip`" --benchmark-ticks $($s.To) --benchmark-runs $Runs --benchmark-verbose wholeUpdate,scriptUpdate" 'run.log'
    Wait-Factorio $s
    $script = @{}; $tick = @{}
    foreach ($line in [IO.File]::ReadLines($s.Log)) {
        if ($line -match '^t(\d+),(\d+),(\d+)' -and [int]$Matches[1] % $s.To -ge $s.From) {
            $t = [int]$Matches[1] % $s.To; $whole = [long]$Matches[2] / 1e6; $lua = [long]$Matches[3] / 1e6
            if (-not $tick.ContainsKey($t) -or $whole -lt $tick[$t]) { $tick[$t] = $whole }
            if (-not $script.ContainsKey($t) -or $lua -lt $script[$t]) { $script[$t] = $lua }
        }
    }
    if (-not $tick.Count) { throw "no timings in $($s.Log)" }
    '{0,-26} {1,4} turrets  script {2:n4} ms, slowest {3:n3}  tick {4:n3} ms' -f "$($s.Turret) $($s.State)", $s.Built, ($script.Values | Measure-Object -Average).Average,
        ($script.Values | Measure-Object -Maximum).Maximum, ($tick.Values | Measure-Object -Average).Average
}
