<#
Loads the mod in the installed Factorio and checks its rules, without touching
your normal saves, mods or settings. Everything it writes goes to .factorio-test\.

  .\dev\test.ps1                  on the base game, with Quality only, and on Space Age, in parallel
  .\dev\test.ps1 -Variant base    base game only
  .\dev\test.ps1 -Mod <folder>    another copy of the mod, for example from a worktree

KNOWN lines are bugs from dev\PLAN.md that are not fixed yet. They do not fail the run.
#>
param(
    [ValidateSet('all', 'base', 'quality', 'space-age')][string]$Variant = 'all',
    [string]$Mod,
    [string]$FactorioExe = $env:FACTORIO_EXE,
    [int]$TimeoutSec = 300
)
$ErrorActionPreference = 'Stop'
$name = 'combat-drone-and-projectile-turrets'
$root = Split-Path $PSScriptRoot -Parent
if (-not $FactorioExe) { $FactorioExe = 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' }
if (-not (Test-Path $FactorioExe)) { throw "Factorio not found: $FactorioExe. Set FACTORIO_EXE or pass -FactorioExe." }
$data = (Resolve-Path (Join-Path (Split-Path $FactorioExe) '..\..\data')).Path -replace '\\', '/'
$prefix = ''
if ($Mod) { $modDir = Get-Item $Mod; $prefix = "$($modDir.Parent.Name)-" } # own run folder, so copies can be tested side by side
else { $modDir = Get-Item "$root\$name" }
$graphics = @("$($modDir.Parent.FullName)\$name-graphics", "$root\$name-graphics" | Where-Object { Test-Path $_ })[0]
$bad = 0

# Both languages need the same keys
$keys = foreach ($language in 'en', 'pl') {
    $section = ''
    $found = foreach ($line in Get-Content "$($modDir.FullName)\locale\$language\locale.cfg" -Encoding UTF8) {
        if ($line -match '^\[(.+)\]') { $section = $Matches[1] } elseif ($line -match '^([^=;#]+)=') { "$section.$($Matches[1])" }
    }
    , @($found)
}
foreach ($d in Compare-Object $keys[0] $keys[1]) { $bad++; Write-Output "CASE FAIL text $($d.InputObject) only in $(if ($d.SideIndicator -eq '<=') { 'en' } else { 'pl' })" }

function Start-Factorio($run, $arguments, $log) {
    $p = Start-Process $FactorioExe -PassThru -WindowStyle Hidden -RedirectStandardOutput "$($run.Dir)\$log" -RedirectStandardError "$($run.Dir)\$log.err" `
        -ArgumentList "--config `"$($run.Dir)\config.ini`" --mod-directory `"$($run.Dir)\mods`" $arguments"
    $null = $p.Handle # keeps ExitCode readable
    $run.Process = $p; $run.Log = "$($run.Dir)\$log"
}
function Wait-Factorio($runs) {
    foreach ($r in $runs) {
        if (-not $r.Process.WaitForExit($TimeoutSec * 1000)) { $r.Process.Kill(); $r.Failed = 'timeout' }
        elseif ($r.Process.ExitCode -ne 0) { $r.Failed = "exit code $($r.Process.ExitCode)" }
    }
}

$runs = @(foreach ($v in $(if ($Variant -eq 'all') { 'base', 'quality', 'space-age' } else { $Variant })) {
    $dir = Join-Path $root ".factorio-test\$prefix$v"
    New-Item -ItemType Directory -Force "$dir\mods" | Out-Null
    Get-ChildItem "$dir\mods" -Directory | ForEach-Object { $_.Delete() } # links of the last run
    $own = $modDir.FullName, $graphics, "$PSScriptRoot\$name-cases"
    foreach ($src in $own) { New-Item -ItemType Junction -Path "$dir\mods\$(Split-Path $src -Leaf)" -Target $src | Out-Null }
    $list = @(@('base') + @($own | Split-Path -Leaf) | ForEach-Object { @{name = $_; enabled = $true } })
    foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { $list += @{name = $m; enabled = ($v -eq 'space-age' -or ($v -eq 'quality' -and $m -in 'quality', 'recycler')) } }
    [IO.File]::WriteAllText("$dir\mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
    [IO.File]::WriteAllText("$dir\config.ini", "[path]`nread-data=$data`nwrite-data=$($dir -replace '\\', '/')`n[other]`ncache-prototype-data=true`n")
    @{ Name = $v; Dir = $dir; Process = $null; Log = $null; Failed = $null }
})
foreach ($r in $runs) { Start-Factorio $r "--create `"$($r.Dir)\test.zip`"" 'create.log' }
Wait-Factorio $runs
$ok = @($runs | Where-Object { -not $_.Failed })
foreach ($r in $ok) { $r.First = $r.Log; Start-Factorio $r "--benchmark `"$($r.Dir)\test.zip`" --benchmark-ticks 3610 --benchmark-runs 1" 'run.log' }
Wait-Factorio $ok

$known = 0
foreach ($r in $runs) {
    Write-Output "== $($r.Name)"
    # Rules of prototypes are checked when the game is created, the others when it runs
    $lines = @(if ($r.First) { Get-Content $r.First }) + @(Get-Content $r.Log)
    $results = @($lines | Select-String 'CASE (PASS|FAIL|KNOWN|INFO|DONE).*' | ForEach-Object { $_.Matches[0].Value })
    $results
    if ($r.Failed -or -not ($results -contains 'CASE DONE')) {
        $bad++
        Write-Output "RUN FAILED: $($r.Failed) - last lines of $($r.Log):"
        $lines | Select-Object -Last 25
    }
    $bad += @($results | Where-Object { $_ -like 'CASE FAIL*' }).Count
    $known += @($results | Where-Object { $_ -like 'CASE KNOWN*' }).Count
}
if ($bad) { Write-Output "RESULT: FAILED ($bad)"; exit 1 }
Write-Output "RESULT: OK, $known known bugs"
