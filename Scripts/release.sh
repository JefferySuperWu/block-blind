#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
bash Scripts/mac.sh
bash Scripts/dmg.sh
bash Scripts/windows.sh
bash Scripts/ipad.sh
(cd dist && shasum -a 256 macOS/*.dmg Windows/*.exe iPad/*.zip > SHA256SUMS)
