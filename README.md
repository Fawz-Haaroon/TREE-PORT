<a id="readme-top"></a>

<div align="center">
  <h3 align="center">treeport</h3>
  <p align="center">
    CLI file time machine — browse, diff, and restore file versions from filesystem snapshots
    <br />
    <a href="USAGE_GUIDE.md"><strong>Full documentation »</strong></a>
    <br />
    <br />
    <a href="https://codeberg.org/Fawz-Haroon/treeport/issues">Report Bug</a>
    &middot;
    <a href="https://codeberg.org/Fawz-Haroon/treeport/issues">Request Feature</a>
  </p>
</div>

<p align="center">
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/license-Apache--2.0-blue?style=for-the-badge" alt="License" />
  </a>
  <img src="https://img.shields.io/badge/rust-stable-orange?style=for-the-badge&logo=rust" alt="Rust" />
  <img src="https://img.shields.io/badge/version-0.50.0-green?style=for-the-badge" alt="Version" />
  <a href="https://codeberg.org/Fawz-Haroon/treeport/issues">
    <img src="https://img.shields.io/badge/issues-open-red?style=for-the-badge" alt="Issues" />
  </a>
</p>

---

<!-- TABLE OF CONTENTS -->
<details>
  <summary>Table of Contents</summary>
  <ol>
    <li><a href="#about">About</a></li>
    <li>
      <a href="#getting-started">Getting Started</a>
      <ul>
        <li><a href="#prerequisites">Prerequisites</a></li>
        <li><a href="#installation">Installation</a></li>
      </ul>
    </li>
    <li><a href="#usage">Usage</a></li>
    <li><a href="#backends">Backends</a></li>
    <li><a href="#roadmap">Roadmap</a></li>
    <li><a href="#contributing">Contributing</a></li>
    <li><a href="#license">License</a></li>
    <li><a href="#contact">Contact</a></li>
  </ol>
</details>

---

<!-- ABOUT -->
## About

`treeport` reads snapshot history from ZFS, BTRFS, NILFS2, Restic, or macOS Time Machine and surfaces unique versions of any file on disk. Versions are deduplicated by modify time and size. From there you can browse interactively, diff against the live file, restore in-place via atomic swap, or copy a version safely to a new filename — without touching your backup setup.

```
$ treeport ~/.zshrc
──────────────────────────────────────────────────────────────────────────────────
Fri Jan 03 2026 09:12:44  6.2 KiB  "/mnt/restic/snapshots/2026-01-03T09:12:44/home/user/.zshrc"
Wed Jan 15 2026 17:33:01  6.7 KiB  "/mnt/restic/snapshots/2026-01-15T17:33:01/home/user/.zshrc"
Sun Feb 02 2026 14:22:11  6.9 KiB  "/mnt/restic/snapshots/2026-02-02T14:22:11/home/user/.zshrc"
──────────────────────────────────────────────────────────────────────────────────
Mon Mar 08 2026 09:15:33  7.1 KiB  "/home/user/.zshrc"
──────────────────────────────────────────────────────────────────────────────────
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

<!-- GETTING STARTED -->
## Getting Started

### Prerequisites

- Rust stable toolchain — install via [rustup](https://rustup.rs)
- A snapshot-capable backend: ZFS, BTRFS, NILFS2, Restic, or Time Machine
- On ext4/XFS or any non-snapshot filesystem: [Restic](https://restic.net) with an active FUSE mount

### Installation

1. Clone the repository

   ```sh
   git clone https://codeberg.org/Fawz-Haroon/treeport.git
   cd treeport
   ```

2. Build

   ```sh
   cargo build --release
   ```

3. Install the binary

   ```sh
   sudo install -Dm755 target/release/treeport /usr/local/bin/treeport
   ```

4. *(Optional)* Install helper scripts

   ```sh
   sudo install -Dm755 scripts/bowie.bash    /usr/local/bin/bowie
   sudo install -Dm755 scripts/ounce.bash    /usr/local/bin/ounce
   sudo install -Dm755 scripts/equine.bash   /usr/local/bin/equine
   sudo install -Dm755 scripts/nicotine.bash /usr/local/bin/nicotine
   ```

5. *(Optional)* ACL preservation support — requires `libacl` (Arch) or `libacl1-dev` (Debian/Ubuntu)

   ```sh
   cargo build --release --features acls
   ```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

<!-- USAGE -->
## Usage

```sh
treeport file.txt                       # list all snapshot versions of a file
treeport -b .                           # interactive TUI browser
treeport -b -R ~/projects/              # recursive interactive browse
treeport -r file.txt                    # browse and restore in-place (atomic swap)
treeport -c file.txt                    # browse and copy version to cwd (safe)
treeport -d -R ~/documents/            # find deleted files across snapshots
treeport -d -c -R ~/documents/         # recover deleted files to cwd
treeport -l file.txt                    # path of the most recent snapshot only
treeport -n file.txt | xargs cp -t ./  # raw paths, pipe to other tools
```

For the full flag reference, environment variables, and backend-specific usage:

**[→ USAGE_GUIDE.md](USAGE_GUIDE.md)**

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

<!-- BACKENDS -->
## Backends

| Backend | Detection | Notes |
|---|---|---|
| ZFS | Automatic | Via `.zfs/snapshot` per dataset |
| BTRFS | Automatic | Subvolume ioctls; may need `sudo` on some setups |
| NILFS2 | Automatic | Continuous per-write checkpoints |
| Restic | `--alt-store=restic` | Requires an active `restic mount` FUSE process |
| Time Machine | `--alt-store=timemachine` | macOS only; use the `equine` script to mount |

**Restic on ext4 / XFS:**

```sh
restic init --repo /path/to/repo
restic backup --repo /path/to/repo /home/user/documents/   # absolute paths required
restic mount  --repo /path/to/repo /mnt/snapshots &
treeport --alt-store=restic /home/user/documents/notes.txt
```

`--alt-store=restic` detects Restic FUSE mounts from `/proc/mounts`. Paths in `restic backup` must be absolute — relative paths break correlation between live paths and the mount point.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

<!-- ROADMAP -->
## Roadmap

- [x] ZFS, BTRFS, NILFS2 native snapshot support
- [x] Restic FUSE backend
- [x] Interactive TUI with fuzzy search
- [x] Atomic in-place restore
- [x] Deleted file recovery
- [x] Roll-forward restore (non-destructive ZFS revert)
- [ ] BTRFS send/receive roll-forward
- [ ] Snapshot scheduling via built-in cron hooks
- [ ] TUI preview pane improvements

See [open issues](https://codeberg.org/Fawz-Haroon/treeport/issues) for reported bugs and proposed features.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

<!-- CONTRIBUTING -->
## Contributing

1. Fork the repository
2. Create a feature branch

   ```sh
   git checkout -b feature/your-feature
   ```

3. Commit your changes

   ```sh
   git commit -m "feat: describe what changed"
   ```

4. Push and open a pull request

   ```sh
   git push origin feature/your-feature
   ```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

<!-- LICENSE -->
## License

Distributed under the Apache License 2.0. See [`LICENSE`](LICENSE) for details.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

<!-- CONTACT -->
## Contact

Fawz Haroon — [@Fawz-Haroon](https://codeberg.org/Fawz-Haroon)

Project: [https://codeberg.org/Fawz-Haroon/treeport](https://codeberg.org/Fawz-Haroon/treeport)

<p align="right">(<a href="#readme-top">back to top</a>)</p>
