#Requires -Version 7.0
# Go is only a build-time dependency for applications opting into updates.
function Copy-DraculaUpdaterTools([string]$Destination) {
    $null = New-Item -ItemType Directory -Path "$Destination/updater"
    Copy-Item -LiteralPath "$PSScriptRoot/updates.ps1" -Destination $Destination
    foreach ($name in 'go.mod','config.go','feed.go','notes.go','preferences.go','apply.go','apply_windows.go','apply_darwin.go',
                      'process_windows.go','process_darwin.go','main.go') {
        Copy-Item -LiteralPath "$PSScriptRoot/updater/$name" -Destination "$Destination/updater"
    }
}

function Invoke-DraculaGo([string[]]$Arguments) {
    $go = Get-Command go -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$go) { throw 'Install Go 1.24 or newer to build the optional updater.' }
    $options = @{ GOWORK='off'; GOFLAGS=''; GOTOOLCHAIN='local'; CGO_ENABLED='0'; GOPROXY='off'
        GOOS=if ($IsMacOS) {'darwin'} else {'windows'}
        GOARCH=if ([Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString() -eq 'Arm64') {'arm64'} else {'amd64'} }
    $previous = @{}
    Push-Location -LiteralPath "$PSScriptRoot/updater"
    try {
        foreach ($key in $options.Keys) {
            $previous[$key] = [Environment]::GetEnvironmentVariable($key)
            [Environment]::SetEnvironmentVariable($key,$options[$key])
        }
        & $go.Source @Arguments
        if ($LASTEXITCODE) { throw "Update tool failed (exit $LASTEXITCODE)." }
    } finally {
        foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key,$previous[$key]) }
        Pop-Location
    }
}

function New-DraculaUpdateKey([string]$PrivateFile) {
    $file = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PrivateFile)
    Invoke-DraculaGo @('run','-trimpath','.','keygen',$file)
}

function Get-DraculaUpdateSettings {
    param([string]$Workspace,[string]$Name,[string]$Version,[string]$Platform,[switch]$WebView,[switch]$Sign)
    $path = Join-Path $Workspace 'dracula.updates.json'
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Configure dracula.updates.json before using package --updates.' }
    $file = Get-Item -LiteralPath $path -Force
    if ($file.LinkType -or $file.Length -gt 8192) { throw 'Expected a regular update configuration of at most 8 KiB.' }
    $cfg = [Text.Json.JsonDocument]::Parse([IO.File]::ReadAllText($path),[Text.Json.JsonDocumentOptions]::new())
    $fields = @{}
    try {
        foreach ($prop in $cfg.RootElement.EnumerateObject()) {
            if ($prop.Name -cnotin 'id','channel','feed','publicKey','changelog' -or $fields.ContainsKey($prop.Name) -or
                $prop.Value.ValueKind -ne 'String' -or !$prop.Value.GetString()) {
                throw 'Expected unique string values for id, channel, feed, publicKey and optional changelog.'
            }
            $fields[$prop.Name] = $prop.Value.GetString()
        }
    } finally { $cfg.Dispose() }
    foreach ($required in 'id','channel','feed','publicKey') {
        if (!$fields.ContainsKey($required)) { throw "Missing update setting $required." }
    }
    # Explicit opt-in keeps the original signed JSON for older installations.
    # The changelog is a packaging input. Its path never enters the helper.
    $changelog = $null
    if ($fields.ContainsKey('changelog')) {
        $changelog = [IO.Path]::GetFullPath($Workspace)
        foreach ($part in $fields.changelog -split '[/\\]') {
            if (!$part -or $part -in '.','..' -or $part.Contains(':') -or $part.TrimEnd(' ','.') -cne $part) {
                throw 'Use a project-relative changelog path without traversal.'
            }
            $item = Get-Item -LiteralPath (Join-Path $changelog $part) -Force -ErrorAction Stop
            if ($item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw 'Use a changelog inside this project without symbolic links.'
            }
            $changelog = $item.FullName
        }
        if ($item.PSIsContainer -or $item.Length -gt 1MB) { throw 'Expected a changelog file of at most 1 MiB.' }
    }
    if ($env:DRACULA_BUNDLE_ID -and $fields.id -cne $env:DRACULA_BUNDLE_ID) { throw 'Update id differs from DRACULA_BUNDLE_ID.' }
    if (!$env:DRACULA_UPDATE_KEY_FILE -or ![IO.Path]::IsPathFullyQualified($env:DRACULA_UPDATE_KEY_FILE) -or
        !(Test-Path -LiteralPath $env:DRACULA_UPDATE_KEY_FILE -PathType Leaf)) {
        throw 'Set DRACULA_UPDATE_KEY_FILE to the absolute path of the private update key.'
    }
    $config = [ordered]@{ID=$fields.id; Name=$Name; Version=$Version; Channel=$fields.channel
        Feed=$fields.feed.Replace('{platform}',$Platform); PublicKey=$fields.publicKey; WebView=[bool]$WebView; Signed=[bool]$Sign}
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($config | ConvertTo-Json -Compress)))
    Invoke-DraculaGo @('run','-trimpath','.','validate',$encoded)
    return @{ Identifier=$fields.id; Encoded=$encoded; PrivateFile=$env:DRACULA_UPDATE_KEY_FILE; Changelog=$changelog }
}

function New-DraculaUpdater([hashtable]$Settings, [string]$OutputFile) {
    $flags = "-s -w -X main.embedded=$($Settings.Encoded)"
    Invoke-DraculaGo @('build','-buildvcs=false','-trimpath','-ldflags',$flags,'-o',$OutputFile,'.')
    if (!(Test-Path -LiteralPath $OutputFile -PathType Leaf)) { throw 'Missing updater executable.' }
}

function New-DraculaUpdateManifest([hashtable]$Settings,[string]$Archive,[string]$OutputFile) {
    $arguments = @('run','-trimpath','.','sign',$Settings.Encoded,$Settings.PrivateFile,$Archive,$OutputFile)
    if ($Settings.Changelog) { $arguments += $Settings.Changelog }
    Invoke-DraculaGo $arguments
    if (!(Test-Path -LiteralPath $OutputFile -PathType Leaf)) { throw 'Missing signed update metadata.' }
}
