#Requires -Version 7.0
param([Parameter(Mandatory)][string]$Target,[ValidateSet('tray','i18n')][string]$Feature)
$ErrorActionPreference = 'Stop'
$manifest = "$Target/app/package.blood"
if (!(Test-Path -LiteralPath "$Target/dracula.lock") -or !(Test-Path -LiteralPath $manifest -PathType Leaf)) {
    throw 'Use add in a dracula new project. For custom layouts follow docs/adoption.en.md.'
}
foreach ($path in "$Target/app", $manifest, "$Target/dracula.lock") {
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
$content = [IO.File]::ReadAllText($manifest)
if ($content -notmatch 'name:\s*"app"' -or $content -notmatch 'name:\s*"dracula"') {
    throw 'Expected a generated app manifest with a dracula dependency.'
}
$workspace = [IO.File]::ReadAllText("$Target/workspace.blood")
if ($workspace -notmatch '"pkg/(\*|dracula_tray)"') { throw 'Include "pkg/dracula_tray" in your workspace members first.' }
$has = $content -match 'name:\s*"dracula\.tray"'
if (!$has) {
    $pattern = [regex]'(?m)^([ \t]*)deps:\s*\['
    if ($pattern.Matches($content).Count -ne 1) { throw 'Could not locate a unique deps list. Add dracula.tray manually.' }
    $newline = if ($content.Contains("`r`n")) { "`r`n" } else { "`n" }
    $content = $pattern.Replace($content,('$0' + $newline + '$1    Dep { name: "dracula.tray", allow_ffi: true }'),1)
}
$snapshot = Get-Content -LiteralPath "$Target/dracula.lock" -Raw | ConvertFrom-Json
if (!$snapshot.tray -and (Test-Path -LiteralPath "$Target/pkg/dracula_tray")) { throw 'Existing unmanaged tray package. Review before adding.' }
if (!$snapshot.tray) { & "$PSScriptRoot/packages.ps1" -Target $Target -EnableTray }
if (!$has) { [IO.File]::WriteAllText($manifest, $content) }
Write-Host 'Installed dracula.tray. Your window lifecycle is unchanged. See the tray template for open, poll and close.'
