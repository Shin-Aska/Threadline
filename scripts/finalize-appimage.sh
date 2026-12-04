#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

image=$(realpath "${1:?usage: finalize-appimage.sh path/to/Threadline.AppImage}")
test -f "$image"
directory=$(dirname "$image")
appdirs=("$directory"/*.AppDir)
appruns=("$directory"/tools/AppRun-*)
if (( ${#appdirs[@]} != 1 || ${#appruns[@]} != 1 )); then
  echo "Expected one Tauri AppDir and AppRun beside $image" >&2
  exit 1
fi

lib="${appdirs[0]}/usr/lib"
host_libraries=(
  "$lib"/libglib-2.0.so* "$lib"/libgobject-2.0.so* "$lib"/libgio-2.0.so*
  "$lib"/libgmodule-2.0.so* "$lib"/libnghttp2.so* "$lib"/libcurl.so* "$lib"/libcurl-gnutls.so*
)

# Tauri 2.13 embeds the GTK plugin, which forces GObject and GIO into the AppDir.
# Keep the host ABI libraries together and package the corrected AppDir with Tauri's output plugin.
plugin="$directory/tools/linuxdeploy-plugin-appimage.AppImage"
test -x "$plugin"
work=$(mktemp -d "$directory/.threadline-appimage.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
candidate="$work/$(basename "$image")"
rm -f -- "${host_libraries[@]}"
ARCH="${appruns[0]##*/AppRun-}" LDAI_OUTPUT="$candidate" APPIMAGE_EXTRACT_AND_RUN=1 \
  "$plugin" --appimage-extract-and-run --appdir "${appdirs[0]}"
"$(dirname "$0")/audit-appimage.sh" "$candidate"
mv -f -- "$candidate" "$image"
