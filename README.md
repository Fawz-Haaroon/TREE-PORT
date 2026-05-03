# Treeport

A CLI time machine for viewing, browsing, and restoring file versions from filesystem snapshots (ZFS, BTRFS, NILFS2, Restic, Time Machine).

## Build & Run

- **Language:** Rust (edition 2024)
- **Build:** `cargo build --release`
- **Binary:** `target/release/treeport` (6.1MB optimized)
- **Version:** 0.49.9
- **Status:** Compiles with 0 errors, 0 warnings

## Project Structure

### Source Layout (`src/`)

| Module | Purpose |
|---|---|
| `main.rs` | Entry point, global config, execution dispatch |
| `background/` | Deleted file search, recursive operations |
| `config/` | CLI arg parsing (clap), config generation, zsh hotkey install |
| `data/` | Path handling, selection data structures |
| `display/` | Output formatting (maps, versions, display wrapper) |
| `filesystem/` | Mount detection, snapshot discovery, aliases, alt stores |
| `interactive/` | 4 modes: browse, select, prune, restore (+ preview, cache) |
| `library/` | Utilities: diff/copy, file ops, iterator extensions, error types |
| `lookup/` | Version lookup, deleted detection, snap name mapping |
| `roll_forward/` | Roll forward to snapshots (diff events, exec, hard links) |
| `zfs/` | ZFS commands, snapshot guards, snapshot mount handling |

### Other Files

- `scripts/` - Shell helper scripts (bowie, equine, nicotine, ounce, etc.)
- `Cargo.toml` / `Cargo.lock` - Rust dependencies
- `treeport.1` - Man page
- `packaging/` - Package build scripts (Debian, Arch)
- `.rustfmt.toml` - Code formatting config
- `USAGE_GUIDE.md` - Comprehensive usage guide with examples

### Key Types

- `TreeportResult<T>` - Main result type (in `library/results.rs`)
- `TreeportError` - Main error type
- `Config` - Global configuration (in `config/generate.rs`)

### Environment Variables

- `TREEPORT_RESTORE_MODE` - Default restore mode (copy, overwrite, guard)
- `TREEPORT_MAP_ALIASES` - Directory alias mappings for remote shares
- `TREEPORT_NO_CLONE` - Disable reflink clone operations
- `TREEPORT_REMOTE_DIR` - Remote directory path
- `TREEPORT_LOCAL_DIR` - Local directory path
