#Requires -Version 7.0
# Keep the toolchain environment in this process. Blood still validates its own
# store on each invocation. File events are only a reason to request a build.
param([Parameter(Mandatory)][scriptblock]$Build, [switch]$ManagedBindings)

if (!('Dracula.SourceChanges' -as [type])) {
    # A single pending bit also catches edits while Blood is running, without
    # queueing one PowerShell callback for every compiler-generated file.
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Text.RegularExpressions;
using System.Threading;

namespace Dracula {
    public sealed class SourceChanges : IDisposable {
        private readonly FileSystemWatcher watcher;
        private int pending;
        private static readonly Regex excluded = new Regex(
            @"(^|[\\/])(\.git|\.blood|\.build|dist|target|node_modules)([\\/]|$)",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
        private static readonly Regex input = new Regex(
            @"\.(blood|lock|c|cc|cpp|h|hpp|inc|m|mm|a|lib|ico|rc|md|json|txt|png|svg)$",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        private readonly bool managedBindings;
        private bool Relevant(string name) {
            if (name == null || excluded.IsMatch(name) || !input.IsMatch(name)) return false;
            // An edit of contract.blood or dracula.bridge.json has already
            // caused a build with the regenerated dispatcher.
            if (managedBindings && (name == "dracula_bindings.blood" ||
                name == Path.Combine("app", "dracula_bindings.blood"))) return false;
            return true;
        }
        private void Changed(object sender, FileSystemEventArgs e) {
            if (Relevant(e.Name) || (e is RenamedEventArgs r && Relevant(r.OldName)))
                Interlocked.Exchange(ref pending, 1);
        }
        public SourceChanges(string root, bool managed) {
            managedBindings = managed;
            watcher = new FileSystemWatcher(root) {
                IncludeSubdirectories = true,
                NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.FileName | NotifyFilters.Size
            };
            watcher.Created += Changed;
            watcher.Deleted += Changed;
            watcher.Changed += Changed;
            watcher.Renamed += Changed;
            // An event buffer overflow means some changed filenames were lost.
            watcher.Error += (s, e) => Interlocked.Exchange(ref pending, 1);
            watcher.EnableRaisingEvents = true;
        }
        public bool Take() => Interlocked.Exchange(ref pending, 0) != 0;
        public void Dispose() => watcher.Dispose();
    }
}
'@
}
$changes = [Dracula.SourceChanges]::new((Get-Location).ProviderPath, $ManagedBindings.IsPresent)
try {
    [Console]::Error.WriteLine("Watching $PWD. Press Ctrl+C to stop.")
    while ($true) {
        try { & $Build }
        catch { [Console]::Error.WriteLine("Build failed. $($_.Exception.Message) Waiting for an edit.") }
        while (!$changes.Take()) { Start-Sleep -Milliseconds 40 }
        # Coalesce editor temp-file renames and saves of multiple files.
        do { Start-Sleep -Milliseconds 60 } while ($changes.Take())
    }
} finally {
    $changes.Dispose()
}
