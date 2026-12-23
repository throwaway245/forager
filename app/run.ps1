# Launches the game on Windows PowerShell. Extra arguments are forwarded to Godot.
$ErrorActionPreference = 'Stop'

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = $Root

function Find-Godot {
    if ($env:GODOT_BIN) {
        if (Test-Path $env:GODOT_BIN) { return (Resolve-Path $env:GODOT_BIN).Path }
        $cmd = Get-Command $env:GODOT_BIN -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }

    foreach ($name in @('godot4', 'godot', 'Godot_v4.8-stable_win64_console.exe', 'Godot_v4.8-stable_win64.exe')) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }

    $dirs = @(
        $Root,
        (Split-Path -Parent $Root),
        (Join-Path $Root 'tools'),
        'C:\Tools',
        'C:\Godot',
        "$env:ProgramFiles\Godot",
        "$env:ProgramFiles\Godot Engine",
        "$env:LOCALAPPDATA\Programs\Godot",
        "$env:LOCALAPPDATA\Microsoft\WinGet\Links",
        "$env:USERPROFILE\scoop\apps\godot\current",
        "$env:USERPROFILE\Downloads"
    )
    foreach ($dir in $dirs) {
        if (-not (Test-Path $dir)) { continue }
        $match = Get-ChildItem -Path $dir -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^Godot_v4\..*win64(_console)?\.exe$|^godot.*\.exe$' } |
            Sort-Object Name -Descending |
            Select-Object -First 1
        if ($match) { return $match.FullName }
    }

    return $null
}

$Godot = Find-Godot
if (-not $Godot) {
    Write-Host ''
    Write-Host '[ERROR] Could not find Godot 4.8 executable.' -ForegroundColor Red
    Write-Host 'Download Godot 4.8 (standard build, not .NET) from:'
    Write-Host '  https://godotengine.org/download/archive/4.8-stable/'
    Write-Host 'Or set $env:GODOT_BIN to the full path of your Godot executable.'
    exit 1
}

$gpuArgs = @('--gpu-index', '1')
if ($args -contains '--gpu-index') { $gpuArgs = @() }

Write-Host "Using Godot: $Godot"
& $Godot --headless --path $ProjectDir --import
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $Godot --path $ProjectDir @gpuArgs @args
exit $LASTEXITCODE
