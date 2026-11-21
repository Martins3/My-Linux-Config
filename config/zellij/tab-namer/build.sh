#!/usr/bin/env bash
set -E -e -u -o pipefail

# 编译 tab-namer 插件，产物放到 config/zellij/plugins/tab-namer.wasm
cd "$(dirname "$0")"
nix-shell -p rustup --run "cargo build --release --target wasm32-wasip1"
mkdir -p ../plugins
cp target/wasm32-wasip1/release/tab-namer.wasm ../plugins/tab-namer.wasm
echo "installed: $(realpath ../plugins/tab-namer.wasm)"
