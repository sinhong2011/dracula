#Requires -Version 7.0
# No Blood, TypeScript, file generation or network access is needed.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. "$PSScriptRoot/bindings-contract.ps1"

function Assert-ContractError([string]$Text, [string]$Expected) {
    try { $null = Read-DraculaContract $Text } catch {
        if ($_.Exception.Message -notmatch $Expected) { throw }
        return
    }
    throw "Accepted a malformed contract. Expected '$Expected' for $($Text.Substring(0, [Math]::Min(150, $Text.Length)))"
}

$source = @'
// namespace ignored
namespace Desktop.api_v2
@derive(
    std.Json,
)
pub struct Keys {
    pub z: Option < Vec < // forward reference
       Count > >
    pub Z: Option<Vec<Option<Empty>>>,
    alpha: str,
    count: u64
    Count: f64
    pub: bool
}
@derive(Copy, std.Json) struct Count { delta: i64, pub enabled: Option<bool> }
@derive(std.Json) struct COUNt { raw: str } // case-sensitive
@derive(Copy
    std.Json) struct Empty {} // no-arg calls
'@
foreach ($eol in "`n","`r`n") {
    $parsed = Read-DraculaContract -Source ($source -replace '\r?\n', $eol)
    $records = $parsed.Records
    if ($parsed.Namespace -cne 'Desktop.api_v2' -or
        $records -isnot [Collections.Generic.SortedDictionary[string,object]] -or
        ($records.psbase.Keys -join ',') -cne 'COUNt,Count,Empty,Keys') { throw 'Incorrect namespace or record order.' }
    $fields = $records['Keys']
    if ($fields -isnot [Collections.Generic.SortedDictionary[string,string]] -or
        ($fields.psbase.Keys -join ',') -cne 'Count,Z,alpha,count,pub,z' -or
        $fields['z'] -cne 'Option<Vec<Count>>' -or $fields['Z'] -cne 'Option<Vec<Option<Empty>>>' -or
        $fields['count'] -cne 'u64' -or $fields['Count'] -cne 'f64' -or
        $records['Empty'].psbase.Count -or $records['Count']['delta'] -cne 'i64') { throw 'Incorrect parsed fields.' }
}
$prefix = 'namespace app; '
$decl = '@derive(std.Json) struct Data '
$null = Read-DraculaContract ($prefix + $decl + '{ val: Option<Vec<str>>, }')
Assert-ContractError '' 'Expected.*namespace'
Assert-ContractError 'namespace app' 'Missing contract records'
Assert-ContractError 'namespace app @derive(std.Json) struct A {}' 'newline after namespace'
Assert-ContractError 'namespace app..part;' 'identifier'
Assert-ContractError 'namespace _app;' 'identifier'
Assert-ContractError 'namespace app.層;' 'identifier'
Assert-ContractError ("//`0`n" + $source) 'NUL'
Assert-ContractError ($source + "`n//" + '語' * 22000) '65536'
Assert-ContractError ($source + (' ' * 65536)) '65536'
foreach ($invalid in @(
    'struct Missing {}', '@derive() struct Missing {}', '@derive(Copy) struct Missing {}',
    '@derive(std.Json, std.Json) struct Twice {}', '@derive(Copy Copy, std.Json) struct Missing {}',
    '@derive(Eq, std.Json) struct Unknown {}', '@derive(std.json) struct Unknown {}',
    '@std.Json(rename) @derive(std.Json) struct A {}', '@derive(std.Json) priv struct Private {}',
    '@derive(std.Json) struct a {}', '@derive(std.Json) struct _A {}',
    '@derive(std.Json) struct A_B {}', '@derive(std.Json) struct Ω {}',
    '@derive(std.Json) struct Option {}', '@derive(std.Json) struct Vec {}',
    'namespace other', 'fn func() {}', '/* block comments */', 'xyz',
    '@derive(std.Json) struct A {', '@derive(std.Json) struct A{a:bool};',
    '@derive(std.Json) struct A {v:str} @derive(std.Json) struct A {}'
)) {
    Assert-ContractError ($prefix + $invalid) 'Expected|Missing|Invalid|Unknown|Duplicate'
}
foreach ($invalid in @(
    'n: u64, n: i64', 'n: u64 s: bool', 'n: bool; s: str', 'n: u64,,', ', n: u64',
    'n', 'n:', 'n: ,', 'a: str = ""', 'n: Vec<>', 'n: Option', 'n: Vec<str',
    'n: Vec<Option<Option<bool>>>', 'n: Option<Option<str>>', 'n: Vec<i64,u64>',
    'n: ()', 'n: [str]', 'n: i32', 'n: f32', 'n: u8', 'n: String', 'n: Foo.A',
    'n: std.Json', 'n: Data', 'n: Vec<Data>', 'pub _x: str', '0x: f64', '文字: str',
    'test: str', 'priv x: bool', '@std.Json(rename: "other") a: str', 'a: str @skip'
)) {
    Assert-ContractError ($prefix + $decl + '{' + $invalid + '}') 'Expected|Invalid|Unknown|Duplicate|Unsupported|Cyclic|ambiguous'
}
Assert-ContractError ($prefix + $decl + '{} fn extra() {}') 'Expected'
Assert-ContractError ($prefix + $decl + '{x: Vec<More>} @derive(std.Json) struct More {x: Option<Data>}') 'Cyclic'
Assert-ContractError ($prefix + '@derive(Copy, std.Json) struct A {x: str}') 'cannot derive Copy'
Assert-ContractError ($prefix + '@derive(Copy, std.Json) struct A {x: Option<Vec<bool>>}') 'cannot derive Copy'
Assert-ContractError ($prefix + $decl + '{} @derive(Copy, std.Json) struct A {x: Data}') 'cannot derive Copy'

$fields = (1..64 | ForEach-Object { "n$($_):i64" }) -join ','
$null = Read-DraculaContract ($prefix + $decl + "{$fields}")
Assert-ContractError ($prefix + $decl + "{$fields, extra:bool}") '64 fields'
$many = $prefix + ((1..128 | ForEach-Object { "@derive(std.Json) struct Row$_ {}" }) -join "`n")
$null = Read-DraculaContract $many
Assert-ContractError ($many + ' @derive(std.Json) struct TooMany {}') '128 records'

# The root record and primitive each occupy a level, leaving 14 wrappers.
$deep = 'Vec<' * 14 + 'u64' + '>' * 14
$null = Read-DraculaContract ($prefix + $decl + "{x:$deep}")
Assert-ContractError ($prefix + $decl + "{x:Option<$deep>}") 'depth exceeds 16'
Assert-ContractError ($prefix + $decl + "{x:$deep} @derive(std.Json) struct Wrap {x: Data}") 'depth exceeds 16'
$chain = $prefix + '@derive(std.Json) struct A1 {x: str}'
foreach ($i in 2..15) { $chain += " @derive(std.Json) struct A$i {x: A$($i - 1), y: A$($i - 1)}" }
$null = Read-DraculaContract $chain
Assert-ContractError ($chain + ' @derive(std.Json) struct A16 {x: A15}') 'depth exceeds 16'
Write-Host 'Blood contract parser checks passed.'
