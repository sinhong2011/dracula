#Requires -Version 7.0
# Run in a disposable checkout. Give -CompilerArchive to use an already
# downloaded Blood release. Local and downloaded archives get the same checks.
[CmdletBinding()]
param([string]$CompilerArchive, [string]$OutputDirectory, [switch]$TestOnly)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$version = (Get-Content -Raw -LiteralPath "$root/VERSION").Trim()
if ($version -cnotmatch '^\d+\.\d+\.\d+$') { throw 'Expected a numeric VERSION.' }
$arch = [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString()
# Pinned against the GitHub release asset digests for anomalyco/blood v0.0.26.
if ($IsWindows -and $arch -eq 'X64') {
    $asset = 'blood-0.0.26-windows-x86_64.zip'
    $sha = '99ce754484151e748bb0a02d67c5e2889c25ba56f1b1a805a28bc4d96d3f3cbb'
    $platform = 'windows-x64'
    $archive = "dracula-$version-$platform.zip"
    $installer = 'install.ps1'
} elseif ($IsMacOS -and $arch -eq 'Arm64') {
    $asset = 'blood-0.0.26-macos-arm64.tar.gz'
    $sha = 'd057a989731a975d68da322a5cee546b72dff5a0553ae9a7df0bf3cdbe2bf028'
    $platform = 'macos-arm64'
    $archive = "dracula-$version-$platform.tar.gz"
    $installer = 'install.sh'
} else {
    throw 'Supported release hosts are Windows x64 and macOS arm64.'
}
$work = Join-Path ([IO.Path]::GetTempPath()) "dracula-ci-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path "$work/toolchain"
if (!$CompilerArchive) {
    $CompilerArchive = Join-Path $work $asset
    Invoke-WebRequest "https://github.com/anomalyco/blood/releases/download/v0.0.26/$asset" `
        -OutFile $CompilerArchive -MaximumRetryCount 3 -RetryIntervalSec 5
}
if ((Get-FileHash -LiteralPath $CompilerArchive -Algorithm SHA256).Hash -ne $sha) {
    throw "Unexpected SHA-256 for $asset"
}
$env:BLOOD_TOOLCHAIN = 'local'
if ($IsWindows) {
    [IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $CompilerArchive).ProviderPath, "$work/toolchain")
    $env:BLOOD_EXE = Join-Path $work 'toolchain/bin/blood.exe'
    $vswhere = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Microsoft Visual Studio\Installer\vswhere.exe'
    $vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (!$vs) { throw 'Missing Visual Studio C++ x64 toolchain.' }
    & "$vs\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation | Out-Null
    $env:PATH = "$env:ProgramFiles\LLVM\bin;$env:PATH"
} else {
    & tar -xzf $CompilerArchive -C "$work/toolchain"
    if ($LASTEXITCODE) { throw "Cannot extract $asset." }
    $env:BLOOD_EXE = Join-Path $work 'toolchain/blood'
}
if (!(Test-Path -LiteralPath $env:BLOOD_EXE -PathType Leaf)) { throw "Missing compiler at $env:BLOOD_EXE" }
$env:PATH = (Split-Path -Parent $env:BLOOD_EXE) + [IO.Path]::PathSeparator + $env:PATH
Set-Location -LiteralPath $root
$tasks = if ($TestOnly) { 'fetch','check','test' } else { 'doctor','fetch','check','lint','test' }
foreach ($task in $tasks) {
    & ./dracula.ps1 $task
}
& ./tools/bindings_contract_tests.ps1
& ./tools/bindings_native_tests.ps1 -Build
& ./dracula.ps1 bindings --project ./examples/bridge --check
& ./tools/web_pack_tests.ps1
& ./tools/web_assets_tests.ps1
& ./tools/web_watch_tests.ps1
& ./tools/watch_add_tests.ps1
& ./tools/sqlite_add_tests.ps1
# Use a fresh working directory for the database and lock fixtures.
$sqliteLib = @(if ($IsWindows) { '-lwinsqlite3' } else { '-lsqlite3', '-pthread' })
$sqliteTest = if ($IsWindows) { "$work/sqlite.exe" } else { "$work/sqlite" }
Push-Location -LiteralPath $work
try {
    & clang -std=c11 -Wall -Wextra -Werror "$root/tools/sqlite_tests.c" @sqliteLib -o $sqliteTest
    if ($LASTEXITCODE) { throw 'Failed to compile the SQLite host tests.' }
    & $sqliteTest
    if ($LASTEXITCODE) { throw 'SQLite host tests failed.' }
} finally { Pop-Location }
& ./tools/extensions_tests.ps1 -Build
& ./tools/embed_tests.ps1
& ./tools/signing_tests.ps1
& ./tools/package_tests.ps1
& ./dracula.ps1 assets --project ./examples/bridge --check
if ($TestOnly) { return }
if (!$OutputDirectory) { $OutputDirectory = Join-Path $root "dist/release-$platform" }
$drop = (New-Item -ItemType Directory -Path $OutputDirectory).FullName
& ./tools/scaffold_tests.ps1
& ./tools/web_add_tests.ps1
Push-Location -LiteralPath ./cli
try {
    & $env:BLOOD_EXE test --engine native --frozen
    if ($LASTEXITCODE) { throw 'Native launcher tests failed.' }
} finally { Pop-Location }
& ./tools/bundle.ps1
& ./dracula.ps1 package
& pwsh -NoProfile -File ./tools/blood.ps1 package gallery -Release
if ($LASTEXITCODE) { throw 'Gallery packaging failed.' }

# Smoke-test exactly the installer and archive we ship, without changing PATH.
$prefix = Join-Path $work 'installed kit'
if ($IsWindows) {
    & ./install.ps1 -Archive "$root/dist/$archive" -Prefix $prefix -NoPath
    $launcher = "$prefix/bin/dracula.exe"
} else {
    & sh ./install.sh --archive "$root/dist/$archive" --prefix $prefix --no-path
    if ($LASTEXITCODE) { throw 'Installation failed.' }
    $launcher = "$prefix/bin/dracula"
}
$reported = & $launcher --version
if ($LASTEXITCODE -or $reported -cne "Dracula $version") { throw "Unexpected installed version: $reported" }
& $launcher new "$work/Test App" --template minimal --offline
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Test App/app/main.blood")) { throw 'Installed CLI smoke test failed.' }
& $launcher add watch --project "$work/Test App"
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Test App/pkg/dracula_watch/watch.c" -PathType Leaf)) {
    throw 'Installed CLI did not include the native file watcher.'
}
& $launcher check --project "$work/Test App"
if ($LASTEXITCODE) { throw 'Installed file watcher check failed.' }
& $launcher add sqlite --project "$work/Test App"
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Test App/pkg/dracula_sqlite/database.c" -PathType Leaf)) {
    throw 'Installed CLI did not include SQLite.'
}
& $launcher new "$work/Local Notes" --template sqlite --offline
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Local Notes/pkg/dracula_sqlite/paths.c" -PathType Leaf)) {
    throw 'Installed SQLite template failed.'
}
& $launcher check --project "$work/Local Notes"
if ($LASTEXITCODE) { throw 'Installed SQLite template check failed.' }
& $launcher new "$work/Update App" --template updates --offline
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Update App/tools/updater/main.go") -or
    !(Test-Path -LiteralPath "$work/Update App/tools/updater/notes.go") -or
    !(Test-Path -LiteralPath "$work/Update App/tools/updater/preferences.go") -or
    !(Test-Path -LiteralPath "$work/Update App/app/preview.blood") -or
    !(Test-Path -LiteralPath "$work/Update App/pkg/dracula_updates/updates.c")) { throw 'Missing installed updater sources.' }
& $launcher check --project "$work/Update App"
if ($LASTEXITCODE) { throw 'Installed update template check failed.' }
& $launcher new "$work/Hosted Counter" --template embed --offline
if ($LASTEXITCODE) { throw 'Installed embed template failed.' }
& $launcher embed --release --project "$work/Hosted Counter"
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Hosted Counter/dist/embed/$platform/dracula.h")) {
    throw 'Failed to build the SDK from the installed embed template.'
}
& $launcher new "$work/Extension App" --template extensions --offline
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Extension App/demo/words.dext") -or
    !(Test-Path -LiteralPath "$work/Extension App/pkg/dracula_web/extensions.c")) { throw 'Missing installed extension sources.' }
& $launcher check --project "$work/Extension App"
if ($LASTEXITCODE) { throw 'Installed extension template check failed.' }
& $launcher new "$work/Visual Replies" --template hybrid --offline
if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/Visual Replies/app/main_tests.blood")) {
    throw 'Installed hybrid template failed.'
}
& $launcher check --project "$work/Visual Replies"
if ($LASTEXITCODE) { throw 'Installed hybrid template check failed.' }
& $launcher new "$work/Bridge App" --template bridge --offline
if ($LASTEXITCODE) { throw 'Installed bridge template failed.' }
& $launcher bindings --project "$work/Bridge App" --check
if ($LASTEXITCODE) { throw 'Installed binding check failed.' }
& $launcher assets --project "$work/Bridge App" --check
if ($LASTEXITCODE) { throw 'Installed WebUI asset check failed.' }
foreach ($file in 'web_win.c','web_mac.m','web_stub.c','web_linux.c','gtk_shell.h','live.c','app.blood','runtime.blood','contract.blood','streams.blood','live.blood') {
    if (!(Test-Path -LiteralPath "$work/Bridge App/pkg/dracula_web/$file")) { throw "Missing WebView source $file." }
}
foreach ($file in 'main.py','browser.py','native.py','compare.py','report.py','journey.py','journey_web.py','regions.py',
                  'desktop.py','desktop_windows.py','desktop_macos.py','desktop_macos.m',
                  'tray_windows.py','tray_macos.py','tray_macos.m') {
    if (!(Test-Path -LiteralPath "$work/Test App/tools/ui_review/$file")) { throw "Missing UI review file $file." }
}

# Export only the named release assets. Never upload a working dist/ tree.
$archives = @($archive)
foreach ($app in 'starter','gallery') {
    $manifest = Get-Content -Raw -LiteralPath "$root/examples/$app/package.blood"
    $appVersion = [regex]::Match($manifest, 'version:\s*"(\d+\.\d+\.\d+)"').Groups[1].Value
    if (!$appVersion) { throw "No app version for $app." }
    $archives += "$app-$appVersion-$platform.zip"
}
foreach ($file in $archives) {
    $path = Join-Path "$root/dist" $file
    $expected = ((Get-Content -Raw -LiteralPath "$path.sha256") -split '\s+')[0]
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $expected) { throw "Invalid SHA-256 for $file" }
    Copy-Item -LiteralPath $path,"$path.sha256" -Destination $drop
}
Copy-Item -LiteralPath "$root/$installer" -Destination $drop
$hash = (Get-FileHash -LiteralPath "$drop/$installer" -Algorithm SHA256).Hash.ToLowerInvariant()
[IO.File]::WriteAllText("$drop/$installer.sha256", "$hash  $installer`n")
Write-Host "Release artifacts in $drop"
