---
title: Backup
---

# Backup

The home directory is backed up daily with restic to the workshop's Storage
Box, by a sub-account of its own. Everything is in `modules/restic-backup.nix`.
Until 6 Dec 2026 it went to bacillus
([backup to bacillus by its public name](corpus:decision/26-09-23-backup-to-bacillus-by-public-name));
it moved because bacillus's 49 G volume could not hold it, and because box
sessions run as `ixxie` there and could delete it.

## Where it goes

| | |
|---|---|
| repository | `sftp:u719998-sub2@u719998.your-storagebox.de:restic` (`sftp:storagebox:restic` by the ssh alias) |
| storage | Storage Box `workshop-backup` (701740, BX11, 1 TB), sub-account `u719998-sub2` (410436), homed at `contingent/`; the box keeps Hetzner's snapshots |
| transport | SFTP on port 23, key-only by `~/.ssh/storagebox` (P-384, no passphrase: the run is unattended); the host key is pinned; the sub-account alone is reachable from outside Hetzner |
| password | sops secret `restic-password`, passed as `RESTIC_PASSWORD_FILE` |
| source | `/home/ixxie`, `--one-file-system`, tagged `daily`, host `contingent` |
| schedule | `restic-backup.timer`: 03:00, up to 30 min jitter, `Persistent` (a missed run happens at next boot) |
| retention | `forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune` after each run |

The service runs as `ixxie` at `Nice=19` with idle IO priority, and holds
off sleep while it runs (a polkit rule lets it, with no login session). It
initializes the repository if it cannot list snapshots (the first run
against a fresh volume) and clears stale locks before backing up.

## What is left out

The exclude file is written inline in the module. By group:

- **Caches and regenerable tool state:** `.cache`, Trash, browser caches
  and storage (Firefox, Chrome, Zen), Discord caches, Signal attachments,
  npm, cargo registry and git, rustup toolchains, Go packages, pnpm and bun
  caches. Directories tagged with `CACHEDIR.TAG` are skipped as well
  (`--exclude-caches`).
- **Scratch:** `temp` (the downloads directory).
- **Client work, never on the personal server:** `projects/office` and
  `repos/work`.
- **Build artifacts** anywhere under `repos/` and `projects/`: `target`,
  `result*`, `node_modules`, `.direnv`, and under `repos/` also `dist`
  and `build`.
- **Re-cloneable upstream code:** `repos/foss`, `projects/community`.
- **Parked checkouts:** `repos/lab/.archive`.
- **Nix noise:** `.nix-profile`, `.local/state/nix`.

Paths are relative to the home and cover both the current `~/repos` layout
and the planned `~/projects` one. To exclude something new, add a line to
the `excludes` text and switch.

## Run and check it

```sh
systemctl start restic-backup     # run now instead of waiting for 03:00
systemctl status restic-backup    # last result
journalctl -u restic-backup -e    # its log
systemctl list-timers restic-backup
```

A failed run is only visible there; nothing notifies (see
[backup failures are silent](corpus:ticket/26-09-23-backup-failures-are-silent)).

## Restore

As `ixxie`, with the repository and password in the environment:

```sh
export RESTIC_REPOSITORY=sftp:storagebox:restic
export RESTIC_PASSWORD_FILE=/run/secrets/restic-password

restic snapshots                                     # what exists
restic ls latest /home/ixxie/docs                    # browse one
restic restore latest --target /tmp/restore \
  --include /home/ixxie/docs/some-file               # restore a path
restic restore <snapshot-id> --target /tmp/restore   # restore a whole snapshot
restic mount /tmp/restic                             # browse every snapshot as files
```

Restore into a scratch target and copy back; restoring over the live home
overwrites without asking. On a machine without this config, the password
has to come from `secrets.yaml` through `sops -d`, which needs the
operator's age key: keep a copy of that key somewhere that is not this
laptop, or the backup cannot be read after losing it.
