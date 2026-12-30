#!/bin/bash
# Optional fixtures for the simulator. Keep third-party PDFs outside the app and version control.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/contracts
while IFS=$'\t' read -r name sha url pages fields; do
    [[ "$name" =~ ^[a-zA-Z0-9]+$ && "$url" == https://* ]]
    file=".build/contracts/$name.pdf"
    if [[ ! -f "$file" ]]; then
        curl --fail --show-error --silent --location --proto '=https' --max-time 60 \
            --max-filesize 26214400 "$url" -o "$file.part"
        printf '%s  %s\n' "$sha" "$file.part" | shasum -a 256 -c -
        mv "$file.part" "$file"
    fi
    printf '%s  %s\n' "$sha" "$file" | shasum -a 256 -c -
done < Docs/Vertragstest.tsv
