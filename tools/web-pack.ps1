#Requires -Version 7.0
# Read only declared local files. The caller owns wrapper generation and
# must also check its final document size against AppPage.trusted's limit.
function Read-DraculaWebPack {
    param([Parameter(Mandatory)][string]$Root)
    $ErrorActionPreference = 'Stop'
    $workspace = Get-Item -LiteralPath $Root -Force
    if (!$workspace.PSIsContainer -or $workspace.PSProvider.Name -ne 'FileSystem' -or
        $workspace.LinkType -or ($workspace.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Expected a regular WebUI workspace directory.'
    }
    $files = [Collections.Generic.List[string]]::new()
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $utf8 = [Text.UTF8Encoding]::new($false, $true)
    $ignoreCase = [Text.RegularExpressions.RegexOptions]'IgnoreCase,CultureInvariant'
    $budget = @{ Source = 512KB; Output = 512KB }
    $images = @{
        '.png' = 'image/png'; '.gif' = 'image/gif'; '.jpg' = 'image/jpeg'; '.jpeg' = 'image/jpeg'
        '.svg' = 'image/svg+xml'; '.webp' = 'image/webp'; '.avif' = 'image/avif'
    }

    function Read-PackFile([string]$Relative, [string]$Kind) {
        if ($Kind -ne 'manifest' -and !$Relative.StartsWith('web/', [StringComparison]::Ordinal)) {
            throw "Expected a workspace-relative path under web/ for $Kind."
        }
        if (!$seen.Add($Relative)) { throw "Duplicate WebUI file '$Relative'." }
        if ($files.Count -gt 128) { throw 'WebUI exceeds 128 files.' }
        $files.Add($Relative)
        $entry = $workspace
        foreach ($part in $Relative.Split('/')) {
            # Reject device names, drive paths, alternate streams, backslash
            # traversal, empty components and Windows normalization aliases.
            if (!$part -or $part -match '[\x00-\x1f\x7f\\:*?"<>|]|[ .]\z' -or
                [regex]::IsMatch($part, '\A(?:CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|(?:COM|LPT)[0-9¹²³]) *(?:\.|\z)', $ignoreCase)) {
                throw "Invalid WebUI path '$Relative'."
            }
            if (!$entry.PSIsContainer) { throw "Expected a directory in '$Relative'." }
            $entry = Get-Item -LiteralPath ([IO.Path]::Combine($entry.FullName, $part)) -Force
            if ($entry.LinkType -or ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw "Refusing linked WebUI path '$Relative'."
            }
        }
        # UnixMode formats some named pipes with a leading dash. Consult
        # stat directly before opening anything so a FIFO cannot block dev.
        if ($entry.PSIsContainer -or ($entry.Attributes -band [IO.FileAttributes]::Device) -or
            (!$IsWindows -and ($entry.UnixStat.ItemType -ne 'File' -or $entry.UnixStat.HardlinkCount -ne 1))) {
            throw "Expected a regular WebUI file at '$Relative'."
        }
        $limit = if ($Kind -eq 'manifest') { 64KB } else { $budget.Source }
        if ($entry.Length -gt $limit) { throw "WebUI $Kind exceeds its byte budget at '$Relative'." }
        # Bound the actual read too. Reject files changed during the snapshot.
        $bytes = [byte[]]::new($entry.Length)
        $stream = [IO.File]::OpenRead($entry.FullName)
        try {
            $at = 0
            while ($at -lt $bytes.Length) {
                $n = $stream.Read($bytes, $at, $bytes.Length - $at)
                if (!$n) { throw "WebUI file changed while reading '$Relative'." }
                $at += $n
            }
            if ($stream.ReadByte() -ne -1) { throw "WebUI file changed while reading '$Relative'." }
        } finally { $stream.Dispose() }
        if ($Kind -ne 'manifest') { $budget.Source -= $bytes.Length }
        if ($Kind -eq 'asset') {
            $mime = $images[$entry.Extension]
            if (!$mime -or !$bytes.Length) { throw "Expected a non-empty WebUI image at '$Relative'." }
            return "data:$mime;base64," + [Convert]::ToBase64String($bytes)
        }
        try { $value = $utf8.GetString($bytes) }
        catch { throw "Expected UTF-8 text at '$Relative'." }
        if ($value.Contains([char]0)) { throw "Unexpected NUL in '$Relative'." }
        if ($value.StartsWith([string][char]0xfeff, [StringComparison]::Ordinal)) { $value = $value.Substring(1) }
        return $value.Replace([string][char]13 + [char]10, [string][char]10).Replace([char]13, [char]10)
    }

    function Read-PackMap($Element, [string]$Location) {
        if ($Element.ValueKind -ne 'Object') { throw "Expected an object at $Location." }
        $map = [Collections.Generic.SortedDictionary[string,Text.Json.JsonElement]]::new([StringComparer]::Ordinal)
        foreach ($prop in $Element.EnumerateObject()) {
            if ($prop.Name -cnotmatch '\A[A-Za-z][A-Za-z0-9_.-]{0,95}\z') { throw "Invalid key at $Location." }
            if ($map.ContainsKey($prop.Name)) { throw "Duplicate key at $Location.$($prop.Name)." }
            $map.Add($prop.Name, $prop.Value)
        }
        return $map
    }

    function Read-PackList($Element, [string]$Key, [string]$Separator) {
        if ($Element.ValueKind -ne 'Array') { throw "Expected an array at $Key." }
        $parts = foreach ($path in $Element.EnumerateArray()) {
            if ($path.ValueKind -ne 'String') { throw "Expected a file path in $Key." }
            Read-PackFile $path.GetString() $Key
        }
        return ($parts -join $Separator)
    }

    function Expand-PackImages([string]$Text) {
        # Charge for every occurrence before appending. A small input with
        # many references to the same large image must not exhaust memory.
        $budget.Output -= $utf8.GetByteCount($Text)
        $out = [Text.StringBuilder]::new()
        $at = 0
        while (($pos = $Text.IndexOf('{{asset:', $at, [StringComparison]::Ordinal)) -ge 0) {
            $end = $Text.IndexOf('}}', $pos + 8, [StringComparison]::Ordinal)
            if ($end -lt 0) { throw 'Unclosed WebUI asset placeholder.' }
            $key = $Text.Substring($pos + 8, $end - $pos - 8)
            if (!$urls.ContainsKey($key)) { throw "Unknown WebUI asset '$key'." }
            $data = $urls[$key]
            $budget.Output -= $data.Length - ($end + 2 - $pos)
            if ($budget.Output -lt 0) { throw 'Expanded WebUI exceeds 512 KiB.' }
            [void]$out.Append($Text, $at, $pos - $at).Append($data)
            $at = $end + 2
        }
        if ($budget.Output -lt 0) { throw 'Expanded WebUI exceeds 512 KiB.' }
        return $out.Append($Text, $at, $Text.Length - $at).ToString()
    }

    $manifest = Read-PackFile 'dracula.web.json' 'manifest'
    $document = [Text.Json.JsonDocument]::Parse($manifest)
    try {
        $config = Read-PackMap $document.RootElement 'dracula.web.json'
        $required = 'version','html','styles','scripts'
        foreach ($key in $config.psbase.Keys) {
            if ($key -cnotin $required -and $key -cne 'assets') { throw "Unknown key in dracula.web.json '$key'." }
        }
        foreach ($key in $required) {
            if (!$config.ContainsKey($key)) { throw "Missing $key in dracula.web.json." }
        }
        if ($config['version'].GetRawText() -cne '1') { throw 'Expected dracula.web.json version 1.' }
        if ($config['html'].ValueKind -ne 'String') { throw 'Expected an HTML fragment path.' }
        $html = Read-PackFile $config['html'].GetString() 'html'
        if ([string]::IsNullOrWhiteSpace($html)) { throw 'Expected a non-empty HTML fragment.' }
        if ([regex]::IsMatch($html, '<\s*/?\s*(?:script|style)(?=[\s/>]|\z)', $ignoreCase)) {
            throw 'Move script and style tags out of the HTML fragment and declare their files in dracula.web.json.'
        }
        $lf = [string][char]10
        $css = Read-PackList $config['styles'] 'styles' $lf
        $js = Read-PackList $config['scripts'] 'scripts' "$lf;$lf"
        if ($css.Contains('</style', [StringComparison]::OrdinalIgnoreCase) -or
            $js.Contains('</script', [StringComparison]::OrdinalIgnoreCase)) { throw 'Unsafe closing tag in WebUI styles or scripts.' }
        $urls = [Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
        if ($config.ContainsKey('assets')) {
            $assets = Read-PackMap $config['assets'] 'assets'
            foreach ($asset in $assets.GetEnumerator()) {
                if ($asset.Value.ValueKind -ne 'String') { throw "Expected a file path at assets.$($asset.Key)." }
                $urls.Add($asset.Key, (Read-PackFile $asset.Value.GetString() 'asset'))
            }
        }
        $budget.Output -= $utf8.GetByteCount($js)
        [pscustomobject]@{
            Html = Expand-PackImages $html
            Css = Expand-PackImages $css
            Js = $js
            Files = $files.ToArray()
        }
    } finally { $document.Dispose() }
}
