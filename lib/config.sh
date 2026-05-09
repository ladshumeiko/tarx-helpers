#!/usr/bin/env bash
# shellcheck shell=bash

load_config() {
  local file="${1:-${TARX_CONFIG:-config/tarx.toml}}"
  TARX_BACKUP_DIR="./backups"
  TARX_INCLUDE_WAL="1"
  TARX_ARCHIVE_PREFIX="sqlite"

  [[ -f "$file" ]] || return 0

  local line key value
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" ]] && continue
    [[ "$line" == *"="* ]] || continue
    key="${line%%=*}"
    value="${line#*=}"
    key="${key%"${key##*[![:space:]]}"}"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    case "$key" in
      backup_dir)
        value="${value:1:${#value}-2}"
        TARX_BACKUP_DIR="$value"
        ;;
      archive_prefix)
        value="${value:1:${#value}-2}"
        TARX_ARCHIVE_PREFIX="$value"
        ;;
      include_wal)
        case "$value" in
          true|1) TARX_INCLUDE_WAL="1" ;;
          false|0) TARX_INCLUDE_WAL="0" ;;
        esac
        ;;
    esac
  done < "$file"
}
