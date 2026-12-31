#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Mutate an actual first-boot transcript. Every bad variant must be refused.
set -eu
here=$(CDPATH= cd "$(dirname "$0")" && pwd)
cd "${1:?VM directory}"
cpus=${2:-1}
src=WRITE-$cpus.log.txt
digest=$(cut -d' ' -f1 kernel.sha256)
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
check() { sh "$here/check.sh" "$@" >/dev/null; }
reject() {
    if check "$@"; then echo "Accepted invalid transcript" >&2; exit 1; fi
}
check "$src" "$cpus" WRITE "$digest"
reject "$src" "$cpus" WRITE bad-digest
reject "$src" 99 WRITE "$digest"
reject "$src" "$cpus" PERSIST "$digest"
for pattern in 'BASELINE DHCP' 'BASELINE TCP' 'BASELINE ATF PASS' 'BASELINE WRITE' 'BASELINE PASS' 'entering state S5'; do
    grep -vF "$pattern" "$src" >"$tmp"
    reject "$tmp" "$cpus" WRITE "$digest"
done
for event in '[ 12.34] panic: trap' 'BASELINE FAIL' 'The following components reported failures:'; do
    { cat "$src"; echo "$event"; } >"$tmp"
    reject "$tmp" "$cpus" WRITE "$digest"
done
echo "PASS valid transcript and 12 negative checks"
