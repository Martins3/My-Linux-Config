#!/bin/sh
# Configure native macOS App Shortcuts for Microsoft Edge only.
# Includes English and Simplified Chinese menu titles from Edge's macOS resources.
set -eu

if [ "$(uname -s)" != Darwin ]; then
    echo "This script is for macOS." >&2
    exit 1
fi

domain=com.microsoft.edgemac

check() {
    /usr/bin/defaults read "$domain" NSUserKeyEquivalents
}

apply() {
    # -dict-add preserves unrelated App Shortcuts.
    # Cocoa shortcut notation: ^ = Control, $ = Shift.
    /usr/bin/defaults write "$domain" NSUserKeyEquivalents -dict-add \
        "New Tab" "^t" \
        "新建标签页" "^t" \
        "Close Tab" "^w" \
        "关闭标签页" "^w" \
        "Refresh This Page" "^r" \
        "刷新此页面" "^r" \
        "Reopen Closed Tab" "^\$t" \
        "重新打开关闭的标签页" "^\$t"
    check
    echo "Saved: Ctrl+T, Ctrl+W, Ctrl+R, Ctrl+Shift+T (Microsoft Edge only)."
    echo "Fully quit and reopen Edge, then verify the shortcuts in its menus."
}

case "${1:-check}" in
    check) check ;;
    apply) apply ;;
    *) echo "Usage: $0 [check|apply]" >&2; exit 2 ;;
esac
