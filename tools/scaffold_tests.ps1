#Requires -Version 7.0
# Exercise the public CLI templates in disposable output directories.
# Run dracula frontend setup before opting in to the TypeScript template.
param([switch]$Build, [switch]$TypeScript)
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
if ($Build) { & $cli fetch }
$licenseHash = (Get-FileHash -LiteralPath "$PSScriptRoot/../LICENSE").Hash
$work = Join-Path $PSScriptRoot "../dist/scaffold-$([guid]::NewGuid().ToString('N'))"
foreach ($tray in $false,$true) {
    $name = if ($tray) { 'TrayTest' } else { 'My Notes' }
    $dest = Join-Path $work $name
    & $cli new $dest -Tray:$tray -Offline
    $entry = [IO.File]::ReadAllText("$dest/app/main.blood")
    if (!$entry.Contains('dracula.SystemFontHost') -or !$entry.Contains('fonts: dracula.system_fonts()')) {
        throw "Missing system font registration in $name."
    }
    if (!(Test-Path -LiteralPath "$dest/tools/ui_review/main.py")) { throw 'Missing UI review engine.' }
    if (!$tray) {
        $preview = Get-Content -Raw -LiteralPath "$dest/app/preview.blood"
        if (!$preview.Contains('namespace app.preview') -or !$preview.Contains('screenshot("app.png")')) {
            throw 'Generated preview does not match the default UI review configuration.'
        }
    }
    if ((Test-Path -LiteralPath "$dest/pkg/dracula_tray") -ne $tray) { throw 'Incorrect plugin set.' }
    if (Test-Path -LiteralPath "$dest/LICENSE") { throw 'Unexpected app license.' }
    foreach ($pkg in Get-ChildItem -LiteralPath "$dest/pkg" -Directory) {
        if ((Get-FileHash -LiteralPath "$($pkg.FullName)/LICENSE").Hash -ne $licenseHash) {
            throw "Incorrect license for $($pkg.Name)."
        }
    }
    try {
        & $cli new $dest
        throw 'Existing project was accepted.'
    } catch {
        if ($_.Exception.Message -notlike 'Destination already exists*') { throw }
    }

    Add-Content -LiteralPath "$dest/app/main.blood" -Value '// app-owned changes'
    $app = (Get-FileHash -LiteralPath "$dest/app/main.blood").Hash
    & $cli sync $dest
    if ((Get-FileHash -LiteralPath "$dest/app/main.blood").Hash -ne $app) { throw 'sync changed app code.' }
    if ($Build) {
        & "$dest/dracula.ps1" test
        & "$dest/dracula.ps1" build
    }

    # An edit to a framework file must stop the sync before any file is changed.
    $file = "$dest/pkg/dracula/app.blood"
    Add-Content -LiteralPath $file -Value '// consumer change'
    $modified = (Get-FileHash -LiteralPath $file).Hash
    try {
        & $cli sync $dest
        throw 'Local edit was missed.'
    } catch {
        if ($_.Exception.Message -notlike 'Local changes*') { throw }
    }
    if ((Get-FileHash -LiteralPath $file).Hash -ne $modified) { throw 'sync overwrote an edit.' }
}
# Exercise a root-level Blood package with its own build steps.
$dest = Join-Path $work 'Existing desktop'
$null = New-Item -ItemType Directory -Path $dest
Copy-Item -LiteralPath "$work/My Notes/app/package.blood","$work/My Notes/app/main.blood","$work/My Notes/package.lock" -Destination $dest
Set-Content -LiteralPath "$dest/workspace.blood" -Value 'Workspace { members: [".", "pkg/dracula"], toolchain: "0.0.26" }'
Set-Content -LiteralPath "$dest/LICENSE" -Value 'App-owned license'
$owned = Get-ChildItem -LiteralPath $dest -File | Get-FileHash
& $cli adopt $dest
if ((Get-FileHash -LiteralPath "$dest/pkg/dracula/LICENSE").Hash -ne $licenseHash) {
    throw 'adopt did not install the framework license.'
}
if (!(Test-Path -LiteralPath "$dest/pkg/dracula/pump.blood") -or (Test-Path -LiteralPath "$dest/pkg/dracula_tray")) {
    throw 'adopt installed the wrong packages.'
}
try {
    & $cli adopt $dest
    throw 'adopt overwrote an existing installation.'
} catch {
    if ($_.Exception.Message -notlike 'Existing dracula.lock*') { throw }
}
$file = "$dest/pkg/dracula/kit.blood"
$lf = [IO.File]::ReadAllText($file).Replace("`r`n","`n")
[IO.File]::WriteAllText($file, $lf.Replace("`n","`r`n"))
& $cli sync $dest
foreach ($item in $owned) {
    if ((Get-FileHash -LiteralPath $item.Path).Hash -ne $item.Hash) { throw "Changed app file $($item.Path)" }
}
Write-Host 'Scaffolding, adoption and sync checks passed.'

# Exercise the public template names through the installed CLI's argument path.
$templates = @('minimal','sidebar','dashboard','multi-window','hybrid','bridge','services','sqlite','updates','extensions','embed')
foreach ($invalid in @('install'),@('setup','--run'),@('setup','extra'),@('--offline')) {
    try {
        & $cli -GlobalCli frontend @invalid
        throw "Unexpected frontend arguments accepted: $invalid"
    } catch {
        if ($_.Exception.Message -notmatch '^(Usage: dracula frontend|Unknown argument:)') { throw }
    }
}
if ($TypeScript) {
    & $cli -GlobalCli frontend setup --offline
    & $cli -GlobalCli frontend
    $cache = $env:DRACULA_FRONTEND_CACHE
    try {
        $env:DRACULA_FRONTEND_CACHE = [IO.Path]::GetFullPath("$work/empty-cache")
        & $cli -GlobalCli new "$work/Cold" --template typescript --offline
        throw 'Offline template accepted a cold frontend cache.'
    } catch {
        if ($_.Exception.Message -notlike '*not cached*') { throw }
    } finally { $env:DRACULA_FRONTEND_CACHE = $cache }
    if (Test-Path -LiteralPath "$work/Cold") { throw 'Failed setup left a partial project.' }
    $templates += 'typescript'
}
foreach ($name in $templates) {
    $dest = Join-Path $work $name
    & $cli -GlobalCli new $dest --template $name --offline
    $manifest = Get-Content -LiteralPath "$dest/app/package.blood" -Raw
    $main = Get-Content -LiteralPath "$dest/app/main.blood" -Raw
    if ($manifest -notmatch 'entry: "app.main"' -or $main -notmatch '(?m)^namespace app\s*$' -or
        !$main.Contains("const TITLE: str = ""$name""")) { throw "Incorrect generated entry for $name." }
    if (!$main.Contains('dracula.SystemFontHost') -or !$main.Contains('fonts: dracula.system_fonts()')) {
        throw "Missing system font registration in $name."
    }
    foreach ($file in 'tools/frontend.ps1','tools/web-bundle.cjs') {
        if (!(Test-Path -LiteralPath "$dest/$file" -PathType Leaf)) { throw "Missing $file in $name." }
    }
    if ($name -eq 'embed') {
        & $cli update --project $dest
        foreach ($file in 'tools/embed.ps1','sdk/embed/dracula.h','sdk/embed/dracula_host.c','sdk/embed/dracula_win.c',
                          'sdk/embed/dracula_mac.m','pkg/dracula/embed.blood','app/exports.blood','app/main_tests.blood') {
            if (!(Test-Path -LiteralPath "$dest/$file" -PathType Leaf)) { throw "Missing embed file $file." }
        }
        $exports = [IO.File]::ReadAllText("$dest/app/exports.blood")
        if ($exports -notmatch '(?m)^namespace app\s*$' -or !$exports.Contains('@export("dracula_embed_abi")')) {
            throw 'Incorrect generated view exports.'
        }
    }
    if ($name -eq 'extensions') {
        & $cli update --project $dest
        foreach ($file in 'tools/extensions.ps1','pkg/dracula_web/extension_package.blood','pkg/dracula_web/extensions.c',
                          'pkg/dracula_web/extensions_runtime.blood','pkg/dracula_web/extensions.blood','app/words.blood',
                          'demo/words.dext','demo/words.js','demo/words.json','demo/host.d.ts','blood-lint.json') {
            if (!(Test-Path -LiteralPath "$dest/$file" -PathType Leaf)) { throw "Missing extension file $file." }
        }
        $demoKey = [regex]::Match($main, 'PUBLIC_KEY: str = "(04[a-f0-9]{128})"').Groups[1].Value
        $demo = & "$dest/dracula.ps1" extensions verify "$dest/demo/words.dext" $demoKey
        if ($demo.id -cne 'org.dracula.words' -or $demo.build -ne 1) { throw 'Unexpected bundled extension.' }
        $before = (Get-FileHash -LiteralPath "$dest/app/words.blood").Hash
        $null = & $cli extensions embed "$dest/demo/words.dext" $demoKey "$dest/app/words.blood"
        if ((Get-FileHash -LiteralPath "$dest/app/words.blood").Hash -ne $before) { throw 'Stale embedded demo.' }
    }
    if ($name -eq 'updates') {
        & $cli update --project $dest
        foreach ($file in 'tools/updater/go.mod','tools/updater/main.go','tools/updater/notes.go','tools/updater/preferences.go',
                          'tools/updates.ps1','pkg/dracula_updates/notice.blood','pkg/dracula_updates/schedule.blood',
                          'pkg/dracula_updates/updates.c','app/preview.blood',
                          'pkg/dracula_updates/updates.blood','app/main_tests.blood','blood-lint.json') {
            if (!(Test-Path -LiteralPath "$dest/$file" -PathType Leaf)) { throw "Missing updater file $file." }
        }
        if (Test-Path -LiteralPath "$dest/dracula.updates.json") { throw 'A template must not supply a default public feed.' }
    }
    if ($name -eq 'hybrid') {
        $before = (Get-FileHash -LiteralPath "$dest/app/main.blood").Hash
        & $cli update --project $dest
        $state = Get-Content -LiteralPath "$dest/dracula.lock" -Raw | ConvertFrom-Json -AsHashtable
        if (!$state.web -or $state.tray -or $state.watch -or $state.updates -or
            !$manifest.Contains('name: "dracula.web"') -or
            (Get-FileHash -LiteralPath "$dest/app/main.blood").Hash -ne $before) {
            throw 'Hybrid template update changed the app or its dependencies.'
        }
        foreach ($file in 'blood-lint.json','app/main_tests.blood','pkg/dracula/genui.blood',
                          'pkg/dracula_web/desktop.blood','pkg/dracula_web/web.blood') {
            if (!(Test-Path -LiteralPath "$dest/$file" -PathType Leaf)) { throw "Missing hybrid template file $file." }
        }
        if (!$main.Contains('dracula.web.Preview.new(') -or !$main.Contains('dracula.ReplyStream.new(') -or
            $main -match 'dracula\.web\.(AppPage|AppHost|AppView)\b') {
            throw 'Generated HTML must use the isolated reply preview.'
        }
    }
    if ($name -eq 'services') {
        & $cli update --project $dest
        $state = Get-Content -LiteralPath "$dest/dracula.lock" -Raw | ConvertFrom-Json -AsHashtable
        foreach ($feature in 'tray','web','watch') {
            if (!$state[$feature] -or !$manifest.Contains("name: ""dracula.$feature""")) {
                throw "Service template lost its $feature dependency."
            }
        }
        foreach ($file in 'blood-lint.json','app/page.blood','app/smoke.blood','pkg/dracula/plugins.blood','pkg/dracula_tray/tray.c',
                'pkg/dracula_web/plugins.blood','pkg/dracula_watch/watch.c','pkg/dracula_watch/plugin.blood') {
            if (!(Test-Path -LiteralPath "$dest/$file" -PathType Leaf)) { throw "Missing service template file $file." }
        }
        $smoke = [IO.File]::ReadAllText("$dest/app/smoke.blood")
        if (!$smoke.Contains('namespace app.smoke') -or !$smoke.Contains('app.run(')) {
            throw 'Incorrect generated service smoke entry.'
        }
    }
    if ($name -eq 'sqlite') {
        $before = (Get-FileHash -LiteralPath "$dest/app/main.blood").Hash
        & $cli update --project $dest
        $state = Get-Content -LiteralPath "$dest/dracula.lock" -Raw | ConvertFrom-Json -AsHashtable
        if (!$state.sqlite -or !$state.web -or $state.tray -or $state.watch -or $state.updates -or
            !$manifest.Contains('name: "dracula.sqlite"') -or !$manifest.Contains('name: "dracula.web"') -or
            $main -cnotmatch 'const DATA_DIR: str = "DraculaNotes-sqlite-[a-f0-9]{16}"' -or
            (Get-FileHash -LiteralPath "$dest/app/main.blood").Hash -ne $before) {
            throw 'Incorrect database template, data directory or dependencies.'
        }
        foreach ($file in 'blood-lint.json','app/smoke.blood','pkg/dracula_sqlite/database.c',
                          'pkg/dracula_sqlite/paths.c','pkg/dracula_web/plugins.blood') {
            if (!(Test-Path -LiteralPath "$dest/$file" -PathType Leaf)) { throw "Missing database template file $file." }
        }
        $smoke = [IO.File]::ReadAllText("$dest/app/smoke.blood")
        if (!$smoke.Contains('namespace app.smoke') -or !$smoke.Contains('app.run(') -or
            $smoke.Contains('dracula.app.') -or $smoke.Contains('plugin.app.')) {
            throw 'Incorrect generated database smoke entry.'
        }
    } elseif (Test-Path -LiteralPath "$dest/pkg/dracula_sqlite") {
        throw "Unexpected database dependency for $name."
    }
    if ($name -in 'hybrid','services','sqlite') {
        foreach ($file in 'dracula.bridge.json','dracula.web.json','app/dracula_bindings.blood','app/dracula_assets.blood') {
            if (Test-Path -LiteralPath "$dest/$file") { throw "Unexpected bridge scaffold file $file." }
        }
    }
    if ($name -in 'bridge','typescript') {
        $web = Get-Content -LiteralPath "$dest/dracula.web.json" -Raw | ConvertFrom-Json
        if ($name -eq 'typescript') {
            if ($web.version -ne 2 -or $web.entry -cne 'web/main.ts' -or (Test-Path "$dest/web/counter.js")) {
                throw 'Incorrect TypeScript frontend.'
            }
            foreach ($file in 'main.ts','counter.ts','tsconfig.json','styles.d.ts','plus.svg') {
                if (!(Test-Path -LiteralPath "$dest/web/$file" -PathType Leaf)) { throw "Missing TypeScript file $file." }
            }
            $before = (Get-FileHash -LiteralPath "$dest/web/main.ts").Hash
            & $cli update --project $dest
            if ((Get-FileHash -LiteralPath "$dest/web/main.ts").Hash -ne $before) { throw 'Update changed the frontend.' }
        } elseif ($web.version -ne 1 -or !(Test-Path "$dest/web/counter.js") -or (Test-Path "$dest/web/main.ts")) {
            throw 'Incorrect classic bridge frontend.'
        }
        & $cli bindings --project $dest --check
        & "$dest/dracula.ps1" bindings --check
        & $cli assets --project $dest --check
        & "$dest/dracula.ps1" assets --check
        foreach ($file in 'web_win.c','web_mac.m','web_stub.c','web_linux.c','gtk_shell.h','live.c','app.blood','runtime.blood','contract.blood','streams.blood','live.blood') {
            if (!(Test-Path -LiteralPath "$dest/pkg/dracula_web/$file")) { throw "Missing WebView source $file." }
        }
    }
    if ($name -eq 'minimal') {
        $before = (Get-FileHash -LiteralPath "$dest/app/main.blood").Hash
        & $cli add i18n --project $dest
        & $cli add tray --project $dest
        & $cli add updates --project $dest
        Add-Content -LiteralPath "$dest/app/translations.blood" -Value '// app-owned translation'
        $translations = (Get-FileHash -LiteralPath "$dest/app/translations.blood").Hash
        & $cli add i18n --project $dest
        & $cli add tray --project $dest
        & $cli add updates --project $dest
        & $cli update --project $dest
        $manifest = Get-Content -LiteralPath "$dest/app/package.blood" -Raw
        if ((Get-FileHash -LiteralPath "$dest/app/main.blood").Hash -ne $before -or
            (Get-FileHash -LiteralPath "$dest/app/translations.blood").Hash -ne $translations -or
            [regex]::Matches($manifest,'name: "dracula\.tray"').Count -ne 1 -or
            [regex]::Matches($manifest,'name: "dracula\.updates"').Count -ne 1 -or
            !(Test-Path -LiteralPath "$dest/pkg/dracula_updates/updates.c") -or
            !(Test-Path -LiteralPath "$dest/pkg/dracula_tray/tray_mac.m") -or
            !(Test-Path -LiteralPath "$dest/pkg/dracula_tray/tray.c")) {
            throw 'Feature installation changed app files or duplicated a dependency.'
        }
    }
    if ($Build) {
        & "$dest/dracula.ps1" test
        & "$dest/dracula.ps1" build
    }
}
Write-Host 'Template selection, feature installation and repeat updates passed.'
