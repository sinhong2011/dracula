#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateSet('new','adopt','sync','doctor','fetch','check','lint','test','build','run','preview','cache')]
    [string]$Command = 'doctor',
    [Parameter(Position=1)][string]$Path,
    [switch]$Tray,
    [switch]$Release,
    [switch]$Watch,
    [ValidateSet('auto','clang')][string]$Linker,
    [Alias('Profile')][switch]$BuildProfile,
    [Alias('Dry-Run')][switch]$DryRun,
    [switch]$All,
    [switch]$Json,
    [string]$Project,
    [Parameter(ValueFromRemainingArguments)][string[]]$Options = @()
)
$ErrorActionPreference = 'Stop'
# pwsh -File binds double-dash options as named parameters. Interactive
# PowerShell passes them as positional strings instead.
if ($Path -like '--*') { $Options = @($Path) + $Options; $Path = $null }
for ($i=0; $i -lt $Options.Count; $i++) {
    switch ($Options[$i]) {
        '--profile' { $BuildProfile = $true }
        '--watch'   { $Watch = $true }
        '--linker' {
            $i++
            if ($Linker -or $Options[$i] -notin 'auto','clang') { throw 'Expected --linker auto|clang.' }
            $Linker = $Options[$i]
        }
        '--release' { $Release = $true }
        '--dry-run' { $DryRun = $true }
        '--all'     { $All = $true }
        '--json'    { $Json = $true }
        '--project' {
            $i++
            if ($Project -or !$Options[$i] -or $Options[$i].StartsWith('-')) { throw 'Expected --project <workspace>.' }
            $Project = $Options[$i]
        }
        default { throw "Unknown argument: $($Options[$i])" }
    }
}
if ($BuildProfile -and $Command -ne 'build') { throw 'Use --profile with build.' }
if ($Watch -and $Command -ne 'build') { throw 'Use --watch with build.' }
if ($Linker -and $Command -ne 'build') { throw 'Use --linker with build.' }
if ($Json -and $Command -ne 'cache' -and !$BuildProfile) { throw 'Use --json with cache or build --profile.' }
if (($All -or $DryRun) -and ($Command -ne 'cache' -or $Path -ne 'clean')) { throw 'Use --all and --dry-run only with cache clean.' }
if ($Project -and $Command -notin 'build','cache') { throw 'Use --project with build or cache.' }
if ($Project -and $Tray) { throw 'Use -Tray only with a framework example.' }
$workspaceRoot = $PSScriptRoot
if ($Project) {
    $workspaceRoot = (Resolve-Path -LiteralPath $Project).ProviderPath
    if (!(Test-Path -LiteralPath "$workspaceRoot/workspace.blood" -PathType Leaf)) {
        throw "Expected workspace.blood in $workspaceRoot"
    }
}
$example = if ($Tray) { 'traydemo' } else { 'starter' }
$generated = Test-Path -LiteralPath "$PSScriptRoot/app/package.blood"

if ($Command -in 'new','adopt','sync') {
    if ($generated) { throw 'Use new, adopt or sync from the original Dracula workspace.' }
    if (!$Path) { throw "Usage: ./dracula.ps1 $Command ../MyApp" }
    $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    if ($Command -eq 'adopt') {
        if (!(Test-Path -LiteralPath "$target/package.blood" -PathType Leaf) -or
            !(Test-Path -LiteralPath "$target/workspace.blood" -PathType Leaf)) {
            throw 'Expected a workspace with package.blood at its root. See docs/adoption.md.'
        }
        & "$PSScriptRoot/tools/packages.ps1" -Target $target -Initialize -Tray:$Tray
        Write-Host 'Installed Dracula sources. Your manifests and package.lock are unchanged.'
        return
    }
    if ($Command -eq 'sync') {
        if ($Tray) { throw 'Sync detects the installed packages automatically.' }
        & "$PSScriptRoot/tools/packages.ps1" -Target $target
        return
    }
    $name = Split-Path $target -Leaf
    if ($name -notmatch '^[\p{L}\p{N}_][\p{L}\p{N} _-]{0,63}$') {
        throw 'Use a project name of up to 64 letters, digits, spaces, underscores or hyphens.'
    }
    if (Test-Path -LiteralPath $target) { throw "Destination already exists: $target" }
    # Create a new directory exclusively. Never merge files into an existing app.
    $null = New-Item -ItemType Directory -Path $target
    $null = New-Item -ItemType Directory -Path "$target/app","$target/pkg","$target/tools"
    & "$PSScriptRoot/tools/packages.ps1" -Target $target -Initialize -Tray:$Tray
    foreach ($file in 'package.lock','.gitignore','dracula.ps1','tools/blood.ps1','tools/cache.ps1','tools/watch.ps1') {
        Copy-Item -LiteralPath "$PSScriptRoot/$file" -Destination "$target/$file"
    }
    $workspace = (Get-Content -Raw -LiteralPath "$PSScriptRoot/workspace.blood").Replace('"examples/*"', '"app"')
    Set-Content -LiteralPath "$target/workspace.blood" -Value $workspace -NoNewline
    $template = "$PSScriptRoot/examples/$example"
    foreach ($file in Get-ChildItem -LiteralPath $template -Filter '*.blood' -File) {
        if ($file.Name -eq 'preview.blood') { continue }
        $source = Get-Content -LiteralPath $file.FullName -Raw
        $source = $source.Replace("namespace $example", 'namespace app')
        if ($file.Name -eq 'package.blood') {
            $source = $source.Replace("name: ""$example""", 'name: "app"').Replace("""$example.main""", '"app.main"')
            $source = $source.Replace('    caps: []', "    windows: Windows { product: ""$name"", description: ""$name"" }`n    caps: []")
        }
        $source = $source -replace 'const TITLE: str = "[^"]+"', "const TITLE: str = ""$name"""
        Set-Content -LiteralPath "$target/app/$($file.Name)" -Value $source -NoNewline
    }
    Write-Host "Created $target"
    Write-Host "  Set-Location -LiteralPath '$target'"
    Write-Host '  ./dracula.ps1 fetch'
    Write-Host '  ./dracula.ps1 test'
    Write-Host '  ./dracula.ps1 run'
    return
}

if ($Command -eq 'cache') {
    if ($Path -notin 'stats','clean' -or $Tray -or $Release) {
        throw 'Usage: ./dracula.ps1 cache stats|clean [--project DIR] [--json] [clean only: --dry-run --all]'
    }
} elseif ($Path) { throw 'Use --project <workspace> for a separate build workspace.' }
if ($Tray -and $generated) { throw 'Use -Tray in the framework workspace.' }
if ($Command -eq 'preview' -and ($Tray -or $generated)) { throw 'Preview is for the starter example.' }
$entry = if ($generated) { 'app' } else { $example }
if ($Command -eq 'cache') { $entry = $Path }
elseif ($Project) {
    if (Test-Path -LiteralPath "$workspaceRoot/app/package.blood" -PathType Leaf) { $entry = 'app' }
    elseif (Test-Path -LiteralPath "$workspaceRoot/package.blood" -PathType Leaf) {
        $manifest = Get-Content -LiteralPath "$workspaceRoot/package.blood" -Raw
        if ($manifest -notmatch '(?m)^\s*entry:\s*"([a-zA-Z_][\w.]*)\.main"') {
            throw 'Expected a package.blood entry of the form "name.main".'
        }
        $entry = $Matches[1]
    } else { throw 'Expected package.blood or app/package.blood for --project.' }
}
# Launch-VsDevShell changes many process settings. Keep that initialization in
# a child shell. With a ready toolchain we can restore the temporary settings here.
$worker = "$PSScriptRoot/tools/blood.ps1"
$viaClang = $Linker -eq 'clang'
$needsVS = $IsWindows -and ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or !$env:LIB)
if ($Command -eq 'build' -and !$needsVS) {
    $previousPath = $env:PATH
    $previousToolchain = $env:BLOOD_TOOLCHAIN
    $previousDirect = if ($IsWindows) { $env:BLOOD_WIN_DIRECT_LLD } else { $env:BLOOD_DIRECT_LD }
    $PSNativeCommandUseErrorActionPreference = $false
    Push-Location -LiteralPath $workspaceRoot
    try {
        & $worker $Command $entry -Workspace $workspaceRoot -Release:$Release -BuildProfile:$BuildProfile -Json:$Json -Watch:$Watch -ViaClang:$viaClang
    } finally {
        Pop-Location
        $env:PATH = $previousPath
        $env:BLOOD_TOOLCHAIN = $previousToolchain
        if ($viaClang) {
            if ($IsWindows) { $env:BLOOD_WIN_DIRECT_LLD = $previousDirect }
            else { $env:BLOOD_DIRECT_LD = $previousDirect }
        }
    }
} else {
    $shell = if ($IsWindows) { "$PSHOME/pwsh.exe" } else { "$PSHOME/pwsh" }
    & $shell -NoLogo -NoProfile -File $worker $Command $entry `
        -Workspace $workspaceRoot -Release:$Release -BuildProfile:$BuildProfile -Json:$Json -DryRun:$DryRun -All:$All -Watch:$Watch -ViaClang:$viaClang
}
if ($LASTEXITCODE) { throw "Dracula $Command failed (exit $LASTEXITCODE)." }
