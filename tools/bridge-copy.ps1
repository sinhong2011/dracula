# The toolkit and new projects use the same list. Never copy an entire web
# folder, which can contain developer builds, local packages or credentials.
param([Parameter(Mandatory)][string]$Target, [switch]$TypeScript)
$ErrorActionPreference = 'Stop'
$from = Join-Path $PSScriptRoot '../examples/bridge'
if ($TypeScript) { $from = Join-Path $from 'typescript' }
foreach ($dir in $from, "$from/web") {
    $item = Get-Item -LiteralPath $dir -Force
    if ($item.LinkType -or !$item.PSIsContainer) { throw "Invalid web template directory at $dir." }
}
$files = @('dracula.web.json','web/index.html','web/style.css')
if ($TypeScript) {
    $files += 'web/main.ts','web/counter.ts','web/plus.svg','web/styles.d.ts','web/tsconfig.json'
} else {
    $files += 'web/counter.js'
}
$null = New-Item -ItemType Directory -Path "$Target/web"
foreach ($name in $files) {
    $file = Get-Item -LiteralPath "$from/$name" -Force
    if ($file.LinkType -or $file.PSIsContainer) { throw "Expected a regular template file at $file." }
    [IO.File]::Copy($file.FullName, "$Target/$name")
}
