#Requires -Version 7.3
# Local only. Verify the signed bytes independently of any running WebView.
param([switch]$Build)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. "$PSScriptRoot/extensions.ps1"
$cli = (Get-Item -LiteralPath "$PSScriptRoot/../dracula.ps1").FullName

function Assert-ExtensionRefused([scriptblock]$Action, [string]$Message) {
    try { $null = & $Action }
    catch {
        if ($_.Exception.Message -notmatch $Message) { throw }
        return
    }
    throw "Expected a refusal containing '$Message'."
}

$previous = $env:DRACULA_EXTENSION_KEY_FILE
$work = [IO.Directory]::CreateTempSubdirectory('dracula-extension-')
$appDir = $work.CreateSubdirectory('notes app')
$manifest = Join-Path $work.FullName 'tool.json'
$entry = Join-Path $work.FullName '字數.js'
$base = '{"host":"org.app","id":"org.app.word-count","api":"1.65535","build":2147483647,"capabilities":["note.read","ui-tool"],"entry":"字數.js"}'
$scriptText = 'throw new Error("Signing must never execute 字數")' + [char]13 + [char]10
$package = Join-Path $work.FullName 'text.dext'
$private = Join-Path $work.FullName 'extension.key'
Push-Location -LiteralPath $work.FullName
try {
    $pub = New-DraculaExtensionKey extension.key
    if ($pub -cnotmatch '\A04[0-9a-f]{128}\z') { throw 'Unexpected key encoding.' }
    if (!$IsWindows -and [IO.File]::GetUnixFileMode($private) -ne [IO.UnixFileMode]'UserRead,UserWrite') {
        throw 'Expected private key mode 0600.'
    }
    Assert-ExtensionRefused { New-DraculaExtensionKey $private } '.'
    Assert-ExtensionRefused { New-DraculaExtensionKey '--unknown' } 'path'
    $env:DRACULA_EXTENSION_KEY_FILE = 'extension.key'
    Assert-ExtensionRefused { New-DraculaExtensionPackage tool.json text.dext } 'absolute'
    $env:DRACULA_EXTENSION_KEY_FILE = $private
    [IO.File]::WriteAllText($manifest, $base)
    [IO.File]::WriteAllText($entry, $scriptText)
    Assert-ExtensionRefused { New-DraculaExtensionPackage tool.json '--unknown.dext' } 'path'
    Assert-ExtensionRefused { New-DraculaExtensionPackage tool.json text.dext --unknown } '.'
    Assert-ExtensionRefused { New-DraculaExtensionPackage tool.json $private } 'output'
    $path = New-DraculaExtensionPackage tool.json text.dext
    $meta = Test-DraculaExtensionPackage text.dext $pub
    $raw = [IO.File]::ReadAllText($package)
    $payload = @('dracula-extension-v1','org.app','org.app.word-count','1.65535','2147483647','note.read,ui-tool',$scriptText) -join [char]10
    if ($path -ne $package -or $meta.host -cne 'org.app' -or $meta.id -cne 'org.app.word-count' -or
        $meta.api -cne '1.65535' -or $meta.build -ne 2147483647 -or ($meta.capabilities -join ',') -cne 'note.read,ui-tool' -or
        $raw -cnotmatch '\A[0-9a-f]{128}\n' -or !$raw.Substring(129).Equals($payload)) { throw 'Unexpected extension format.' }

    $other = New-DraculaExtensionKey other.key
    Assert-ExtensionRefused { Test-DraculaExtensionPackage $package $other } 'signature'
    Assert-ExtensionRefused { Test-DraculaExtensionPackage $package $pub.ToUpperInvariant() } 'P-256'
    foreach ($changed in $raw.Replace('org.app','org.apps'), $raw.Replace('1.65535','1.65534'),
        $raw.Replace('2147483647','1'), $raw.Replace('note.read','note.write'), $raw.Replace('字數','abc'),
        $raw.TrimEnd(), ($raw + ' '), $raw.Substring(1), ($raw + [char]0)) {
        [IO.File]::WriteAllText($package, $changed)
        Assert-ExtensionRefused { Test-DraculaExtensionPackage $package $pub } 'signature'
    }
    # Independently sign a blank script to exercise verifier-side validation.
    $empty = $payload.Replace($scriptText, '  ' + [char]10)
    $otherSigner = [Security.Cryptography.ECDsa]::Create()
    $bytes = [IO.File]::ReadAllBytes($private)
    try {
        $n = 0
        $otherSigner.ImportPkcs8PrivateKey($bytes, [ref]$n)
        $sig = $otherSigner.SignData([Text.Encoding]::UTF8.GetBytes($empty), [Security.Cryptography.HashAlgorithmName]::SHA256)
        [IO.File]::WriteAllText($package, [Convert]::ToHexString($sig).ToLowerInvariant() + [char]10 + $empty)
        Assert-ExtensionRefused { Test-DraculaExtensionPackage $package $pub } 'payload'
    } finally {
        [Array]::Clear($bytes)
        $otherSigner.Dispose()
    }
    [IO.File]::WriteAllText($package, $raw)
    foreach ($invalid in $base.Replace('"host"', '"h\u006fst":"org.another","host"'),
        $base.Replace('"host"', '"Host"'), $base.Replace('"api"', '"extra":1,"api"'), $base.Replace('"api":"1.65535",','')) {
        [IO.File]::WriteAllText($manifest, $invalid)
        Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'exactly|incomplete'
    }
    foreach ($name in 'nodot','ORG.app','a..b','-x.b','a.b-','a/../b.c','a.b\n','a.b\u0000', (('a' * 64) + '.b'), (('a.' * 48) + 'b')) {
        [IO.File]::WriteAllText($manifest, $base.Replace('org.app', $name))
        Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'host'
    }
    foreach ($version in '01.1','1.01','1','1.2.3','65536.1','1.65536','1.2\n') {
        [IO.File]::WriteAllText($manifest, $base.Replace('1.65535', $version))
        Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'API'
    }
    foreach ($value in '0','-1','1.1','1e5','"1"','null','2147483648') {
        [IO.File]::WriteAllText($manifest, $base.Replace('2147483647', $value))
        Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'build'
    }
    foreach ($cap in 'null','""','"ABC"','"a,b"','"ui-tool"',('"' + ('a' * 49) + '"'),((1..16 | ForEach-Object { '"a' + $_ + '"' }) -join ',')) {
        [IO.File]::WriteAllText($manifest, $base.Replace('"note.read"', $cap))
        Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'capabilit'
    }
    foreach ($badEntry in '../字數.js','/test.js','sub//test.js','..\\test.js','NUL.js','a.js:stream.js','test.html') {
        [IO.File]::WriteAllText($manifest, $base.Replace('字數.js', $badEntry))
        Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'path|cannot find'
    }
    [IO.File]::WriteAllText($manifest, $base)
    [IO.File]::WriteAllText($entry, '  ' + [char]10)
    Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'non-empty'
    [IO.File]::WriteAllBytes($entry, [byte[]]@(0))
    Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } 'NUL'
    [IO.File]::WriteAllBytes($entry, [byte[]]@(192,175))
    Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } '.'
    if (![IO.File]::ReadAllText($package).Equals($raw)) { throw 'A failed build replaced an existing package.' }

    [IO.File]::WriteAllText($manifest, $base.Replace('["note.read","ui-tool"]','[]').Replace('1.65535','0.0').Replace('2147483647','1'))
    [IO.File]::WriteAllText($entry, 'x')
    $null = New-DraculaExtensionPackage $manifest $package
    $available = 49152 - (Get-Item -LiteralPath $package).Length + 1
    [IO.File]::WriteAllText($entry, 'x' * $available)
    $null = New-DraculaExtensionPackage $manifest $package
    $meta = Test-DraculaExtensionPackage $package $pub
    if ($meta.capabilities.Length -or $meta.build -ne 1 -or $meta.api -cne '0.0' -or (Get-Item -LiteralPath $package).Length -ne 49152) {
        throw 'Expected a 48 KiB package with no capabilities.'
    }
    [IO.File]::AppendAllText($entry, 'x')
    Assert-ExtensionRefused { New-DraculaExtensionPackage $manifest $package } '49152'
    [IO.File]::AppendAllText($package, 'x')
    Assert-ExtensionRefused { Test-DraculaExtensionPackage $package $pub } '49152'

    # Exercise both interactive script binding and pwsh -File, whose flag
    # parsing differs. No changes to a valid package on failed invocations.
    $env:DRACULA_EXTENSION_KEY_FILE = Join-Path $work.FullName 'publishing key.pk8'
    [IO.File]::WriteAllText((Join-Path $work.FullName 'my tool.json'), $base)
    [IO.File]::WriteAllText($entry, $scriptText)
    $engine = (Get-Process -Id $PID).Path
    $key = & $engine -NoProfile -File $cli extensions keygen 'publishing key.pk8'
    if ($LASTEXITCODE -or $key -cnotmatch '\A04[0-9a-f]{128}\z') { throw 'Extension CLI key generation failed.' }
    $path = & $engine -NoProfile -File $cli extensions pack 'my tool.json' 'my tool.dext'
    # macOS resolves the system temp directory under /private in the child.
    if ($LASTEXITCODE -or [IO.Path]::GetFileName($path) -cne 'my tool.dext' -or
        ![IO.File]::Exists((Join-Path $work.FullName 'my tool.dext'))) { throw 'Extension CLI signing failed.' }
    $saved = [IO.File]::ReadAllText($path)
    $meta = & $cli extensions verify 'my tool.dext' $key
    if ($meta.id -cne 'org.app.word-count' -or $meta.build -ne 2147483647) { throw 'Extension CLI verification failed.' }
    Assert-ExtensionRefused { & $cli extensions } 'usage'
    Assert-ExtensionRefused { & $cli extensions unknown } 'usage'
    Assert-ExtensionRefused { & $cli extensions keygen --unknown } 'usage'
    Assert-ExtensionRefused { & $cli extensions pack 'my tool.json' } 'usage'
    Assert-ExtensionRefused { & $cli extensions pack 'my tool.json' --unknown.dext } 'usage'
    Assert-ExtensionRefused { & $cli extensions pack 'my tool.json' 'my tool.dext' -Sign } 'usage'
    Assert-ExtensionRefused { & $cli extensions verify 'my tool.dext' $key --unknown } 'usage'
    Assert-ExtensionRefused { & $cli extensions verify 'my tool.dext' $pub } 'signature'
    $PSNativeCommandUseErrorActionPreference = $false
    $errorText = & $engine -NoProfile -File $cli extensions pack 'my tool.json' 'my tool.dext' --unknown 2>&1
    if (!$LASTEXITCODE -or ($errorText -join ' ') -notmatch 'Usage' -or ![IO.File]::ReadAllText($path).Equals($saved)) {
        throw 'Extension CLI did not reject an unknown output flag.'
    }

    $definition = Join-Path $appDir.FullName 'package.blood'
    $output = Join-Path $appDir.FullName 'words.blood'
    $app = @'
Package {
    name: "notes.host"
    entry: "notes.host.main"
    version: "0.1.0"
    caps: []
    deps: []
}
'@
    [IO.File]::WriteAllText($definition, $app)
    [IO.File]::WriteAllText($output, 'namespace notes.host')
    Assert-ExtensionRefused { & $cli extensions embed $path $key $output } 'handwritten'
    if ([IO.File]::ReadAllText($output) -cne 'namespace notes.host') { throw 'Changed a handwritten file.' }
    [IO.File]::Delete($output)
    Assert-ExtensionRefused { & $cli extensions embed $path $key } 'usage'
    Assert-ExtensionRefused { & $cli extensions embed $path $key $definition } 'filename'
    Assert-ExtensionRefused { & $cli extensions embed $path $key 'notes app/My-Tool.blood' } 'filename'
    Assert-ExtensionRefused { & $cli extensions embed $path $pub $output } 'signature'
    if ([IO.File]::Exists($output)) { throw 'Embedded a package without a valid signature.' }
    $link = Join-Path $work.FullName 'linked'
    $kind = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
    $null = New-Item -ItemType $kind -Path $link -Target $appDir.FullName
    try { Assert-ExtensionRefused { & $cli extensions embed $path $key 'linked/words.blood' } 'folder' }
    finally { Remove-Item -LiteralPath $link -Force }
    $null = New-Item -ItemType HardLink -Path $output -Target $entry
    try { Assert-ExtensionRefused { & $cli extensions embed $path $key $output } 'regular' }
    finally { [IO.File]::Delete($output) }
    $null = & $cli extensions embed $path $key $output
    $special = 'let word = "字數 🚆"; // $name $' + '{root} $$ "################### \\ \x2a \u{12} \r\n' +
        [char]13 + [char]10 + [char]13 + [char]9 + [char]7 + [char]0x2028
    [IO.File]::WriteAllText($entry, $special)
    $null = & $cli extensions pack 'my tool.json' $path
    $embedded = & $cli extensions embed $path $key 'notes app/words.blood'
    $source = [IO.File]::ReadAllText($embedded)
    if ($source -cnotmatch '(?m)^namespace notes\.host$' -or $source -cnotmatch '(?m)^const EXTENSION_WORDS: str = "' -or
        $source.Contains([char]13) -or $source.Contains($key) -or !$source.Contains('$$name') -or !$source.Contains('\r\n')) {
        throw 'Unexpected generated Blood source.'
    }
    $original = [IO.File]::ReadAllBytes($path)
    [IO.File]::AppendAllText($path, 'x')
    Assert-ExtensionRefused { & $cli extensions embed $path $key $output } 'signature'
    if (![IO.File]::ReadAllText($output).Equals($source)) { throw 'An invalid package replaced a working extension.' }

    # Compile an independent byte array for comparison after a CRLF checkout.
    if ($Build) {
        $compiler = if ($env:BLOOD_EXE) { $env:BLOOD_EXE } else { 'blood' }
        $expected = $original -join ', '
        $fixture = @"
namespace notes.host
pub fn main() -> u8 { 0u8 }
test "embedded package preserves signed bytes" {
    let expected: Vec<u8> = [$expected]
    assert EXTENSION_WORDS.len() == expected.len()
    for i in 0u64..expected.len() { assert EXTENSION_WORDS.byte(i) == expected[i] }
}
"@
        [IO.File]::WriteAllText($output, $source.Replace([string][char]10, ([string][char]13 + [char]10)))
        [IO.File]::WriteAllText((Join-Path $appDir.FullName 'main.blood'), $fixture)
        $oldToolchain = $env:BLOOD_TOOLCHAIN
        Push-Location -LiteralPath $appDir.FullName
        try {
            $env:BLOOD_TOOLCHAIN = 'local'
            & $compiler test --engine vm --offline
            if ($LASTEXITCODE) { throw 'Embedded extension failed the Blood byte comparison.' }
        } finally {
            $env:BLOOD_TOOLCHAIN = $oldToolchain
            Pop-Location
        }
    }
    Write-Host 'Extension CLI, signing, embedding, metadata, key ownership, tampering and size limits passed.'
} finally {
    $env:DRACULA_EXTENSION_KEY_FILE = $previous
    Pop-Location
    foreach ($name in 'tool.json','字數.js','text.dext','extension.key','other.key','publishing key.pk8','my tool.json','my tool.dext') {
        [IO.File]::Delete((Join-Path $work.FullName $name))
    }
    foreach ($name in 'package.blood','main.blood','words.blood') { [IO.File]::Delete((Join-Path $appDir.FullName $name)) }
    $appDir.Delete()
    $work.Delete()
}
