#!/bin/bash
# Keep vendor forms, generated images and raw OCR output out of source control.
set -euo pipefail
cd "$(dirname "$0")/../.."
suite=Scripts/ScannerBenchmark
work=.build/scanner
if [ "${1:-}" = "--additional" ]; then
    suite=$suite/additional
    work=$work/additional
fi
if [ -e "$work/cases" ] || [ -e "$work/logs" ]; then
    echo "Archive the previous .build/scanner directory before rerunning." >&2
    exit 1
fi
mkdir -p "$work"
cp "$suite"/{sources.sha256,gold.sha256,gold.json,providers.json} Scripts/ScannerBenchmark/generate.py "$work/"
cd "$work"
python3 - <<'PY'
import json
import subprocess
from pathlib import Path
for key, url in json.loads(Path("providers.json").read_text()).items():
    if not Path(key+".pdf").exists():
        subprocess.run(["curl","-fsSL","--proto","=https","--max-time","45","--retry","2",url,"-o",key+".pdf"],check=True)
PY
shasum -c sources.sha256
shasum -c gold.sha256
python3 generate.py
shasum -a 256 cases/* > cases.sha256
if [ "${1:-}" = "--additional" ]; then
    mkdir -p ../cases
    cp cases/* ../cases/
fi
