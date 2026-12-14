#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc -O Sources/ColorLensCore/*.swift Checks/main.swift -o .build/check-colors
.build/check-colors --check
