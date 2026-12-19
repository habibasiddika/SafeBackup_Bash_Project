#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
bash -n "$ROOT/main.sh"
mkdir -p "$TMP/source/sub"
printf 'backup test one\n' > "$TMP/source/a.txt"
printf 'backup test two\n' > "$TMP/source/sub/b.txt"
bash "$ROOT/main.sh" --create "$TMP/source" "$TMP/backups" > "$TMP/create.out"
archive="$(find "$TMP/backups" -maxdepth 1 -type f -name 'SafeBackup_*.tar.gz' | head -1)"
test -n "$archive"
(cd "$(dirname "$archive")" && sha256sum -c "$(basename "$archive").sha256")
mkdir "$TMP/restored"
tar -xzf "$archive" -C "$TMP/restored"
cmp "$TMP/source/a.txt" "$TMP/restored/a.txt"
cmp "$TMP/source/sub/b.txt" "$TMP/restored/sub/b.txt"
echo "PASS: Bash syntax check"
echo "PASS: backup archive creation"
echo "PASS: SHA-256 verification"
echo "PASS: restore and file comparison"
