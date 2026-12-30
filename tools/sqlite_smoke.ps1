#Requires -Version 7.0
# Exercise a newly scaffolded, packaged app twice. Only the smoke entry uses
# this private working directory. Never open an existing user database.
param([ValidateRange(10,180)][int]$TimeoutSeconds = 60)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$base = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$leaf = "dracula-sqlite-$([guid]::NewGuid().ToString('N'))"
$work = (New-Item -ItemType Directory -Path (Join-Path $base $leaf)).FullName
$name = 'SQLite notes'
$project = Join-Path $work $name
$out = Join-Path $work 'unpacked'
$data = Join-Path $work '測試 notes'
try {
    & "$root/dracula.ps1" new $project --template sqlite --offline
    $main = "$project/app/main.blood"
    $source = [IO.File]::ReadAllText($main)
    $entry = '(?m)^        let \.Some\(path\) = dracula\.sqlite\.data_path\(DATA_DIR, "notes\.db"\) else \{ return 1 \}\r?\n        run\(path, PAGE\)'
    if ([regex]::Matches($source, $entry).Count -ne 1) { throw 'Missing SQLite entry.' }
    [IO.File]::WriteAllText($main, ($source -creplace $entry, '        app.smoke.run()'))
    & "$project/dracula.ps1" package
    $filter = if ($IsLinux) { '*.tar.gz' } else { '*.zip' }
    $archives = @(Get-ChildItem -LiteralPath "$project/dist" -File -Filter $filter)
    if ($archives.Count -ne 1) { throw 'Expected one application archive.' }
    $archive = $archives[0].FullName
    $hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ([IO.File]::ReadAllText("$archive.sha256").Trim() -cne "$hash  $($archives[0].Name)") {
        throw 'Incorrect archive checksum.'
    }
    if ($IsWindows) {
        [IO.Compression.ZipFile]::ExtractToDirectory($archive, $out)
        $exe = "$out/$name.exe"
        if (!(Test-Path -LiteralPath "$out/WebView2Loader.dll" -PathType Leaf)) { throw 'Missing WebView2 loader.' }
    } elseif ($IsMacOS) {
        & /usr/bin/ditto -x -k $archive $out
        if ($LASTEXITCODE) { throw 'Extraction failed.' }
        & /usr/bin/codesign --verify --strict "$out/$name.app"
        if ($LASTEXITCODE) { throw 'Invalid ad hoc signature.' }
        $exe = "$out/$name.app/Contents/MacOS/$name"
    } elseif ($IsLinux) {
        $null = New-Item -ItemType Directory -Path $out
        & tar -xzf $archive -C $out
        if ($LASTEXITCODE) { throw 'Extraction failed.' }
        $exe = "$out/app.dracula.sqlite-notes/bin/app.dracula.sqlite-notes"
    } else { throw 'Run this test on a desktop platform.' }

    $null = New-Item -ItemType Directory -Path $data
    $start = [Diagnostics.ProcessStartInfo]::new($exe)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $data
    # First launch creates and archives the fixture. Exit 12 means the
    # relaunched app had to read it from the archive before restoring it.
    foreach ($expected in 0,12) {
        $child = [Diagnostics.Process]::Start($start)
        try {
            if (!$child.WaitForExit(1000 * $TimeoutSeconds)) { throw 'Packaged notes app timed out.' }
            if ($child.ExitCode -ne $expected) {
                throw "Packaged SQLite verification failed (expected $expected, got $($child.ExitCode))."
            }
        } finally {
            if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
            $child.Dispose()
        }
        $files = @(Get-ChildItem -LiteralPath $data -Force)
        if ($files.Count -ne 1 -or $files[0].Name -cne 'notes.db' -or $files[0].LinkType) {
            throw 'Unexpected files in the private database directory.'
        }
        $bytes = [IO.File]::ReadAllBytes("$data/notes.db")
        if ([Text.Encoding]::ASCII.GetString($bytes, 0, 16) -cne "SQLite format 3`0") {
            throw 'Expected a SQLite database.'
        }
    }
    Write-Host "Verified $($archives[0].Name) with native save, archive, relaunch, restore, locale changes, events and eight denied calls per launch."
} finally {
    $dir = Get-Item -LiteralPath $work
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and $dir.Name -ceq $leaf) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
