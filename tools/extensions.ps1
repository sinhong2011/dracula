#Requires -Version 7.3
# The signed header has six LF-terminated fields. Preserve the remaining
# UTF-8 script bytes, including CRLF and final newlines, without evaluating it.
function Read-DraculaExtensionFile([string]$Path, [int]$Limit) {
    $file = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($file.PSProvider.Name -ne 'FileSystem' -or $file.PSIsContainer -or $file.LinkType -or
        ($file.Attributes -band [IO.FileAttributes]'Device,ReparsePoint') -or
        (!$IsWindows -and ($file.UnixStat.ItemType -ne 'File' -or $file.UnixStat.HardlinkCount -ne 1))) {
        throw "Expected a regular extension file at '$Path'."
    }
    if (!$file.Length -or $file.Length -gt $Limit) { throw "Expected 1 to $Limit bytes in '$Path'." }
    $bytes = [byte[]]::new($file.Length)
    $stream = [IO.File]::OpenRead($file.FullName)
    try {
        $stream.ReadExactly($bytes, 0, $bytes.Length)
        if ($stream.ReadByte() -ne -1) { throw "Extension file changed while reading '$Path'." }
    } finally { $stream.Dispose() }
    return ,$bytes
}

function New-DraculaExtensionKey {
    [CmdletBinding()]
    param([string]$PrivateFile)
    $ErrorActionPreference = 'Stop'
    if (!$PrivateFile -or $PrivateFile.StartsWith('-')) { throw 'Expected a private key path.' }
    $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PrivateFile)
    if ($target -match '\.dext\z') { throw 'Use a separate private key file outside the package directory.' }
    $options = [IO.FileStreamOptions]@{ Mode = 'CreateNew'; Access = 'Write'; Share = 'None' }
    if (!$IsWindows) { $options.UnixCreateMode = [IO.UnixFileMode]'UserRead,UserWrite' }
    $key = [Security.Cryptography.ECDsa]::Create([Security.Cryptography.ECCurve+NamedCurves]::nistP256)
    try {
        $point = $key.ExportParameters($false).Q
        $secret = $key.ExportPkcs8PrivateKey()
        try {
            $stream = [IO.File]::Open($target, $options)
            try { $stream.Write($secret, 0, $secret.Length) } finally { $stream.Dispose() }
        } finally { [Array]::Clear($secret) }
        return '04' + [Convert]::ToHexString($point.X).ToLowerInvariant() + [Convert]::ToHexString($point.Y).ToLowerInvariant()
    } finally { $key.Dispose() }
}

function Assert-DraculaExtensionHeader([string]$App, [string]$Id, [string]$Api, [string]$Build, [string[]]$Capabilities) {
    foreach ($name in $App, $Id) {
        if ($name.Length -gt 96 -or !$name.Contains('.')) { throw 'Expected dotted lowercase host and extension IDs up to 96 characters.' }
        foreach ($label in $name.Split('.')) {
            if ($label -cnotmatch '\A[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\z') { throw 'Invalid host or extension ID label.' }
        }
    }
    if ($Api -cnotmatch '\A(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\z' -or
        [int]$Matches[1] -gt 65535 -or [int]$Matches[2] -gt 65535) { throw 'Expected API major.minor with values up to 65535.' }
    if ($Build -cnotmatch '\A[1-9][0-9]{0,9}\z' -or [long]$Build -gt 2147483647) { throw 'Expected build from 1 to 2147483647.' }
    if ($Capabilities.Length -gt 16) { throw 'Expected up to 16 extension capabilities.' }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($name in $Capabilities) {
        if ($name -cnotmatch '\A[a-z][a-z0-9.-]{0,47}\z' -or !$seen.Add($name)) { throw 'Invalid or duplicate extension capability.' }
    }
}

function New-DraculaExtensionPackage {
    [CmdletBinding()]
    param([string]$Manifest, [string]$OutputFile)
    $ErrorActionPreference = 'Stop'
    if (!$Manifest -or !$OutputFile -or $Manifest.StartsWith('-') -or $OutputFile.StartsWith('-')) {
        throw 'Expected a manifest path and .dext output path.'
    }
    $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputFile)
    if ($target -notmatch '\.dext\z') { throw 'Expected a .dext output file.' }
    $privateFile = $env:DRACULA_EXTENSION_KEY_FILE
    if (!$privateFile -or ![IO.Path]::IsPathFullyQualified($privateFile) -or $privateFile -match '\.dext\z') {
        throw 'Set DRACULA_EXTENSION_KEY_FILE to the absolute path of your extension private key.'
    }
    $utf8 = [Text.UTF8Encoding]::new($false, $true)
    $json = $utf8.GetString((Read-DraculaExtensionFile $Manifest 8KB))
    if ($json[0] -eq [char]0xfeff) { $json = $json.Substring(1) }
    $doc = [Text.Json.JsonDocument]::Parse($json)
    try {
        $fields = @{}
        foreach ($prop in $doc.RootElement.EnumerateObject()) {
            if ($prop.Name -cnotmatch '\A(?:host|id|api|build|capabilities|entry)\z' -or $fields.ContainsKey($prop.Name)) {
                throw 'Expected host, id, api, build, capabilities and entry exactly once.'
            }
            $fields[$prop.Name] = $prop.Value
        }
        if ($fields.Count -ne 6) { throw 'Incomplete extension manifest.' }
        $app = $fields.host.GetString()
        $id = $fields.id.GetString()
        $api = $fields.api.GetString()
        $build = $fields.build.GetRawText()
        $caps = [string[]]@(
            foreach ($item in $fields.capabilities.EnumerateArray()) {
                if ($item.ValueKind -ne 'String') { throw 'Each capability must be a string.' }
                $item.GetString()
            }
        )
        $entry = $fields.entry.GetString()
    } finally { $doc.Dispose() }
    Assert-DraculaExtensionHeader $app $id $api $build $caps

    if ($entry -cnotmatch '\.js\z') { throw 'Expected a relative .js entry path.' }
    $file = (Get-Item -LiteralPath $Manifest -Force).Directory
    foreach ($part in $entry.Split('/')) {
        if ($file -isnot [IO.DirectoryInfo] -or !$part -or $part -match '[\x00-\x1f\x7f\\:*?"<>|]|[ .]\z' -or
            $part -match '\A(?:CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|(?:COM|LPT)[0-9¹²³]) *(?:\.|\z)') {
            throw 'Invalid extension entry path.'
        }
        $file = Get-Item -LiteralPath ([IO.Path]::Combine($file.FullName, $part)) -Force
        if ($file.LinkType -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Linked extension entry path.' }
    }
    $script = $utf8.GetString((Read-DraculaExtensionFile $file.FullName 48KB))
    if ([string]::IsNullOrWhiteSpace($script)) { throw 'Expected a non-empty extension script.' }
    if ($script.Contains([char]0)) { throw 'Unexpected NUL in extension script.' }
    $payload = $utf8.GetBytes((@('dracula-extension-v1',$app,$id,$api,$build,($caps -join ','),$script) -join [char]10))
    if ($payload.Length + 129 -gt 48KB) { throw 'Extension exceeds 49152 bytes including the signed header.' }
    $key = [Security.Cryptography.ECDsa]::Create()
    try {
        $secret = Read-DraculaExtensionFile $privateFile 4KB
        try {
            $n = 0
            $key.ImportPkcs8PrivateKey($secret, [ref]$n)
            if ($n -ne $secret.Length -or $key.ExportParameters($false).Curve.Oid.Value -ne '1.2.840.10045.3.1.7') {
                throw 'Expected a P-256 PKCS#8 private key.'
            }
        } finally { [Array]::Clear($secret) }
        $sig = $key.SignData($payload, [Security.Cryptography.HashAlgorithmName]::SHA256,
            [Security.Cryptography.DSASignatureFormat]::IeeeP1363FixedFieldConcatenation)
    } finally { $key.Dispose() }
    $prefix = $utf8.GetBytes([Convert]::ToHexString($sig).ToLowerInvariant() + [char]10)
    $stage = $target + '.' + [guid]::NewGuid().ToString('N')
    $stream = [IO.File]::Open($stage, 'CreateNew', 'Write', 'None')
    try {
        try {
            $stream.Write($prefix, 0, $prefix.Length)
            $stream.Write($payload, 0, $payload.Length)
        } finally { $stream.Dispose() }
        [IO.File]::Move($stage, $target, $true)
    } finally { [IO.File]::Delete($stage) }
    return $target
}

function Test-DraculaExtensionPackage {
    [CmdletBinding()]
    param([string]$Package, [string]$PublicKey, [switch]$AsText)
    $ErrorActionPreference = 'Stop'
    if ($PublicKey -cnotmatch '\A04[a-f0-9]{128}\z') { throw 'Expected an uncompressed lowercase P-256 public key.' }
    $utf8 = [Text.UTF8Encoding]::new($false, $true)
    $text = $utf8.GetString((Read-DraculaExtensionFile $Package 48KB))
    if ($text -cnotmatch '\A[0-9a-f]{128}\n' -or $text.Contains([char]0)) { throw 'Invalid extension signature header or NUL byte.' }
    $payload = $text.Substring(129)
    $params = [Security.Cryptography.ECParameters]@{
        Curve = [Security.Cryptography.ECCurve+NamedCurves]::nistP256
        Q = [Security.Cryptography.ECPoint]@{
            X = [Convert]::FromHexString($PublicKey.Substring(2, 64))
            Y = [Convert]::FromHexString($PublicKey.Substring(66))
        }
    }
    $key = [Security.Cryptography.ECDsa]::Create($params)
    try {
        if (!$key.VerifyData($utf8.GetBytes($payload), [Convert]::FromHexString($text.Substring(0, 128)),
            [Security.Cryptography.HashAlgorithmName]::SHA256,
            [Security.Cryptography.DSASignatureFormat]::IeeeP1363FixedFieldConcatenation)) {
            throw 'Invalid extension signature.'
        }
    } finally { $key.Dispose() }
    $parts = $payload.Split([char]10, 7)
    if ($parts.Length -ne 7 -or !$parts[0].Equals('dracula-extension-v1') -or [string]::IsNullOrWhiteSpace($parts[6])) {
        throw 'Invalid extension payload.'
    }
    $caps = [string[]]@()
    if ($parts[5].Length) { $caps = $parts[5].Split(',') }
    Assert-DraculaExtensionHeader $parts[1] $parts[2] $parts[3] $parts[4] $caps
    if ($AsText) { return $text }
    [pscustomobject]@{ host = $parts[1]; id = $parts[2]; api = $parts[3]; build = [int]$parts[4]; capabilities = $caps }
}

function New-DraculaEmbeddedExtension {
    [CmdletBinding()]
    param([string]$Package, [string]$PublicKey, [string]$OutputFile)
    $ErrorActionPreference = 'Stop'
    $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputFile)
    $name = [IO.Path]::GetFileName($target)
    if ($name -cnotmatch '\A[a-z][a-z0-9_]*\.blood\z' -or
        $name -match '\A(?:package|con|prn|aux|nul|(?:com|lpt)[0-9])\.blood\z') {
        throw 'Expected a lowercase Blood output filename such as words.blood.'
    }
    $constant = 'EXTENSION_' + [IO.Path]::GetFileNameWithoutExtension($name).ToUpperInvariant()
    $folder = Get-Item -LiteralPath ([IO.Path]::GetDirectoryName($target)) -Force
    if ($folder -isnot [IO.DirectoryInfo] -or $folder.LinkType -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Expected a regular extension output folder.'
    }
    $utf8 = [Text.UTF8Encoding]::new($false, $true)
    $definition = $utf8.GetString((Read-DraculaExtensionFile (Join-Path $folder.FullName 'package.blood') 64KB))
    if ($definition -cnotmatch '(?m)^\s*entry:\s*"([a-zA-Z_][a-zA-Z0-9_]*(?:\.[a-zA-Z_][a-zA-Z0-9_]*)*)\.main"') {
        throw 'Expected a package entry of the form "name.main".'
    }
    $namespace = $Matches[1]
    $marker = '// Generated by Dracula from a signed .dext package. Do not edit.'
    $existing = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
    if ($existing) {
        $old = $utf8.GetString((Read-DraculaExtensionFile $target 320KB)).Replace(([string][char]13 + [char]10), [string][char]10)
        if (!$old.StartsWith($marker + [char]10, [StringComparison]::Ordinal)) {
            throw "Refusing to overwrite a handwritten file at $target."
        }
    }
    # Use the verified snapshot itself. Escape newlines so source checkout
    # conversions cannot change any signed byte. Blood spells a literal $ as $$.
    $text = Test-DraculaExtensionPackage $Package $PublicKey -AsText
    $literal = $text.Replace('\','\\').Replace('"','\"').Replace('$','$$')
    $literal = $literal.Replace([string][char]13,'\r').Replace([string][char]10,'\n').Replace([string][char]9,'\t')
    $literal = [regex]::Replace($literal, '[\x00-\x1f\x7f\u2028\u2029]', {
        param($match)
        '\u{' + ([int]$match.Value[0]).ToString('x') + '}'
    })
    $source = @($marker, "namespace $namespace", '', ('const ' + $constant + ': str = "' + $literal + '"'), '') -join [char]10
    if ($existing -and $old.Equals($source)) { return $target }
    $stage = $target + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    $stream = [IO.File]::Open($stage, 'CreateNew', 'Write', 'None')
    try {
        try {
            $bytes = $utf8.GetBytes($source)
            $stream.Write($bytes, 0, $bytes.Length)
        } finally { $stream.Dispose() }
        [IO.File]::Move($stage, $target, [bool]$existing)
    } finally { [IO.File]::Delete($stage) }
    return $target
}
