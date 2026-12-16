#!/bin/bash
# A dead headless runner leaves a session marker. Reading status cleans it up.
# Even with debug logs enabled, stdout must contain exactly one JSON document.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp "${1:?pass the path to the built lume binary}" "$tmp/lume-local"
export LUME_HOME="$tmp/home" LUME_TELEMETRY_ENABLED=false LUME_LOG_LEVEL=debug
vm="$LUME_HOME/stale"
mkdir -p "$vm"
touch "$vm/disk.img" "$vm/nvram.bin"
cat > "$vm/config.json" <<'JSON'
{"os":"linux","cpuCount":2,"memorySize":4294967296,"diskSize":1073741824,"display":"1024x768","networkMode":"nat","macAddress":"02:00:00:00:00:11"}
JSON
for args in "get stale" "ls"; do
    echo '{"pid":999999,"vncEnabled":false,"startedAt":1700000000}' > "$vm/sessions.json"
    "$tmp/lume-local" $args --format json > "$tmp/result.json"
    python3 -c 'import json,sys
rows = json.load(sys.stdin)
assert [(r["name"], r["status"]) for r in rows] == [("stale", "stopped")]' < "$tmp/result.json"
    test ! -f "$vm/sessions.json"
done
