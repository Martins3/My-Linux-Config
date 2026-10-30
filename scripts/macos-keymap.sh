#!/bin/sh
# Swap Caps Lock/Escape and left Option/Command; right Option opens Mission Control.
# Map Fn to left Control for easier palm access.
# A LaunchAgent installed with --install reapplies mappings at login.
# HID key code = (usage page << 32) | usage ID; page 0x07 means keyboard.
# https://developer.apple.com/library/archive/technotes/tn2450/
set -eu

if [ "${1-}" = --install ]; then
  dotfiles_dir=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
  agent="$HOME/Library/LaunchAgents/local.dotfiles.keymap.plist"
  source_agent="$dotfiles_dir/config/launchagents/local.dotfiles.keymap.plist"
  if [ -e "$agent" ] || [ -L "$agent" ]; then
    if [ ! -L "$agent" ] || [ "$(readlink "$agent")" != "$source_agent" ]; then
      echo "Already exists; check manually: $agent" >&2
      exit 1
    fi
  else
    mkdir -p "$HOME/Library/LaunchAgents"
    ln -s "$source_agent" "$agent"
  fi
  domain="gui/$(id -u)"
  if ! /bin/launchctl print "$domain/local.dotfiles.keymap" >/dev/null 2>&1; then
    /bin/launchctl bootstrap "$domain" "$agent"
  else
    /bin/launchctl kickstart "$domain/local.dotfiles.keymap"
  fi
  exit 0
fi

caps_lock=0x700000039
escape=0x700000029
fn=0xFF00000003
apple_keyboard_fn=0xFF0100000003
left_control=0x7000000E0
left_option=0x7000000E2
left_command=0x7000000E3
right_option=0x7000000E6
right_command=0x7000000E7
mission_control=0xFF0100000010

# Repeat every ~33 ms (30 times/second), starting after a 200 ms hold.
# hidutil uses nanoseconds; defaults uses ticks of approximately 1/60 second.
repeat_interval_ns=33333333
initial_repeat_delay_ns=200000000
/usr/bin/defaults write -g KeyRepeat -int 2
/usr/bin/defaults write -g InitialKeyRepeat -int 12

# Swap Caps Lock/Escape and left Option/Command.
# Physical right Option opens Mission Control; right Command remains Option.
exec /usr/bin/hidutil property --set "{
  \"UserKeyMapping\": [
    {\"HIDKeyboardModifierMappingSrc\": $fn, \"HIDKeyboardModifierMappingDst\": $left_control},
    {\"HIDKeyboardModifierMappingSrc\": $apple_keyboard_fn, \"HIDKeyboardModifierMappingDst\": $left_control},
    {\"HIDKeyboardModifierMappingSrc\": $caps_lock, \"HIDKeyboardModifierMappingDst\": $escape},
    {\"HIDKeyboardModifierMappingSrc\": $escape, \"HIDKeyboardModifierMappingDst\": $caps_lock},

    {\"HIDKeyboardModifierMappingSrc\": $left_option, \"HIDKeyboardModifierMappingDst\": $left_command},
    {\"HIDKeyboardModifierMappingSrc\": $left_command, \"HIDKeyboardModifierMappingDst\": $left_option},

    {\"HIDKeyboardModifierMappingSrc\": $right_option, \"HIDKeyboardModifierMappingDst\": $mission_control},
    {\"HIDKeyboardModifierMappingSrc\": $right_command, \"HIDKeyboardModifierMappingDst\": $right_option}
  ],
  \"HIDKeyRepeat\": $repeat_interval_ns,
  \"HIDInitialKeyRepeat\": $initial_repeat_delay_ns
}"
