#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
flags=()
inc="$(xcode-select -p)/usr/include/swift"
if [[ -f "$inc/bridging.modulemap" && -f "$inc/module.modulemap" ]] && grep -q 'module SwiftBridging' "$inc/module.modulemap"; then
  touch .build/empty.map
  printf '{"version":0,"roots":[{"type":"file","name":"%s/module.modulemap","external-contents":"%s/.build/empty.map"}]}' "$inc" "$PWD" > .build/overlay.json
  flags=(-vfsoverlay "$PWD/.build/overlay.json")
fi
app=dist/macOS/防瞎.app
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Resources/Info.plist "$app/Contents/"
cp Resources/{Niuniu.png,AppIcon.icns} "$app/Contents/Resources/"
minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
for arch in x86_64 arm64; do
 swiftc "${flags[@]}" -target "$arch-apple-macosx$minimum" -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-$PWD/.build/modules}" Sources/Shared/*.swift Sources/macOS/*.swift Tests/Checks.swift -o ".build/$arch"
done
bin="$app/Contents/MacOS/FangXia"
lipo -create .build/{arm64,x86_64} -output "$bin"
lipo "$bin" -verify_arch arm64 x86_64
for arch in arm64 x86_64; do
 actual=$(otool -arch "$arch" -l "$bin" | awk '$1=="minos" {print $2}')
 test "$actual" = "$minimum" || { echo "$arch minimum $actual differs from $minimum" >&2; exit 1; }
done
codesign --force -s - "$app"
codesign --verify --strict "$app"
"$bin" --test
ditto "$app" 防瞎.app
