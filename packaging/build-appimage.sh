#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="0.11.1_echo"
BASE_IMAGE="${HELIX_APPIMAGE_BASE:-$ROOT/dist/Helix-0.11.0-x86_64.AppImage}"
OUTPUT="$ROOT/dist/Helix-$VERSION-x86_64.AppImage"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/helix-build-tools"
APPIMAGETOOL="${APPIMAGETOOL:-$CACHE/appimagetool-x86_64.AppImage}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/helix-appimage.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

run_x86_64() {
  case "$(uname -m)" in
    x86_64)
      APPIMAGE_EXTRACT_AND_RUN=1 "$@"
      ;;
    aarch64|arm64)
      command -v qemu-x86_64 >/dev/null 2>&1 || {
        echo 'qemu-x86_64 is required to build an x86_64 AppImage on ARM64.' >&2
        exit 1
      }
      APPIMAGE_EXTRACT_AND_RUN=1 qemu-x86_64 -L / "$@"
      ;;
    *)
      echo "Unsupported build host architecture: $(uname -m)" >&2
      exit 1
      ;;
  esac
}

if [[ ! -f "$BASE_IMAGE" ]]; then
  echo "AppImage dependency template not found: $BASE_IMAGE" >&2
  echo "Set HELIX_APPIMAGE_BASE to a compatible Helix AppImage that bundles GTK3." >&2
  exit 1
fi
if [[ ! -x "$BASE_IMAGE" ]]; then chmod +x "$BASE_IMAGE"; fi
mkdir -p "$CACHE" "$ROOT/dist"

if [[ ! -x "$APPIMAGETOOL" ]]; then
  if command -v appimagetool >/dev/null 2>&1; then
    APPIMAGETOOL="$(command -v appimagetool)"
  else
    command -v curl >/dev/null 2>&1 || { echo 'curl is required to download appimagetool.' >&2; exit 1; }
    curl -fL --retry 3 \
      https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage \
      -o "$APPIMAGETOOL"
    chmod +x "$APPIMAGETOOL"
  fi
fi

(
  cd "$WORK"
  run_x86_64 "$BASE_IMAGE" --appimage-extract >/dev/null
)
APPDIR="$WORK/squashfs-root"
install -m 0755 "$ROOT/dist/helix-linux-x86_64" "$APPDIR/usr/bin/helix-linux-x86_64"
install -m 0755 "$ROOT/dist/helix-terminal-linux" "$APPDIR/usr/bin/helix-terminal-linux"
install -m 0755 "$ROOT/packaging/AppRun.wrapped" "$APPDIR/AppRun.wrapped"
install -m 0644 "$ROOT/packaging/helix.desktop" "$APPDIR/usr/share/applications/helix.desktop"
mkdir -p "$APPDIR/usr/share/mime/packages"
install -m 0644 "$ROOT/packaging/helix.xml" "$APPDIR/usr/share/mime/packages/helix.xml"
mkdir -p "$APPDIR/usr/share/icons/hicolor/512x512/mimetypes"
install -m 0644 "$ROOT/assets/helix-source-file.png" \
  "$APPDIR/usr/share/icons/hicolor/512x512/mimetypes/k8-gh-helix-source.png"
ln -sfn usr/share/applications/helix.desktop "$APPDIR/helix.desktop"
mkdir -p "$APPDIR/usr/share/icons/hicolor/512x512/apps"
find "$APPDIR/usr/share/icons/hicolor" -name 'helix.*' -delete
install -m 0644 "$ROOT/assets/helix-icon.png" "$APPDIR/usr/share/icons/hicolor/512x512/apps/helix.png"
ln -sfn usr/share/icons/hicolor/512x512/apps/helix.png "$APPDIR/helix.png"
rm -f "$APPDIR/.DirIcon" "$APPDIR/helix.svg"
mkdir -p "$APPDIR/usr/share/doc/helix"
install -m 0644 "$ROOT/README.md" "$ROOT/GUIDE.md" "$ROOT/AI_INSTRUCTIONS.md" "$ROOT/CHANGELOG.md" "$ROOT/LICENSE" "$APPDIR/usr/share/doc/helix/"
rm -f "$APPDIR/usr/share/doc/helix/BUILDING_RU.txt" \
  "$APPDIR/usr/share/doc/helix/CHANGELOG_RU.txt" \
  "$APPDIR/usr/share/doc/helix/GEMINI_RECOMMENDATIONS_RU.txt" \
  "$APPDIR/usr/share/doc/helix/HELIX_0.9.2_GUIDE_RU.txt" \
  "$APPDIR/usr/share/doc/helix/HELIX_AI_INSTRUCTIONS_RU.txt"
mkdir -p "$APPDIR/usr/share/doc/helix/docs" "$APPDIR/usr/share/doc/helix/examples"
install -m 0644 "$ROOT/docs/GGUF.md" "$ROOT/docs/BUILDING.md" "$APPDIR/usr/share/doc/helix/docs/"
install -m 0644 "$ROOT"/examples/*.hlx "$ROOT"/examples/*.py "$APPDIR/usr/share/doc/helix/examples/"

chmod -R a+rX "$APPDIR"

ARCH=x86_64 VERSION="$VERSION" run_x86_64 "$APPIMAGETOOL" --no-appstream "$APPDIR" "$OUTPUT"
chmod +x "$OUTPUT"
printf 'Built %s\n' "$OUTPUT"
