#!/bin/sh
# Install the contents of a verified app archive for this user only.
set -eu
package='@PACKAGE@'
prefix="$HOME/.local"
case $# in
    0) ;;
    2) [ "$1" = --prefix ] || exit 2; prefix=$2 ;;
    *) echo 'Usage: sh install.sh [--prefix ABSOLUTE_DIRECTORY]' >&2; exit 2 ;;
esac
die() { printf '%s\n' "$*" >&2; exit 1; }
# Use a quoted absolute path in Exec. Exclude desktop field codes, quoting
# characters and controls before interpolating a path into the entry.
case "$prefix" in
    /*) ;;
    *) die 'Use an absolute prefix.' ;;
esac
case "$prefix" in
    /|*[\"\$\%\\\`]*|*'
'*) die 'Use a plain path without desktop field codes or quoting characters.' ;;
esac
if printf '%s' "$prefix" | grep -q '[[:cntrl:]]'; then die 'Invalid prefix.'; fi
cd "$(dirname "$0")"
app="$prefix/lib/$package"
link="$prefix/bin/$package"
desktop="$prefix/share/applications/$package.desktop"
for path in "$app" "$link" "$desktop"; do
    if [ -e "$path" ] || [ -L "$path" ]; then die "Refusing to overwrite $path"; fi
done
for path in "bin/$package" lib/libwgpu_native.so Dracula-LICENSE.txt wgpu-LICENSE.txt "$package.desktop"; do
    [ -f "$path" ] && [ ! -L "$path" ] || die "Missing regular file $path"
done
mkdir -p "$prefix/lib" "$prefix/bin" "$prefix/share/applications"
mkdir "$app"
# Publish the launcher and desktop entry only after the payload is complete.
mkdir "$app/bin" "$app/lib"
install -m 755 "bin/$package" "$app/bin/$package"
install -m 644 lib/libwgpu_native.so "$app/lib/"
install -m 644 Dracula-LICENSE.txt wgpu-LICENSE.txt "$app/"
while IFS= read -r line; do
    case "$line" in
        Exec=*) printf 'Exec="%s"\n' "$app/bin/$package" ;;
        *) printf '%s\n' "$line" ;;
    esac
done < "$package.desktop" > "$app/$package.desktop"
ln -sT "$app/bin/$package" "$link"
ln -sT "$app/$package.desktop" "$desktop"
printf 'Installed %s\n' "$link"
