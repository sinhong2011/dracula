#!/bin/sh
# Install a verified desktop toolkit into a dedicated user directory.
set -eu

die() {
    printf 'Dracula: %s\n' "$*" >&2
    exit 1
}

version=0.7.0
download=no
prefix="$HOME/.local/share/dracula"
archive=
link="$HOME/.local/bin/dracula"
make_link=yes
while [ "$#" -gt 0 ]; do
    case $1 in
        --version|--prefix|--archive)
            [ "$#" -ge 2 ] && [ -n "$2" ] || die "$1 needs a value"
            case $1 in
                --version) version=$2; download=yes ;;
                --prefix) prefix=$2 ;;
                --archive) archive=$2 ;;
            esac
            shift 2 ;;
        --no-path) make_link=no; shift ;;
        --help|-h)
            echo 'Usage: sh install.sh [--version X.Y.Z] [--prefix DIR] [--archive FILE.tar.gz] [--no-path]'
            echo 'Defaults to a local native kit in dist/. Pass --version to request a published native kit.'
            echo 'Use the adjacent .sha256 with a local archive. --no-path skips the link in ~/.local/bin.'
            exit 0 ;;
        *) die "Unknown option $1" ;;
    esac
done
case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) platform=macos-arm64 ;;
    Linux-x86_64) platform=linux-x64 ;;
    *) die 'This installer requires macOS on Apple silicon or x86_64 Linux.' ;;
esac
case $version in *[!0-9.]*|'') die 'Expected a numeric release version' ;; esac
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die 'Expected a numeric release version'

case $prefix in /*) ;; *) prefix="$PWD/$prefix" ;; esac
prefix=${prefix%/}
case $prefix in ''|*/.|*/..|*/|"$HOME"|"$PWD") die 'Choose a dedicated toolkit directory' ;; esac
[ ! -L "$prefix" ] || die "Refusing to replace a symlink at $prefix"
keep_previous=no
if [ -e "$prefix" ]; then
    [ -d "$prefix" ] || die "Expected a directory at $prefix"
    if [ -n "$(ls -A "$prefix")" ]; then
        [ -f "$prefix/.dracula-install" ] && [ -f "$prefix/bin/dracula" ] ||
            die "Refusing to replace an unrelated directory at $prefix. Choose an empty --prefix."
        keep_previous=yes
    fi
fi
if [ "$make_link" = yes ] && { [ -e "$link" ] || [ -L "$link" ]; }; then
    [ -L "$link" ] && [ "$(readlink "$link")" = "$prefix/bin/dracula" ] ||
        die "Refusing to replace $link. Use --no-path to skip creating a link."
fi

parent=$(dirname "$prefix")
mkdir -p "$parent"
stage=$(mktemp -d "$parent/.dracula-install.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
trap 'exit 1' HUP INT TERM
if [ -z "$archive" ]; then
    name="dracula-$version-$platform.tar.gz"
    if [ "$download" = yes ]; then
        url="https://github.com/sinhong2011/dracula/releases/download/v$version/$name"
        archive="$stage/$name"
        curl -fsSL --retry 2 "$url.sha256" -o "$archive.sha256"
        curl -fsSL --retry 2 "$url" -o "$archive"
    else
        archive="$(dirname "$0")/dist/$name"
        [ -f "$archive" ] || die 'Run ./dracula bundle first or give --archive the path to a native kit.'
    fi
fi
case $archive in /*) ;; *) archive="$PWD/$archive" ;; esac
expected=$(awk 'NR==1 {print tolower($1)}' "$archive.sha256")
if [ "$platform" = linux-x64 ]; then
    actual=$(sha256sum < "$archive" | awk '{print $1}')
else
    actual=$(shasum -a 256 < "$archive" | awk '{print $1}')
fi
[ -n "$expected" ] && [ "$actual" = "$expected" ] || die 'SHA-256 verification failed. The toolkit was not installed.'

# Only extract regular files and directories beneath the distribution root.
tar -tzf "$archive" > "$stage/paths"
awk '!/^dracula\// || /\/\.\.?($|\/)/ || /\\/ {exit 1}' "$stage/paths" || die 'Unexpected archive path'
tar -tzvf "$archive" > "$stage/types"
awk '!/^[d-]/ {exit 1}' "$stage/types" || die 'Unexpected archive entry type'
COPYFILE_DISABLE=1 tar -xzf "$archive" -C "$stage"
kit="$stage/dracula"
for file in bin/dracula CLI-HELP.txt LICENSE workspace.blood pkg/dracula/package.blood docs/llms.txt .agents/skills/dracula/SKILL.md; do
    [ -f "$kit/$file" ] || die "Incomplete distribution. Missing $file."
done
[ "$(tr -d '\r\n' < "$kit/VERSION")" = "$version" ] || die "Expected Dracula $version"
# Inspect a local archive's launcher before replacing another installation.
case "$platform" in
    linux-x64) file -b "$kit/bin/dracula" | grep -Eq '^ELF 64-bit .*x86-64' || die 'Expected a Linux x64 launcher.' ;;
    macos-arm64) file -b "$kit/bin/dracula" | grep -Eq 'Mach-O .*arm64' || die 'Expected an Apple silicon launcher.' ;;
esac
chmod 755 "$kit/bin/dracula"
printf '%s\n' "$version" > "$kit/.dracula-install"

if [ "$keep_previous" = yes ]; then
    backup="$prefix.previous-${stage##*.}"
    [ ! -e "$backup" ] && [ ! -L "$backup" ] || die 'Cannot safely retain previous installation'
    mv "$prefix" "$backup"
elif [ -d "$prefix" ]; then
    rmdir "$prefix"
fi
if ! mv "$kit" "$prefix"; then
    if [ "$keep_previous" = yes ]; then mv "$backup" "$prefix"; fi
    die 'Could not install the toolkit'
fi
if [ "$keep_previous" = yes ]; then echo "Previous installation retained at $backup"; fi
echo "Installed Dracula $version in $prefix."
if [ "$make_link" = yes ]; then
    mkdir -p "$(dirname "$link")"
    if [ ! -L "$link" ]; then ln -s "$prefix/bin/dracula" "$link"; fi
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) echo 'Add this to your shell profile and start a new terminal: export PATH="$HOME/.local/bin:$PATH"' ;;
    esac
    echo 'Run dracula doctor.'
else
    printf 'Run "%s/bin/dracula" doctor\n' "$prefix"
fi
