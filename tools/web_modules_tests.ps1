#Requires -Version 7.0
# Requires a cached frontend toolchain. No registry or browser access.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/web-pack.ps1"
$base = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$leaf = 'dracula-modules-' + [guid]::NewGuid().ToString('N')
$app = (New-Item -Path "$base/$leaf" -ItemType Directory).FullName
$web = "$app/web"
$entry = "$web/工具.tsx"
$manifest = "$app/dracula.web.json"
$source = "$app/dracula_assets.blood"
$worker = @{}
$config = '{"version":2,"html":"web/index.html","entry":"web/工具.tsx","assets":{"logo":"web/icon.svg"}}'

function Read-Snapshot {
    Read-DraculaWebPack $app -ModuleSession $worker
}
function Assert-ModuleFailure([string]$Pattern, [scriptblock]$Action = { Read-Snapshot }) {
    try { $null = & $Action }
    catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        return
    }
    throw "Expected an error matching $Pattern."
}
try {
    $pkg = "$web/node_modules/local-ui"
    $null = New-Item -Path $pkg -ItemType Directory
    [IO.File]::WriteAllText("$app/package.blood", 'entry: "demo.main"')
    [IO.File]::WriteAllText($manifest, $config)
    [IO.File]::WriteAllText("$web/index.html", '<main><img src="{{asset:logo}}"></main>')
    [IO.File]::WriteAllText("$web/icon.svg", '<svg xmlns="http://www.w3.org/2000/svg" width="4" height="5"/>')
    [IO.File]::WriteAllText("$pkg/package.json", '{"exports":{"./jsx-runtime":{"browser":"./browser.js","default":"./missing.js"}}}')
    [IO.File]::WriteAllText("$pkg/browser.js", 'export const jsx = (_, props) => props.children')
    [IO.File]::WriteAllText("$web/ui.css", '@import "./base.css";button{background-image:url("./icon.svg")}')
    [IO.File]::WriteAllText("$web/base.css", 'button{display:flex}')
    [IO.File]::WriteAllText("$web/message.json", '{"text":"點擊"}')
    $fixture = @'
/** @jsxImportSource local-ui */
import "./ui.css"
import message from "./message.json"
export function mount(root: HTMLElement) {
  root.textContent = <button>{message.text}</button>
}
'@
    [IO.File]::WriteAllText($entry, $fixture)
    $first = & "$PSScriptRoot/assets.ps1" -Root $app -ModuleSession $worker -PassThru
    $original = [IO.File]::ReadAllText($source)
    $pack = $first.Pack
    if (!$first.Changed -or $pack.Html -notmatch 'data:image/svg\+xml;base64,' -or
        $pack.Css -notmatch 'data:image/svg\+xml' -or $pack.Css -notmatch 'display:flex' -or
        $pack.Js -notmatch '點擊' -or $pack.Files.Count -ne 8 -or
        $pack.Files -cnotcontains 'web/node_modules/local-ui/browser.js' -or $pack.Js.Contains($web)) {
        throw "Bad module graph, CSS or JSX. Files $($pack.Files -join ', ')"
    }
    $child = $worker.Worker
    [IO.File]::WriteAllText("$web/base.css", 'button{display:grid}')
    $next = Read-Snapshot
    if ($pack.Js -cne $next.Js -or $next.Css -notmatch 'display:grid') { throw 'CSS edit invalidated JS or got lost.' }
    Assert-ModuleFailure 'stale assets' { & "$PSScriptRoot/assets.ps1" -Root $app -ModuleSession $worker -Check }
    [IO.File]::WriteAllText("$web/base.css", 'button{display:flex}')
    [IO.File]::WriteAllText($entry, 'export function mount( {')
    Assert-ModuleFailure '工具\.tsx:1:' { & "$PSScriptRoot/assets.ps1" -Root $app -ModuleSession $worker }
    if ([IO.File]::ReadAllText($source) -cne $original) { throw 'Broken edit wrote over the previous page.' }
    [IO.File]::WriteAllText($entry, $fixture)
    Remove-Item -LiteralPath "$web/message.json"
    Assert-ModuleFailure 'message\.json'
    [IO.File]::WriteAllText("$web/message.json", '{"text":"儲存"}')
    if ((Read-Snapshot).Js -notmatch '儲存' -or $child -ne $worker.Worker) { throw 'Failed to recover in the same worker.' }
    $child.Kill($true)
    $child.WaitForExit()
    [IO.File]::WriteAllText("$web/message.json", '{"text":"點擊"}')
    $verified = & "$PSScriptRoot/assets.ps1" -Root $app -ModuleSession $worker -PassThru -Check
    if ($verified.Changed -or $worker.Worker -eq $child) { throw 'Worker restart was not deterministic.' }

    [IO.File]::WriteAllText($manifest, $config.Replace('"version":2', '"version":2,"scripts":[]'))
    Assert-ModuleFailure 'Unknown key'
    [IO.File]::WriteAllText($manifest, $config.Replace('web/工具.tsx','web/../private.ts'))
    Assert-ModuleFailure 'entry'
    [IO.File]::WriteAllText($manifest, $config)
    [IO.File]::WriteAllText("$app/private.ts", 'export function mount(){}')
    [IO.File]::WriteAllText($entry, 'export {mount} from "../private"')
    Assert-ModuleFailure 'inside web/'
    [IO.File]::WriteAllText($entry, 'import "node:fs"; export function mount(){}')
    Assert-ModuleFailure 'offline'
    [IO.File]::WriteAllText($entry, 'import "./ui.css"; export function mount(){}')
    [IO.File]::WriteAllText("$web/ui.css", 'button{background:url(https://example.invalid/logo.svg)}')
    Assert-ModuleFailure 'offline'
    [IO.File]::WriteAllText($entry, 'export function mount(name:string){return import(name)}')
    Assert-ModuleFailure 'dynamic import|import.+bundled'
    [IO.File]::WriteAllText($entry, 'export function mount(name:string){return import("./"+name+".json")}')
    Assert-ModuleFailure 'literal import path|glob'
    [IO.File]::WriteAllText($entry, 'export function other(){}')
    Assert-ModuleFailure 'mount'
    # A pnpm package's sibling dependency is only reachable through its
    # physical directory. A link to a directory outside the store must fail.
    $store = "$web/node_modules/.pnpm/widgets@1.0/node_modules"
    $null = New-Item -ItemType Directory -Path "$store/widgets","$store/color"
    [IO.File]::WriteAllText("$store/color/index.js", 'export const label = "skyblue"')
    [IO.File]::WriteAllText("$store/widgets/index.js", 'export {label} from "color"')
    [IO.File]::WriteAllText($entry, 'import {label} from "widgets"; export function mount(root){root.textContent=label}')
    $kind = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
    $link = "$web/node_modules/widgets"
    $null = New-Item -ItemType $kind -Path $link -Target "$store/widgets"
    try {
        if ((Read-Snapshot).Js -notmatch 'skyblue') { throw 'Missed a transitive pnpm import.' }
    } finally { Remove-Item -LiteralPath $link -Force }
    $null = New-Item -ItemType Directory -Path "$app/outside"
    [IO.File]::WriteAllText("$app/outside/index.js", 'export const label = "unreachable"')
    $null = New-Item -ItemType $kind -Path $link -Target "$app/outside"
    try { Assert-ModuleFailure 'linked WebUI|outside the WebUI' }
    finally { Remove-Item -LiteralPath $link -Force }
    [IO.File]::WriteAllBytes($entry, [byte[]](0xff,0xfe,0))
    Assert-ModuleFailure 'UTF-8'
    [IO.File]::WriteAllText($entry, 'export function mount(){alert("' + ('x' * 512KB) + '")}')
    Assert-ModuleFailure '512 KiB'
    [IO.File]::WriteAllBytes($entry, [byte[]]::new(8MB + 1))
    Assert-ModuleFailure '8 MiB'
    Remove-Item -LiteralPath $entry
    $null = New-Item -ItemType HardLink -Path $entry -Target "$app/private.ts"
    Assert-ModuleFailure 'unlinked'
    Remove-Item -LiteralPath $entry
    $null = New-Item -ItemType Directory -Path "$web/many"
    $imports = foreach ($n in 1..512) {
        [IO.File]::WriteAllText("$web/many/$n.js", 'console.log(0)')
        "import './many/$n.js';"
    }
    [IO.File]::WriteAllText($entry, ($imports -join '') + 'export function mount(){}')
    Assert-ModuleFailure '512 files'
    Write-Host 'TypeScript, JSX, browser exports, scoped paths, offline resources, budgets and compiler recovery passed.'
} finally {
    Stop-DraculaModuleWorker $worker
    $dir = Get-Item -LiteralPath $app -Force
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base -and $dir.Name -eq $leaf -and
        !(Get-ChildItem -LiteralPath $app -Recurse -Force -Attributes ReparsePoint)) {
        Remove-Item -LiteralPath $app -Recurse -Force
    }
}
