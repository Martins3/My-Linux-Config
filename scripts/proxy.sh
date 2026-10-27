#!/bin/bash
set -euo pipefail

# 默认操作 Wi-Fi，也可通过第二个参数指定网络服务。
service="${2:-Wi-Fi}"
networksetup=/usr/sbin/networksetup

case "${1:-status}" in
  on|off)
    sudo "$networksetup" -setwebproxystate "$service" "$1"
    sudo "$networksetup" -setsecurewebproxystate "$service" "$1"
    ;;
  status)
    ;;
  *)
    echo "用法：bash ~/proxy.sh {on|off|status} [网络服务名称]"
    exit 1
    ;;
esac

echo "[$service] HTTP 代理："
"$networksetup" -getwebproxy "$service"
echo
echo "[$service] HTTPS 代理："
"$networksetup" -getsecurewebproxy "$service"
