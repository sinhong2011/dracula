#Requires -Version 7.3
# Embed the offline default, then sign updates after packaging the host. Exercise the
# extracted app twice, once to upgrade live and once to restart and uninstall.
param([string]$Cli = (Join-Path $PSScriptRoot '../dracula.ps1'))
$ErrorActionPreference = 'Stop'
$id = [guid]::NewGuid().ToString('N')
$appID = "org.dracula.test-$id"
$base = [IO.Path]::GetTempPath()
$work = Join-Path $base "dracula-extensions-$id"
$name = 'Draft Test'
$project = Join-Path $work $name
$out = Join-Path $work 'extracted'
$oldKey = $env:DRACULA_EXTENSION_KEY_FILE
$local = if ($IsWindows) { $env:LOCALAPPDATA } elseif ($IsMacOS) { "$HOME/Library/Application Support" }
    else { throw 'This test needs an interactive Windows or macOS desktop.' }
$store = Join-Path $local "Dracula/Extensions/host-$appID"
if (Test-Path -LiteralPath $store) { throw 'Unexpected existing test store.' }
$null = New-Item -ItemType Directory -Path $work
try {
    & $Cli new $project --template extensions --offline
    $tool = "$project/dracula.ps1"
    $env:DRACULA_EXTENSION_KEY_FILE = "$work/private key.pk8"
    $public = & $Cli extensions keygen $env:DRACULA_EXTENSION_KEY_FILE
    if ($public -isnot [string] -or $public -cnotmatch '^04[a-f0-9]{128}$') { throw 'Missing extension public key.' }
    $main = "$project/app/main.blood"
    $source = [IO.File]::ReadAllText($main)
    $demoKey = [regex]::Match($source, 'PUBLIC_KEY: str = "(04[a-f0-9]{128})"').Groups[1].Value
    $demo = & $tool extensions verify "$project/demo/words.dext" $demoKey
    $script = [IO.File]::ReadAllText("$project/demo/words.js")
    if ($demo.id -cne 'org.dracula.words' -or
        ![IO.File]::ReadAllText("$project/demo/words.dext").EndsWith($script,[StringComparison]::Ordinal)) {
        throw 'Signed demo differs from words.js. Re-sign it and refresh the sample key.'
    }
    $source = $source.Replace('org.dracula.drafts',$appID).Replace($demoKey,$public).
        Replace('const editor =', "window.listeners = 0; const editor =").
        Replace("editor.addEventListener", "window.listeners++; editor.addEventListener").
        Replace("() => editor.removeEventListener('input', listener)", "() => { window.listeners--; editor.removeEventListener('input', listener) }").
        Replace('{ run() }','{ scenario() }')
    if (!$source.Contains('{ scenario() }')) { throw 'Missing test entry.' }
    [IO.File]::WriteAllText($main,$source)
    Copy-Item -LiteralPath "$PSScriptRoot/extension_scenario.blood" -Destination "$project/app/scenario.blood"
    $manifest = [IO.File]::ReadAllText("$project/demo/words.json") | ConvertFrom-Json -AsHashtable
    function Write-TestExtension([string]$Stem,[int]$Build,[string]$Code) {
        $manifest.build = $Build
        [IO.File]::WriteAllText("$work/words.js",$Code)
        [IO.File]::WriteAllText("$work/words.json",($manifest | ConvertTo-Json))
        $null = & $tool extensions pack "$work/words.json" "$out/$Stem.dext"
    }
    $manifest.host = $appID
    [IO.File]::WriteAllText("$work/words.js",$script)
    [IO.File]::WriteAllText("$work/words.json",($manifest | ConvertTo-Json))
    $null = & $tool extensions pack "$work/words.json" "$work/first.dext"
    $output = & $Cli extensions embed "$work/first.dext" $public "$project/app/words.blood"
    if (!$output -or ![IO.File]::ReadAllText("$project/app/words.blood").Contains($appID)) {
        throw 'The CLI did not embed the signed package.'
    }
    & $tool package
    $archives = @(Get-ChildItem -LiteralPath "$project/dist" -File -Filter '*.zip')
    if ($archives.Count -ne 1) { throw 'Expected one packaged application.' }
    $zip = $archives[0].FullName
    if ($IsWindows) {
        [IO.Compression.ZipFile]::ExtractToDirectory($zip,$out)
        $exe = "$out/$name.exe"
        if (!(Test-Path -LiteralPath "$out/WebView2Loader.dll" -PathType Leaf)) { throw 'Missing WebView2.' }
    } else {
        & /usr/bin/ditto -x -k $zip $out
        if ($LASTEXITCODE) { throw 'Extraction failed.' }
        & /usr/bin/codesign --verify --strict "$out/$name.app"
        if ($LASTEXITCODE) { throw 'Invalid app signature.' }
        $exe = "$out/$name.app/Contents/MacOS/$name"
    }
    $manifest.host = 'org.example.wrong'
    Write-TestExtension 'wrong-host' 1 $script
    $manifest.host = $appID
    Copy-Item -LiteralPath "$work/first.dext" -Destination "$out/first.dext"
    [IO.File]::WriteAllText("$out/tampered.dext",[IO.File]::ReadAllText("$out/first.dext") + ' ')
    $manifest.api = '1.2'
    Write-TestExtension 'api' 1 $script
    $manifest.api = '1.1'
    $manifest.capabilities += 'draft.write'
    Write-TestExtension 'grants' 1 $script
    $manifest.capabilities = @('draft.read','draft.listen')
    Write-TestExtension 'bad' 2 "await Promise.resolve(); throw new Error('deliberate trial failure')"
    Write-TestExtension 'third' 3 ("/*" + ('文' * 12000) + "*/" + $script)
    $env:DRACULA_EXTENSION_KEY_FILE = "$work/other.pk8"
    $null = & $tool extensions keygen $env:DRACULA_EXTENSION_KEY_FILE
    Write-TestExtension 'wrong-key' 1 $script
    $env:DRACULA_EXTENSION_KEY_FILE = $null

    foreach ($launch in 1,2) {
        $start = [Diagnostics.ProcessStartInfo]::new($exe)
        $start.UseShellExecute = $false
        $start.CreateNoWindow = $true
        $start.WorkingDirectory = $out
        $child = [Diagnostics.Process]::Start($start)
        try {
            if (!$child.WaitForExit(45000)) { throw "No acknowledgement on launch $launch." }
            if ($child.ExitCode) { throw "Extension scenario failed on launch $launch at check $($child.ExitCode)." }
        } finally {
            if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
            $child.Dispose()
        }
        $record = [IO.File]::ReadAllText("$store/id-org.dracula.words")
        $expected = "3" + [char]10
        if ($launch -eq 1) { $expected += [IO.File]::ReadAllText("$out/third.dext") }
        if (!$record.Equals($expected)) { throw "Wrong persisted build on launch $launch." }
    }
    Write-Host 'Verified independent signed installs, trial rollback, live upgrade with draft retained, restart, cleanup and downgrade protection.'
} finally {
    $env:DRACULA_EXTENSION_KEY_FILE = $oldKey
    if (Test-Path -LiteralPath $store -PathType Container) {
        $folder = Get-Item -LiteralPath $store -Force
        if (!$folder.LinkType -and $folder.Name -ceq "host-org.dracula.test-$id") {
            [IO.File]::Delete("$store/id-org.dracula.words")
            [IO.File]::Delete("$store/.lock")
            $folder.Delete()
        }
    }
    $directory = Get-Item -LiteralPath $work
    if (!$directory.LinkType -and $directory.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $directory.Name -ceq "dracula-extensions-$id") {
        Remove-Item -LiteralPath $directory.FullName -Recurse -Force
    }
}
