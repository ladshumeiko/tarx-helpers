# tarx-helpers

Small Bash helpers for tar-based SQLite backups. `bin/tarx` creates archives, lists them, extracts them after rejecting absolute paths and `..` components, and can write timestamped backups to a configured directory.

## Quick start

```sh
git clone https://github.com/ladshumeiko/tarx-helpers.git
cd tarx-helpers
./bin/tarx --config config/tarx.toml create /tmp/sqlite-backup.tar ./data
./bin/tarx list /tmp/sqlite-backup.tar
./bin/tarx extract /tmp/sqlite-backup.tar /tmp/restore
```

The config file is optional. Without `--config` the script reads `config/tarx.toml` when present, then falls back to defaults.

## Commands

| Command | Arguments | Behaviour |
| --- | --- | --- |
| `create` | `ARCHIVE SOURCE` | Create an archive from a directory. |
| `extract` | `ARCHIVE DEST` | Validate member paths, then extract. |
| `list` | `ARCHIVE` | Print member names. |
| `backup` | `SOURCE` | Create a timestamped archive under `backup_dir`. |

## Flags and environment

| Flag / variable | Default | Purpose |
| --- | --- | --- |
| `--config PATH` | `config/tarx.toml` | Read TOML settings from PATH. |
| `TARX_CONFIG` | unset | Alternate config path. |
| `-h`, `--help` | unset | Print usage and exit 0. |

Exit codes: `0` success, `1` runtime or validation failure, `2` usage error.

## Config

```toml
backup_dir = "./backups"
include_wal = true
archive_prefix = "sqlite"
```

`include_wal = false` excludes `*-wal` and `*-shm` sidecar files. The parser accepts the three keys above and ignores comments and unknown keys.

## Sample output

```text
$ ./bin/tarx backup ./data
created ./backups/sqlite-20250614T091500Z.tar
$ ./bin/tarx list ./backups/sqlite-20250614T091500Z.tar
./
./app.db
./app.db-wal
```

## Tests

```sh
bash tests/run.sh
```

The test script uses temporary directories and the system `tar`; it does not touch the network.

## Limits

The path check is deliberately conservative and rejects `.` components as well as `..`. It assumes GNU or BSD tar is installed and does not preserve ownership. Empty archives are allowed, but missing source directories are not.
