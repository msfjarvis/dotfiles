#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
version="${1:-$(npm view @karakeep/mcp version)}"
npm pkg set "version=$version" "dependencies.@karakeep/mcp=$version"
npm install --package-lock-only --ignore-scripts --no-audit --no-fund
