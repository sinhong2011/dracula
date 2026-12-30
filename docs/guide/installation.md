# Install the CLI

> Set up Dracula v0.5.0 and Blood 0.0.26 on Windows x64 or Apple silicon.

Install [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26), Git and PowerShell 7 on either platform. Make sure `blood` is on your `PATH` or set `BLOOD_EXE` to the compiler’s full path.

## Windows x64

Install Visual Studio Build Tools with **Desktop development with C++** and the Windows SDK. Install LLVM with Clang and `lld-link`. Run the following commands in PowerShell 7.

```powershell
Invoke-WebRequest https://github.com/sinhong2011/dracula/releases/download/v0.5.0/install.ps1 -OutFile install.ps1
./install.ps1
```

Open a new terminal to pick up the updated `PATH`.

## macOS on Apple silicon

Install Xcode Command Line Tools with `xcode-select --install` if needed. In Terminal, run the installer and add the CLI to the current shell’s `PATH`.

```sh
curl -fL https://github.com/sinhong2011/dracula/releases/download/v0.5.0/install.sh -o install.sh
sh ./install.sh
export PATH="$HOME/.local/bin:$PATH"
```

Add the final line to your shell profile to keep `dracula` available in new terminals.

## Verify the installation

```sh
dracula --version
dracula doctor
```

The first command should print `Dracula 0.5.0`. The second checks the compiler, Git and platform tools. Resolve any `[fix]` messages and run `dracula doctor` again. When it reports `Ready`, [build your first app](https://sinhong2011.github.io/dracula/guide/first-app).
