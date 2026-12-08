#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
destination=${1:?usage: scripts/package-stage.sh DESTINATION}
case "$destination" in
    /)
        echo "refusing to stage directly into /" >&2
        exit 2
        ;;
    /*) ;;
    *) destination="$root/$destination" ;;
esac

if [ -L "$destination" ] || { [ -e "$destination" ] && [ ! -d "$destination" ]; }; then
    echo "package destination must be a directory: $destination" >&2
    exit 2
fi
if [ -d "$destination" ] && [ -n "$(find "$destination" -mindepth 1 -print -quit)" ]; then
    echo "package destination is not empty: $destination" >&2
    exit 2
fi

binary_directory=${SKWD_WALL_BIN_DIR:-$root/target/release}
case "$binary_directory" in
    /*) ;;
    *) binary_directory="$root/$binary_directory" ;;
esac

binary="$binary_directory/skwd-wall"
if [ ! -f "$binary" ] || [ ! -x "$binary" ]; then
    echo "missing executable Wall release binary: $binary" >&2
    exit 1
fi

for path in \
    "$root/LICENSE" \
    "$root/data/skwd-wall.desktop" \
    "$root/data/skwd-wall.metainfo.xml" \
    "$root/data/skwd-wall.svg"
do
    if [ ! -f "$path" ]; then
        echo "missing Wall package material: $path" >&2
        exit 1
    fi
done

if [ -z "$(find "$root/LICENSES" -maxdepth 1 -type f -name '*.txt' -print -quit)" ]; then
    echo "missing Wall third-party license material in $root/LICENSES" >&2
    exit 1
fi

umask 022
license_directory="$destination/usr/share/licenses/skwd-wall-v2"
third_party_directory="$license_directory/third-party"
mkdir -p \
    "$destination/usr/bin" \
    "$destination/usr/share/applications" \
    "$destination/usr/share/icons/hicolor/scalable/apps" \
    "$destination/usr/share/metainfo" \
    "$third_party_directory"

install -m755 "$binary" "$destination/usr/bin/skwd-wall-v2"
install -m644 "$root/data/skwd-wall.desktop" \
    "$destination/usr/share/applications/skwd-wall-v2.desktop"
install -m644 "$root/data/skwd-wall.svg" \
    "$destination/usr/share/icons/hicolor/scalable/apps/skwd-wall-v2.svg"
install -m644 "$root/data/skwd-wall.metainfo.xml" \
    "$destination/usr/share/metainfo/org.skwd.wall.v2.metainfo.xml"
install -m644 "$root/LICENSE" "$license_directory/LICENSE"
for license in "$root"/LICENSES/*.txt; do
    install -m644 "$license" "$third_party_directory/$(basename "$license")"
done
