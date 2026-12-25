# Builds the zips of the mod and its graphics mod and copies them into Factorio's mods folder.
param([string]$ModsDir = "$env:APPDATA\Factorio\mods")
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$own = "$env:APPDATA\Factorio\mods"
# A game with its own --mod-directory (tests, F5 in VS Code) does not use the user's folder
$games = Get-CimInstance Win32_Process -Filter "Name = 'factorio.exe'" | Where-Object { $_.CommandLine -notlike '*--mod-directory*' }
if ($games -and $ModsDir -eq $own) { throw 'Factorio is running. Close the game first.' }
if (-not (Test-Path $ModsDir)) { throw "Mods folder not found: $ModsDir" }
$cli = Get-ChildItem "$env:USERPROFILE\.vscode\extensions\justarandomgeek.factoriomod-debug-*\dist\fmtk-cli.js" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $cli) { throw 'Factorio Modding Tool Kit extension for VS Code not found.' }

foreach ($name in 'combat-drone-and-projectile-turrets-graphics', 'combat-drone-and-projectile-turrets') {
    $info = Get-Content "$root\$name\info.json" -Raw | ConvertFrom-Json
    $id = "$($info.name)_$($info.version)"

    # A published version must not get other contents
    try { $live = Invoke-RestMethod "https://mods.factorio.com/api/mods/$name/full" -TimeoutSec 15 } catch { $live = $null; Write-Output 'NOTE: the mod portal did not answer, published versions were not checked.' }
    if ($live.releases | Where-Object version -eq $info.version) {
        if ($ModsDir -eq $own) { throw "Version $($info.version) is on the mod portal. Raise the version in info.json and changelog.txt." }
        Write-Output "NOTE: version $($info.version) is already on the mod portal."
    }

    $out = "$root\.factorio-test\package"
    New-Item -ItemType Directory -Force $out | Out-Null
    $zip = "$out\$id.zip"
    if (Test-Path $zip) { Remove-Item $zip }
    Push-Location "$root\$name"
    try { node $cli.FullName package --outdir '..\.factorio-test\package' | Select-Object -Last 1 } finally { Pop-Location }
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zip)) { throw "Packaging failed: $id" }

    $target = Join-Path $ModsDir "$id.zip"
    Copy-Item $zip $target -Force
    if ((Get-FileHash $target).Hash -ne (Get-FileHash $zip).Hash) { throw "Copy does not match: $target" }
    Write-Output "Copied: $target"
    $list = "$ModsDir\mod-list.json"
    if (Test-Path $list) {
        $entry = (Get-Content $list -Raw | ConvertFrom-Json).mods | Where-Object name -eq $name
        if ($entry -and -not $entry.enabled) { Write-Output "NOTE: $name is disabled in mod-list.json. Enable it in the Mods menu." }
        if ($entry.version -and $entry.version -ne $info.version) { Write-Output "NOTE: mod-list.json pins version $($entry.version). Pick $($info.version) in the Mods menu." }
    }
}
