#!/usr/bin/env bash
# shellcheck shell=bash

die() {
  printf 'tarx: %s\n' "$*" >&2
  exit 1
}

log() {
  printf '%s\n' "$*"
}

validate_archive_paths() {
  local archive=$1 entry listing
  [[ -f "$archive" ]] || { printf 'tarx: archive not found: %s\n' "$archive" >&2; return 1; }
  listing=$(tar -tf "$archive") || return 1
  while IFS= read -r entry; do
    [[ -z "$entry" ]] && continue
    case "$entry" in
      /*)
        printf 'tarx: absolute path in archive: %s\n' "$entry" >&2
        return 1
        ;;
    esac
    while [[ "$entry" == ./* ]]; do
      entry="${entry#./}"
    done
    [[ -z "$entry" || "$entry" == "." ]] && continue
    case "/$entry/" in
      *"/../"*|*"/./"*)
        printf 'tarx: unsafe path in archive: %s\n' "$entry" >&2
        return 1
        ;;
    esac
  done <<< "$listing"
  return 0
}

create_archive() {
  local archive=$1 source=$2
  [[ -d "$source" ]] || die "source directory not found: $source"
  mkdir -p -- "$(dirname -- "$archive")"
  local tmpdir
  tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/tarx.XXXXXX")
  local -a tar_args=(--create --file "$tmpdir/archive.tar" --directory "$source")
  if [[ "$TARX_INCLUDE_WAL" != "1" ]]; then
    tar_args+=(--exclude='*-wal' --exclude='*-shm')
  fi
  tar_args+=(.)
  if ! tar "${tar_args[@]}"; then
    rm -rf -- "$tmpdir"
    die "could not create archive from $source"
  fi
  if ! mv -- "$tmpdir/archive.tar" "$archive"; then
    rm -rf -- "$tmpdir"
    die "could not move archive to $archive"
  fi
  rmdir -- "$tmpdir"
  log "created $archive"
}

extract_archive() {
  local archive=$1 dest=$2
  [[ -f "$archive" ]] || die "archive not found: $archive"
  if ! validate_archive_paths "$archive"; then
    die "refusing to extract $archive"
  fi
  mkdir -p -- "$dest"
  tar -xf "$archive" -C "$dest"
  log "extracted $archive to $dest"
}

list_archive() {
  local archive=$1
  [[ -f "$archive" ]] || die "archive not found: $archive"
  tar -tf "$archive"
}

backup_archive() {
  local source=$1
  local stamp archive
  stamp=$(date -u +%Y%m%dT%H%M%SZ)
  archive="${TARX_BACKUP_DIR}/${TARX_ARCHIVE_PREFIX}-${stamp}.tar"
  create_archive "$archive" "$source"
}
