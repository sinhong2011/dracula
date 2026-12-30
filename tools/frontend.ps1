#Requires -Version 7.0
# Pinned browser bundler for dracula.web.json version 2. No package manager,
# package lifecycle hooks or project-local build scripts run during setup.
[CmdletBinding()]
param([switch]$Install, [switch]$Offline, [switch]$PassThru)
$ErrorActionPreference = 'Stop'
$version = '0.28.2'
$platform = if ($IsWindows) { 'win32' } elseif ($IsMacOS) { 'darwin' } elseif ($IsLinux) { 'linux' }
$arch = [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString().ToLowerInvariant()
$target = "$platform-$arch"

# SHA-512 integrity from the official npm registry. The uncompressed files
# are checked independently on every use, including an offline build.
$archives = @{
    api = 'HKVLS8dvII+xoKW9kmqxbRKrnWEXfJJr/FZhhJmiqIB0e053QNYFqOBouTMO/k5sID4MvCiUCvv8b9M4h32wIA=='
    'win32-x64' = '5ebpxr3nWMzrL/rnUI755Jkuee0bHL/Gq0WTF9lvcpv73wAp5eu8MfBUgWK9bhWvZjj7yX8etf/8tI8Ney695g=='
    'win32-arm64' = 'PIhhEkE9uPBleRBrQEJpUn7MBnibZzbGzYWPmY3x+YoVg/95zbjB4CxPPOQ8l5tYYM4mMaCthF8/1DIfBQQyWQ=='
    'darwin-arm64' = 'n4KqkOQrraxHJcgjM1RvwbigfQKIKJVpM7xp+KsxiyUSrRdIXnt73VhrPAx0fV44hgfmIVKjxMN9J1t5jySVkw=='
    'darwin-x64' = 'uq6suIWYP37qzGddBKPw5QEQPi6HiLGsO7UmkpfyaYNQ3D+rN6w6WfwH+nuqcGXWvawGwxOEroO4YGnFh95azw=='
    'linux-x64' = '4xTZr1FUmSoQW4XIWmit3tzQrUTZM+N3P0XV8xROKYF50XfI7xeO90+1bZvNwxIufQ9hDQVRJH5YhgPVF8A/HQ=='
    'linux-arm64' = 'pW4AC0P3it8c7do9MVM4p51FzHzdM/TZrerurgRcHJ2WTa1VQ1CIq18xncfpBJw4ojkiZZrKW2yIBWBP92j6Ug=='
}
$binaries = @{
    'win32-x64' = 'c7bee37877d0aa6a046e52783fa0a2cf1a9ce5579d68bb3083bda99d4bff18ef'
    'win32-arm64' = '530fb3933af14eefe85dfd06502f826e6ef60fdf4e75228ea67c696db312ecb1'
    'darwin-arm64' = '10b6243df618d374bb2d5c9cfbe7052e1405f6aa4e53a6164f11a91b9f2e1384'
    'darwin-x64' = '7fe5c9c905fff0a05d92db98929434ab4d3b6dd92d7a7688922db74380c75df3'
    'linux-x64' = 'e1698a3d5c6c0798fee4fd3b5cc816651f460c63d390a7a26ea4beb0b1884100'
    'linux-arm64' = '90bd269553d258e80b19e3ccab4f98f0831f87442a2f056510ce24fd1b425fc2'
}
if (!$binaries.ContainsKey($target)) { throw "Unsupported frontend build host '$target'." }
$executable = if ($IsWindows) { 'esbuild.exe' } else { 'bin/esbuild' }
$expected = @{
    'lib/main.js' = '61ec0ba144ff93f4bf0e96ad6fab6f430ede0aa13e27ace8063ed63ba416b3cd'
    'package.json' = '9d0bc453f4e791553c4cc2298ba023b409241fd9801e494741666eb0f6051490'
    'LICENSE.md' = 'b40ec5baec7bb34fa5b1c09521fa3cd52d5fad7adafed74932a2010d3612a681'
    $executable = $binaries[$target]
}

function Get-FrontendNode {
    $cmd = Get-Command node -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$cmd) { throw 'Install Node.js 20 or later and put node on PATH to build a module frontend.' }
    # Resolve version-manager shims once, away from the project directory.
    $info = [Diagnostics.ProcessStartInfo]::new($cmd.Source)
    $info.WorkingDirectory = $HOME
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.StandardOutputEncoding = [Text.Encoding]::UTF8
    foreach ($key in 'NODE_OPTIONS','NODE_PATH','NODE_COMPILE_CACHE','NODE_V8_COVERAGE') {
        $null = $info.Environment.Remove($key)
    }
    $info.ArgumentList.Add('-p')
    $info.ArgumentList.Add('JSON.stringify([process.execPath,process.versions.node])')
    $child = [Diagnostics.Process]::Start($info)
    try {
        $output = $child.StandardOutput.ReadToEndAsync()
        if (!$child.WaitForExit(15000)) { $child.Kill($true); throw 'Node.js version probe timed out.' }
        if ($child.ExitCode) { throw 'Could not start Node.js. Check node on PATH.' }
        $path, $release = $output.GetAwaiter().GetResult() | ConvertFrom-Json
        if (![IO.Path]::IsPathFullyQualified($path) -or ![IO.File]::Exists($path) -or
            $release -notmatch '^(\d+)\.' -or [int]$Matches[1] -lt 20) {
            throw "Expected Node.js 20 or later on PATH. Found $release."
        }
        return $path
    } finally { $child.Dispose() }
}

function Get-FrontendCache {
    $base = $env:DRACULA_FRONTEND_CACHE
    if (!$base) {
        if ($IsWindows) { $base = Join-Path $env:LOCALAPPDATA 'Dracula/sdk/frontend' }
        elseif ($IsMacOS) { $base = "$HOME/Library/Caches/Dracula/frontend" }
        elseif ([IO.Path]::IsPathFullyQualified([string]$env:XDG_CACHE_HOME)) { $base = "$env:XDG_CACHE_HOME/dracula/frontend" }
        else { $base = "$HOME/.cache/dracula/frontend" }
    }
    if (![IO.Path]::IsPathFullyQualified($base) -or $base -match '(^|[\\/])\.{1,2}([\\/]|$)' -or
        ($IsWindows -and $base -notmatch '^[a-z]:[\\/]')) {
        throw 'Set DRACULA_FRONTEND_CACHE to an absolute local directory.'
    }
    $base = [IO.Path]::GetFullPath($base)
    # macOS aliases its standard temporary roots to the private volume.
    if ($IsMacOS -and $base -cmatch '^/(tmp|var)(/|$)') { $base = "/private$base" }
    $directory = [IO.DirectoryInfo]::new([IO.Path]::Combine($base, $version))
    for ($part = $directory; $part; $part = $part.Parent) {
        $existing = Get-Item -Force -LiteralPath $part.FullName -ErrorAction SilentlyContinue
        if ($existing -and (!$existing.PSIsContainer -or $existing.LinkType -or
                            ($existing.Attributes -band [IO.FileAttributes]::ReparsePoint))) {
            throw "Expected an unlinked cache directory at $part."
        }
    }
    return $directory.FullName
}

function Assert-FrontendTools([string]$Folder) {
    foreach ($pair in $expected.GetEnumerator()) {
        $path = $Folder
        foreach ($part in @('') + $pair.Key.Split('/')) {
            if ($part) { $path = Join-Path $path $part }
            $file = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
            if (!$file -or $file.LinkType -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw "Missing or linked esbuild cache entry '$path'. Move $Folder aside and run dracula frontend setup."
            }
        }
        if ($file.PSIsContainer -or !$file.Length -or $file.Length -gt 16MB -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $pair.Value) {
            throw "Invalid esbuild file '$path'. Move $Folder aside and run dracula frontend setup."
        }
        # On runtimes that expose Unix modes, reject a copy without any
        # owner, group or other execute bit (octal 0111).
        if (!$IsWindows -and $pair.Key -ceq $executable -and $null -ne $file.UnixFileMode -and
            !([int]$file.UnixFileMode -band 0x49)) {
            throw "Missing execute permission on '$path'."
        }
    }
}

function Expand-FrontendArchive([string]$Package, [string]$Key, [string[]]$Members) {
    $file = Join-Path $stage "$Key.tgz"
    $name = $Package.Split('/')[-1]
    $url = "https://registry.npmjs.org/$Package/-/$name-$version.tgz"
    Invoke-WebRequest -Uri $url -OutFile $file -TimeoutSec 90 -MaximumRedirection 0
    $verified = [BitConverter]::ToString([Convert]::FromBase64String($archives[$Key])).Replace('-', '')
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA512).Hash -ne $verified) {
        throw "Unexpected SHA-512 for $Package $version."
    }
    $info = [Diagnostics.ProcessStartInfo]::new($tar.Source)
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $null = $info.Environment.Remove('TAR_OPTIONS')
    foreach ($arg in @('-xzf', $file, '-C', $stage) + $Members) { $info.ArgumentList.Add($arg) }
    $child = [Diagnostics.Process]::Start($info)
    try {
        $child.WaitForExit()
        if ($child.ExitCode) { throw "Could not extract $Package $version." }
    } finally { $child.Dispose() }
}

$node = Get-FrontendNode
$cache = Get-FrontendCache
$tools = Join-Path $cache $target
if (!(Get-Item -LiteralPath $tools -Force -ErrorAction SilentlyContinue)) {
    if (!$Install -or $Offline) {
        throw "esbuild $version is not cached for $target. Run dracula frontend setup once online."
    }
    $tar = Get-Command tar -CommandType Application | Select-Object -First 1
    $null = [IO.Directory]::CreateDirectory($cache)
    $name = '.install-' + [guid]::NewGuid().ToString('N')
    $stage = (New-Item -ItemType Directory -Path (Join-Path $cache $name)).FullName
    try {
        Expand-FrontendArchive 'esbuild' 'api' @('package/lib/main.js', 'package/LICENSE.md', 'package/package.json')
        Expand-FrontendArchive "@esbuild/$target" $target @("package/$executable")
        Assert-FrontendTools "$stage/package"
        # Publish a complete tree in a single rename. If another process
        # got there first, verify its files before accepting that result.
        try { [IO.Directory]::Move("$stage/package", $tools) }
        catch [IO.IOException] { if (![IO.Directory]::Exists($tools)) { throw } }
    } finally {
        $dir = Get-Item -Force -LiteralPath $stage
        if ($dir.Name -ceq $name -and !$dir.LinkType -and $dir.Parent.FullName -ceq $cache) {
            Remove-Item -LiteralPath $dir.FullName -Force -Recurse
        }
    }
}
Assert-FrontendTools $tools
if ($PassThru) {
    [pscustomobject]@{ Node=$node; Module=(Join-Path $tools 'lib/main.js'); Binary=(Join-Path $tools $executable) }
} else {
    Write-Host "Verified esbuild $version for $target in $tools"
}
