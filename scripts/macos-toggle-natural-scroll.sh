#!/usr/bin/env bash
set -E -e -u -o pipefail

# Toggle macOS system Natural Scrolling (com.apple.swipescrolldirection)
# and apply immediately via SkyLight without logging out.

current=$(/usr/bin/defaults read -g com.apple.swipescrolldirection)

if [[ $current == "1" ]]; then
	next_bool="false"
	next_py="False"
else
	next_bool="true"
	next_py="True"
fi

/usr/bin/python3 - "$next_py" <<'EOF'
import ctypes
import sys

enabled = sys.argv[1] == "True"

cf = ctypes.CDLL("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation")
cf.CFStringCreateWithCString.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_uint32]
cf.CFStringCreateWithCString.restype = ctypes.c_void_p
cf.CFPreferencesSetValue.argtypes = [
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_void_p,
]
cf.CFPreferencesSynchronize.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]
cf.CFPreferencesSynchronize.restype = ctypes.c_bool
cf.CFNotificationCenterGetDistributedCenter.restype = ctypes.c_void_p
cf.CFNotificationCenterPostNotification.argtypes = [
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_bool,
]
cf.CFRelease.argtypes = [ctypes.c_void_p]

value = ctypes.c_void_p.in_dll(cf, "kCFBooleanTrue" if enabled else "kCFBooleanFalse")
any_app = ctypes.c_void_p.in_dll(cf, "kCFPreferencesAnyApplication")
cur_user = ctypes.c_void_p.in_dll(cf, "kCFPreferencesCurrentUser")
any_host = ctypes.c_void_p.in_dll(cf, "kCFPreferencesAnyHost")

key = cf.CFStringCreateWithCString(None, b"com.apple.swipescrolldirection", 0x08000100)
cf.CFPreferencesSetValue(key, value, any_app, cur_user, any_host)
if not cf.CFPreferencesSynchronize(any_app, cur_user, any_host):
    raise SystemExit("CFPreferencesSynchronize failed")
cf.CFRelease(key)

sl = ctypes.CDLL("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight")
sl.SLSMainConnectionID.restype = ctypes.c_int
sl.SLSSetSwipeScrollDirection.argtypes = [ctypes.c_int, ctypes.c_bool]
sl.SLSSetSwipeScrollDirection.restype = ctypes.c_int

cid = sl.SLSMainConnectionID()
rc = sl.SLSSetSwipeScrollDirection(cid, enabled)
if rc != 0:
    raise SystemExit(f"SLSSetSwipeScrollDirection failed: {rc}")

center = cf.CFNotificationCenterGetDistributedCenter()
name = cf.CFStringCreateWithCString(
    None, b"SwipeScrollDirectionDidChangeNotification", 0x08000100
)
cf.CFNotificationCenterPostNotification(center, name, None, None, True)
cf.CFRelease(name)
EOF

echo "com.apple.swipescrolldirection: $next_bool"
