#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist/Windows .build/go
export GOCACHE="$PWD/.build/go" CGO_ENABLED=0
cd Sources/Windows
go test ./...
GOOS=windows GOARCH=amd64 go build -trimpath -ldflags="-s -w -H=windowsgui" -o ../../dist/Windows/BlockBlind-x64.exe .
