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

# Default to the integrated GPU (set FORAGER_USE_DGPU=1 to use the dedicated GPU).
# Modern Windows 10/11 + NVIDIA 5xx drivers ignore SHIM_MCCOMPAT for native OpenGL,
# so we also set UserGpuPreferences (GpuPreference=1;) and default to opengl3_angle
# (OpenGL over D3D11/DXGI), which strictly honors the Windows GPU preference.
$regPath = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
if ($env:FORAGER_USE_DGPU -eq '1') {
    $env:SHIM_MCCOMPAT = '0x800000001'
    $gpuPref = 'GpuPreference=2;'
    Write-Host 'GPU preference: dedicated (FORAGER_USE_DGPU=1)'
} else {
    $env:SHIM_MCCOMPAT = '0x800000000'
    $gpuPref = 'GpuPreference=1;'
    Write-Host 'GPU preference: integrated / iGPU (set FORAGER_USE_DGPU=1 for NVIDIA/dGPU)'
}

try {
    if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
    Set-ItemProperty -Path $regPath -Name $Godot -Value $gpuPref -Type String
    Write-Host "Windows GPU preference set: $gpuPref for `"$Godot`""
} catch {
    Write-Host "[WARN] Could not update Windows GPU preference for `"$Godot`"." -ForegroundColor Yellow
}

$driverArgs = @()
if (-not ($args -contains '--rendering-driver')) {
    if ($env:FORAGER_RENDER_DRIVER) {
        $driverArgs = @('--rendering-driver', $env:FORAGER_RENDER_DRIVER)
    } elseif ($env:FORAGER_USE_DGPU -ne '1') {
        $driverArgs = @('--rendering-driver', 'opengl3_angle')
    }
}

Write-Host "Using Godot: $Godot"
if ($driverArgs.Count -gt 0) { Write-Host "Rendering driver: $($driverArgs -join ' ')" }
& $Godot --headless --path $ProjectDir --import
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $Godot --path $ProjectDir @driverArgs @args
exit $LASTEXITCODE
