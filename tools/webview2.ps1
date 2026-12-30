#Requires -Version 7.0
# Run in the same x64 developer shell as Blood BEFORE building dracula.web.
# Supply -Destination to stage the signed loader alongside the executable.
[CmdletBinding()]
param([string]$Destination, [switch]$Offline)

& {
    $ErrorActionPreference = 'Stop'
    if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64') {
        throw 'The WebView2 setup helper currently targets Windows x64.'
    }
    $version = '1.0.4402.50'
    $cache = Join-Path $env:LOCALAPPDATA 'Dracula\sdk\webview2'
    $sdk = Join-Path $cache $version
    $header = Join-Path $sdk 'build\native\include\WebView2.h'
    $loader = Join-Path $sdk 'build\native\x64\WebView2Loader.dll'
    $license = Join-Path $sdk 'LICENSE.txt'
    $notice = Join-Path $sdk 'NOTICE.txt'
    $expected = @{
        $header = '048394849ECBB20F1C60F1F6ADFE08D0B78BF9AB17D22193F8876D911DB2B17D'
        $loader = 'AAB9CEDC175F7C4173A864E4D8B5708CCDE7A2BD5FD07EA7365E85944E6AAFF3'
        $license = '0AF8F1B807512AAE39C2AC1AA4D0CAE65CABECB6FD554B8439A5162A0D6ECA55'
        $notice = '106423785C5B7EBA0A8E61D1837F2132E9C828E20AD530F565D981C1DF60DD90'
    }
    if (!(Test-Path -LiteralPath $header) -or !(Test-Path -LiteralPath $loader)) {
        $null = [IO.Directory]::CreateDirectory($cache)
        $zip = Join-Path $cache "$version.zip"
        $uri = "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$version/microsoft.web.webview2.$version.nupkg"
        if (!(Test-Path -LiteralPath $zip)) {
            if ($Offline) { throw 'WebView2 SDK is not cached. Build the project once online before using --offline.' }
            Invoke-WebRequest -Uri $uri -OutFile $zip -TimeoutSec 90
        }
        if ((Get-FileHash -LiteralPath $zip).Hash -ne 'CE932A5FC2E49A050839434EEC3D31F8FF0B7CB8E2FFCC79CB541B256F4B1F2B') {
            throw "Unexpected WebView2 SDK archive hash. Check $zip before retrying."
        }
        Expand-Archive -LiteralPath $zip -DestinationPath $sdk -Force
    }
    foreach ($item in $expected.GetEnumerator()) {
        if ((Get-FileHash -LiteralPath $item.Key).Hash -ne $item.Value) {
            throw "Unexpected WebView2 SDK file at $($item.Key)"
        }
    }
    $include = Split-Path -Parent $header
    if (($env:INCLUDE -split ';')[0] -ne $include) { $env:INCLUDE = "$include;$env:INCLUDE" }
    $env:DRACULA_WEBVIEW2_SDK = $sdk
    $env:DRACULA_WEBVIEW2_LOADER = $loader
    if ($Destination) {
        $Destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
        $null = [IO.Directory]::CreateDirectory($Destination)
        $assets = @{ $loader='WebView2Loader.dll'; $license='WebView2-LICENSE.txt'; $notice='WebView2-NOTICE.txt' }
        foreach ($asset in $assets.GetEnumerator()) {
            $target = Join-Path $Destination $asset.Value
            if (Test-Path -LiteralPath $target) {
                $item = Get-Item -Force -LiteralPath $target
                if ($item.LinkType -or $item.PSIsContainer) { throw "Expected a regular file at $target." }
                # A running dev preview can still have the verified DLL open.
                if ((Get-FileHash -LiteralPath $target).Hash -eq $expected[$asset.Key]) { continue }
            }
            Copy-Item -LiteralPath $asset.Key -Destination $target -Force
        }
    }
}
