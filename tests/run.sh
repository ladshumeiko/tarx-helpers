#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/tarx-test.XXXXXX")
trap 'rm -rf -- "$TMP"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

mkdir -p "$TMP/source" "$TMP/restore"
printf 'sqlite data\n' > "$TMP/source/app.db"
printf 'wal data\n' > "$TMP/source/app.db-wal"
printf 'notes\n' > "$TMP/source/notes.txt"

"$ROOT/bin/tarx" --config "$ROOT/config/tarx.toml" create "$TMP/backup.tar" "$TMP/source" >/dev/null
[[ -f "$TMP/backup.tar" ]] || fail "archive was not created"

listing=$("$ROOT/bin/tarx" list "$TMP/backup.tar")
case "$listing" in
  *app.db*) ;;
  *) fail "app.db missing from listing" ;;
esac

"$ROOT/bin/tarx" extract "$TMP/backup.tar" "$TMP/restore" >/dev/null
cmp "$TMP/source/app.db" "$TMP/restore/app.db"
cmp "$TMP/source/app.db-wal" "$TMP/restore/app.db-wal"

mkdir -p "$TMP/no-wal"
printf 'sqlite data\n' > "$TMP/no-wal/app.db"
printf 'wal data\n' > "$TMP/no-wal/app.db-wal"
cat > "$TMP/no-wal.toml" <<'EOF'
backup_dir = "./backups"
include_wal = false
archive_prefix = "sqlite"
EOF
"$ROOT/bin/tarx" --config "$TMP/no-wal.toml" create "$TMP/no-wal.tar" "$TMP/no-wal" >/dev/null
if "$ROOT/bin/tarx" list "$TMP/no-wal.tar" | grep -q 'app.db-wal'; then
  fail "wal file should have been excluded"
fi

mkdir -p "$TMP/backup-source"
printf 'sqlite data\n' > "$TMP/backup-source/app.db"
(
  cd "$TMP"
  "$ROOT/bin/tarx" --config "$ROOT/config/tarx.toml" backup "$TMP/backup-source" >/dev/null
)
backup_count=$(find "$TMP/backups" -name 'sqlite-*.tar' | wc -l | tr -d ' ')
[[ "$backup_count" -eq 1 ]] || fail "backup command did not create one archive"

if "$ROOT/bin/tarx" extract "$TMP/not-there.tar" "$TMP/restore-missing" >/dev/null 2>&1; then
  fail "missing archive was accepted"
fi

if tar --version 2>/dev/null | grep -q 'GNU tar'; then
  tar -cf "$TMP/bad.tar" -P "$TMP/source/app.db"
  if "$ROOT/bin/tarx" extract "$TMP/bad.tar" "$TMP/restore-bad" >/dev/null 2>&1; then
    fail "absolute archive path was accepted"
  fi
fi

printf 'ok\n'
