#Requires -Version 7.0
# Compile the kit's own script. Never compile a project's installer sources.
function Get-DraculaMakensis {
    if (!$IsWindows) { throw 'The Windows installer requires Windows.' }
    if ($env:DRACULA_MAKENSIS) {
        if (![IO.Path]::IsPathFullyQualified($env:DRACULA_MAKENSIS) -or
            !(Test-Path -LiteralPath $env:DRACULA_MAKENSIS -PathType Leaf) -or
            [IO.Path]::GetExtension($env:DRACULA_MAKENSIS) -ine '.exe') {
            throw 'Set DRACULA_MAKENSIS to the absolute path of makensis.exe.'
        }
        return $env:DRACULA_MAKENSIS
    }
    $compiler = Get-Command makensis.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($compiler) { return $compiler.Source }
    foreach ($folder in [Environment]::GetFolderPath('ProgramFilesX86'),[Environment]::GetFolderPath('ProgramFiles')) {
        if ($folder -and (Test-Path -LiteralPath "$folder/NSIS/makensis.exe" -PathType Leaf)) { return "$folder/NSIS/makensis.exe" }
    }
    throw 'Install NSIS 3 or set DRACULA_MAKENSIS to the absolute path of makensis.exe.'
}

function New-DraculaSetup {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Payload,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Identifier,
        [Parameter(Mandatory)][string]$Version,
        [Parameter(Mandatory)][string]$Destination,
        [switch]$Sign
    )
    $ErrorActionPreference = 'Stop'
    $compiler = Get-DraculaMakensis
    # App metadata is inserted into NSIS defines. Reject script syntax and
    # invalid Windows file names. Workspace paths never enter the script.
    if ($Name -cnotmatch '\A[\p{L}\p{N}][\p{L}\p{M}\p{N} ._+()&''-]{0,79}\z' -or
        $Name.EndsWith('.') -or $Name.EndsWith(' ') -or
        $Name -match '\A(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9]|uninstall)(?:\.|\z)') {
        throw 'Use a Windows app name up to 80 characters starting with a letter or digit.'
    }
    if ($Identifier.Length -gt 96 -or $Identifier -cnotmatch '\A[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+\z' -or
        $Identifier -match '\A(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])\.') {
        throw 'Expected a reverse-DNS identifier up to 96 characters.'
    }
    if ($Version -cnotmatch '\A(?:0|[1-9][0-9]{0,4})(?:\.(?:0|[1-9][0-9]{0,4})){2}\z' -or
        ($Version.Split('.') | Where-Object { [int]$_ -gt 65535 })) {
        throw 'Use a numeric x.y.z installer version with each component between 0 and 65535.'
    }
    $source = Get-Item -LiteralPath $Payload -Force
    $parent = Get-Item -LiteralPath (Split-Path -Parent $Destination) -Force
    if (!$source.PSIsContainer -or $source.LinkType -or !$parent.PSIsContainer -or $parent.LinkType -or
        ($parent.FullName + '\').StartsWith($source.FullName + '\', [StringComparison]::OrdinalIgnoreCase) -or
        ![IO.Path]::IsPathFullyQualified($Destination) -or
        [IO.Path]::GetExtension($Destination) -ine '.exe' -or (Test-Path -LiteralPath $Destination)) {
        throw 'Expected a payload folder and a new absolute setup.exe path outside it.'
    }
    $files = @("$Name.exe",'Dracula-LICENSE.txt')
    $updates = Test-Path -LiteralPath "$Payload/DraculaUpdater.exe"
    if ($updates) { $files += 'DraculaUpdater.exe' }
    $web = Test-Path -LiteralPath "$Payload/WebView2Loader.dll"
    if ($web) { $files += 'WebView2Loader.dll','WebView2-LICENSE.txt','WebView2-NOTICE.txt' }
    foreach ($file in $files) {
        $entry = Get-Item -LiteralPath "$Payload/$file" -Force
        if ($entry.PSIsContainer -or $entry.LinkType -or !$entry.Length) { throw "Expected a regular payload file $file." }
    }
    $leaf = "nsis-$([guid]::NewGuid().ToString('N'))"
    $work = (New-Item -ItemType Directory -Path "$($parent.FullName)/$leaf").FullName
    try {
        $null = New-Item -ItemType Directory -Path "$work/files"
        foreach ($file in $files) { Copy-Item -LiteralPath "$Payload/$file" -Destination "$work/files" }
        $lines = @(
            "!define APP ""$Name"""
            "!define ID ""$Identifier"""
            "!define VER ""$Version"""
            "!define UPDATES $([int]$updates)"
            "!define WEB $([int]$web)"
        )
        if ($Sign) {
            # NSIS produces the uninstaller before embedding it in setup. Use a fixed
            # command and the kit's verification policy. Certificate and timestamp
            # settings are never interpolated into NSIS or cmd source.
            $lines += '!uninstfinalize ''sign-uninstaller.cmd "%1"'' = 0'
            Copy-Item -LiteralPath "$PSScriptRoot/signing.ps1" -Destination $work
            $shim = '@"%DRACULA_NSIS_PWSH%" -NoLogo -NoProfile -NonInteractive -File ".\sign-uninstaller.ps1" "%~1"'
            [IO.File]::WriteAllText("$work/sign-uninstaller.cmd", $shim + [Environment]::NewLine, [Text.Encoding]::ASCII)
            @'
param([Parameter(Mandatory)][string]$Generated)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/signing.ps1"
$source = Get-Item -LiteralPath $Generated -Force
if ($source.LinkType -or $source.PSIsContainer -or !$source.Length) { throw 'Missing uninstaller.' }
$exe = Join-Path $PSScriptRoot 'Uninstall.exe'
[IO.File]::Copy($source.FullName, $exe)
Invoke-DraculaSign -Path $exe -Sign
[IO.File]::Copy($exe, $source.FullName, $true)
'@ | Set-Content -LiteralPath "$work/sign-uninstaller.ps1" -Encoding utf8NoBOM
        }
        $script = @'
Unicode true
RequestExecutionLevel user
ManifestDPIAware true
SetCompressor /SOLID lzma
OutFile "deliver.exe"
!include "MUI2.nsh"
!include "WordFunc.nsh"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${ID}"
Name "${APP}"
VIProductVersion "${VER}.0"
VIAddVersionKey "ProductName" "${APP}"
VIAddVersionKey "ProductVersion" "${VER}"
VIAddVersionKey "FileVersion" "${VER}"
VIAddVersionKey "FileDescription" "${APP} Setup"
VIAddVersionKey "LegalCopyright" " "
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APP}.exe"
!define MUI_FINISHPAGE_RUN_NOTCHECKED
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "TradChinese"
!insertmacro MUI_LANGUAGE "SimpChinese"
LangString InstallFailed ${LANG_ENGLISH} "Installation failed. Close ${APP} and check the installed version and destination."
LangString InstallFailed ${LANG_TRADCHINESE} "安裝失敗。請關閉 ${APP} 並檢查已安裝的版本和安裝位置。"
LangString InstallFailed ${LANG_SIMPCHINESE} "安装失败。请关闭 ${APP} 并检查已安装的版本和安装位置。"
LangString UninstallFailed ${LANG_ENGLISH} "Uninstall failed. Close ${APP} and check the installed version."
LangString UninstallFailed ${LANG_TRADCHINESE} "解除安裝失敗。請關閉 ${APP} 並檢查已安裝的版本。"
LangString UninstallFailed ${LANG_SIMPCHINESE} "卸载失败。请关闭 ${APP} 并检查已安装的版本。"

; Ignore /D= on both paths. Do not follow a replaced install directory.
!macro Start
    SetShellVarContext current
    StrCpy $INSTDIR "$LOCALAPPDATA\Programs\${ID}"
    System::Call 'kernel32::CreateMutexW(p 0, i 0, w "Local\Dracula.${ID}") p .r0 ?e'
    Pop $1
    StrCmp $0 0 conflict
    StrCmp $1 183 conflict
    System::Call 'kernel32::GetFileAttributesW(w "$INSTDIR") i .r0'
    IntCmp $0 -1 +3
    IntOp $0 $0 & 0x400
    IntCmp $0 0 +1 conflict conflict
    IfFileExists "$INSTDIR\.dracula-previous" conflict
    ReadRegStr $2 HKCU "${KEY}" "DraculaApp"
    ReadRegStr $3 HKCU "${KEY}" "DisplayVersion"
    ReadRegStr $4 HKCU "${KEY}" "DraculaWeb"
    ReadRegStr $6 HKCU "${KEY}" "DraculaUpdater"
    ReadRegStr $7 HKCU "${KEY}" "DraculaInstallerVersion"
    StrCmp $7 "" 0 +2
    StrCpy $7 $3
!macroend

; Keep a backup during replacement. Never move or delete a wildcard.
!macro CheckFile F
    ; Read-only, directory and reparse entries cannot be safely replaced.
    System::Call 'kernel32::GetFileAttributesW(w "$INSTDIR\${F}") i .r0'
    IntCmp $0 -1 +3
    IntOp $0 $0 & 0x411
    IntCmp $0 0 +1 conflict conflict
!macroend
!macro Save F
    IfFileExists "$INSTDIR\${F}" 0 +3
    Rename "$INSTDIR\${F}" "$INSTDIR\.dracula-previous\${F}"
    IfErrors restore
!macroend
!macro Restore F
    IfFileExists "$INSTDIR\.dracula-previous\${F}" 0 +2
    Rename "$INSTDIR\.dracula-previous\${F}" "$INSTDIR\${F}"
!macroend
!macro Discard F
    Delete "$INSTDIR\.dracula-previous\${F}"
!macroend
!macro Install F
    System::Call 'kernel32::CopyFileW(w "$PLUGINSDIR\payload\${F}", w "$INSTDIR\${F}", i 1) i .r0'
    IntCmp $0 0 rollback
!macroend
!macro Remove F
    Delete "$INSTDIR\${F}"
!macroend
!macro ManagedFiles Action Web Updater
    StrCmp "${Updater}" "1" 0 noUpdates${Action}
    !insertmacro ${Action} "DraculaUpdater.exe"
    noUpdates${Action}:
    !insertmacro ${Action} "${APP}.exe"
    !insertmacro ${Action} "Dracula-LICENSE.txt"
    !insertmacro ${Action} "Uninstall.exe"
    StrCmp "${Web}" "1" 0 noWeb${Action}
    !insertmacro ${Action} "WebView2Loader.dll"
    !insertmacro ${Action} "WebView2-LICENSE.txt"
    !insertmacro ${Action} "WebView2-NOTICE.txt"
    noWeb${Action}:
!macroend

Section "Install"
    !insertmacro Start
    StrCmp $2 "${APP}" upgrade
    StrCmp $2 "" 0 conflict
    StrCmp $3 "" 0 conflict
    EnumRegValue $5 HKCU "${KEY}" 0
    StrCmp $5 "" 0 conflict
    IfFileExists "$INSTDIR" conflict
    IfFileExists "$SMPROGRAMS\${APP}.lnk" conflict
    Goto prepare
  upgrade:
    !insertmacro ManagedFiles CheckFile "$4" "$6"
    ${VersionCompare} "$3" "${VER}" $0
    StrCmp $0 1 conflict
    StrCmp $6 "1" +2
    IfFileExists "$INSTDIR\DraculaUpdater.exe" conflict
    StrCmp $4 "1" prepare
    IfFileExists "$INSTDIR\WebView2Loader.dll" conflict
    IfFileExists "$INSTDIR\WebView2-LICENSE.txt" conflict
    IfFileExists "$INSTDIR\WebView2-NOTICE.txt" conflict
  prepare:
    ; Finish extraction before changing an existing installation.
    ClearErrors
    InitPluginsDir
    SetOutPath "$PLUGINSDIR\payload"
    File "files\${APP}.exe"
    File "files\Dracula-LICENSE.txt"
    !if ${UPDATES} == 1
        File "files\DraculaUpdater.exe"
    !endif
    !if ${WEB} == 1
        File "files\WebView2Loader.dll"
        File "files\WebView2-LICENSE.txt"
        File "files\WebView2-NOTICE.txt"
    !endif
    WriteUninstaller "$PLUGINSDIR\payload\Uninstall.exe"
    IfErrors conflict
    SetOutPath "$INSTDIR"
    CreateDirectory "$INSTDIR\.dracula-previous"
    IfErrors conflict
    !insertmacro ManagedFiles Save "$4" "$6"
    !insertmacro ManagedFiles Install "${WEB}" "${UPDATES}"
    CreateShortcut "$SMPROGRAMS\${APP}.lnk" "$INSTDIR\${APP}.exe"
    WriteRegStr HKCU "${KEY}" "DisplayName" "${APP}"
    WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\${APP}.exe"
    WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
    WriteRegStr HKCU "${KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
    WriteRegDWORD HKCU "${KEY}" "NoModify" 1
    WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
    WriteRegStr HKCU "${KEY}" "DraculaApp" "${APP}"
    WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VER}"
    WriteRegStr HKCU "${KEY}" "DraculaWeb" "${WEB}"
    WriteRegStr HKCU "${KEY}" "DraculaUpdater" "${UPDATES}"
    WriteRegStr HKCU "${KEY}" "DraculaInstallerVersion" "${VER}"
    IfErrors rollback
    !insertmacro ManagedFiles Discard "$4" "$6"
    RMDir "$INSTDIR\.dracula-previous"
    IfErrors conflict
    IfFileExists "$INSTDIR\.dracula-previous" conflict
    Goto done
  rollback:
    !insertmacro ManagedFiles Remove "${WEB}" "${UPDATES}"
    StrCmp $2 "" newFailed
    WriteRegStr HKCU "${KEY}" "DisplayVersion" "$3"
    WriteRegStr HKCU "${KEY}" "DraculaWeb" "$4"
    WriteRegStr HKCU "${KEY}" "DraculaUpdater" "$6"
    WriteRegStr HKCU "${KEY}" "DraculaInstallerVersion" "$7"
    Goto restore
  newFailed:
    Delete "$SMPROGRAMS\${APP}.lnk"
    DeleteRegKey HKCU "${KEY}"
  restore:
    !insertmacro ManagedFiles Restore "$4" "$6"
    RMDir "$INSTDIR\.dracula-previous"
    SetOutPath "$TEMP"
    RMDir "$INSTDIR"
  conflict:
    MessageBox MB_ICONSTOP "$(InstallFailed)" /SD IDOK
    SetErrorLevel 1
    Abort
  done:
SectionEnd

Section "Uninstall"
    !insertmacro Start
    StrCmp $2 "${APP}" 0 conflict
    StrCmp $7 "${VER}" 0 conflict
    !insertmacro ManagedFiles CheckFile "$4" "$6"
    ClearErrors
    CreateDirectory "$INSTDIR\.dracula-previous"
    IfErrors conflict
    !insertmacro ManagedFiles Save "$4" "$6"
    !insertmacro ManagedFiles Discard "$4" "$6"
    RMDir "$INSTDIR\.dracula-previous"
    IfErrors conflict
    IfFileExists "$INSTDIR\.dracula-previous" conflict
    Delete "$SMPROGRAMS\${APP}.lnk"
    DeleteRegKey HKCU "${KEY}"
    SetOutPath "$TEMP"
    RMDir "$INSTDIR"
    Goto done
  restore:
    !insertmacro ManagedFiles Restore "$4" "$6"
    RMDir "$INSTDIR\.dracula-previous"
  conflict:
    MessageBox MB_ICONSTOP "$(UninstallFailed)" /SD IDOK
    SetErrorLevel 1
    Abort
  done:
SectionEnd
'@
        [IO.File]::WriteAllLines("$work/setup.nsi", ($lines + $script), [Text.UTF8Encoding]::new($false))
        $previousShell = $env:DRACULA_NSIS_PWSH
        try {
            if ($Sign) { $env:DRACULA_NSIS_PWSH = Join-Path $PSHOME 'pwsh.exe' }
            & $compiler /NOCONFIG /V2 /WX /INPUTCHARSET UTF8 "$work/setup.nsi" | Out-Host
        } finally { $env:DRACULA_NSIS_PWSH = $previousShell }
        if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$work/deliver.exe" -PathType Leaf)) {
            throw "NSIS failed to compile the installer (exit $LASTEXITCODE)."
        }
        if ($Sign -and !(Test-Path -LiteralPath "$work/Uninstall.exe" -PathType Leaf)) {
            throw 'NSIS skipped the uninstaller signing step.'
        }
        [IO.File]::Move("$work/deliver.exe", $Destination)
    } finally {
        $dir = Get-Item -LiteralPath $work -Force
        if (!$dir.LinkType -and $dir.Name -ceq $leaf -and $dir.Parent.FullName -eq $parent.FullName) {
            Remove-Item -LiteralPath $dir.FullName -Recurse -Force
        }
    }
}
