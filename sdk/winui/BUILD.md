# Build the optional WinUI 3 adapter

Build this DLL when you want native WinUI controls inside a Dracula window on Windows x64. The normal Blood build, including `blood run daybook.main`, works without the adapter or its build tools.

Start in the **x64 Native Tools Command Prompt for Visual Studio** at the root of the Dracula checkout or kit. The commands below use `cmd.exe` syntax. Install Blood 0.0.30, Visual Studio's Desktop development with C++ workload and a Windows SDK with C++/WinRT. The tested SDK is 10.0.26100.0. Install the **Windows App Runtime 1.8 x64** framework package on each machine that will run the adapter.

## Generate headers and build

Locate the x64 runtime package directory containing `Microsoft.UI.Xaml.winmd`. To check the registered packages for the current user, run

```bat
set "PACKAGES=HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages"
reg query "%PACKAGES%" /f "Microsoft.WindowsAppRuntime.1.8_*_x64__*" /k
```

Choose the latest matching package key and run `reg query "FULL_KEY" /v PackageRootFolder` with that key. Use its absolute folder path for `RUNTIME` below. The version in this example may differ on your machine.

Restore or unpack NuGet package `Microsoft.Web.WebView2` version `1.0.3650.58`. Its `lib\Microsoft.Web.WebView2.Core.winmd` supplies the metadata referenced by the WinUI controls. Set `WEBVIEW` to that file if your NuGet cache lives elsewhere. The helper uses local files only.

```bat
set "RUNTIME=C:\Program Files\WindowsApps\Microsoft.WindowsAppRuntime.1.8_8000.994.2142.0_x64__8wekyb3d8bbwe"
set "WEBVIEW=%USERPROFILE%\.nuget\packages\microsoft.web.webview2\1.0.3650.58\lib\Microsoft.Web.WebView2.Core.winmd"
set "OUT=%TEMP%\dracula-winui-x64"
blood run tools/build_winui.blood -- --out "%OUT%" --runtime "%RUNTIME%" --webview "%WEBVIEW%"
```

The helper runs `cppwinrt.exe` from the developer prompt's PATH using the selected Windows SDK's `Windows.winmd` reference. To override either input, append `--cppwinrt "C:\path\to\cppwinrt.exe"` or `--windows "C:\path\to\Windows.winmd"`. For SDK 10.0.26100.0, these live under `%WindowsSdkDir%bin\10.0.26100.0\x64` and `%WindowsSdkDir%UnionMetadata\10.0.26100.0` respectively.

## Reuse generated headers

On subsequent builds, pass the directory **containing** `winrt\` from a matching projection. This skips metadata generation. Generate again when you change the Windows App Runtime or WebView2 metadata.

```bat
blood run tools/build_winui.blood -- --out "%OUT%" --headers "%OUT%\generated"
```

Both modes invoke `cl.exe` with C++20 and the static MSVC runtime. Use a dedicated output directory. It contains the DLL, the [typography dictionary](Dracula.Typography.xaml), linker intermediates and any generated headers.

## Deploy and verify

Copy **both** `dracula_winui.dll` and `Dracula.Typography.xaml` from `%OUT%` beside the application's `.exe`. Use the adapter and Blood package from the same revision. Restart the app after copying. The host loads the DLL from the executable's own directory and checks its [ABI](../../pkg/dracula/winui_abi.h). Adding the build directory to PATH does not enable the adapter.

Overlay routing requires **ABI 2** on both sides. Rebuild both the executable and the DLL when upgrading. Daybook uses Blood controls if the versions differ.

Verify that the DLL exports `dracula_winui_connect` and enable diagnostics on standard error for the next app launch in this prompt.

```bat
dumpbin /exports "%OUT%\dracula_winui.dll" | findstr dracula_winui_connect
set "DRACULA_WINUI_TRACE=1"
```

Clear diagnostics with `set "DRACULA_WINUI_TRACE="`. If the app still shows its Blood controls, check the x64 runtime installation, the two files beside the executable and the diagnostic output.

## Exercise native controls

The [native test](../../tools/winui_test.cpp) creates two hidden windows and invokes real XAML buttons. It checks selection, clipping, scale, language changes and teardown. It also checks pointer routing across partial overlaps, pending selections when a dialog opens and restored input after dismissal. Run from the checkout root with the same developer prompt. If reusing projections from another directory, set `HEADERS` to that path instead.

```bat
set "HEADERS=%OUT%\generated"
cl /nologo /EHsc /std:c++20 /utf-8 /bigobj /MT /I"%HEADERS%" tools\winui_test.cpp /Fo"%OUT%\winui_test.obj" /Fe"%OUT%\winui_test.exe" /link WindowsApp.lib user32.lib ole32.lib gdi32.lib comctl32.lib
"%OUT%\winui_test.exe"
blood test -k WinUI -k Daybook --engine native --frozen
```

Use the [Daybook walkthrough](../../docs/native-winui.md) to check the combined Blood and WinUI window.
