#Requires -Version 7.0
# Unprivileged Debian fixture with a real private shared object. No package install.
$ErrorActionPreference = 'Stop'
if (!$IsLinux) { throw 'Run the Debian installer tests on x64 Linux.' }
. "$PSScriptRoot/installer-linux.ps1"
function Assert-DraculaDebFailure([scriptblock]$Action, [string]$Pattern) {
    try { & $Action } catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        return
    }
    throw "Expected Debian packaging to reject $Pattern."
}
$base = (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName.TrimEnd('/')
$leaf = "dracula deb 字 $([guid]::NewGuid().ToString('N'))"
$work = (New-Item -ItemType Directory -Path (Join-Path $base $leaf)).FullName
$id = 'app.dracula.deb-test'
$title = "筆記 & Editor's Notes"
$payload = "$work/App"
$deb = "$work/Notes 1.deb"
$desktop = "$work/$id.desktop"
try {
    foreach ($bad in 'app','app.-a','app.a-','a..b','org.Bad','a.字','a.b/../bad',('a.' + 'x' * 64)) {
        Assert-DraculaDebFailure { New-DraculaDesktopEntry $bad $title $desktop $bad } 'reverse-DNS'
    }
    foreach ($bad in "X$([char]10)Exec=whoami",'X\name','trailing space ',('a' * 81),"X$([char]0x202e)Y") {
        Assert-DraculaDebFailure { New-DraculaDesktopEntry $id $bad $desktop $id } 'application name'
    }
    foreach ($bad in '/usr/bin/sh',"$id %U","$id; touch fail","$id$([char]0)") {
        Assert-DraculaDebFailure { New-DraculaDesktopEntry $id $title $desktop $bad } 'package executable'
    }
    New-DraculaDesktopEntry $id $title $desktop $id
    if (!(Get-Content -LiteralPath $desktop).Contains("Exec=$id")) { throw 'Missing portable desktop command.' }
    Assert-DraculaDebFailure { New-DraculaDesktopEntry $id $title $desktop $id } 'exist'
    $null = New-Item -ItemType Directory -Path "$payload/bin","$payload/lib","$payload/DEBIAN"
    Set-Content -LiteralPath "$payload/DEBIAN/postinst" -Value 'never copied'
    Set-Content -LiteralPath "$payload/secret" -Value 'never copied'
    Set-Content -LiteralPath "$payload/Dracula-LICENSE.txt" -Value 'framework notice'
    Set-Content -LiteralPath "$payload/wgpu-LICENSE.txt" -Value 'runtime notice'
    $exe = "$payload/bin/$id"
    $gpu = "$payload/lib/libwgpu_native.so"
    Set-Content -LiteralPath "$work/lib.c" -Value 'int dracula_test_private(void) { return 42; }'
    Set-Content -LiteralPath "$work/main.c" -Value 'extern int dracula_test_private(void); int main(void) { return dracula_test_private() != 42; }'
    & cc -shared -fPIC "$work/lib.c" '-Wl,-soname,libwgpu_native.so' -o $gpu
    if ($LASTEXITCODE) { throw 'Could not build test library.' }
    & cc "$work/main.c" $gpu '-Wl,-rpath,$ORIGIN/../lib' -o $exe
    if ($LASTEXITCODE) { throw 'Could not build test app.' }

    Assert-DraculaDebFailure { New-DraculaDeb $payload $id $title "1.2.3$([char]10)Depends: bad" $deb } 'x.y.z'
    Assert-DraculaDebFailure { New-DraculaDeb $payload $id $title '1.2.3' "$payload/fail.deb" } 'separate staging'
    [IO.File]::Move($gpu, "$work/real.so")
    $null = New-Item -ItemType SymbolicLink -Path $gpu -Target "$work/real.so"
    Assert-DraculaDebFailure { New-DraculaDeb $payload $id $title '1.2.3' $deb } 'regular file'
    [IO.File]::Delete($gpu)
    Set-Content -LiteralPath $gpu -Value 'bad'
    Assert-DraculaDebFailure { New-DraculaDeb $payload $id $title '1.2.3' $deb } 'ELF'
    [IO.File]::Delete($gpu)
    [IO.File]::Move("$work/real.so", $gpu)
    New-DraculaDeb $payload $id $title '1.2.3' $deb
    $hash = (Get-FileHash -LiteralPath $deb).Hash
    Assert-DraculaDebFailure { New-DraculaDeb $payload $id $title '1.2.3' $deb } 'already exists'
    if ((Get-FileHash -LiteralPath $deb).Hash -ne $hash) { throw 'Replaced a previous archive.' }
    $extract = "$work/Extracted"
    & /usr/bin/dpkg-deb --raw-extract $deb $extract
    if ($LASTEXITCODE) { throw 'Could not extract test package.' }
    if ((Get-ChildItem -LiteralPath "$extract/DEBIAN" -Force).Name -ne 'control' -or
        (Test-Path -LiteralPath "$extract/usr/lib/$id/secret")) { throw 'Packaged unrequested files.' }
    $control = Get-Content "$extract/DEBIAN/control" -Raw
    if (!$control.Contains("Package: $id") -or !$control.Contains("Description: $title") -or
        $control -notmatch '(?m)^Depends: .*libc6.*libvulkan1' -or $control.Contains('wgpu')) {
        throw 'Unexpected Debian metadata or private library dependency.'
    }
    foreach ($name in 'Dracula-LICENSE.txt','wgpu-LICENSE.txt') {
        if ((Get-FileHash -LiteralPath "$payload/$name").Hash -ne (Get-FileHash -LiteralPath "$extract/usr/lib/$id/$name").Hash) {
            throw "Incorrect license $name."
        }
    }
    $entry = "$extract/usr/share/applications/$id.desktop"
    $lines = Get-Content -LiteralPath $entry
    if (!$lines.Contains("Name=$title") -or !$lines.Contains("Exec=/usr/bin/$id")) { throw 'Wrong application entry.' }
    if (Get-Command desktop-file-validate -CommandType Application -ErrorAction SilentlyContinue) {
        & desktop-file-validate $entry $desktop
        if ($LASTEXITCODE) { throw 'Invalid desktop entry.' }
    }
    # Remove inherited library paths from the child only. A correct symlink
    # and $ORIGIN lookup must resolve the extracted copy on their own.
    & /usr/bin/env -u LD_LIBRARY_PATH "$extract/usr/bin/$id"
    if ($LASTEXITCODE) { throw 'Relocated launcher failed to load its private library.' }
    Write-Host 'Debian metadata, desktop entries, private library, launcher and rejection tests passed.'
} finally {
    $dir = Get-Item -LiteralPath $work -Force
    if (!$dir.LinkType -and $dir.Parent.FullName.Equals($base) -and $dir.Name -ceq $leaf) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
