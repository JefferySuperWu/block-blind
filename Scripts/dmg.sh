#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d "$PWD/.build/dmg.XXXXXX")
ditto dist/macOS/防瞎.app "$stage/防瞎.app"
ln -s /Applications "$stage/Applications"
out=dist/macOS/BlockBlind-Universal.dmg
hdiutil create -ov -volname "防瞎 Block Blind" -srcfolder "$stage" -fs HFS+ -format UDZO "$out"
hdiutil verify "$out"
