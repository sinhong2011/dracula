#Requires -Version 7.0
# Exercise the offline reader in a disposable directory, without compiling an app.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. "$PSScriptRoot/web-pack.ps1"
$temp = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName.TrimEnd([IO.Path]::DirectorySeparatorChar)
$project = Join-Path $temp "dracula-pack-$([guid]::NewGuid().ToString('N'))"
$manifest = "$project/dracula.web.json"
$basic = '{"version":1,"html":"web/index.html","styles":[],"scripts":[]}'
$full = @'
{
    "version":1,
    "html":"web/index.html",
    "styles":["web/base.css","web/dist/theme.css"],
    "scripts":["web/lib.js","web/dist/頁面 app.js"],
    "assets":{"logo":"web/mark.svg","background":"web/bg.png"}
}
'@
function Assert-PackRefusal([string]$Declaration, [string]$Message) {
    [IO.File]::WriteAllText($manifest, $Declaration)
    try { $null = Read-DraculaWebPack -Root $project }
    catch {
        if ($_.Exception.Message -notmatch $Message) { throw }
        return
    }
    throw "Expected a WebUI failure containing '$Message'."
}

$null = New-Item -ItemType Directory -Path $project
try {
    $null = New-Item -ItemType Directory -Path "$project/web/dist"
    [IO.File]::WriteAllText($manifest, $full)
    $html = '<p>範例 📁</p><img src="{{asset:logo}}">'
    $svg = '<svg xmlns="http://www.w3.org/2000/svg"><circle r="1"/></svg>'
    [IO.File]::WriteAllText("$project/web/index.html", $html, [Text.UTF8Encoding]::new($true))
    [IO.File]::WriteAllText("$project/web/base.css", "p{margin:0}" + [char]13)
    [IO.File]::WriteAllText("$project/web/dist/theme.css", 'body{background:url("{{asset:background}}")}')
    [IO.File]::WriteAllText("$project/web/lib.js", "const data = 4" + [char]13 + [char]10 + '// line comment')
    [IO.File]::WriteAllText("$project/web/dist/頁面 app.js", '(function(){ document.title = String(data) })()')
    [IO.File]::WriteAllText("$project/web/mark.svg", $svg)
    [IO.File]::WriteAllBytes("$project/web/bg.png", [byte[]]@(137,80,78,71,13,10,26,10))
    $loaded = @(Read-DraculaWebPack -Root $project)
    if ($loaded.Count -ne 1) { throw 'Reader wrote unexpected output to the pipeline.' }
    $pack = $loaded[0]
    $data = 'data:image/svg+xml;base64,' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($svg))
    $lf = [string][char]10
    if ($pack.Html -cne $html.Replace('{{asset:logo}}',$data) -or
        $pack.Css -cne ('p{margin:0}' + $lf + $lf + 'body{background:url("data:image/png;base64,iVBORw0KGgo=")}') -or
        $pack.Js -cne "const data = 4$lf// line comment$lf;$lf(function(){ document.title = String(data) })()" -or
        ($pack.Files -join ',') -cne 'dracula.web.json,web/index.html,web/base.css,web/dist/theme.css,web/lib.js,web/dist/頁面 app.js,web/bg.png,web/mark.svg') {
        throw 'Unexpected WebUI content, line endings or file order.'
    }
    [IO.File]::WriteAllText($manifest,$full.Replace('"logo":"web/mark.svg","background":"web/bg.png"', '"background":"web/bg.png","logo":"web/mark.svg"'))
    $again = Read-DraculaWebPack $project
    if (($again | ConvertTo-Json -Compress) -cne ($pack | ConvertTo-Json -Compress)) { throw 'Asset ordering changed the result.' }

    Assert-PackRefusal $basic 'unknown webui asset'
    Assert-PackRefusal ($full.Replace('"logo":', '"l\u006fgo":"web/mark.svg","logo":')) 'duplicate key'
    Assert-PackRefusal ($full.Replace('"logo":', '"bad name":')) 'invalid key'
    Assert-PackRefusal ($full.Replace('"web/mark.svg"', 'null')) 'file path'
    Assert-PackRefusal ($full.Replace('"web/mark.svg"', '"web/lib.js"')) 'duplicate webui file'
    [IO.File]::WriteAllText("$project/web/message.txt", 'plain text')
    Assert-PackRefusal ($full.Replace('"web/mark.svg"', '"web/message.txt"')) 'image'
    [IO.File]::WriteAllText("$project/web/index.html", '<main>Ready</main>')
    [IO.File]::WriteAllText($manifest, $basic)
    $empty = Read-DraculaWebPack -Root $project
    if ($empty.Css -cne '' -or $empty.Js -cne '' -or $empty.Files.Count -ne 2) { throw 'Expected HTML only.' }
    Assert-PackRefusal ($basic.Replace('"version":1','"version":"1"')) 'version 1'
    Assert-PackRefusal ($basic.Replace('"version":1','"version":1,"VERSION":1')) 'unknown key'
    Assert-PackRefusal ($basic.Replace('"version":1','"version":1,"version":2')) 'duplicate key'
    Assert-PackRefusal ($basic.Replace(',"styles":[]','')) 'missing styles'
    Assert-PackRefusal ($basic.Replace('"scripts":[]','"scripts":"web/lib.js"')) 'expected an array'
    Assert-PackRefusal ($basic.Replace('"scripts":[]','"scripts":[{}]')) 'file path'
    Assert-PackRefusal ($basic.Replace('"scripts":[]','"scripts":["web/lib.js","web/LIB.js"]')) 'duplicate webui file'
    Assert-PackRefusal ($basic.Replace('"scripts":[]','"scripts":[],"assets":[]')) 'expected an object'
    Assert-PackRefusal (' ' * 65537 + $basic) 'byte budget'
    foreach ($path in 'index.html','/other','Web/index.html','file:///tmp/x','https://example.invalid/', 'C:/web/x',
        'web/./index.html','web/../secret','web/a/../../secret','web/..\\secret','web//index.html','web/index.html:stream',
        'web/index.html.','web/a /x','web/nul.html','web/COM1.txt','web/CONIN$','web/bad\u0000name') {
        Assert-PackRefusal ($basic.Replace('web/index.html',$path)) 'path'
    }
    Assert-PackRefusal ($basic.Replace('web/index.html', 'web/dist')) 'regular webui file'
    foreach ($tag in '<ScRiPt src="file"></script>', '<style>body{}</style>', '<SCRIPT/>', '</sCriPt>') {
        [IO.File]::WriteAllText("$project/web/index.html", $tag)
        Assert-PackRefusal $basic 'move script and style'
    }
    [IO.File]::WriteAllText("$project/web/index.html", '  ')
    Assert-PackRefusal $basic 'non-empty'
    [IO.File]::WriteAllText("$project/web/index.html", '{{asset:missing')
    Assert-PackRefusal $basic 'unclosed'
    [IO.File]::WriteAllBytes("$project/web/index.html", [byte[]]@(192,175))
    Assert-PackRefusal $basic 'utf-8'
    [IO.File]::WriteAllText("$project/web/index.html", '<h1>Test</h1>')
    [IO.File]::WriteAllText("$project/web/lib.js", 'const end = "</SCRipt >"')
    Assert-PackRefusal $full 'unsafe closing'
    $culture = [cultureinfo]::CurrentCulture
    try {
        [cultureinfo]::CurrentCulture = 'tr-TR'
        [IO.File]::WriteAllText("$project/web/lib.js", 'const end = "</SCRIPT>"')
        Assert-PackRefusal $full 'unsafe closing'
        [IO.File]::WriteAllText("$project/web/index.html", '<SCRIPT>bad()</SCRIPT>')
        Assert-PackRefusal $basic 'move script and style'
    } finally { [cultureinfo]::CurrentCulture = $culture }
    [IO.File]::WriteAllText("$project/web/index.html", '<main>Ready</main>')
    [IO.File]::WriteAllText("$project/web/lib.js", 'const x = 2')
    [IO.File]::WriteAllText("$project/web/base.css", '/* </style> */')
    Assert-PackRefusal $full 'unsafe closing'
    [IO.File]::WriteAllText("$project/web/base.css", '/*' + [char]0 + '*/')
    Assert-PackRefusal $full 'unexpected nul'
    [IO.File]::WriteAllText("$project/web/base.css", '')
    [IO.File]::WriteAllText("$project/web/index.html", '{{asset:background}}' * 50)
    [IO.File]::WriteAllBytes("$project/web/bg.png", [byte[]]::new(16000))
    Assert-PackRefusal $full 'expanded webui'
    [IO.File]::WriteAllText("$project/web/index.html", '文' * 175000)
    Assert-PackRefusal $basic 'byte budget'
    [IO.File]::WriteAllText("$project/web/index.html", 'hello')
    $many = foreach ($i in 1..128) {
        [IO.File]::WriteAllText("$project/web/$i.js", '')
        "web/$i.js"
    }
    Assert-PackRefusal ($basic.Replace('"scripts":[]', '"scripts":' + ($many | ConvertTo-Json -Compress))) '128 files'

    # A directory link can point out of web/ even with an innocent leaf.
    $kind = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
    $null = New-Item -ItemType Directory -Path "$project/outside"
    [IO.File]::WriteAllText("$project/outside/index.html", 'external')
    $null = New-Item -ItemType $kind -Path "$project/web/link" -Target "$project/outside"
    try { Assert-PackRefusal ($basic.Replace('web/index.html','web/link/index.html')) 'linked' }
    finally { Remove-Item -LiteralPath "$project/web/link" -Force }
    $kind = if ($IsWindows) { 'HardLink' } else { 'SymbolicLink' }
    $null = New-Item -ItemType $kind -Path "$project/web/link.html" -Target "$project/outside/index.html"
    try { Assert-PackRefusal ($basic.Replace('web/index.html','web/link.html')) 'linked' }
    finally { Remove-Item -LiteralPath "$project/web/link.html" -Force }
    if (!$IsWindows) {
        & /usr/bin/mkfifo "$project/web/pipe.html"
        if ($LASTEXITCODE) { throw 'Could not create WebUI test FIFO.' }
        Assert-PackRefusal ($basic.Replace('web/index.html','web/pipe.html')) 'regular webui file'
    }
    Write-Host 'WebUI manifest, asset expansion, encoding, bounds and file isolation passed.'
} finally {
    $dir = Get-Item -LiteralPath $project -Force
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $temp -and $dir.Name -match '^dracula-pack-[a-f0-9]{32}$' -and
        !(Get-ChildItem -LiteralPath $dir.FullName -Recurse -Force -Attributes ReparsePoint)) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
