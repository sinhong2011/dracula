#Requires -Version 7.0
# Read the complete, deliberately small Blood data-contract language. This
# file has no I/O or build dependencies. Unknown declarations are errors.
function Read-DraculaContract([string]$Source) {
    if ($Source.Length -gt 65536 -or [Text.UTF8Encoding]::new($false, $true).GetByteCount($Source) -gt 65536) {
        throw 'Blood contract exceeds 65536 UTF-8 bytes.'
    }
    if ($Source.Contains([char]0)) { throw 'NUL in Blood contract.' }
    $text = $Source.Replace("`r`n", "`n").Replace("`r", "`n")
    $records = [Collections.Generic.SortedDictionary[string,object]]::new([StringComparer]::Ordinal)
    $copies = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $primitives = 'i64','u64','f64','str','bool'
    $keywords = 'priv','let','mut','move','if','else','namespace','for','continue','break','while',
        'struct','enum','test','loop','match','fn','return','const','true','false','self','requires','ensures','region','recur'

    # \G anchors each match at the exact cursor. Only whitespace and line
    # comments may disappear, and newlines still separate fields and derives.
    $lexer = [regex]'\G((?>[ \t\n]+|//[^\n]*)*)([A-Za-z][A-Za-z0-9_]*|.|\z)'
    $cursor = @{ Next = 0; Line = 1 }
    function Move-Token {
        $token = $lexer.Match($text, $cursor.Next)
        if (!$token.Success) { throw "Invalid token at line $($cursor.Line)." }
        $gap = $token.Groups[1].Value
        $cursor.NewLine = $gap.Contains("`n")
        if ($cursor.NewLine) { $cursor.Line += [regex]::Matches($gap, '\n').Count }
        $cursor.Next += $token.Length
        $cursor.Token = $token.Groups[2].Value
    }
    function Confirm-Token([string]$Expected) {
        if (!$cursor.Token.Equals($Expected, [StringComparison]::Ordinal)) {
            throw "Expected '$Expected' at line $($cursor.Line), found '$($cursor.Token)'."
        }
        Move-Token
    }
    function Read-Name {
        $name = $cursor.Token
        if ($name -cnotmatch '\A[A-Za-z][A-Za-z0-9_]*\z' -or $name -cin $keywords) {
            throw "Invalid identifier '$name' at line $($cursor.Line)."
        }
        Move-Token
        return $name
    }
    function Read-Separator([string]$End) {
        if ($cursor.Token -ceq ',') { Move-Token }
        elseif ($cursor.Token -cne $End -and !$cursor.NewLine) {
            throw "Expected comma, newline or '$End' at line $($cursor.Line)."
        }
    }
    function Read-FieldType {
        $prefix = ''
        $levels = 0
        while ($cursor.Token -cin 'Option','Vec') {
            if (++$levels -gt 14) { throw 'Contract type depth exceeds 16.' }
            $outer = $cursor.Token
            $prefix += "$outer<"
            Move-Token
            Confirm-Token '<'
            if ($outer -ceq 'Option' -and $cursor.Token -ceq 'Option') {
                throw 'Direct Option<Option<T>> has an ambiguous JSON null.'
            }
        }
        $leaf = Read-Name
        if ($leaf -cnotin $primitives -and $leaf -cnotmatch '\A[A-Z][A-Za-z0-9]*\z') {
            throw "Unsupported Blood type '$leaf' at line $($cursor.Line)."
        }
        for ($i = 0; $i -lt $levels; ++$i) { Confirm-Token '>' }
        return $prefix + $leaf + ('>' * $levels)
    }

    Move-Token
    Confirm-Token 'namespace'
    $parts = [Collections.Generic.List[string]]::new()
    $parts.Add((Read-Name))
    while ($cursor.Token -ceq '.') { Move-Token; $parts.Add((Read-Name)) }
    if ($cursor.Token -ceq ';') { Move-Token }
    elseif (!$cursor.NewLine -and $cursor.Token) { throw "Expected newline after namespace at line $($cursor.Line)." }

    while ($cursor.Token) {
        Confirm-Token '@'
        Confirm-Token 'derive'
        Confirm-Token '('
        $copy = $json = $false
        while ($cursor.Token -cne ')') {
            if ($cursor.Token -ceq 'Copy' -and !$copy) {
                $copy = $true
                Move-Token
            } elseif ($cursor.Token -ceq 'std' -and !$json) {
                $json = $true
                Move-Token
                Confirm-Token '.'
                Confirm-Token 'Json'
            } else { throw "Unknown or duplicate derive '$($cursor.Token)' at line $($cursor.Line)." }
            Read-Separator ')'
        }
        if (!$json) { throw "Missing std.Json derive at line $($cursor.Line)." }
        Move-Token
        if ($cursor.Token -ceq 'pub') { Move-Token }
        Confirm-Token 'struct'
        $record = Read-Name
        if ($record -cnotmatch '\A[A-Z][A-Za-z0-9]*\z' -or $record -cin 'Option','Vec') {
            throw "Invalid contract record name '$record'."
        }
        if ($records.ContainsKey($record)) { throw "Duplicate record '$record'." }
        if ($records.psbase.Count -ge 128) { throw 'Contract exceeds 128 records.' }
        $fields = [Collections.Generic.SortedDictionary[string,string]]::new([StringComparer]::Ordinal)
        Confirm-Token '{'
        while ($cursor.Token -cne '}') {
            $field = Read-Name
            if ($field -ceq 'pub' -and $cursor.Token -cne ':') { $field = Read-Name }
            if ($fields.ContainsKey($field)) { throw "Duplicate field '$record.$field'." }
            if ($fields.psbase.Count -ge 64) { throw "Record '$record' exceeds 64 fields." }
            Confirm-Token ':'
            $fields.Add($field, (Read-FieldType))
            Read-Separator '}'
        }
        Move-Token
        $records.Add($record, $fields)
        if ($copy) { [void]$copies.Add($record) }
    }
    if (!$records.psbase.Count) { throw 'Missing contract records.' }

    # Resolve forward references after reading every declaration. Memoize the
    # longest path per record so shared subtrees cannot multiply traversal.
    $visiting = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $heights = [Collections.Generic.Dictionary[string,int]]::new([StringComparer]::Ordinal)
    function Measure-Record([string]$Name, [int]$Depth) {
        if ($Depth -gt 16) { throw 'Contract type depth exceeds 16.' }
        if ($heights.ContainsKey($Name)) { return $heights[$Name] }
        if (!$visiting.Add($Name)) { throw "Cyclic contract type '$Name'." }
        $height = 1
        foreach ($entry in $records[$Name].GetEnumerator()) {
            $shape = $entry.Value
            $wrappers = [regex]::Matches($shape, '<').Count
            $leaf = $shape.TrimEnd('>').Substring($shape.LastIndexOf('<') + 1)
            $child = 1
            if ($leaf -cnotin $primitives) {
                if (!$records.ContainsKey($leaf)) { throw "Unknown type '$leaf' at $Name.$($entry.Key)." }
                $child = Measure-Record $leaf ($Depth + 1 + $wrappers)
            }
            if ($copies.Contains($Name) -and ($shape.Contains('Vec<') -or $leaf -ceq 'str' -or
                ($leaf -cnotin $primitives -and !$copies.Contains($leaf)))) {
                throw "Field $Name.$($entry.Key) cannot derive Copy from '$shape'."
            }
            $height = [Math]::Max($height, 1 + $wrappers + $child)
            if ($height -gt 16) { throw 'Contract type depth exceeds 16.' }
        }
        [void]$visiting.Remove($Name)
        $heights.Add($Name, $height)
        return $height
    }
    foreach ($key in $records.psbase.Keys) { $null = Measure-Record $key 1 }
    return [pscustomobject]@{ Namespace = $parts -join '.'; Records = $records }
}
