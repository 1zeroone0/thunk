#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/.local/bin"
BIN="$BIN_DIR/thunk"
PLIST_DIR="$HOME/Library/LaunchAgents"
PLIST="$PLIST_DIR/dev.roone.thunk.plist"
UID_NUM="$(id -u)"

mkdir -p "$BIN_DIR" "$PLIST_DIR" "$HOME/notes/scratch"

echo "compiling thunk..."
swiftc -O -framework AppKit -framework Foundation "$REPO_DIR/tokens.swift" "$REPO_DIR/thunk.swift" "$REPO_DIR/tui.swift" -o "$BIN"

echo "running self-tests..."
"$BIN" --self-test

echo "installing LaunchAgent ($PLIST)..."
sed "s|__HOME__|$HOME|g" "$REPO_DIR/dev.roone.thunk.plist.in" > "$PLIST"

launchctl bootout "gui/$UID_NUM/dev.roone.thunk" 2>/dev/null || true
pkill -x thunk 2>/dev/null || true
launchctl bootstrap "gui/$UID_NUM" "$PLIST"
launchctl kickstart -k "gui/$UID_NUM/dev.roone.thunk"

echo "done: $BIN is running."
echo ""
echo "AeroSpace bindings (~/.config/aerospace/aerospace.toml):"
echo "  alt-n       = 'exec-and-forget notifyutil -p dev.roone.thunk.toggle'"
echo "  alt-shift-n = 'exec-and-forget notifyutil -p dev.roone.thunk.capture'"
echo "  alt-shift-p = 'exec-and-forget notifyutil -p dev.roone.thunk.palette'"
echo ""
echo "  [[on-window-detected]]"
echo "  if.app-name-regex-substring = 'thunk'"
echo "  run = 'layout floating'"
