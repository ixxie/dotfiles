---
title: Managing secrets
---

# Managing secrets

All secrets are in `secrets.yaml`, one sops file encrypted to the
operator's age key (`.sops.yaml` names it). Only the operator can decrypt
it; an agent never opens it, never reads `/run/secrets`, and never prints a
value. The design is recorded in
[sops-nix holds the secrets](corpus:decision/26-02-16-sops-nix-holds-the-secrets)
and [services reach a command through yo with](corpus:decision/26-12-06-services-reach-a-command-through-yo-with).

## What is there

By name only:

| sops key | declared in | reaches |
|---|---|---|
| `nix-access-tokens` | `nix.nix` | nix daemon and user `nix.conf` (`!include`) |
| `hetzner-api-key` | `modules/hetzner.nix` | `yo with hetzner`: `$HCLOUD_TOKEN` |
| `gandi-api-key`, `gandi-cella-api-key` | `modules/gandi.nix` | `yo with gandi`, `yo with gandi-cella`: `$GANDI_TOKEN` |
| `cloudflare-api-token`, `cloudflare-account-id`, `telegram-watcher-bot-token` | `modules/watcher.nix` | `yo with watcher`: `$CLOUDFLARE_API_TOKEN`, `$CLOUDFLARE_ACCOUNT_ID`, `$TELEGRAM_BOT_TOKEN`, to deploy the box's watcher |
| `proton-bridge-password` | `modules/proton.nix` | mbsync `passwordCommand` |
| `restic-password` | `modules/restic-backup.nix` | `RESTIC_PASSWORD_FILE` in the backup job |
| `protonvpn-key` | `modules/torrent.nix` | the WireGuard private key, root only |

## Add a secret

1. **Put the value in the file** (the operator):

   ```sh
   sops secrets.yaml      # add a line:  my-service-key: <value>
   ```

   Do this first. sops-nix refuses to build a system that names a secret
   the file lacks, and sops re-encrypts the whole file, so every other
   entry rides along in the diff.

2. **Declare it in the module that uses it**, not in a central list:

   ```nix
   sops.secrets.my-service-key = {
     owner = "ixxie";
     mode = "0400";
   };
   ```

   At activation it is decrypted to `/run/secrets/my-service-key`
   (`config.sops.secrets.my-service-key.path`), owned as declared. Point
   whatever needs it at that path: a `passwordCommand`, a `*_FILE`
   variable, an `!include`.

3. **Or give it to a service**, when a CLI (and so an agent) reads it from
   the environment:

   ```nix
   yo.services.my-service.MY_SERVICE_TOKEN = "my-service-key";
   ```

   `lib/secret.nix` declares the sops secret (owner `ixxie`) and lists the
   service in `/etc/yo/services.json`, names and paths only. A command gets
   it for its own run alone:

   ```sh
   yo with my-service -- some-cli list
   yo with my-service -- sh -c 'curl -H "Authorization: Bearer $MY_SERVICE_TOKEN" …'
   yo with                                    # the services and their variables
   ```

   No shell holds it, and an agent reaches it only this way: Claude Code
   denies reading `/run/secrets` and lets `yo with` alone run outside the
   sandbox. That fence stops ambient exposure, not a determined agent (see
   the decision).

4. **Switch** (`yo gen switch`, see [applying changes](corpus:guide/applying)).

## A new value reaches the next run

sops-nix writes the new value at switch time, and the next `yo with`
reads it; nothing needs restarting. A daemon is the exception: it reads
the secret file itself (as the backup does with `RESTIC_PASSWORD_FILE`),
and one that caches the value needs a restart.

## Rotate or remove

Rotate: `sops secrets.yaml`, change the value, switch, restart the
consumers above. Remove: drop the declaration or the `yo.services` entry,
switch, then delete the key from the file with `sops`; the other order
fails the build.
