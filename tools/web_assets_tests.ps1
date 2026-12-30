#Requires -Version 7.0
# -Package uses the real trusted app entry, including the bundled web runtime.
param([switch]$Package)
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$work = Join-Path $base "dracula-assets-$([guid]::NewGuid().ToString('N'))"
$project = "$work/Asset app"
$null = New-Item -ItemType Directory -Path $work

function Assert-AssetError([scriptblock]$action, [string]$reason) {
    try { & $action }
    catch {
        if ($_.Exception.Message -notmatch $reason) { throw }
        return
    }
    throw "Expected a failure matching $reason."
}

try {
    & $cli new $project --template bridge --offline
    $output = "$project/app/dracula_assets.blood"
    $web = "$project/web"
    $manifest = "$project/dracula.web.json"
    & "$project/dracula.ps1" assets --check
    $old = [IO.File]::ReadAllText($output)
    [IO.File]::WriteAllText("$web/mark.svg",'<svg xmlns="http://www.w3.org/2000/svg" width="7" height="5"><rect width="7" height="5" fill="red"/></svg>')
    [IO.File]::AppendAllText("$web/index.html",'<img id="proof" src="{{asset:mark}}" alt="文件">')
    [IO.File]::WriteAllText("$web/extra.css",'#proof{--proof:embedded}')
    [IO.File]::WriteAllText("$web/start.js",'const selector = "#proof", title = "文件"')
    @'
;(async () => {
  const img = root.querySelector(selector)
  await img.decode()
  if (img.alt !== title || img.naturalWidth !== 7 || !img.src.startsWith('data:image/svg+xml;base64,') ||
      getComputedStyle(img).getPropertyValue('--proof').trim() !== 'embedded' ||
      window.__draculaLive !== undefined) throw new Error('Invalid offline assets')
  const value = await dracula.call('counter.add', {delta:1})
  await dracula.call('verify.done', value)
})().catch(() => dracula.call('verify.done', {count:-1}))
'@ | Set-Content -LiteralPath "$web/end.js" -Encoding utf8NoBOM
    @'
{
  "version":1, "html":"web/index.html",
  "styles":["web/style.css","web/extra.css"],
  "scripts":["web/start.js","web/counter.js","web/end.js"],
  "assets":{"mark":"web/mark.svg"}
}
'@ | Set-Content -LiteralPath $manifest -Encoding utf8NoBOM
    Assert-AssetError { & $cli assets --project $project --check } 'stale assets'
    if (![IO.File]::ReadAllText($output).Equals($old)) { throw 'Check changed generated assets.' }
    [IO.File]::WriteAllText($output,'// user code')
    Assert-AssetError { & $cli assets --project $project } 'handwritten'
    if ([IO.File]::ReadAllText($output) -cne '// user code') { throw 'Overwrote a handwritten file.' }
    [IO.File]::WriteAllText($output,$old)
    & $cli assets --project $project
    $fresh = [IO.File]::ReadAllText($output)
    if (!$fresh.Contains('r##"') -or !$fresh.Contains('data:image/svg+xml;base64,') -or
        !$fresh.Contains('namespace app') -or $fresh.Contains('dracula.dev.frame')) {
        throw 'Invalid generated document or development subscriber present.'
    }
    $timestamp = [IO.File]::GetLastWriteTimeUtc($output)
    & "$project/dracula.ps1" assets
    if ($timestamp -ne [IO.File]::GetLastWriteTimeUtc($output)) { throw 'Unchanged assets were rewritten.' }
    [IO.File]::Move($manifest,"$manifest.bak")
    Assert-AssetError { & $cli assets --project $project } 'Missing dracula.web.json'
    [IO.File]::Move("$manifest.bak",$manifest)
    $style = [IO.File]::ReadAllText("$web/style.css")
    [IO.File]::WriteAllText("$web/style.css",('x' * 520000))
    Assert-AssetError { & $cli assets --project $project } '512 KiB'
    if (![IO.File]::ReadAllText($output).Equals($fresh)) { throw 'Failed generation changed the output.' }
    [IO.File]::WriteAllText("$web/style.css",$style)
    & $cli assets --project $project --check
    Write-Host 'Asset checks, raw delimiters, wrapper limit and overwrite protection passed.'
    if (!$Package) { return }

    $main = "$project/app/main.blood"
    $native = [IO.File]::ReadAllText($main)
    if (!$native.Contains('run(PAGE, .App)')) { throw 'Unexpected template entry.' }
    [IO.File]::WriteAllText($main, $native.Replace('run(PAGE, .App)', 'run(PAGE, .Verify)'))
    # Change a saved stylesheet after the explicit sync to exercise package generation.
    [IO.File]::AppendAllText("$web/extra.css",'/* package-generation */')
    & "$project/dracula.ps1" package
    & $cli assets --project $project --check
    $filter = if ($IsLinux) { '*.tar.gz' } else { '*.zip' }
    $archive = @(Get-ChildItem -LiteralPath "$project/dist" -Filter $filter -File)
    if ($archive.Count -ne 1) { throw 'Missing application package.' }
    $unpacked = "$work/unpacked"
    if ($IsWindows) {
        [IO.Compression.ZipFile]::ExtractToDirectory($archive[0].FullName,$unpacked)
        $exe = "$unpacked/Asset app.exe"
    } elseif ($IsLinux) {
        $null = New-Item -ItemType Directory -Path $unpacked
        & tar -xzf $archive[0].FullName -C $unpacked
        if ($LASTEXITCODE) { throw 'Could not extract the Linux package.' }
        $exe = "$unpacked/app.dracula.asset-app/bin/app.dracula.asset-app"
    } else {
        & /usr/bin/ditto -x -k $archive[0].FullName $unpacked
        if ($LASTEXITCODE) { throw 'Unpack failed.' }
        & /usr/bin/codesign --verify --strict "$unpacked/Asset app.app"
        if ($LASTEXITCODE) { throw 'App verification failed.' }
        $exe = "$unpacked/Asset app.app/Contents/MacOS/Asset app"
    }
    if (Get-ChildItem -LiteralPath $unpacked -File -Recurse | Where-Object Extension -in '.html','.js','.css','.svg') {
        throw 'The package contained a loose web file.'
    }
    # Remove the source folder from its known location before launching.
    [IO.Directory]::Move($web, "$work/unused")
    $start = [Diagnostics.ProcessStartInfo]::new($exe)
    $start.UseShellExecute = $false
    $start.WorkingDirectory = $unpacked
    $child = [Diagnostics.Process]::Start($start)
    try {
        if (!$child.WaitForExit(75000)) { throw 'Offline WebUI verification timed out.' }
        if ($child.ExitCode) { throw "Offline WebUI verification failed ($($child.ExitCode))." }
        Write-Host 'Extracted app verified CSS, ordered scripts, Unicode, a data image, bridge calls and no live bootstrap.'
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
        $child.Dispose()
    }
} finally {
    $dir = Get-Item -Force -LiteralPath $work
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-assets-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
