#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
version="${1:-$(curl -fsSL https://api.github.com/repos/openai/tunnel-client/releases/latest | jq -r '.tag_name | ltrimstr("v")')}"
version="${version#v}"
sums="$(curl -fsSL "https://github.com/openai/tunnel-client/releases/download/v${version}/SHA256SUMS.txt")"
amd64="$(printf '%s\n' "$sums" | while read -r hash file; do if [[ "$file" == "tunnel-client-runtime-v${version}-linux-amd64.zip" ]]; then echo "$hash"; fi; done)"
arm64="$(printf '%s\n' "$sums" | while read -r hash file; do if [[ "$file" == "tunnel-client-runtime-v${version}-linux-arm64.zip" ]]; then echo "$hash"; fi; done)"
[[ "$amd64" =~ ^[0-9a-f]{64}$ && "$arm64" =~ ^[0-9a-f]{64}$ ]]
jq -n --arg version "$version" --arg amd64 "$amd64" --arg arm64 "$arm64" '{version: $version, "x86_64-linux": $amd64, "aarch64-linux": $arm64}' >sources.json
