#Requires -Version 7.0
# Exercise the generated, script-disabled preview in a logged-in desktop session.
[CmdletBinding()]
param([int]$TimeoutSeconds = 60)
$ErrorActionPreference = 'Stop'
$base = Get-Item -LiteralPath ([IO.Path]::GetTempPath())
$leaf = 'dracula-hybrid-' + [guid]::NewGuid().ToString('N')
$work = (New-Item -ItemType Directory -Path (Join-Path $base.FullName $leaf)).FullName
$name = 'Visual Replies'
$project = Join-Path $work $name
try {
    & "$PSScriptRoot/../dracula.ps1" new $project --template hybrid --offline
    if ($LASTEXITCODE) { throw 'Could not create the hybrid project.' }
    # Keep the template free of test-only flags. Advance through the same
    # preview slot after the native host acknowledges each document.
    $entry = "$project/app/main.blood"
    $source = [IO.File]::ReadAllText($entry)
    $loop = 'while dracula.web.next('
    $fallback = 'if status == .Unavailable && !app.state.offline {'
    if (!$source.Contains($loop) -or !$source.Contains($fallback) -or
        $source -notmatch '\s0u8\s*\}\s*\}\s*$') { throw 'Unexpected hybrid entry point.' }
    $code = @'
if status == .Unavailable { return 3 }
            if status == .Visible {
                if shown == 2 { return 0 }
                shown += 1
                app.state.compare = !app.state.compare
                runner.invalidate_all()
                runner.wake_now()
            }
'@
    $source = $source.Replace($loop, "let shown = 0u64`n        $loop").Replace($fallback, "$code`n            $fallback")
    $source = $source -replace '\s0u8(\s*\}\s*\}\s*)$', ' 4u8$1'
    [IO.File]::WriteAllText($entry, $source)
    & "$project/dracula.ps1" build
    if ($LASTEXITCODE) { throw 'Hybrid build failed.' }
    $binary = "$project/dist/$name"
    if ($IsWindows) { $binary += '.exe' }
    $info = [Diagnostics.ProcessStartInfo]::new($binary)
    $info.UseShellExecute = $false
    $info.WorkingDirectory = "$project/dist"
    $proc = [Diagnostics.Process]::Start($info)
    try {
        if (!$proc.WaitForExit(1000 * $TimeoutSeconds)) {
            $proc.Kill($true)
            $proc.WaitForExit()
            throw 'Timed out waiting for the HTML previews.'
        }
        if ($proc.ExitCode) { throw "Hybrid preview failed ($($proc.ExitCode))." }
        Write-Host 'The generated hybrid app displayed daily, weekly and daily replies in one preview slot.'
    } finally { $proc.Dispose() }
} finally {
    $item = Get-Item -LiteralPath $work -Force
    if (!$item.LinkType -and $item.Name -ceq $leaf -and $item.Parent.FullName -eq $base.FullName.TrimEnd('/','\')) {
        Remove-Item -LiteralPath $item.FullName -Recurse -Force
    }
}
