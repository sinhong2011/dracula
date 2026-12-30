# Shared allowlist for release archives and generated project-local CLIs.
param([Parameter(Mandatory)][string]$Destination)
$ErrorActionPreference = 'Stop'
$folder = [IO.Directory]::CreateDirectory((Join-Path $Destination 'ui_review')).FullName
foreach ($name in 'copy.ps1','main.py','browser.py','native.py','compare.py','report.py','journey.py','journey_web.py','regions.py',
                  'desktop.py','desktop_windows.py','desktop_macos.py','desktop_macos.m',
                  'tray_windows.py','tray_macos.py','tray_macos.m') {
    Copy-Item -LiteralPath "$PSScriptRoot/$name" -Destination $folder
}
