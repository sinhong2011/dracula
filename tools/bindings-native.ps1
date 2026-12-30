#Requires -Version 7.0
# Loaded only from the kit, never from a project's schema or a handler path.
. "$PSScriptRoot/bindings-contract.ps1"

function Get-DraculaRecordName($Element, $Contract, [string]$At) {
    if ($Element.ValueKind -ne 'String' -or !$Contract.Records.ContainsKey($Element.GetString())) {
        throw "Unknown contract record at $At."
    }
    return $Element.GetString()
}

function New-DraculaBindingPair($SchemaRoot, [string]$SchemaPath) {
    $root = Get-DraculaBindingMap $SchemaRoot 'schema' @('version','state','calls','events') @('streams')
    $folder = [IO.Path]::GetDirectoryName($SchemaPath)
    if (Test-Path -LiteralPath "$folder/app/package.blood" -PathType Leaf) {
        $folder = Join-Path $folder 'app'
        if ((Get-Item -LiteralPath $folder -Force).LinkType) { throw 'Linked app folder.' }
    }
    $contractFile = Join-Path $folder 'contract.blood'
    if (!(Test-Path -LiteralPath $contractFile -PathType Leaf)) { throw "Missing native contract at $contractFile." }
    $file = Get-Item -LiteralPath $contractFile
    if ($file.LinkType -or $file.Length -gt 65539) { throw 'Expected a regular contract file of at most 64 KiB.' }
    $contract = Read-DraculaContract -Source ([IO.File]::ReadAllText($contractFile, [Text.UTF8Encoding]::new($false,$true)))
    if ($root['state'].ValueKind -ne 'String' -or $root['state'].GetString() -cnotmatch '\A[A-Z][A-Za-z0-9_]{0,95}\z') {
        throw 'Expected a local Blood state type name.'
    }
    $state = $root['state'].GetString()
    if ($contract.Records.ContainsKey('BridgeApi') -or $state -ceq 'BridgeApi') { throw 'BridgeApi is reserved for native dispatch.' }
    $calls = Get-DraculaBindingMap $root['calls'] 'calls'
    $events = Get-DraculaBindingMap $root['events'] 'events'
    $streams = if ($root.ContainsKey('streams')) { Get-DraculaBindingMap $root['streams'] 'streams' } else { @{} }
    foreach ($channels in $calls,$events,$streams) {
        foreach ($channel in $channels.GetEnumerator()) {
            if ($channel.Key.StartsWith('dracula.extensions.', [StringComparison]::Ordinal)) {
                throw "Reserved extension channel $($channel.Key)."
            }
            if ($channel.Key.StartsWith('plugin.', [StringComparison]::Ordinal)) {
                throw "Reserved plugin channel $($channel.Key). Register the operation on its native service."
            }
        }
    }
    if ($calls.psbase.Count + $events.psbase.Count + $streams.psbase.Count -gt 256) { throw 'A bridge supports at most 256 calls, events and streams.' }
    $methods = foreach ($entry in $calls.GetEnumerator()) {
        $name = $entry.Key
        $spec = Get-DraculaBindingMap $entry.Value "calls.$name" @('input','output','handler')
        if ($spec['handler'].ValueKind -ne 'String' -or $spec['handler'].GetString() -cnotmatch '\A[a-z][a-zA-Z0-9_]{0,95}\z') {
            throw "Expected a local Blood handler identifier at calls.$name.handler."
        }
        [pscustomobject]@{
            Name = $name
            Handler = $spec['handler'].GetString()
            InputType = Get-DraculaRecordName $spec['input'] $contract "calls.$name.input"
            OutputType = Get-DraculaRecordName $spec['output'] $contract "calls.$name.output"
        }
    }
    $channels = foreach ($entry in $streams.GetEnumerator()) {
        $name = $entry.Key
        if ($calls.ContainsKey($name)) { throw "Both call and stream declared for $name." }
        $spec = Get-DraculaBindingMap $entry.Value "streams.$name" @('input','output','handler') @('source','chunk')
        if (!$spec.ContainsKey('source') -and !$spec.ContainsKey('chunk')) { throw "Expected chunk or source at streams.$name." }
        if ($spec['handler'].ValueKind -ne 'String' -or $spec['handler'].GetString() -cnotmatch '\A[a-z][a-zA-Z0-9_]{0,95}\z') {
            throw "Expected a local Blood handler identifier at streams.$name.handler."
        }
        [pscustomobject]@{
            Name = $name
            Handler = $spec['handler'].GetString()
            InputType = Get-DraculaRecordName $spec['input'] $contract "streams.$name.input"
            OutputType = Get-DraculaRecordName $spec['output'] $contract "streams.$name.output"
            Chunk = if ($spec.ContainsKey('chunk')) { Get-DraculaRecordName $spec['chunk'] $contract "streams.$name.chunk" } else { '' }
            Source = if ($spec.ContainsKey('source')) { Get-DraculaRecordName $spec['source'] $contract "streams.$name.source" } else { '' }
        }
    }
    $used = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $signals = foreach ($entry in $events.GetEnumerator()) {
        $emit = 'emit_' + ($entry.Key -replace '[.-]', '_')
        if (!$used.Add($emit)) { throw "Duplicate generated event method $emit. Rename one of the events." }
        [pscustomobject]@{
            Name = $entry.Key
            Emit = $emit
            Record = Get-DraculaRecordName $entry.Value $contract "events.$($entry.Key)"
        }
    }

    # All interpolated values have been reduced to validated, non-executable
    # identifiers and canonical types by the manifest and contract readers.
    $client = @(
        '// Generated by Dracula from a v2 bridge schema. Do not edit.'
        ''
        'const records = {'
        foreach ($rec in $contract.Records.GetEnumerator()) {
            $fields = foreach ($field in $rec.Value.GetEnumerator()) { '"{0}": "{1}"' -f $field.Key,$field.Value }
            '  "{0}": {{ {1} }},' -f $rec.Key,($fields -join ', ')
        }
        '} as const'
        'const calls = {'
        foreach ($method in $methods) {
            '  "{0}": {{ input: "{1}", output: "{2}" }},' -f $method.Name,$method.InputType,$method.OutputType
        }
        '} as const'
        'const streams = {'
        foreach ($method in $channels) {
            $extra = ''
            if ($method.Chunk) { $extra += ', chunk: "' + $method.Chunk + '"' }
            if ($method.Source) { $extra += ', source: "' + $method.Source + '"' }
            '  "{0}": {{ input: "{1}", output: "{2}"{3} }},' -f $method.Name,$method.InputType,$method.OutputType,$extra
        }
        '} as const'
        'const events = {'
        foreach ($signal in $signals) { '  "{0}": "{1}",' -f $signal.Name,$signal.Record }
        '} as const'
        ''
        [IO.File]::ReadAllText("$PSScriptRoot/bindings-client.ts").TrimEnd()
        ''
    )
    $native = @(
        '// Generated by Dracula from a v2 bridge schema. Do not edit.'
        "namespace $($contract.Namespace)"
        ''
        'struct BridgeApi { records: Vec<dracula.web.RecordSpec> }'
        ''
        'fn BridgeApi.new() -> BridgeApi {'
        '    BridgeApi { records: ['
        foreach ($rec in $contract.Records.GetEnumerator()) {
            '        dracula.web.RecordSpec {{ name: "{0}", fields: [' -f $rec.Key
            foreach ($field in $rec.Value.GetEnumerator()) {
                '            dracula.web.FieldSpec {{ name: "{0}", kind: "{1}" }},' -f $field.Key,$field.Value
            }
            '        ] },'
        }
        '    ] }'
        '}'
        if ($methods) {
            ''
            "fn BridgeApi.handle(api: BridgeApi, mut state: $state, view: dracula.web.AppView,"
            '    call: dracula.web.Call) -> bool needs { dracula.web.AppHost } {'
            '    if call.kind != "call" { return false }'
            foreach ($method in $methods) {
                '    if call.name == "{0}" {{' -f $method.Name
                '        if !call.matches(api.records.view_of(), "{0}") {{ return view.reject(call, "Invalid input") }}' -f $method.InputType
                '        let request = call.input<{0}>() catch {{ std.json.Bad {{ .. }} => return view.reject(call, "Invalid input") }}' -f $method.InputType
                '        let result: Result<{0}, str> = {1}(mut state, move request)' -f $method.OutputType,$method.Handler
                '        match move result {'
                '            .Ok { value } => {'
                '                if !dracula.web.matches_record(value, api.records.view_of(), "{0}") {{' -f $method.OutputType
                '                    return view.reject(call, "Invalid output")'
                '                }'
                '                return view.reply(call, value)'
                '            }'
                '            .Err { error } => return view.reject(call, error)'
                '        }'
                '    }'
            }
            '    view.reject(call, "Unknown method")'
            '}'
        }
        if ($channels) {
            ''
            "fn BridgeApi.accept(api: BridgeApi, mut state: $state, mut view: dracula.web.AppView,"
            '    move frame: dracula.web.Call, now_ns: u64) -> bool needs { dracula.web.AppHost } {'
            '    if frame.kind != "open" && frame.kind != "call" {'
            '        view.control_stream(move frame, now_ns)'
            '        return true'
            '    }'
            '    if view.stream_active(frame.request_id()) { return true }'
            if ($methods) {
                '    if frame.kind == "call" { return api.handle(mut state, view, frame) }'
            } else {
                '    let _ = state'
                '    if frame.kind == "call" { return view.reject(frame, "Unknown method") }'
            }
            '    if view.stream_count() >= 32 { return view.reject(frame, "Too many streams") }'
            foreach ($method in $channels) {
                '    if frame.name == "{0}" {{' -f $method.Name
                '        if !frame.matches(api.records.view_of(), "{0}") {{ return view.reject(frame, "Invalid input") }}' -f $method.InputType
                '        return view.start_stream(move frame, now_ns)'
                '    }'
            }
            '    view.reject(frame, "Unknown stream")'
            '}'
            ''
            "fn BridgeApi.pump(api: BridgeApi, mut state: $state, mut view: dracula.web.AppView,"
            '    now_ns: u64) -> bool needs { dracula.web.AppHost } {'
            '    let count = view.stream_count()'
            '    let ok = true'
            '    for _ in 0u64..count {'
            '        let .Some(job) = view.next_stream(now_ns) else { continue }'
            '        if !api.step(mut state, mut view, move job, now_ns) { ok = false }'
            '    }'
            '    ok'
            '}'
            ''
            "priv fn BridgeApi.step(api: BridgeApi, mut state: $state, mut view: dracula.web.AppView,"
            '    move job: dracula.web.StreamJob, now_ns: u64) -> bool needs { dracula.web.AppHost } {'
            foreach ($method in $channels) {
                $chunkType = if ($method.Chunk) { $method.Chunk } else { $method.OutputType }
                $sourceArg = if ($method.Source) { ', move item' } else { '' }
                $hasSource = if ($method.Source) { 'true' } else { 'false' }
                '    if job.request.name == "{0}" {{' -f $method.Name
                '        let request = job.request.input<{0}>() catch {{ std.json.Bad {{ .. }} => return view.reject(job.request, "Invalid input") }}' -f $method.InputType
                if ($method.Source) {
                    '        let item: Option<{0}> = .None' -f $method.Source
                    '        if job.item is .Some(frame) {'
                    '            if !frame.matches(api.records.view_of(), "{0}") {{ return view.reject(job.request, "Invalid source") }}' -f $method.Source
                    '            let value = frame.input<{0}>() catch {{ std.json.Bad {{ .. }} => return view.reject(job.request, "Invalid source") }}' -f $method.Source
                    '            item = .Some(move value)'
                    '        }'
                }
                '        let step: dracula.web.StreamStep<{0}, {1}> = {2}(mut state, move request, job.context{3})' -f $chunkType,$method.OutputType,$method.Handler,$sourceArg
                '        return view.advance_stream(move job, move step, api.records.view_of(), "{0}", "{1}", {2}, now_ns)' -f $method.Chunk,$method.OutputType,$hasSource
                '    }'
            }
            '    view.reject(job.request, "Unknown stream")'
            '}'
        }
        foreach ($signal in $signals) {
            ''
            "fn BridgeApi.$($signal.Emit)(api: BridgeApi, view: dracula.web.AppView, payload: $($signal.Record)) -> bool needs { dracula.web.AppHost } {"
            '    if !dracula.web.matches_record(payload, api.records.view_of(), "{0}") {{ return false }}' -f $signal.Record
            '    view.emit("{0}", payload)' -f $signal.Name
            '}'
        }
        ''
    )
    [pscustomobject]@{
        NativePath = (Join-Path $folder 'dracula_bindings.blood')
        Native = ($native -join [char]10).Replace([string][char]13,'')
        Client = ($client -join [char]10).Replace([string][char]13,'')
    }
}
