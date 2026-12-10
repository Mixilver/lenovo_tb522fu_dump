#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
while IFS="|" read -r hash f; do
    echo "Joining: $f"
    cat -- "$f".[a-z][a-z] > "$f.joining"
    actual=$(sha256sum -- "$f.joining")
    [[ "${actual%% *}" == "$hash" ]] || { echo "Checksum mismatch: $f"; exit 1; }
    mv -- "$f.joining" "$f"
done < split_files.sha256
echo "All split files verified and restored."
