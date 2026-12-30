#Requires -Version 7.0
# Keep the toolchain environment in this process. Blood still validates its own
# store on each invocation. File events are only a reason to request a build.
param([Parameter(Mandatory)][scriptblock]$Build, [switch]$ManagedBindings, [switch]$WebAssets, [hashtable]$ModuleSession)

if (!('Dracula.SourceChanges' -as [type])) {
    # The pending value catches edits during a build. Native work takes
    # precedence over an asset refresh, including during the debounce window.
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Threading;

namespace Dracula {
    public sealed class SourceChanges : IDisposable {
        private const int Web = 1, Native = 2;
        private readonly FileSystemWatcher watcher;
        private int pending;
        private static readonly Regex excluded = new Regex(
            @"(^|[\\/])(\.git|\.blood|\.build|dist|target|node_modules)([\\/]|$)",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
        private static readonly Regex input = new Regex(
            @"\.(blood|lock|c|cc|cpp|h|hpp|inc|m|mm|a|lib|ico|rc|md|json|txt|png|svg)$",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        private static readonly Regex webExcluded = new Regex(
            @"(^|/)(node_modules(/|$)|[.#~])|(~|\.(tmp|bak|swp|swx|part))$",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
        private readonly bool managedBindings, webAssets;
        // The packer can include a source such as web/.theme/colors.ts.
        // Keep unrelated editor scratch files and build caches quiet.
        private volatile HashSet<string> inputs = new HashSet<string>();
        public void SetInputs(string[] files) {
            inputs = new HashSet<string>(files, StringComparer.Ordinal);
        }
        private int Classify(string name) {
            if (String.IsNullOrEmpty(name)) return 0;
            name = name.Replace('\\', '/');
            if (webAssets) {
                if (name == "dracula_assets.blood" || name == "app/dracula_assets.blood") return 0;
                if (name == "dracula.web.json" || name == "web") return Web;
                // A frontend bundler can publish into web/dist. The native
                // dist directory and compiler caches remain excluded below.
                if (name.StartsWith("web/", StringComparison.Ordinal)) {
                    if (managedBindings && name == "web/dracula.ts") return 0;
                    return webExcluded.IsMatch(name) && !inputs.Contains(name) ? 0 : Web;
                }
            }
            if (excluded.IsMatch(name) || !input.IsMatch(name)) return 0;
            // An edit of contract.blood or dracula.bridge.json has already
            // caused a build with the regenerated dispatcher.
            if (managedBindings && (name == "dracula_bindings.blood" ||
                name == "app/dracula_bindings.blood")) return 0;
            return Native;
        }
        private void Changed(object sender, FileSystemEventArgs e) {
            int kind = Classify(e.Name);
            if (e is RenamedEventArgs r) kind = Math.Max(kind, Classify(r.OldName));
            // Windows also reports changes to a directory's last write time
            // when a generated file or an editor scratch file appears in it.
            if (kind == Web && e.ChangeType == WatcherChangeTypes.Changed && Directory.Exists(e.FullPath)) return;
            if (kind == Native) Interlocked.Exchange(ref pending, Native);
            else if (kind == Web) Interlocked.CompareExchange(ref pending, Web, 0);
        }
        public SourceChanges(string root, bool managed, bool web) {
            managedBindings = managed;
            webAssets = web;
            watcher = new FileSystemWatcher(root) {
                IncludeSubdirectories = true,
                NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.FileName | NotifyFilters.Size |
                    (web ? NotifyFilters.DirectoryName : 0)
            };
            watcher.Created += Changed;
            watcher.Deleted += Changed;
            watcher.Changed += Changed;
            watcher.Renamed += Changed;
            // An event buffer overflow means some changed filenames were lost.
            watcher.Error += (s, e) => Interlocked.Exchange(ref pending, Native);
            watcher.EnableRaisingEvents = true;
        }
        public int Take() => Interlocked.Exchange(ref pending, 0);
        public void Dispose() => watcher.Dispose();
    }
}
'@
}
$changes = [Dracula.SourceChanges]::new((Get-Location).ProviderPath, $ManagedBindings.IsPresent, $WebAssets.IsPresent)
try {
    [Console]::Error.WriteLine("Watching $PWD. Press Ctrl+C to stop.")
    $kind = 2
    while ($true) {
        try { & $Build ($kind -eq 1) }
        catch { [Console]::Error.WriteLine("Build failed. $($_.Exception.Message) Waiting for an edit.") }
        if ($ModuleSession.Files) { $changes.SetInputs($ModuleSession.Files) }
        while (!($kind = $changes.Take())) { Start-Sleep -Milliseconds 40 }
        # Coalesce editor temp-file renames and saves of multiple files.
        do {
            Start-Sleep -Milliseconds 60
            $more = $changes.Take()
            $kind = [Math]::Max($kind, $more)
        } while ($more)
    }
} finally {
    $changes.Dispose()
}
