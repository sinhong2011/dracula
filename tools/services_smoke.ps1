#Requires -Version 7.0
# Build and exercise an extracted consumer package. Only mutate a disposable
# fixture in a new directory, never the caller's notes or clipboard.
param([ValidateRange(10,120)][int]$TimeoutSeconds = 45)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$base = [IO.Path]::GetTempPath()
$work = Join-Path $base "dracula-services-$([guid]::NewGuid().ToString('N'))"
$name = 'Services demo'
$project = Join-Path $work $name
$out = Join-Path $work 'unpacked'
$null = New-Item -ItemType Directory -Path $work
try {
    & "$root/dracula.ps1" new $project --template services --offline
    $main = Join-Path $project 'app/main.blood'
    $source = [IO.File]::ReadAllText($main)
    if (!$source.Contains('run(PAGE, false)')) { throw 'Missing services entry' }
    [IO.File]::WriteAllText($main, $source.Replace('run(PAGE, false)','run(app.smoke.test_page(), true)'))
    & "$project/dracula.ps1" package
    $archives = @(Get-ChildItem "$project/dist" -File -Filter '*.zip')
    if ($archives.Count -ne 1) { throw 'Expected one application archive.' }
    $zip = $archives[0].FullName
    $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
    if ([IO.File]::ReadAllText("$zip.sha256").Trim() -cne "$hash  $($archives[0].Name)") { throw 'Invalid checksum.' }
    if ($IsWindows) {
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $out)
        $exe = "$out/$name.exe"
        if (!(Test-Path -LiteralPath "$out/WebView2Loader.dll" -PathType Leaf)) { throw 'Missing WebView2 loader.' }
    } elseif ($IsMacOS) {
        & /usr/bin/ditto -x -k $zip $out
        if ($LASTEXITCODE) { throw 'Extraction failed.' }
        & /usr/bin/codesign --verify --strict "$out/$name.app"
        if ($LASTEXITCODE) { throw 'Ad hoc signature verification failed.' }
        $exe = "$out/$name.app/Contents/MacOS/$name"
    } else { throw 'This check needs a Windows or macOS interactive desktop.' }

    $file = Join-Path $out 'notes.txt'
    $save = Join-Path $out 'save.tmp'
    $start = [Diagnostics.ProcessStartInfo]::new($exe)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $out
    $child = [Diagnostics.Process]::Start($start)
    try {
        $timer = [Diagnostics.Stopwatch]::StartNew()
        # Repeat the sequence so the test is independent of renderer startup.
        while (!$child.HasExited -and $timer.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
            [IO.File]::WriteAllText($file, 'brief')
            if ($child.WaitForExit(400)) { break }
            [IO.File]::WriteAllText($save, 'draft')
            [IO.File]::Move($save, $file, $true)
            if ($child.WaitForExit(400)) { break }
            [IO.File]::Delete($file)
            if ($child.WaitForExit(700)) { break }
        }
        if (!$child.HasExited) { throw 'Timed out waiting for the plugin acknowledgement.' }
        if ($child.ExitCode) { throw "Packaged services test failed (exit $($child.ExitCode))." }
        Write-Host 'Verified tray registration, plugin access checks and create/replace/remove events through the packaged WebView.'
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
        $child.Dispose()
    }
} finally {
    $dir = Get-Item -LiteralPath $work
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-services-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
