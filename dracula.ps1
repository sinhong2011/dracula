#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Position=0)][string]$Command,
    [Parameter(Position=1)][string]$Path,
    [switch]$GlobalCli, [switch]$Tray, [switch]$Release, [switch]$Watch,
    [string]$Template, [switch]$Run, [switch]$Offline,
    [switch]$Help, [switch]$Version,
    [switch]$Installer, [switch]$Sign, [switch]$Notarize, [switch]$Updates,
    [ValidateSet('auto','clang')][string]$Linker,
    [Alias('Profile')][switch]$BuildProfile,
    [Alias('Dry-Run')][switch]$DryRun,
    [switch]$All, [switch]$Json, [switch]$Check, [string]$Project,
    [Parameter(ValueFromRemainingArguments)][string[]]$Options = @()
)
$ErrorActionPreference = 'Stop'
# With pwsh -File double-dash flags bind by name. Interactive PowerShell
# passes them positionally, so normalize both calling conventions.
if ($Version -or $Command -in 'version','--version') {
    Write-Output "Dracula $((Get-Content -Raw -LiteralPath "$PSScriptRoot/VERSION").Trim())"
    return
}
if ($Command -eq 'ui-review') {
    # Use the installed review engine, even when a project contains its own tools.
    $review = @()
    if ($Path) { $review += $Path }
    $review += $Options
    if ($Project) { $review += @('--project', $Project) }
    if ($Json) { $review += '--json' }
    if ($Help -or !$review.Count) { $review += '--help' }
    if ($Tray -or $Release -or $Watch -or $Template -or $Run -or $Offline -or $Linker -or $BuildProfile -or $DryRun -or $All -or $Installer -or $Sign -or $Notarize -or $Updates) {
        throw 'Unknown ui-review option. Run dracula ui-review --help.'
    }
    $venv = if ($IsWindows) { "$HOME/.dracula-review/Scripts/python.exe" } else { "$HOME/.dracula-review/bin/python" }
    $names = if ($env:DRACULA_PYTHON) { $env:DRACULA_PYTHON }
             elseif (Test-Path -LiteralPath $venv -PathType Leaf) { $venv }
             elseif ($IsWindows) { 'python','python3' } else { 'python3','python' }
    $python = Get-Command -Name $names -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$python) { throw 'UI review requires Python 3.10+. Set DRACULA_PYTHON to the interpreter path.' }
    $previous = $env:DRACULA_PWSH
    try {
        $env:DRACULA_PWSH = (Get-Process -Id $PID).Path
        $PSNativeCommandUseErrorActionPreference = $false
        & $python.Source -B -X utf8 "$PSScriptRoot/tools/ui_review/main.py" @review
        $status = $LASTEXITCODE
    } finally { $env:DRACULA_PWSH = $previous }
    exit $status
}
if ($Help -or $Command -in 'help','--help' -or $Path -eq '--help' -or '--help' -in $Options) {
    Get-Content -LiteralPath "$PSScriptRoot/CLI-HELP.txt"
    return
}
if ($Command -eq 'extensions') {
    $usage = 'Usage: dracula extensions keygen KEYFILE | pack MANIFEST OUTPUT.dext | verify PACKAGE.dext PUBLICKEY | embed PACKAGE.dext PUBLICKEY DEST.blood'
    $arity = @{ keygen = 1; pack = 2; verify = 2; embed = 3 }
    if (!$Path -or !$arity.ContainsKey($Path) -or $Options.Count -ne $arity[$Path] -or
        $Installer -or $Sign -or $Notarize -or $Updates -or $Project -or $Watch -or $Run -or $Template -or
        $BuildProfile -or $Linker -or $Json -or $All -or $Check -or $DryRun -or $Offline -or $Release -or $Tray) {
        throw $usage
    }
    foreach ($item in $Options) { if (!$item -or $item.StartsWith('-')) { throw $usage } }
    . "$PSScriptRoot/tools/extensions.ps1"
    switch ($Path) {
        'keygen' { New-DraculaExtensionKey $Options[0] }
        'pack' { New-DraculaExtensionPackage $Options[0] $Options[1] }
        'verify' { Test-DraculaExtensionPackage $Options[0] $Options[1] }
        'embed' { New-DraculaEmbeddedExtension $Options[0] $Options[1] $Options[2] }
    }
    return
}
if ($Command -eq 'updates') {
    if ($Path -ne 'keygen' -or $Options.Count -ne 1 -or !$Options[0] -or $Options[0].StartsWith('-') -or
        $Installer -or $Sign -or $Notarize -or $Updates -or $Project -or $Watch -or $Run -or $Template -or
        $BuildProfile -or $Linker -or $Json -or $All -or $Check -or $DryRun -or $Offline -or $Release -or $Tray) {
        throw 'Usage: dracula updates keygen <new-private-key-file>'
    }
    . "$PSScriptRoot/tools/updates.ps1"
    New-DraculaUpdateKey $Options[0]
    return
}
if (!$Command) { $Command = 'doctor' }
if ($Path -like '--*') { $Options = @($Path) + $Options; $Path = $null }
for ($i=0; $i -lt $Options.Count; $i++) {
    switch ($Options[$i]) {
        '--profile' { $BuildProfile = $true }
        '--watch'   { $Watch = $true }
        '--template' {
            $i++
            if ($Template -or !$Options[$i]) { throw 'Expected --template NAME.' }
            $Template = $Options[$i]
        }
        '--run'     { $Run = $true }
        '--offline' { $Offline = $true }
        '--tray'    { $Tray = $true }
        '--linker' {
            $i++
            if ($Linker -or $Options[$i] -notin 'auto','clang') { throw 'Expected --linker auto|clang.' }
            $Linker = $Options[$i]
        }
        '--release' { $Release = $true }
        '--updates' { $Updates = $true }
        '--installer' { $Installer = $true }
        '--sign' { $Sign = $true }
        '--notarize' { $Notarize = $true }
        '--dry-run' { $DryRun = $true }
        '--all'     { $All = $true }
        '--json'    { $Json = $true }
        '--check'   { $Check = $true }
        '--project' {
            $i++
            if ($Project -or !$Options[$i] -or $Options[$i].StartsWith('--')) { throw 'Expected --project <workspace>.' }
            $Project = $Options[$i]
        }
        default { throw "Unknown argument: $($Options[$i])" }
    }
}
if ($Command -eq 'frontend') {
    if (($Path -and $Path -ne 'setup') -or ($Offline -and !$Path) -or $Tray -or $Release -or $Watch -or $Template -or
        $Run -or $Installer -or $Sign -or $Notarize -or $Updates -or $Project -or $Linker -or $BuildProfile -or
        $Json -or $All -or $DryRun -or $Check) {
        throw 'Usage: dracula frontend [setup [--offline]]'
    }
    if ($Path) { & "$PSScriptRoot/tools/frontend.ps1" -Install -Offline:$Offline }
    else { & "$PSScriptRoot/tools/frontend.ps1" }
    return
}
if ($Command -notin 'new','sync','adopt','doctor','check','fetch','lint','test','build','cache','preview','run','dev','gallery','package','add','update','bindings','assets','embed') {
    throw "Unknown command '$Command'. Run dracula help."
}
if (($Installer -or $Sign -or $Notarize -or $Updates) -and $Command -ne 'package') {
    throw 'Use --installer, --updates, --sign and --notarize with package.'
}
if ($Notarize -and (!$IsMacOS -or !$Sign)) { throw 'Use --notarize with package --sign on macOS.' }
if ($BuildProfile -and $Command -notin 'build','dev','package') { throw 'Use --profile with build, dev or package.' }
if ($Watch -and $Command -ne 'build') { throw 'Use --watch with build.' }
if ($Linker -and $Command -notin 'build','dev','package') { throw 'Use --linker with build, dev or package.' }
if ($Json -and $Command -ne 'cache' -and !($BuildProfile -and $Command -eq 'build')) { throw 'Use --json with cache or build --profile.' }
if (($All -or $DryRun) -and ($Command -ne 'cache' -or $Path -ne 'clean')) { throw 'Use --all and --dry-run only with cache clean.' }
if ($Project -and $Command -notin 'add','build','dev','package','cache','update','run','fetch','check','lint','test','bindings','assets','embed') { throw 'This command does not accept --project.' }
if ($Check -and $Command -notin 'bindings','assets') { throw 'Use --check with bindings or assets.' }
if ($Project -and $Tray) { throw 'Use -Tray only with a framework example.' }
if ($Tray -and $Command -notin 'new','adopt','run','build','dev','package') { throw 'Unexpected -Tray.' }
if (($Template -or $Run) -and $Command -ne 'new') { throw 'Use --template and --run with new.' }
if ($Offline -and $Command -notin 'new','gallery','dev') { throw 'Use --offline with new, gallery or dev.' }
if ($Tray -and $Template) { throw 'Choose -Tray or --template.' }

$kit = $PSScriptRoot
$generated = Test-Path -LiteralPath "$kit/app/package.blood"
$workspaceRoot = $kit
$example = if ($Tray) { 'traydemo' } else { 'starter' }
if ($Command -eq 'gallery') {
    if ($generated) { throw 'Use the installed dracula gallery command or run it from the Dracula checkout.' }
    $example = 'gallery'
} elseif ($Project) {
    $workspaceRoot = (Resolve-Path -LiteralPath $Project).ProviderPath
} elseif ($GlobalCli -and $Command -notin 'doctor','new','adopt','sync','preview') {
    # Resolve the nearest workspace without running any scripts from that project.
    $dir = Get-Item -LiteralPath $PWD
    while ($dir -and !(Test-Path -LiteralPath "$($dir.FullName)/workspace.blood" -PathType Leaf)) { $dir = $dir.Parent }
    if (!$dir) { throw 'No workspace.blood here or above. Use dracula new MyApp or --project DIR.' }
    $workspaceRoot = $dir.FullName
}
if ($Command -eq 'assets') {
    if ($Path -or $Release) { throw 'Usage: dracula assets [--check] [--project DIR]' }
    & "$kit/tools/assets.ps1" -Root $workspaceRoot -Check:$Check
    return
}
if ($Command -eq 'bindings') {
    if ($Path -or $Release) { throw 'Usage: dracula bindings [--check] [--project DIR]' }
    Push-Location -LiteralPath $workspaceRoot
    try { & "$kit/tools/bindings.ps1" -Check:$Check }
    finally { Pop-Location }
    return
}
if (!(Test-Path -LiteralPath "$workspaceRoot/workspace.blood" -PathType Leaf)) { throw "Expected workspace.blood in $workspaceRoot" }

if ($Command -in 'new','adopt','sync','update','add') {
    if ($generated) { throw 'Use the installed dracula command or the original framework checkout to manage packages.' }
    if ($Command -eq 'add') {
        if ($Path -notin 'tray','i18n','web','watch','sqlite','updates') { throw 'Usage: dracula add tray|i18n|web|watch|sqlite|updates [--project DIR]' }
        & "$kit/tools/add.ps1" -Target $workspaceRoot -Feature $Path
        return
    }
    if ($Command -eq 'update') {
        if ($Path) { throw 'Use dracula update [--project DIR].' }
        $target = $workspaceRoot
    } else {
        if (!$Path) { throw "Usage: dracula $Command ../MyApp" }
        $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    }
    if ($Command -eq 'adopt') {
        if (!(Test-Path -LiteralPath "$target/package.blood" -PathType Leaf) -or
            !(Test-Path -LiteralPath "$target/workspace.blood" -PathType Leaf)) {
            throw 'Expected a workspace with package.blood at its root. See docs/adoption.md.'
        }
        & "$kit/tools/packages.ps1" -Target $target -Initialize -Tray:$Tray
        Write-Host 'Installed Dracula sources. Your manifests and package.lock are unchanged.'
        return
    }
    if ($Command -in 'sync','update') {
        & "$kit/tools/packages.ps1" -Target $target
        return
    }
    $choices = @{starter='starter'; minimal='minimal'; sidebar='sidebar'; dashboard='dashboard'; 'multi-window'='multi_window'; tray='traydemo'; hybrid='hybrid'; bridge='bridge'; typescript='bridge'; services='services'; sqlite='sqlite'; updates='updates'; extensions='extensions'; embed='embed'}
    if ($Template) {
        if (!$choices.ContainsKey($Template)) { throw "Choose --template starter, minimal, sidebar, dashboard, multi-window, tray, hybrid, bridge, typescript, services, sqlite, updates, extensions or embed." }
        $example = $choices[$Template]
        $Tray = $example -in 'traydemo','services'
    }
    $templateDir = "$kit/examples/$example"
    if (!(Test-Path -LiteralPath "$templateDir/main.blood")) { throw "Missing template $example. Reinstall Dracula." }
    $name = Split-Path $target -Leaf
    if ($name -notmatch '^[\p{L}\p{N}_][\p{L}\p{N} _-]{0,63}$' -or $name.EndsWith(' ') -or $name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') {
        throw 'Use a project name of up to 64 letters, digits, spaces, underscores or hyphens.'
    }
    if (Test-Path -LiteralPath $target) { throw "Destination already exists: $target" }
    if ($Template -eq 'typescript') {
        # Check the toolchain before writing a project, including offline runs.
        & "$kit/tools/frontend.ps1" -Install -Offline:$Offline
    }
    $null = New-Item -ItemType Directory -Path $target
    $null = New-Item -ItemType Directory -Path "$target/app","$target/pkg","$target/tools"
    $withWeb = $example -in 'hybrid','bridge','services','sqlite','extensions'
    & "$kit/tools/packages.ps1" -Target $target -Initialize -Tray:$Tray -Web:$withWeb -Watch:($example -eq 'services') -SQLite:($example -eq 'sqlite') -Updates:($example -eq 'updates')
    foreach ($file in 'VERSION','CLI-HELP.txt','package.lock','.gitignore','dracula.ps1','tools/blood.ps1','tools/cache.ps1','tools/watch.ps1','tools/package.ps1','tools/signing.ps1','tools/installer-win.ps1','tools/installer-mac.ps1','tools/installer-linux.ps1','tools/linux.ps1','tools/linux-install.sh','tools/wgpu-LICENSE.txt','tools/doctor.ps1','tools/bindings.ps1','tools/webview2.ps1','tools/bindings-native.ps1','tools/bindings-contract.ps1','tools/bindings-client.ts','tools/assets.ps1','tools/web-pack.ps1','tools/frontend.ps1','tools/web-bundle.cjs','tools/web-runtime.js','tools/extensions.ps1','tools/embed.ps1') {
        Copy-Item -LiteralPath "$kit/$file" -Destination "$target/$file"
    }
    & "$kit/tools/embed-copy.ps1" -Target $target
    . "$kit/tools/updates.ps1"
    Copy-DraculaUpdaterTools "$target/tools"
    & "$kit/tools/ui_review/copy.ps1" -Destination "$target/tools"
    if ($withWeb -or $example -eq 'updates') {
        Copy-Item -LiteralPath "$kit/blood-lint.json" -Destination "$target/blood-lint.json"
    }
    if ($example -eq 'extensions') {
        $null = New-Item -ItemType Directory -Path "$target/demo"
        foreach ($file in 'words.json','words.js','words.dext','host.d.ts') {
            Copy-Item -LiteralPath "$templateDir/demo/$file" -Destination "$target/demo/$file"
        }
    }
    if ($example -eq 'bridge') {
        Copy-Item -LiteralPath "$templateDir/dracula.bridge.json" -Destination "$target/dracula.bridge.json"
        & "$kit/tools/bridge-copy.ps1" -Target $target -TypeScript:($Template -eq 'typescript')
    }
    $workspace = (Get-Content -Raw -LiteralPath "$kit/workspace.blood").Replace('"examples/*"', '"app"')
    Set-Content -LiteralPath "$target/workspace.blood" -Value $workspace -NoNewline
    foreach ($file in Get-ChildItem -LiteralPath $templateDir -Filter '*.blood' -File) {
        if ($file.Name -in 'dracula_bindings.blood','dracula_assets.blood') { continue }
        $source = Get-Content -LiteralPath $file.FullName -Raw
        $source = $source.Replace("namespace $example", 'namespace app')
        if ($file.Name -in 'preview.blood','smoke.blood','dev.blood') {
            # Rename sqlite.run but keep dracula.sqlite.Host and plugin.sqlite.* intact.
            $source = $source -creplace "(?<![\w.])$example\.", 'app.'
        }
        if ($example -eq 'sqlite' -and $file.Name -eq 'main.blood') {
            # Keep the data directory stable across moves and title changes. Different
            # names can yield the same ASCII slug, or no slug at all.
            $slug = ($name.ToLowerInvariant() -creplace '[^a-z0-9]+','-').Trim('-')
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $hash = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($name)) }
            finally { $sha.Dispose() }
            $id = [BitConverter]::ToString($hash, 0, 8).Replace('-','').ToLowerInvariant()
            if ($slug) { $id = "$slug-$id" }
            $source = $source.Replace('const DATA_DIR: str = "DraculaNotes"', "const DATA_DIR: str = ""DraculaNotes-$id""")
        }
        if ($file.Name -eq 'package.blood') {
            $source = $source.Replace("name: ""$example""", 'name: "app"').Replace("""$example.main""", '"app.main"')
            $source = $source.Replace('    caps: []', "    windows: Windows { product: ""$name"", description: ""$name"" }`n    caps: []")
        }
        $source = $source -replace 'const TITLE: str = "[^"]+"', "const TITLE: str = ""$name"""
        Set-Content -LiteralPath "$target/app/$($file.Name)" -Value $source -NoNewline
    }
    if ($example -eq 'bridge') {
        & "$kit/tools/bindings.ps1" -Schema "$target/dracula.bridge.json" -OutFile "$target/web/dracula.ts"
        & "$kit/tools/assets.ps1" -Root $target
    }
    Write-Host "Created $target"
    $invocation = if ($GlobalCli) { 'dracula' } else { './dracula.ps1' }
    Write-Host "  Set-Location -LiteralPath '$($target.Replace("'","''"))'"
    if ($Offline) { Write-Host "  $invocation fetch  # when online" }
    Write-Host "  $invocation test"
    Write-Host "  $invocation dev"
    if ($example -eq 'embed') { Write-Host "  $invocation embed --release" }
    if (!$Offline) {
        try { & "$kit/dracula.ps1" fetch -Project $target }
        catch { throw "Project created. Run dracula doctor, then retry fetch in $target. $($_.Exception.Message)" }
    }
    if ($Run) { & "$kit/dracula.ps1" run -Project $target }
    return
}

if ($Command -eq 'cache') {
    if ($Path -notin 'stats','clean' -or $Tray -or $Release) {
        throw 'Usage: dracula cache stats|clean [--project DIR] [--json] [clean only: --dry-run --all]'
    }
} elseif ($Path) { throw 'Use --project <workspace> for a separate build workspace.' }
if ($Tray -and ($generated -or $workspaceRoot -ne $kit)) { throw 'Use -Tray in the framework workspace.' }
if ($Command -eq 'preview' -and ($Tray -or $generated)) { throw 'Preview is for the starter example.' }
$entry = $example
if ($Command -eq 'cache') { $entry = $Path }
elseif ($Command -eq 'embed') { $entry = 'app' }
elseif (Test-Path -LiteralPath "$workspaceRoot/app/package.blood" -PathType Leaf) { $entry = 'app' }
elseif ($workspaceRoot -ne $kit) {
    if (Test-Path -LiteralPath "$workspaceRoot/package.blood" -PathType Leaf) {
        $manifest = Get-Content -LiteralPath "$workspaceRoot/package.blood" -Raw
        if ($manifest -notmatch '(?m)^\s*entry:\s*"([a-zA-Z_][\w.]*)\.main"') {
            throw 'Expected a package.blood entry of the form "name.main".'
        }
        $entry = $Matches[1]
    } elseif (!(Test-Path -LiteralPath "$workspaceRoot/examples/starter/main.blood")) { throw 'Expected package.blood or app/package.blood in the project.' }
}
if ($Command -eq 'dev') { $Watch = $true }
if ($Command -eq 'package') { $Release = $true }
if ($Command -in 'dev','gallery' -and !$Offline) {
    & "$kit/dracula.ps1" fetch -Project $workspaceRoot
}
# Launch-VsDevShell changes many process settings. Keep that initialization in
# a child shell. With a ready toolchain we can restore the temporary settings here.
$worker = "$PSScriptRoot/tools/blood.ps1"
$viaClang = $Linker -eq 'clang'
$needsVS = $IsWindows -and ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or !$env:LIB)
if ($Command -eq 'build' -and !$needsVS) {
    $previousPath = $env:PATH
    $previousInclude = $env:INCLUDE
    $previousSdk = $env:DRACULA_WEBVIEW2_SDK
    $previousLoader = $env:DRACULA_WEBVIEW2_LOADER
    $previousToolchain = $env:BLOOD_TOOLCHAIN
    $previousDirect = if ($IsWindows) { $env:BLOOD_WIN_DIRECT_LLD } else { $env:BLOOD_DIRECT_LD }
    $PSNativeCommandUseErrorActionPreference = $false
    Push-Location -LiteralPath $workspaceRoot
    try {
        & $worker $Command $entry -Workspace $workspaceRoot -Release:$Release -BuildProfile:$BuildProfile -Json:$Json -Watch:$Watch -ViaClang:$viaClang
    } finally {
        Pop-Location
        $env:PATH = $previousPath
        $env:INCLUDE = $previousInclude
        $env:DRACULA_WEBVIEW2_SDK = $previousSdk
        $env:DRACULA_WEBVIEW2_LOADER = $previousLoader
        $env:BLOOD_TOOLCHAIN = $previousToolchain
        if ($viaClang) {
            if ($IsWindows) { $env:BLOOD_WIN_DIRECT_LLD = $previousDirect }
            else { $env:BLOOD_DIRECT_LD = $previousDirect }
        }
    }
} else {
    $shell = if ($IsWindows) { "$PSHOME/pwsh.exe" } else { "$PSHOME/pwsh" }
    & $shell -NoLogo -NoProfile -File $worker $Command $entry `
        -Workspace $workspaceRoot -Release:$Release -BuildProfile:$BuildProfile -Json:$Json -DryRun:$DryRun -All:$All -Watch:$Watch -ViaClang:$viaClang -Offline:$Offline `
        -Installer:$Installer -Sign:$Sign -Notarize:$Notarize -Updates:$Updates
}
if ($LASTEXITCODE) { throw "Dracula $Command failed (exit $LASTEXITCODE)." }
