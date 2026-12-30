# Copy from the trusted toolkit only. Each platform can author both hosts.
param([Parameter(Mandatory)][string]$Target)
$ErrorActionPreference = 'Stop'
$from = Join-Path $PSScriptRoot '../sdk/embed'
$dest = Join-Path $Target 'sdk/embed'
$null = New-Item -ItemType Directory -Path "$dest/examples" -Force
foreach ($name in 'dracula.h','dracula_internal.h','dracula_host.c','dracula_win.c','dracula_mac.m',
                  'dracula_gtk.c','examples/windows.c','examples/macos.m','examples/linux.c') {
    $file = Get-Item -LiteralPath "$from/$name" -Force
    if ($file.LinkType -or $file.PSIsContainer) { throw "Expected a regular SDK source file at $file." }
    [IO.File]::Copy($file.FullName, "$dest/$name")
}
