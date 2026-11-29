#!/usr/bin/env bash
# Generate the single-file ./build-iso from tools/build-iso.in + src/ (tar.gz, base64). Deterministic output.
# The line marked @@COMMON@@ in build-iso.in is replaced by the shared helpers (src/.../usr/lib/revolt-os/common.sh).
set -euo pipefail
cd "$(dirname "$0")/.."
readonly COMMON=src/profile/blitzart/live-overlay/usr/lib/revolt-os/common.sh
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
[[ $(grep -c '@@COMMON@@' tools/build-iso.in) == 1 ]] || { echo "tools/build-iso.in needs exactly one @@COMMON@@ line" >&2; exit 1; }
tar --owner=0 --group=0 --numeric-owner --sort=name --mtime='2020-01-01 00:00:00 UTC' -cf - -C src . \
    | gzip -n -9 | base64 -w 76 > "$tmp"
{
    awk -v lib="$COMMON" '/@@COMMON@@/ { while ((getline l < lib) > 0) print l; close(lib); next } { print }' tools/build-iso.in
    cat "$tmp"
} > build-iso
chmod +x build-iso
echo "built: $(pwd)/build-iso ($(du -h build-iso | cut -f1))"
