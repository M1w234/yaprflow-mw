#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/yaprflow-hotkey-config-tests.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT
export CLANG_MODULE_CACHE_PATH="$TEST_DIR/module-cache"
export SWIFT_MODULE_CACHE_PATH="$TEST_DIR/module-cache"

/usr/bin/xcrun swiftc \
    "$REPO_ROOT/yaprflow/HotkeyConfig.swift" \
    "$REPO_ROOT/scripts/test-hotkey-config.swift" \
    -o "$TEST_DIR/test-hotkey-config"

"$TEST_DIR/test-hotkey-config"
