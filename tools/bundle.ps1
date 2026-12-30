#Requires -Version 7.0
# Build one host-native distribution with Blood 0.0.26. On Windows start in
# an x64 Visual Studio developer shell with clang and lld-link on PATH.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$version = (Get-Content -Raw -LiteralPath "$root/VERSION").Trim()
if ($version -cnotmatch '^\d+\.\d+\.\d+$') { throw 'VERSION must contain a numeric release version.' }
$arch = [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString()
if ($IsWindows -and $arch -eq 'X64') {
    $name = "dracula-$version-windows-x64.zip"
    $launcher = 'dracula.exe'
} elseif ($IsMacOS -and $arch -eq 'Arm64') {
    $name = "dracula-$version-macos-arm64.tar.gz"
    $launcher = 'dracula'
} elseif ($IsLinux -and $arch -eq 'X64') {
    $name = "dracula-$version-linux-x64.tar.gz"
    $launcher = 'dracula'
} else {
    throw 'Build the toolkit on Windows x64, macOS arm64 or Linux x64.'
}
$compiler = if ($env:BLOOD_EXE) { (Resolve-Path -LiteralPath $env:BLOOD_EXE).ProviderPath }
            else { (Get-Command blood -CommandType Application | Select-Object -First 1).Source }
$banner = & $compiler --version
if ($LASTEXITCODE -or $banner -notlike 'blood 0.0.26 *') { throw "Expected Blood 0.0.26. Found $banner" }
$dist = [IO.Directory]::CreateDirectory("$root/dist").FullName
$stage = Join-Path $dist ".bundle-$([guid]::NewGuid().ToString('N'))"
$kit = Join-Path $stage 'dracula'
$null = New-Item -ItemType Directory -Path "$kit/bin","$kit/tools"
try {
    # Only the files used by the installed CLI. Never archive the checkout.
    foreach ($file in 'VERSION','CLI-HELP.txt','.gitignore','LICENSE','dracula.ps1','workspace.blood','package.lock','blood-lint.json') {
        Copy-Item -LiteralPath "$root/$file" -Destination "$kit/$file"
    }
    foreach ($tool in 'watch','cache','packages','add','doctor','blood','package','signing','installer-win','installer-mac','installer-linux','linux','bindings','webview2','bindings-native','bindings-contract','assets','web-pack','extensions','embed','embed-copy') {
        Copy-Item -LiteralPath "$root/tools/$tool.ps1" -Destination "$kit/tools/$tool.ps1"
    }
    Copy-Item -LiteralPath "$root/tools/bindings-client.ts" -Destination "$kit/tools/bindings-client.ts"
    Copy-Item -LiteralPath "$root/tools/web-runtime.js" -Destination "$kit/tools/web-runtime.js"
    foreach ($file in 'wgpu-LICENSE.txt','linux-install.sh') {
        Copy-Item -LiteralPath "$root/tools/$file" -Destination "$kit/tools/$file"
    }
    & "$root/tools/embed-copy.ps1" -Target $kit
    . "$root/tools/updates.ps1"
    Copy-DraculaUpdaterTools "$kit/tools"
    & "$root/tools/ui_review/copy.ps1" -Destination "$kit/tools"
    foreach ($folder in 'pkg','examples') {
        foreach ($member in Get-ChildItem -LiteralPath "$root/$folder" -Directory) {
            if ($member.LinkType) { throw "Expected a regular directory: $member" }
            $dir = Join-Path "$kit/$folder" $member.Name
            $null = [IO.Directory]::CreateDirectory($dir)
            foreach ($source in Get-ChildItem -LiteralPath $member.FullName -File -Filter '*.blood') {
                if ($source.LinkType) { throw "Expected a regular source file: $source" }
                Copy-Item -LiteralPath $source.FullName -Destination $dir
            }
        }
    }
    Copy-Item -LiteralPath "$root/pkg/dracula/font_linux.c" -Destination "$kit/pkg/dracula/font_linux.c"
    foreach ($file in 'tray.c','tray_mac.m') {
        Copy-Item -LiteralPath "$root/pkg/dracula_tray/$file" -Destination "$kit/pkg/dracula_tray/$file"
    }
    Copy-Item -LiteralPath "$root/pkg/dracula_updates/updates.c" -Destination "$kit/pkg/dracula_updates/updates.c"
    Copy-Item -LiteralPath "$root/pkg/dracula_watch/watch.c" -Destination "$kit/pkg/dracula_watch/watch.c"
    foreach ($file in 'database.c','paths.c') {
        Copy-Item -LiteralPath "$root/pkg/dracula_sqlite/$file" -Destination "$kit/pkg/dracula_sqlite/$file"
    }
    foreach ($file in 'web_win.c','web_mac.m','web_stub.c','web_linux.c','gtk_shell.h','live.c','extensions.c') {
        Copy-Item -LiteralPath "$root/pkg/dracula_web/$file" -Destination "$kit/pkg/dracula_web/$file"
    }
    $null = New-Item -ItemType Directory -Path "$kit/examples/extensions/demo"
    foreach ($file in 'words.json','words.js','words.dext','host.d.ts') {
        Copy-Item -LiteralPath "$root/examples/extensions/demo/$file" -Destination "$kit/examples/extensions/demo/$file"
    }
    Copy-Item -LiteralPath "$root/examples/bridge/dracula.bridge.json" -Destination "$kit/examples/bridge/dracula.bridge.json"
    $null = New-Item -ItemType Directory -Path "$kit/examples/bridge/web"
    foreach ($source in 'dracula.web.json','web/index.html','web/style.css','web/counter.js') {
        Copy-Item -LiteralPath "$root/examples/bridge/$source" -Destination "$kit/examples/bridge/$source"
    }

    Push-Location -LiteralPath "$root/cli"
    try {
        & $compiler build dracula_cli.main --release --frozen -o "$stage/native-$launcher"
        if ($LASTEXITCODE) { throw "Native CLI build failed ($LASTEXITCODE)." }
    } finally { Pop-Location }
    Copy-Item -LiteralPath "$stage/native-$launcher" -Destination "$kit/bin/$launcher"

    $archive = Join-Path $dist $name
    if ($IsWindows) {
        [IO.Compression.ZipFile]::CreateFromDirectory($kit, "$stage/$name", [IO.Compression.CompressionLevel]::Optimal, $true)
    } else {
        & chmod 755 "$kit/bin/$launcher"
        if ($LASTEXITCODE) { throw 'Unable to mark the launcher executable.' }
        if ($IsMacOS) { & tar --no-mac-metadata -czf "$stage/$name" -C $stage dracula }
        else { & tar -czf "$stage/$name" -C $stage dracula }
        if ($LASTEXITCODE) { throw 'Unable to create the toolkit archive.' }
    }
    $hash = (Get-FileHash -LiteralPath "$stage/$name" -Algorithm SHA256).Hash.ToLowerInvariant()
    [IO.File]::Move("$stage/$name", $archive, $true)
    [IO.File]::WriteAllText("$archive.sha256", "$hash  $name`n")
    Write-Host "Created $archive and $name.sha256"
} finally {
    $temp = Get-Item -LiteralPath $stage -Force
    if (!$temp.LinkType -and $temp.Parent.FullName -eq $dist -and $temp.Name -cmatch '^\.bundle-[0-9a-f]{32}$') {
        Remove-Item -LiteralPath $temp.FullName -Force -Recurse
    }
}
