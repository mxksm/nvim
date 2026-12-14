#!/bin/sh
# The CLI forwards to an existing instance before creating a GUI. Using
# open -n here also registers the short-lived helper in the macOS Dock.
unset DYLD_INSERT_LIBRARIES
viewer=$(command -v sioyek) || viewer=
if [ -z "$viewer" ]; then
    for bundle in "$HOME/Applications/sioyek.app" /Applications/sioyek.app; do
        if [ -x "$bundle/Contents/MacOS/sioyek" ]; then
            viewer="$bundle/Contents/MacOS/sioyek"
            break
        fi
    done
fi
if [ -n "$viewer" ] && /usr/bin/pgrep -ix -u "$(id -u)" sioyek >/dev/null; then
    exec "$viewer" "$@"
fi

# Launch the app through macOS on cold starts so yabai sees the window.
resolved=$(realpath "$viewer" 2>/dev/null)
case "$resolved" in
    *.app/Contents/MacOS/sioyek) bundle=${resolved%/Contents/MacOS/sioyek} ;;
    *) bundle=sioyek ;;
esac
exec /usr/bin/open -a "$bundle" --args "$@"
