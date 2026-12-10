#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d '/tmp/Helix MIME smoke.XXXXXX')"
trap 'rm -rf "$TMP"' EXIT

export HOME="$TMP/home with spaces"
export XDG_DATA_HOME="$HOME/data"
export XDG_CONFIG_HOME="$HOME/config"
export PATH="$TMP/bin:$PATH"
APPDIR="$TMP/App Dir"
mkdir -p "$TMP/bin" "$APPDIR/usr/share/mime/packages" "$APPDIR/usr/bin" \
  "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons/hicolor/512x512/mimetypes" \
  "$HOME/Applications" "$XDG_DATA_HOME/mime/packages"
printf 'unrelated package must survive\n' > "$XDG_DATA_HOME/mime/packages/helix.xml"
cp "$ROOT/packaging/AppRun.wrapped" "$APPDIR/AppRun.wrapped"
cp "$ROOT/packaging/helix.xml" "$APPDIR/usr/share/mime/packages/helix.xml"
cp "$ROOT/assets/helix-source-file.png" "$APPDIR/usr/share/icons/hicolor/512x512/mimetypes/k8-gh-helix-source.png"
printf '<svg xmlns="http://www.w3.org/2000/svg"/>\n' > "$APPDIR/helix.svg"
printf 'fake appimage\n' > "$TMP/source AppImage.AppImage"
cat > "$APPDIR/usr/bin/helix-terminal-linux" <<'EOF'
#!/bin/sh
printf '<%s>\n' "$@" > "$HELIX_ARGS_OUT"
EOF
chmod +x "$APPDIR/usr/bin/helix-terminal-linux" "$APPDIR/AppRun.wrapped"

cat > "$TMP/bin/xdg-mime" <<'EOF'
#!/bin/sh
set -eu
prefs="$XDG_CONFIG_HOME/mimeapps.list"
case "$1" in
  query)
    mime="$3"
    [ -f "$prefs" ] || exit 0
    awk -F= -v key="$mime" '
      /^\[/ { section = $0 }
      section == "[Default Applications]" && $1 == key {
        split($2, apps, ";")
        print apps[1]
        exit
      }
    ' "$prefs"
    ;;
  default)
    app="$2"
    mime="$3"
    line="$mime=$app;"
    mkdir -p "$(dirname "$prefs")"
    [ -f "$prefs" ] || printf '[Default Applications]\n' > "$prefs"
    if ! grep -Fqx '[Default Applications]' "$prefs"; then
      printf '\n[Default Applications]\n' >> "$prefs"
    fi
    temp="$prefs.tmp.$$"
    awk -v key="$mime=" -v replacement="$line" '
      BEGIN { section = ""; found = 0 }
      /^\[/ {
        if (section == "[Default Applications]" && !found) {
          print replacement
          found = 1
        }
        section = $0
      }
      section == "[Default Applications]" && index($0, key) == 1 {
        if (!found) print replacement
        found = 1
        next
      }
      { print }
      END { if (!found) print replacement }
    ' "$prefs" > "$temp"
    mv -f "$temp" "$prefs"
    ;;
  *) exit 2 ;;
esac
EOF
cat > "$TMP/bin/update-mime-database" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$TMP/bin/update-desktop-database" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod +x "$TMP/bin/xdg-mime" "$TMP/bin/update-mime-database" "$TMP/bin/update-desktop-database"

xdg-mime default editor.desktop text/x-helix
xdg-mime default editor.desktop text/plain
APPIMAGE="$TMP/source AppImage.AppImage" "$APPDIR/AppRun.wrapped" --install >/dev/null
[ "$(xdg-mime query default text/x-helix)" = "helix.desktop" ]
[ "$(cat "$XDG_CONFIG_HOME/helix/previous-text-x-helix-handler")" = "editor.desktop" ]
grep -Fqx "Exec=\"$HOME/Applications/Helix-0.11.1_echo-x86_64.AppImage\" %f" "$XDG_DATA_HOME/applications/helix.desktop"
grep -Fqx 'MimeType=text/x-helix;' "$XDG_DATA_HOME/applications/helix.desktop"
[ -f "$XDG_DATA_HOME/mime/packages/k8-gh-helix.xml" ]
[ -f "$XDG_DATA_HOME/icons/hicolor/512x512/mimetypes/k8-gh-helix-source.png" ]
cmp "$APPDIR/usr/share/icons/hicolor/512x512/mimetypes/k8-gh-helix-source.png" \
  "$XDG_DATA_HOME/icons/hicolor/512x512/mimetypes/k8-gh-helix-source.png"
[ "$(cat "$XDG_DATA_HOME/mime/packages/helix.xml")" = 'unrelated package must survive' ]
python3 - "$XDG_DATA_HOME/mime/packages/k8-gh-helix.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
ns = {'m': 'http://www.freedesktop.org/standards/shared-mime-info'}
node = root.find('m:mime-type', ns)
assert node is not None and node.attrib['type'] == 'text/x-helix'
assert node.find('m:glob', ns).attrib['pattern'] == '*.hlx'
assert node.find('m:icon', ns).attrib['name'] == 'k8-gh-helix-source'
PY

file="$TMP/source with spaces.hlx"
printf 'helix console\npulse "ok"\n' > "$file"
export HELIX_ARGS_OUT="$TMP/forwarded args.txt"
"$APPDIR/AppRun.wrapped" "$file"
grep -Fqx "<$file>" "$HELIX_ARGS_OUT"

# Reinstall must keep the first saved handler, and uninstall restores it.
APPIMAGE="$TMP/source AppImage.AppImage" "$APPDIR/AppRun.wrapped" --install >/dev/null
[ "$(cat "$XDG_CONFIG_HOME/helix/previous-text-x-helix-handler")" = "editor.desktop" ]
"$APPDIR/AppRun.wrapped" --uninstall >/dev/null
[ "$(xdg-mime query default text/x-helix)" = "editor.desktop" ]
[ ! -e "$XDG_DATA_HOME/mime/packages/k8-gh-helix.xml" ]

# A changed handler is captured on reinstall and restored when Helix is removed.
APPIMAGE="$TMP/source AppImage.AppImage" "$APPDIR/AppRun.wrapped" --install >/dev/null
xdg-mime default other.desktop text/x-helix
APPIMAGE="$TMP/source AppImage.AppImage" "$APPDIR/AppRun.wrapped" --install >/dev/null
[ "$(cat "$XDG_CONFIG_HOME/helix/previous-text-x-helix-handler")" = "other.desktop" ]
[ "$(xdg-mime query default text/x-helix)" = "helix.desktop" ]
"$APPDIR/AppRun.wrapped" --uninstall >/dev/null
[ "$(xdg-mime query default text/x-helix)" = "other.desktop" ]
[ "$(cat "$XDG_DATA_HOME/mime/packages/helix.xml")" = 'unrelated package must survive' ]
[ ! -e "$XDG_DATA_HOME/icons/hicolor/512x512/mimetypes/k8-gh-helix-source.png" ]

# With no earlier default, uninstall removes Helix's user-scoped default entry.
: > "$XDG_CONFIG_HOME/mimeapps.list"
APPIMAGE="$TMP/source AppImage.AppImage" "$APPDIR/AppRun.wrapped" --install >/dev/null
"$APPDIR/AppRun.wrapped" --uninstall >/dev/null
[ -z "$(xdg-mime query default text/x-helix)" ]
! grep -Fq 'text/x-helix=helix.desktop;' "$XDG_CONFIG_HOME/mimeapps.list"

# Without xdg-mime, remove only Helix's entry and preserve any other listed handler.
mkdir -p "$TMP/no-xdg"
for tool in dirname awk mv rm rmdir; do
  ln -s "$(command -v "$tool")" "$TMP/no-xdg/$tool"
done
APPIMAGE="$TMP/source AppImage.AppImage" "$APPDIR/AppRun.wrapped" --install >/dev/null
printf '[Default Applications]\ntext/x-helix=helix.desktop;other.desktop;\n' > "$XDG_CONFIG_HOME/mimeapps.list"
PATH="$TMP/no-xdg" "$APPDIR/AppRun.wrapped" --uninstall >/dev/null
grep -Fqx 'text/x-helix=other.desktop;' "$XDG_CONFIG_HOME/mimeapps.list"

echo 'Linux MIME install/uninstall, handler-change reinstall, collision preservation, no-default/no-xdg cleanup, and spaced-path forwarding: OK'
