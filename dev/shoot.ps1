<#
Takes screenshots of the turrets and items in the real game, in a small minimized window, without
touching your normal saves, mods or settings. Everything it writes goes to .factorio-test\.

  .\dev\shoot.ps1                               both turrets shooting in 8 directions and folded, and the items
  .\dev\shoot.ps1 -Zoom 4 -At 300               larger, at another moment
  .\dev\shoot.ps1 -Mod <folder>                 another copy of the mod
  .\dev\shoot.ps1 -Scene <folder> -Ticks 800    own scene mod instead of the standard one
  .\dev\shoot.ps1 -SpaceAge                     with Space Age, for scenes on other planets
#>
param(
    [int]$Zoom = 2,
    [int]$At = 240,
    [string]$Mod,
    [string]$Scene = "$PSScriptRoot\combat-drone-and-projectile-turrets-shots",
    [int]$Ticks = 0,
    [switch]$SpaceAge,
    [string]$FactorioExe = $env:FACTORIO_EXE,
    [int]$TimeoutSec = 400
)
$ErrorActionPreference = 'Stop'
$name = 'combat-drone-and-projectile-turrets'
$root = Split-Path $PSScriptRoot -Parent
if (-not $Ticks) { $Ticks = $At + 80 }
if (-not $FactorioExe) { $FactorioExe = 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' }
if (-not (Test-Path $FactorioExe)) { throw "Factorio not found: $FactorioExe. Set FACTORIO_EXE or pass -FactorioExe." }
$data = (Resolve-Path (Join-Path (Split-Path $FactorioExe) '..\..\data')).Path -replace '\\', '/'
$prefix = ''
if ($Mod) { $modDir = Get-Item $Mod; $prefix = "$($modDir.Parent.Name)-" }
else { $modDir = Get-Item "$root\$name" }
$graphics = @("$($modDir.Parent.FullName)\$name-graphics", "$root\$name-graphics" | Where-Object { Test-Path $_ })[0]

$d = Join-Path $root ".factorio-test\${prefix}shots"
New-Item -ItemType Directory -Force "$d\mods" | Out-Null
Get-ChildItem "$d\mods" -Directory | ForEach-Object { $_.Delete() } # links of the last run
if (Test-Path "$d\script-output") { Get-ChildItem "$d\script-output" -Recurse -Filter *.png | Remove-Item }

# The scene is copied, because its options are written into it
$sceneName = (Get-Content "$Scene\info.json" -Raw | ConvertFrom-Json).name
$copy = "$d\scene\$sceneName"
if (Test-Path $copy) { Remove-Item $copy -Recurse -Force }
New-Item -ItemType Directory -Force "$d\scene" | Out-Null
Copy-Item $Scene $copy -Recurse
[IO.File]::WriteAllText("$copy\options.lua", "return {zoom = $Zoom, at = $At}`n")

foreach ($src in $modDir.FullName, $graphics, $copy) { New-Item -ItemType Junction -Path "$d\mods\$(Split-Path $src -Leaf)" -Target $src | Out-Null }
$list = @('base', $name, "$name-graphics", $sceneName | ForEach-Object { @{name = $_; enabled = $true } })
foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { $list += @{name = $m; enabled = [bool]$SpaceAge } }
[IO.File]::WriteAllText("$d\mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
[IO.File]::WriteAllText("$d\config.ini", "[path]`nread-data=$data`nwrite-data=$($d -replace '\\', '/')`n[graphics]`nfull-screen=false`n[other]`ncache-prototype-data=true`n")

$env:SteamAppId = '427520' # without it the game restarts itself through Steam and drops these arguments
$common = "--config `"$d\config.ini`" --mod-directory `"$d\mods`" --disable-audio"
$log = "$d\factorio-current.log"
$failed = $null
$shots = @()
foreach ($step in "--create `"$d\shots.zip`"", "--benchmark-graphics `"$d\shots.zip`" --benchmark-ticks $Ticks --window-size 800x600") {
    if (Test-Path $log) { Remove-Item $log }
    $p = Start-Process $FactorioExe -PassThru -WindowStyle Minimized -ArgumentList "$common $step" -RedirectStandardOutput "$d\out.log" -RedirectStandardError "$d\err.log"
    $null = $p.Handle # keeps ExitCode readable
    $end = (Get-Date).AddSeconds($TimeoutSec)
    $closed = $false
    while (-not $p.WaitForExit(1000)) {
        # The window can stay open after the last tick: close it once the scene has logged that it is done
        $done = (Test-Path $log) -and (Select-String -Path $log -Pattern 'SHOT DONE' -Quiet)
        if ($done -and -not $p.WaitForExit(15000)) { $p.Kill(); $p.WaitForExit(); $closed = $true }
        elseif (-not $done -and (Get-Date) -gt $end) { $p.Kill(); $p.WaitForExit(); $failed = 'timeout' }
    }
    if (-not $failed -and -not $closed -and $p.ExitCode -ne 0) { $failed = "exit code $($p.ExitCode)" }
    if (Test-Path $log) { $shots += @(Get-Content $log | Select-String 'SHOT .*' | ForEach-Object { $_.Matches[0].Value }) }
    if ($failed) { break }
}
$shots
if (-not $failed -and -not ($shots -contains 'SHOT DONE')) { $failed = 'the scene did not log SHOT DONE' }
if (-not $failed -and @($shots | Where-Object { $_ -like 'SHOT FAIL*' }).Count) { $failed = 'SHOT FAIL lines above' }

# Pictures in a folder become one sheet, 4 in a row
Add-Type -AssemblyName System.Drawing
foreach ($folder in Get-ChildItem "$d\script-output" -Directory -ErrorAction SilentlyContinue) {
    $files = @(Get-ChildItem $folder.FullName -Filter *.png | Sort-Object Name)
    if (-not $files.Count) { continue }
    $images = $files | ForEach-Object { [Drawing.Image]::FromFile($_.FullName) }
    $w = $images[0].Width; $h = $images[0].Height
    $sheet = New-Object Drawing.Bitmap ($w * 4), ($h * [int][math]::Ceiling($files.Count / 4))
    $g = [Drawing.Graphics]::FromImage($sheet)
    for ($i = 0; $i -lt $files.Count; $i++) { $g.DrawImage($images[$i], [int]($i % 4 * $w), [int]([math]::Floor($i / 4) * $h), $w, $h) }
    $g.Dispose(); $images | ForEach-Object { $_.Dispose() }
    $sheet.Save("$d\script-output\$($folder.Name).png"); $sheet.Dispose()
}
$pictures = @(Get-ChildItem "$d\script-output" -Filter *.png -ErrorAction SilentlyContinue)
if (-not $failed -and -not $pictures.Count) { $failed = 'no pictures were written' }
$pictures | ForEach-Object FullName
if ($failed) { Write-Output "RESULT: FAILED ($failed) - last lines of ${log}:"; if (Test-Path $log) { Get-Content $log -Tail 25 }; exit 1 }
Write-Output "RESULT: OK, $($pictures.Count) pictures"
