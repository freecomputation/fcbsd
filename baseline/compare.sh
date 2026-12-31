#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Compare the same groups and counts, allowing different timings.
set -eu
here=$(CDPATH= cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
verify() {
    dir=$1
    kernel=$2
    label=$3
    digest=$(sha256sum "$kernel" | cut -d' ' -f1)
    banner=$(LC_ALL=C strings "$kernel" | grep '^NetBSD 11\.1 (GENERIC) #' | head -1)
    test -n "$banner"
    for spec in WRITE-1 PERSIST-2; do
        log="$dir/$spec.log.txt"
        sh "$here/check.sh" "$log" "${spec#*-}" "${spec%-*}" "$digest"
        grep -Fq "] $banner" "$log"
    done
    grep -E '^(BASELINE ATF [a-z]|Summary for | +[0-9]+ .*test cases\.)' "$dir/WRITE-1.log.txt" >"$tmp/$label"
    test "$(wc -l <"$tmp/$label")" -eq 24
    test "$(grep -cE '^ +0 failed test cases\.$' "$tmp/$label")" -eq 4
}
verify "${1:?control VM directory}" "${2:?release kernel}" control
verify "${3:?source VM directory}" "${4:?built kernel}" source
if cmp -s "$2" "$4"; then echo "Control and candidate are the same binary" >&2; exit 1; fi
diff -u "$tmp/control" "$tmp/source"
echo "PASS matching ATF group totals and verified kernel identities"
