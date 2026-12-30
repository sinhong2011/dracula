#Requires -Version 7.0
# Test the installed toolkit on a private X display with an active D-Bus session.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Cli,
    [string]$TypeScript = (Join-Path $PSScriptRoot '../web/docs/node_modules/typescript/bin/tsc')
)
$ErrorActionPreference = 'Stop'
if (!$IsLinux) { throw 'Run these WebKitGTK tests on Linux x64.' }
$base = (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName.TrimEnd('/')
$leaf = 'dracula-webkit-' + [guid]::NewGuid().ToString('N')
$work = (New-Item -ItemType Directory -Path "$base/$leaf").FullName
$complete = $false
try {
    $flags = (& pkg-config --cflags --libs webkitgtk-6.0) -split '\s+' | Where-Object { $_ }
    if ($LASTEXITCODE) { throw 'Install WebKitGTK 6.0 development files.' }
    & cc -std=c11 -Wall -Wextra -Werror "$PSScriptRoot/linux_web_tests.c" -o "$work/web-policy" @flags -lm
    if ($LASTEXITCODE) { throw 'Failed to compile the WebKitGTK test.' }
    & timeout 60 "$work/web-policy"
    if ($LASTEXITCODE) { throw "WebKitGTK test failed ($LASTEXITCODE)." }

    foreach ($template in 'bridge','hybrid','sqlite') {
        $name = "Web $template"
        $project = "$work/$name"
        $id = "app.dracula.web-$template"
        & $Cli new $project --template $template --offline
        if ($LASTEXITCODE) { throw "Could not create $template from the installed toolkit." }
        $options = @()
        if ($template -eq 'sqlite') { $options += '--installer' }
        & $Cli package --project $project @options
        if ($LASTEXITCODE) { throw "Could not package $template." }
        & tar -xzf "$project/dist/$name-0.1.0-linux-x64.tar.gz" -C $work
        if ($LASTEXITCODE) { throw "Could not extract $template." }
        $exe = "$work/$id/bin/$id"
        $deps = & readelf --wide --dynamic $exe
        if ($LASTEXITCODE -or !($deps -cmatch '\(NEEDED\).*\[libwebkitgtk-6\.0\.so\.')) {
            throw "WebKitGTK was missing from $template."
        }
        if ($template -eq 'sqlite') {
            $depends = & dpkg-deb --field "$project/dist/$name-0.1.0-linux-x64.deb" Depends
            if ($LASTEXITCODE -or !($deps -cmatch '\(NEEDED\).*\[libsqlite3\.so\.') -or
                $depends -cnotmatch '\blibsqlite3-0\b' -or $depends -cnotmatch '\blibwebkitgtk-6\.0-4\b') {
                throw "Missing SQLite or WebKitGTK dependency in the packaged app. $depends"
            }
        }
        & /usr/bin/python3 -B "$PSScriptRoot/linux_web_window_test.py" "--$template" $exe --screenshots "$work/shots"
        if ($LASTEXITCODE) { throw "Failed desktop interaction in $template." }
    }
    & "$PSScriptRoot/bridge_smoke.ps1" -TypeScript $TypeScript
    & "$PSScriptRoot/sqlite_smoke.ps1"
    & "$PSScriptRoot/web_assets_tests.ps1" -Package
    & "$PSScriptRoot/web_dev_tests.ps1"
    $complete = $true
} finally {
    $item = Get-Item -LiteralPath $work -Force
    if ($complete -and !$item.LinkType -and $item.Parent.FullName -eq $base -and $item.Name -ceq $leaf) {
        Remove-Item -LiteralPath $item.FullName -Recurse -Force
    } else { Write-Host "Kept WebKitGTK test files in $work" }
}
