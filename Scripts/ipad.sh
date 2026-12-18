#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
app=dist/iPad/BlockBlind.swiftpm
mkdir -p "$app/Resources"
cp Sources/iPad/*.swift Sources/Shared/*.swift "$app/"
cp Resources/Niuniu.png "$app/Resources/"
ditto -c -k --keepParent "$app" dist/iPad/BlockBlind-iPad-source.zip
