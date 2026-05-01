# Treeport Usage Guide

Treeport is a CLI time machine. It finds, browses, and restores unique versions of your files from filesystem snapshots (ZFS, BTRFS, NILFS2, Restic, and macOS Time Machine).

## Quick Start

```bash
# Build
cargo build --release

# The binary is at target/release/treeport
# Copy it to your PATH:
sudo cp target/release/treeport /usr/local/bin/treeport
```

## Requirements

Treeport works on any Linux or macOS system. To get the full power of file version recovery, you need one of these snapshot-capable filesystems:

| Filesystem     | Notes                                                    |
|----------------|----------------------------------------------------------|
| **ZFS**        | Full support. Most features, including roll forward.     |
| **BTRFS**      | Full support. May need `sudo` to see snapshots.          |
| **NILFS2**     | Supported for snapshot browsing and restore.             |
| **Restic**     | Mount your repo first, then use `--alt-store=restic`.    |
| **Time Machine** | Use `equine` script to mount, then `--alt-store=timemachine`. |

---

## Core Concepts

- **Live version**: The current file on disk.
- **Snapshot version**: A previous copy of the file preserved in a filesystem snapshot.
- **Unique version**: Treeport deduplicates by modify time + size, so you only see truly different versions.

---

## Basic Usage

### View all versions of a file

```bash
treeport ~/.zshrc
```

Output shows each unique version with date, size, and location:

```
──────────────────────────────────────────────────
Thu Jan 15 10:30:00 2026  6.7 KiB  "/.zfs/snapshot/autosnap_2026-01-01/home/user/.zshrc"
Sat Feb 01 14:22:11 2026  6.9 KiB  "/.zfs/snapshot/autosnap_2026-02-01/home/user/.zshrc"
──────────────────────────────────────────────────
Mon Mar 08 09:15:33 2026  7.1 KiB  "/home/user/.zshrc"
──────────────────────────────────────────────────
```

The top section shows snapshot versions. The bottom section shows the live version.

### View multiple files at once

```bash
treeport /etc/nginx/nginx.conf /etc/hosts
```

### Pipe file paths from other commands

```bash
find /etc -name "*.conf" -maxdepth 1 | treeport
```

### Show only the last (most recent) snapshot

```bash
treeport -l ~/.zshrc
```

---

## Output Formats

Treeport supports several output formats for scripting and integration:

| Flag              | Format                         | Example Use                        |
|-------------------|--------------------------------|------------------------------------|
| *(default)*       | Pretty-printed with borders    | Human reading                      |
| `--json`          | JSON                           | API integration, jq processing     |
| `--csv`           | CSV (timestamp, size, path)    | Spreadsheets, data analysis        |
| `-n`              | Newline-delimited paths only   | Piping to other commands           |
| `-0`              | Null-delimited paths only      | Safe piping (handles spaces)       |
| `--tabs`          | Tab-delimited                  | awk processing                     |
| `--not-so-pretty` | Raw unformatted                | Minimal output                     |

### Examples

```bash
# JSON output for a config file
treeport --json /etc/nginx/nginx.conf

# Newline paths only, pipe to xargs
treeport -n --omit-ditto /var/log/syslog | xargs -I{} du -sh "{}"

# CSV for data processing
treeport --csv /home/user/documents/report.docx

# Null-delimited for filenames with spaces
treeport -0 ~/my\ documents/*.txt | xargs -0 ls -la
```

---

## Interactive Modes

These are the main power features. They open a fuzzy-finder interface (powered by skim) for browsing and selecting files.

### Browse Mode (-b)

Browse a directory and view snapshot versions of any file:

```bash
# Browse current directory
treeport -b .

# Browse home directory recursively
treeport -b -R ~

# Browse a specific directory
treeport -b /etc/nginx/
```

Use the fuzzy finder to search and select a file. Treeport then displays all unique versions of that file.

### Select Mode (-s)

Browse, then select a specific snapshot version to output:

```bash
# Select a snapshot version (prints path)
treeport -s ~/myfile.txt

# Select and print the file contents
treeport -s=contents ~/myfile.txt

# Select and show preview/diff
treeport -s=preview ~/myfile.txt
```

### Copy Mode (-c) -- Non-Destructive Restore

Browse and copy a snapshot version to a safe location (never overwrites the original):

```bash
# Copy a snapshot version to current directory with new name
treeport -c ~/important_file.txt

# Copy with preserved attributes (permissions, timestamps, xattrs)
treeport -c=preserve ~/important_file.txt
```

The restored file gets a name like: `important_file.txt.treeport_restored.2026-03-08-10:30:00`

### Restore Mode (-r) -- Overwrite Restore

Browse and restore a snapshot version directly to its original location:

```bash
# Restore (overwrite) a file
treeport -r ~/important_file.txt

# Restore with guard (takes a safety snapshot first, ZFS only)
treeport -r=guard ~/important_file.txt
```

**Restore modes:**

| Value       | Behavior                                                     |
|-------------|--------------------------------------------------------------|
| `overwrite` | Replaces the live file with the selected snapshot version.   |
| `yolo`      | Same as overwrite (alias).                                   |
| `guard`     | Takes a safety snapshot before overwriting (ZFS only).       |

You can set a default restore mode via environment variable:

```bash
export TREEPORT_RESTORE_MODE="guard"
```

---

## Deleted Files (-d)

Find files that were deleted from the live filesystem but still exist in snapshots:

```bash
# Find deleted files in a directory
treeport -d /var/log/

# Recursively find all deleted files
treeport -d -R /home/user/

# Browse only deleted files interactively
treeport -d=only -b -R /home/user/

# Find single-level deleted files (ignore files behind deleted directories)
treeport -d=single /var/log/
```

### Combine with interactive modes

```bash
# Browse deleted files and restore one
treeport -d -b -R /home/user/projects/

# Find deleted files and restore
treeport -d -r -R /home/user/documents/
```

---

## Preview Mode (--preview)

See a diff of snapshot versions against the live file:

```bash
# Preview differences using default diff (requires bowie script)
treeport --preview -s ~/.zshrc

# Preview with a custom command
treeport --preview="cat {snap_file}" -s ~/.zshrc

# Preview with vimdiff
treeport --preview="vimdiff {snap_file} {live_file}" -s ~/.zshrc
```

---

## Roll Forward (--roll)

Instead of rolling back an entire dataset (which destroys newer snapshots), roll forward applies only the changes needed to match a target snapshot:

```bash
# Roll forward to a specific snapshot
sudo treeport --roll=rpool/data@autosnap_2026-03-01_hourly
```

This will:
1. Take a pre-execution safety snapshot (`treeportSnapRollForward`)
2. Compare the target snapshot against the current state
3. Restore files that changed, remove files that were added since
4. Take a post-execution snapshot

This is the safest way to revert a dataset — no snapshots are destroyed.

---

## Snapshot Management

### List snapshots for a file

```bash
# Show all snapshot names containing a file
treeport --list-snaps /etc/nginx/nginx.conf

# Show only the last 5 snapshots
treeport --list-snaps=5 /etc/nginx/nginx.conf

# Filter snapshots by name pattern
treeport --list-snaps=5,hourly /etc/nginx/nginx.conf
```

### Take a snapshot of a file's dataset

```bash
# Snapshot the dataset containing this file
sudo treeport -S /etc/nginx/nginx.conf
```

### Prune snapshots

```bash
# Interactively prune snapshots that contain a specific file
treeport --prune /etc/nginx/nginx.conf
```

---

## Version Detection (--num-versions)

Quickly check how many unique versions exist:

```bash
# Show version counts for files
treeport --num-versions /etc/nginx/*.conf

# Visual graph of version counts
treeport --num-versions=graph /etc/nginx/*.conf

# Find files with only one version (no backup diversity)
treeport --num-versions=single /etc/nginx/*.conf

# Find files with multiple versions
treeport --num-versions=multiple /etc/nginx/*.conf

# Find files with no snapshot taken at all
treeport --num-versions=single-no-snap /etc/nginx/*.conf
```

---

## Deduplication Control (--dedup-by)

Control how treeport determines if two file versions are "the same":

```bash
# Default: compare by metadata (modify time + size)
treeport /var/log/syslog

# Compare actual file contents (slower but precise)
treeport --dedup-by=contents /var/log/syslog

# Show ALL snapshot versions without dedup
treeport --dedup-by=all /var/log/syslog

# Smart: only check contents when metadata is suspicious
treeport --dedup-by=suspect /var/log/syslog
```

---

## Remote and Alternative Stores

### Restic backups

```bash
# First mount the Restic repo
restic -r /path/to/repo mount /mnt/restic

# Then use treeport
treeport --alt-store=restic /home/user/.zshrc
```

### Time Machine (macOS)

```bash
# Mount Time Machine using the equine helper
sudo equine --mount-local
sudo equine --mount-remote

# Then use treeport
treeport --alt-store=timemachine ~/.zshrc
```

### Remote ZFS/BTRFS shares

```bash
# Mount remote share
open smb://user@server.local/Home

# Map your local directory to the remote backup
treeport --map-aliases /Users/you:/Volumes/Home -b -R ~
```

Or set the mapping permanently:

```bash
export TREEPORT_MAP_ALIASES="/Users/you:/Volumes/Home"
```

---

## ZSH Hot Keys

Install keyboard shortcuts for quick access:

```bash
treeport --install-zsh-hot-keys
```

This adds these shortcuts to your zsh:

| Key         | Action                                           |
|-------------|--------------------------------------------------|
| `ESC + s`   | Select a snapshot version and drop path to CLI   |
| `ESC + m`   | Browse all snapshots of the file under cursor    |

---

## Environment Variables

| Variable                | Purpose                                              |
|-------------------------|------------------------------------------------------|
| `TREEPORT_RESTORE_MODE` | Default restore mode (`copy`, `overwrite`, `guard`)  |
| `TREEPORT_MAP_ALIASES`  | Directory alias mappings for remote shares           |
| `TREEPORT_NO_CLONE`     | Disable reflink cloning during restore               |
| `TREEPORT_REMOTE_DIR`   | Remote directory for alias mapping                   |
| `TREEPORT_LOCAL_DIR`    | Local directory for alias mapping                    |

---

## Advanced Options

| Flag                | Purpose                                                   |
|---------------------|-----------------------------------------------------------|
| `--utc`             | Display timestamps in UTC                                 |
| `--no-clones`       | Disable zero-copy reflink cloning during restore          |
| `-L, --lazy`        | Delay snapshot discovery until search (more accurate)     |
| `--one-filesystem`  | Don't cross filesystem boundaries in recursive search     |
| `--no-traverse`     | Don't follow symlinks in recursive mode                   |
| `--no-live`         | Only show snapshot versions (hide live file)               |
| `--omit-ditto`      | Hide snapshot versions identical to the live version      |
| `--debug`           | Print full config and debugging info                      |

---

## Helper Scripts

Treeport ships with helper scripts in the `scripts/` directory:

| Script       | Purpose                                                         |
|--------------|-----------------------------------------------------------------|
| `bowie`      | Diff viewer for comparing snapshot versions                     |
| `ounce`      | Wrapper for common treeport operations                          |
| `equine`     | Mount Time Machine snapshots (local and remote)                 |
| `nicotine`   | Additional snapshot utilities                                   |
| `zdbstat`    | ZFS dataset statistics                                          |

Install them:

```bash
sudo cp scripts/bowie.bash /usr/local/bin/bowie
sudo cp scripts/ounce.bash /usr/local/bin/ounce
sudo cp scripts/equine.bash /usr/local/bin/equine
sudo cp scripts/nicotine.bash /usr/local/bin/nicotine
sudo chmod +x /usr/local/bin/bowie /usr/local/bin/ounce /usr/local/bin/equine /usr/local/bin/nicotine
```

---

## Real-World Scenarios

### "I accidentally deleted a file"

```bash
# Find it in snapshots
treeport -d -R ~/projects/

# Or restore it directly
treeport -d -r -R ~/projects/
```

### "I want to see what changed in a config file"

```bash
treeport --preview -s /etc/nginx/nginx.conf
```

### "I need to revert my whole project to yesterday"

```bash
# Find the right snapshot
treeport --list-snaps ~/projects/myapp/

# Roll forward to it (safe, non-destructive)
sudo treeport --roll=rpool/home@autosnap_2026-03-07_daily
```

### "Which files have no backup?"

```bash
treeport --num-versions=single-no-snap -R ~/important/
```

### "I want the exact bytes of an old version"

```bash
# Select and print contents to stdout
treeport -s=contents ~/config.yaml > old_config.yaml
```

### "Search snapshots of files matching a pattern"

```bash
find ~/projects -name "*.rs" -maxdepth 3 | treeport --json
```

### "Pipe snapshot versions to another tool"

```bash
# Get all snapshot paths of syslog, check sizes
treeport -n --omit-ditto /var/log/syslog | xargs -I{} du -sh "{}"

# Search for a pattern across all snapshot versions
treeport -n --omit-ditto /etc/nginx/nginx.conf | xargs rg "server_name"

# Find recent versions (modified in last day)
treeport -n --omit-ditto /var/log/syslog | xargs -I{} find '{}' -mtime -1
```
