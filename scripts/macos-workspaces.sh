#!/bin/sh
# Install and check the native Control+1..4 Space shortcuts and local helpers.
# Create four ordinary desktops in Mission Control before applying this script.
set -eu

if [ "$(uname -s)" != Darwin ]; then
    echo "This script is for macOS." >&2
    exit 1
fi

dotfiles_dir=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
hotkeys_plist="$HOME/Library/Preferences/com.apple.symbolichotkeys.plist"
hammerspoon_path="$HOME/.hammerspoon"
hammerspoon_source="$dotfiles_dir/config/hammerspoon"
linearmouse_path="$HOME/Library/Application Support/linearmouse/linearmouse.json"
linearmouse_source="$dotfiles_dir/config/linearmouse/linearmouse.json"

ensure_link() {
    target=$1
    source=$2
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
        return
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
        echo "Already exists; check manually: $target" >&2
        return 1
    fi
    mkdir -p "$(dirname "$target")"
    ln -s "$source" "$target"
}

check_link() {
    target=$1
    source=$2
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ] && [ -e "$target" ]; then
        echo "OK: $target"
    else
        echo "Missing or incorrect link: $target"
    fi
}

check_shortcut() {
    desktop=$1
    id=$2
    keycode=$3
    enabled=$(/usr/libexec/PlistBuddy -c "Print :AppleSymbolicHotKeys:$id:enabled" "$hotkeys_plist" 2>/dev/null || true)
    actual_keycode=$(/usr/libexec/PlistBuddy -c "Print :AppleSymbolicHotKeys:$id:value:parameters:1" "$hotkeys_plist" 2>/dev/null || true)
    modifiers=$(/usr/libexec/PlistBuddy -c "Print :AppleSymbolicHotKeys:$id:value:parameters:2" "$hotkeys_plist" 2>/dev/null || true)
    if [ "$enabled" = true ] && [ "$actual_keycode" = "$keycode" ] && [ "$modifiers" = 262144 ]; then
        echo "OK: Control+$desktop switches to Desktop $desktop"
    else
        echo "Missing or different shortcut: Control+$desktop (macOS may not have saved the current session yet)"
    fi
}

check() {
    check_link "$hammerspoon_path" "$hammerspoon_source"
    check_link "$linearmouse_path" "$linearmouse_source"
    check_shortcut 1 118 18
    check_shortcut 2 119 19
    check_shortcut 3 120 20
    check_shortcut 4 121 21
    if [ "$(/usr/bin/defaults read com.apple.dock mru-spaces 2>/dev/null || true)" = 0 ]; then
        echo "OK: automatic Space rearrangement is disabled"
    else
        echo "Automatic Space rearrangement is not confirmed disabled"
    fi
    echo "Check desktop count and live shortcuts in Mission Control; preferences can lag the current session."
}

apply() {
    ensure_link "$hammerspoon_path" "$hammerspoon_source"
    ensure_link "$linearmouse_path" "$linearmouse_source"

    # Preserve other system shortcuts and keep the boolean/integer plist types.
    temp_dir=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/macos-workspaces.XXXXXX")
    hotkeys_file="$temp_dir/symbolichotkeys.plist"
    trap '/bin/rm -f "$hotkeys_file"; /bin/rmdir "$temp_dir"' 0
    /usr/bin/defaults export com.apple.symbolichotkeys "$hotkeys_file"
    /usr/bin/plutil -replace AppleSymbolicHotKeys.118 -json '{"enabled":true,"value":{"parameters":[65535,18,262144],"type":"standard"}}' "$hotkeys_file"
    /usr/bin/plutil -replace AppleSymbolicHotKeys.119 -json '{"enabled":true,"value":{"parameters":[65535,19,262144],"type":"standard"}}' "$hotkeys_file"
    /usr/bin/plutil -replace AppleSymbolicHotKeys.120 -json '{"enabled":true,"value":{"parameters":[65535,20,262144],"type":"standard"}}' "$hotkeys_file"
    /usr/bin/plutil -replace AppleSymbolicHotKeys.121 -json '{"enabled":true,"value":{"parameters":[65535,21,262144],"type":"standard"}}' "$hotkeys_file"
    /usr/bin/defaults import com.apple.symbolichotkeys "$hotkeys_file"
    /usr/bin/defaults write com.apple.dock mru-spaces -bool false
    echo "Native desktop shortcuts saved. Sign out and back in if macOS does not apply them immediately."
    echo "Start Hammerspoon, grant Accessibility access, and enable Launch at Login in its menu."
    echo "Start LinearMouse, grant Accessibility access, and enable Start at login in its settings."
    check
}

case "${1:-check}" in
    check) check ;;
    apply) apply ;;
    *) echo "Usage: $0 [check|apply]" >&2; exit 2 ;;
esac
