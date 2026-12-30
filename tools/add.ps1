#Requires -Version 7.0
param([Parameter(Mandatory)][string]$Target,[Parameter(Mandatory)][ValidateSet('tray','web','watch','sqlite','updates','i18n')][string]$Feature)
$ErrorActionPreference = 'Stop'
$Target = (Resolve-Path -LiteralPath $Target).ProviderPath
$generated = Test-Path -LiteralPath "$Target/app/package.blood" -PathType Leaf
$app = if ($generated) { "$Target/app" } else { $Target }
$manifest = "$app/package.blood"
$members = "$Target/workspace.blood"
if (!(Test-Path -LiteralPath "$Target/dracula.lock" -PathType Leaf) -or
    !(Test-Path -LiteralPath $manifest -PathType Leaf) -or !(Test-Path -LiteralPath $members -PathType Leaf) -or
    (!$generated -and $Feature -eq 'i18n')) {
    throw 'Use add in a dracula new project. For custom layouts follow docs/adoption.en.md.'
}
foreach ($path in $app, $manifest, $members, "$Target/dracula.lock") {
    if ((Get-Item -LiteralPath $path).LinkType) { throw "Cannot edit a link at $path" }
}
if ($Feature -eq 'i18n') {
    $file = "$Target/app/translations.blood"
    if (Test-Path -LiteralPath $file) { Write-Host 'Keeping existing app/translations.blood.'; return }
    $content = @'
namespace app

// Extend this file with your own messages. Keep user input separate from translations.
fn localized_greeting(lang: dracula.Locale, name: str) -> str {
    let pattern = dracula.tr(lang, "Hello, {0}", "你好，{0}", "你好，{0}")
    dracula.format_text(pattern, [name.clone()])
}

test "greeting preserves the name" {
    assert localized_greeting(.En, "Ada") == "Hello, Ada"
    assert localized_greeting(dracula.locale("zh-TW"), "Ada") == "你好，Ada"
    assert localized_greeting(.ZhHans, "Ada") == "你好，Ada"
}
'@
    $null = New-Item -ItemType File -Path $file -Value ($content + [Environment]::NewLine)
    Write-Host 'Added app/translations.blood. Call localized_greeting(.En, "Ada") from your view.'
    return
}
# Ignore commented-out dependencies and members. Spaces preserve the offsets
# into the original text, including when a quoted string contains a URL.
function Get-ManifestCode([string]$Text) {
    [regex]::Replace($Text, '"(?:\\.|[^"\\])*"|//[^\r\n]*', {
        param($Token)
        if ($Token.Value.StartsWith('//')) { ' ' * $Token.Length } else { $Token.Value }
    })
}
$featureName = $Feature.ToLowerInvariant()
$package = "dracula.$featureName"
$directory = "pkg/dracula_$featureName"
$content = [IO.File]::ReadAllText($manifest)
$code = Get-ManifestCode $content
if (($generated -and $code -notmatch 'name:\s*"app"') -or $code -notmatch 'Dep\s*\{[^{}]*\bname:\s*"dracula"') {
    throw 'Expected an app manifest with a dracula dependency.'
}
$workspace = [IO.File]::ReadAllText($members)
$list = [regex]'\bmembers:\s*\[([^\]]*)\]'
$memberLists = $list.Matches((Get-ManifestCode $workspace))
if ($memberLists.Count -ne 1) { throw "Could not locate a unique members list. Include `"$directory`" manually." }
$paths = $memberLists[0].Groups[1]
$insert = $paths.Value -notmatch ('"(' + [regex]::Escape($directory) + '|pkg/\*)"')
if ($insert) {
    # Adopted workspaces often list pkg/dracula explicitly. Match that form
    # without broadening the workspace to include unrelated packages.
    $base = [regex]::Matches($paths.Value, '"pkg/dracula"')
    if ($base.Count -ne 1) { throw "Include `"$directory`" in your workspace members first." }
    $workspace = $workspace.Insert($paths.Index + $base[0].Index + $base[0].Length, ", `"$directory`"")
}
$deps = [regex]::Matches($code, ('Dep\s*\{[^{}]*\bname:\s*"' + [regex]::Escape($package) + '"[^{}]*\}'))
$has = $deps.Count -ne 0
if ($deps.Count -gt 1 -or ($has -and $deps[0].Value -notmatch '\ballow_ffi:\s*true\b')) {
    throw "Expected one $package dependency with allow_ffi: true. Review $manifest."
}
if (!$has) {
    $lists = [regex]::Matches($code, '([ \t]*)\bdeps:\s*\[')
    if ($lists.Count -ne 1) { throw "Could not locate a unique deps list. Add $package manually." }
    $newline = if ($content.Contains("`r`n")) { "`r`n" } else { "`n" }
    $at = $lists[0].Index + $lists[0].Length
    $indent = $lists[0].Groups[1].Value + '    '
    $dep = "$newline${indent}Dep { name: `"$package`", allow_ffi: true }"
    if (!$content.Substring($at).StartsWith($newline)) { $dep += "$newline$indent" }
    $content = $content.Insert($at, $dep)
}
$snapshot = Get-Content -LiteralPath "$Target/dracula.lock" -Raw | ConvertFrom-Json
if (!$snapshot.$featureName) {
    & "$PSScriptRoot/packages.ps1" -Target $Target -EnableTray:($Feature -eq 'tray') -EnableWeb:($Feature -eq 'web') -EnableWatch:($Feature -eq 'watch') -EnableSQLite:($Feature -eq 'sqlite') -EnableUpdates:($Feature -eq 'updates')
}
if ($insert) { [IO.File]::WriteAllText($members, $workspace) }
if (!$has) { [IO.File]::WriteAllText($manifest, $content) }
if ($Feature -eq 'tray') {
    Write-Host 'Installed dracula.tray. Your window lifecycle is unchanged. See the tray template for open, poll and close.'
} elseif ($Feature -eq 'updates') {
    Write-Host 'Installed dracula.updates. Call ready after the first window frame and package with --updates.'
} elseif ($Feature -eq 'watch') {
    Write-Host 'Installed dracula.watch. Choose a file in native code and poll for changes with dracula.watch.Watch.'
} elseif ($Feature -eq 'sqlite') {
    $lint = Join-Path $Target 'blood-lint.json'
    if (!(Get-Item -LiteralPath $lint -Force -ErrorAction SilentlyContinue)) {
        [IO.File]::Copy("$PSScriptRoot/../blood-lint.json", $lint)
    } else {
        Write-Host 'Keeping blood-lint.json. Include dracula.sqlite.Database in its affine list to check connection lifetimes.'
    }
    Write-Host 'Installed dracula.sqlite. Provide dracula.sqlite.Host for native queries. See the sqlite template for WebUI integration.'
} else {
    Write-Host 'Installed dracula.web. Use AppPage.trusted only for bundled application code. Use Html.parse for generated replies.'
}
