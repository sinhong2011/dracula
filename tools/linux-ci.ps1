#Requires -Version 7.0
# Exercise this checkout and its local archive. No system app installation.
[CmdletBinding()]
param(
    [switch]$WebUI,
    [string]$TypeScript = (Join-Path $PSScriptRoot '../web/docs/node_modules/typescript/bin/tsc')
)
$ErrorActionPreference = 'Stop'
if (!$IsLinux -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64') {
    throw 'Run on Linux x64 with GTK 4, Xvfb and a Vulkan driver.'
}
$root = (Get-Item -LiteralPath "$PSScriptRoot/..").FullName
$base = (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName.TrimEnd('/')
$leaf = "dracula-linux-$([guid]::NewGuid().ToString('N'))"
$work = (New-Item -ItemType Directory -Path "$base/$leaf").FullName
$version = [IO.File]::ReadAllText("$root/VERSION").Trim()
$cli = "$work/Local kit/bin/dracula"
$project = "$work/Counter Desk"
$package = 'app.dracula.counter-desk'
$env:BLOOD_TOOLCHAIN = 'local'
$completed = $false
function Invoke-CheckedLinuxTool {
    $program, $words = $args[0], $args[1..($args.Count-1)]
    & $program @words
    if ($LASTEXITCODE) { throw "$program failed ($LASTEXITCODE)." }
}
Push-Location -LiteralPath $root
try {
    foreach ($command in 'doctor','fetch','check','lint','test') {
        Invoke-CheckedLinuxTool pwsh -NoProfile -File ./dracula.ps1 $command
    }
    $flags = (& pkg-config --cflags --libs fontconfig) -split '\s+' | Where-Object { $_ }
    if ($LASTEXITCODE) { throw 'Missing Fontconfig headers.' }
    & cc -std=c11 -Wall -Wextra -Werror tools/linux_font_test.c pkg/dracula/font_linux.c -o "$work/check-font" @flags
    if ($LASTEXITCODE) { throw 'Cannot build the Fontconfig tests.' }
    & "$work/check-font"
    if ($LASTEXITCODE) { throw 'Fontconfig tests failed.' }
    & ./tools/installer-linux_tests.ps1
    & ./tools/embed_tests.ps1
    & ./tools/scaffold_tests.ps1
    & ./tools/sqlite_add_tests.ps1
    Push-Location -LiteralPath $work
    try {
        Invoke-CheckedLinuxTool cc -std=c11 -Wall -Wextra -Werror "$root/tools/sqlite_tests.c" -lsqlite3 -pthread -o "$work/check-sqlite"
        Invoke-CheckedLinuxTool "$work/check-sqlite"
    } finally { Pop-Location }
    & ./tools/bundle.ps1
    Invoke-CheckedLinuxTool sh ./install.sh --version $version --archive "$root/dist/dracula-$version-linux-x64.tar.gz" --prefix "$work/Local kit" --no-path
    Invoke-CheckedLinuxTool $cli doctor
    & ./tools/embed_smoke.ps1 -Cli $cli
    Invoke-CheckedLinuxTool $cli new $project --template embed --offline
    Invoke-CheckedLinuxTool $cli package --installer --project $project
    $stem = "$project/dist/Counter Desk-0.1.0-linux-x64"
    foreach ($path in "$stem.tar.gz","$stem.deb") {
        $hash = (Get-FileHash -LiteralPath $path).Hash.ToLowerInvariant()
        if ([IO.File]::ReadAllText("$path.sha256").Trim() -cne "$hash  $([IO.Path]::GetFileName($path))") {
            throw "Invalid artifact checksum for $path."
        }
    }
    Invoke-CheckedLinuxTool tar -xzf "$stem.tar.gz" -C $work
    Invoke-CheckedLinuxTool dpkg-deb --extract "$stem.deb" "$work/deb"
    $prefix = "$work/Local 應用"
    Invoke-CheckedLinuxTool sh "$work/$package/install.sh" --prefix $prefix
    $installed = "$prefix/lib/$package/bin/$package"
    $before = (Get-FileHash -LiteralPath $installed).Hash
    & sh "$work/$package/install.sh" --prefix $prefix 2>$null
    if (!$LASTEXITCODE -or (Get-FileHash -LiteralPath $installed).Hash -ne $before) { throw 'Overwrote an existing installation.' }
    foreach ($tree in $prefix,"$work/deb/usr") {
        $exe = "$tree/lib/$package/bin/$package"
        $entry = "$tree/share/applications/$package.desktop"
        Invoke-CheckedLinuxTool desktop-file-validate $entry
        $expected = if ($tree -eq $prefix) { 'Exec="' + $exe + '"' } else { "Exec=/usr/bin/$package" }
        if ($expected -cnotin [IO.File]::ReadAllLines($entry)) { throw "Unexpected desktop command in $entry." }
        $resolved = & env -u LD_LIBRARY_PATH ldd $exe
        if ($LASTEXITCODE -or !($resolved -like "*libwgpu_native.so => $tree/lib/$package/bin/../lib/libwgpu_native.so *")) {
            throw "The extracted program did not resolve its private renderer. $resolved"
        }
        Invoke-CheckedLinuxTool env -u LD_LIBRARY_PATH /usr/bin/python3 "$root/tools/linux_window_test.py" "$tree/bin/$package" 'Counter Desk'
    }
    Write-Host 'Linux CLI, GTK host and both packaged apps passed.'
    if ($WebUI) {
        & ./tools/linux-web_tests.ps1 -Cli $cli -TypeScript $TypeScript
        Write-Host 'Packaged GTK WebUI controls, isolation, typed bridge, assets and live refresh passed.'
    }
    $completed = $true
} finally {
    Pop-Location
    $dir = Get-Item -LiteralPath $work -Force
    if ($completed -and !$dir.LinkType -and $dir.Name -ceq $leaf -and $dir.Parent.FullName -ceq $base) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    } else { Write-Host "Test files retained in $work" }
}
