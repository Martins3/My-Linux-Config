#!/usr/bin/env bash
set -E -e -u -o pipefail

# 编译 tab-namer 插件，产物放到仓库外，避免被 git clean -dfx 删除
cd "$(dirname "$0")"
nix-shell -p rustup --run "cargo build --release --target wasm32-wasip1"
out="$HOME/.local/share/zellij/plugins"
mkdir -p "$out"
cp target/wasm32-wasip1/release/tab-namer.wasm "$out/tab-namer.wasm"
echo "installed: $out/tab-namer.wasm"
