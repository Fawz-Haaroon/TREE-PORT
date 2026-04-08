# treeport — Usage Guide

- [Display modes](#display-modes)
- [Output formats](#output-formats)
- [Interactive modes](#interactive-modes)
- [Deleted files](#deleted-files)
- [Snapshot management](#snapshot-management)
- [Alternative backends](#alternative-backends)
- [Environment variables](#environment-variables)
- [Advanced flags](#advanced-flags)
- [Helper scripts](#helper-scripts)

---

## Display modes

**Default** — list all unique versions of one or more files:

```bash
treeport ~/.zshrc
treeport /etc/nginx/nginx.conf /etc/hosts
```

Versions are deduplicated by modify time + size. Each block shows snapshot versions above the separator and the live version below.

**Pipe from stdin:**

```bash
find /etc -name "*.conf" -maxdepth 2 | treeport
```

**Most recent snapshot only:**

```bash
treeport -l file.txt
treeport -l=no-ditto file.txt       # only if it differs from live
treeport -l=none file.txt           # live path only when no snapshot exists
```

**Count versions per file:**

```bash
treeport --num-versions /etc/nginx/*.conf
treeport --num-versions=graph /etc/nginx/*.conf
treeport --num-versions=multiple /etc/nginx/*.conf
treeport --num-versions=single-no-snap /etc/nginx/*.conf
```

**Mount point for a file:**

```bash
treeport -m /home/user/notes.txt             # dataset mount directory
treeport -m=dataset /home/user/notes.txt     # underlying dataset/device
treeport -m=relative /home/user/notes.txt    # relative path from mount
```

---

## Output formats

| Flag | Format |
|---|---|
| *(default)* | Pretty-printed with separators |
| `--json` | JSON |
| `--csv` | CSV — timestamp, size, path |
| `-n` / `--raw` | Newline-delimited paths only |
| `-0` / `--zero` | Null-delimited paths — safe for filenames with spaces |
| `--not-so-pretty` | Unformatted, no borders |

```bash
treeport --json /etc/nginx/nginx.conf

treeport -n --omit-ditto /var/log/syslog | xargs -I{} du -sh "{}"
treeport -0 ~/my\ documents/*.txt | xargs -0 ls -la

treeport --csv /home/user/documents/report.docx
```

---

## Interactive modes

All interactive modes open a fuzzy search interface. Use `-e` / `--exact` to switch to exact matching.

### Browse (`-b`)

Browse a directory, then display all snapshot versions of the selected file:

```bash
treeport -b .
treeport -b /etc/nginx/
treeport -b -R ~                    # recurse
```

### Select (`-s`)

Browse, then select a specific snapshot version to output:

```bash
treeport -s file.txt                # print path
treeport -s=contents file.txt       # print file contents to stdout
treeport -s=preview file.txt        # run preview command on selection
```

### Copy (`-c`) — non-destructive restore

Browse, select a snapshot version, write it to the current directory as
`filename.treeport_restored.YYYY-MM-DD-HH:MM:SS`. The live file is untouched.
Refuses to run if a file already exists at that destination.

```bash
treeport -c file.txt
treeport -c=preserve file.txt       # preserve permissions, timestamps, xattrs
```

### Restore (`-r`) — in-place overwrite

Browse, select a snapshot version, atomically replace the live file.
A temp file is written, the original removed, then renamed. Either fully
succeeds or leaves the original intact.

```bash
treeport -r file.txt                # overwrite
treeport -r=guard file.txt          # take a ZFS snapshot first (ZFS only)
```

Default restore mode can be set via `TREEPORT_RESTORE_MODE`.

### Preview (`-p`)

Show a diff between a snapshot version and the live file during selection:

```bash
treeport -p -s ~/.zshrc                                    # bowie diff (default)
treeport -p="vimdiff {snap_file} {live_file}" -s ~/.zshrc
treeport -p="cat {snap_file}" -s ~/.zshrc
```

The template variables `{snap_file}` and `{live_file}` are substituted before execution.
`bash` is required to run preview commands regardless of the user's shell.

---

## Deleted files

`-d` surfaces files that no longer exist on the live filesystem but are still present in snapshots.

```bash
treeport -d /var/log/               # deleted at depth 1
treeport -d -R /home/user/          # recurse — find all deleted files
treeport -d=only -b -R /home/user/  # browse only deleted files
treeport -d=single /var/log/        # ignore files behind deleted directories
```

Combine with interactive modes:

```bash
treeport -d -r -R /home/user/projects/     # browse deleted, restore selected
treeport -d -c -R /home/user/documents/   # browse deleted, copy selected to cwd
```

---

## Snapshot management

### List snapshot names for a file

```bash
treeport --list-snaps /etc/nginx/nginx.conf
treeport --list-snaps=5 /etc/nginx/nginx.conf           # last 5
treeport --list-snaps=5,hourly /etc/nginx/nginx.conf    # last 5 matching "hourly"
treeport --list-snaps=native /etc/nginx/nginx.conf      # treeport-created only
```

Note: `--list-snaps` is ZFS and BTRFS only.

### Take a snapshot

```bash
sudo treeport -S /etc/nginx/nginx.conf                  # snapshot that file's dataset
sudo treeport -S=mySnapshotSuffix /etc/nginx/nginx.conf
```

ZFS only. Requires root or `zfs allow`.

### Prune snapshots

```bash
treeport --prune /etc/nginx/nginx.conf
```

Destroys snapshots via `zfs destroy`. Filters according to `--list-snaps` if specified.
**This is destructive** — it removes the entire snapshot, not just the one file.
ZFS only.

### Roll forward (ZFS only)

Applies only the changes needed to match a target snapshot, without rolling back
the dataset (which would destroy interstitial snapshots):

```bash
sudo treeport --roll-forward=rpool/home@autosnap_2026-03-07_daily
```

Takes a pre-execution guard snapshot, applies file changes, takes a post-execution
snapshot. Rolls back to pre-execution state on failure.

---

## Alternative backends

### Restic

```bash
restic -r /path/to/repo mount /mnt/restic &
treeport --alt-store=restic /home/user/.zshrc
```

`--alt-store=restic` detects Restic FUSE mounts from `/proc/mounts`.
Absolute paths in `restic backup` are required for path matching to work.

### Time Machine (macOS)

```bash
sudo equine --mount-local
treeport --alt-store=timemachine ~/.zshrc
```

### Replicated ZFS/BTRFS datasets

```bash
treeport -a -b -R ~                 # auto-discover locally replicated datasets
```

### Remote shares with path aliasing

Map a local path to its remote counterpart so treeport can correlate versions:

```bash
treeport --map-aliases /home/user:/Volumes/Backup -b -R ~
```

Or set permanently:

```bash
export TREEPORT_MAP_ALIASES="/home/user:/Volumes/Backup"
# equivalently:
export TREEPORT_LOCAL_DIR="/home/user"
export TREEPORT_REMOTE_DIR="/Volumes/Backup"
```

---

## Environment variables

| Variable | Purpose |
|---|---|
| `TREEPORT_RESTORE_MODE` | Default for `-r` and `-c`: `copy`, `copy-and-preserve`, `overwrite`, `guard` |
| `TREEPORT_MAP_ALIASES` | Path alias mapping (`local:remote`) |
| `TREEPORT_LOCAL_DIR` | Local side of alias mapping |
| `TREEPORT_REMOTE_DIR` | Remote side of alias mapping |
| `TREEPORT_NO_CLONE` | Set to any value to disable reflink cloning during restore |

---

## Advanced flags

| Flag | Description |
|---|---|
| `--dedup-by=metadata` | Default — deduplicate by modify time + size |
| `--dedup-by=contents` | Compare actual file bytes |
| `--dedup-by=suspect` | Contents check only when metadata is ambiguous |
| `--dedup-by=all` | No deduplication — show every snapshot version |
| `--omit-ditto` | Hide snapshot versions identical to the live file |
| `--no-live` | Show snapshot versions only |
| `-e` / `--exact` | Exact search in interactive modes instead of fuzzy |
| `-L` / `--lazy` | Defer snapshot discovery until selection |
| `--one-filesystem` | Do not cross filesystem boundaries in recursive mode |
| `--no-traverse` | Do not follow symlinks in recursive mode |
| `--no-clones` | Disable zero-copy reflink during restore |
| `--utc` | Display timestamps in UTC |
| `--debug` | Print full resolved config and debug info |

---

## Helper scripts

| Script | Description |
|---|---|
| `bowie` | Diff viewer; used automatically by `--preview` |
| `ounce` | Wrapper for common treeport + snapshot workflows |
| `equine` | Mount and unmount Time Machine volumes |
| `nicotine` | Snapshot utilities |

Install:

```bash
sudo install -Dm755 scripts/bowie.bash    /usr/local/bin/bowie
sudo install -Dm755 scripts/ounce.bash    /usr/local/bin/ounce
sudo install -Dm755 scripts/equine.bash   /usr/local/bin/equine
sudo install -Dm755 scripts/nicotine.bash /usr/local/bin/nicotine
```

---

## ZSH keybindings

```bash
treeport --install-zsh-hot-keys
```

| Key | Action |
|---|---|
| `ESC + s` | Select a snapshot version and insert its path at the cursor |
| `ESC + m` | Browse all snapshot versions of the file under the cursor |
