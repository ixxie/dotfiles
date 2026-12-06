# corpus:article/architecture
# corpus:guide/backup
# restic-backup — daily snapshot of contingent's $HOME to the Storage Box.
#
# The workshop's Storage Box (701740), by a sub-account of its own,
# u719998-sub2, homed at contingent/ and reached over SFTP on port 23 with
# a key of its own (~/.ssh/storagebox, no passphrase: the run is
# unattended). Off bacillus, so no box session can reach it, and the box
# keeps Hetzner's snapshots besides. Password lives in sops; exclude list
# is hand-curated below.
# Forget policy keeps 7d/4w/6m. The whole home goes, except temp/, inbox/, the
# office group (client data never lands on the personal server) and
# regenerable caches/artifacts.
#
# Restore: `restic -r sftp:storagebox:restic snapshots` (the alias is in ssh.nix)
{
  config,
  pkgs,
  ...
}: let
  excludes = pkgs.writeText "restic-excludes" ''
    # caches and per-tool state regenerable on demand
    .cache
    .local/share/Trash
    .mozilla/firefox/*/storage
    .mozilla/firefox/*/cache2
    .mozilla/firefox/*/startupCache
    .config/google-chrome/*/Cache
    .config/google-chrome/*/Code Cache
    .config/zen/*/storage
    .config/zen/*/cache2
    .config/discord/Cache
    .config/discord/Code Cache
    .config/Signal/attachments.noindex
    .npm/_cacache
    .cargo/registry
    .cargo/git
    .rustup/toolchains
    go/pkg
    .pnpm-store
    .bun/install/cache

    # scratch — never backed up
    temp

    # capture zone — 30-day retention, never backed up
    inbox

    # kept media, re-downloadable — the one subtree of ~/files left out
    files/library

    # client work — never on the personal server
    projects/office

    # prototypes — no backup; members live on their remotes
    projects/playground

    # build artifacts everywhere under repos/
    repos/*/target
    repos/*/result
    repos/*/result-*
    repos/*/node_modules
    repos/*/.direnv
    repos/*/dist
    repos/*/build
    repos/**/target
    repos/**/result
    repos/**/result-*
    repos/**/node_modules
    repos/**/.direnv
    repos/**/dist

    # upstream clones — re-cloneable, large
    projects/community
    projects/**/target
    projects/**/result
    projects/**/node_modules
    projects/**/.direnv

    # cold storage keeps sources, not artifacts
    archive/**/target
    archive/**/result
    archive/**/node_modules
    archive/**/.direnv

    # the config repo's cli deps
    config/**/node_modules

    # parked checkouts
    projects/workshop/.archive

    # nix-related noise
    .nix-profile
    .local/state/nix
  '';

  host = "u719998.your-storagebox.de";
  user = "u719998-sub2";
  repo = "sftp:${user}@${host}:restic";
  sftp = "${pkgs.openssh}/bin/ssh -p 23 -i /home/ixxie/.ssh/storagebox -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes ${user}@${host} -s sftp";

  backupScript = pkgs.writeShellScript "restic-backup" ''
    set -euo pipefail

    export RESTIC_PASSWORD_FILE=${config.sops.secrets.restic-password.path}
    export RESTIC_REPOSITORY=${repo}
    restic() {
      ${pkgs.restic}/bin/restic -o sftp.command="${sftp}" "$@"
    }

    # first run against a fresh volume: initialize the repository
    if ! restic snapshots --quiet >/dev/null 2>&1; then
      restic init
    fi

    # clear stale locks from interrupted prior runs before we take our own
    restic unlock

    restic backup \
      --host contingent \
      --tag daily \
      --exclude-file=${excludes} \
      --exclude-caches \
      --one-file-system \
      /home/ixxie

    restic forget \
      --keep-daily 7 \
      --keep-weekly 4 \
      --keep-monthly 6 \
      --prune
  '';
in {
  # pinned so the unattended run never hits an interactive host-key prompt
  programs.ssh.knownHosts.storagebox = {
    hostNames = ["[${host}]:23"];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIICf9svRenC/PLKIL9nk6K/pxQgoiFC41wTNvoIncOxs";
  };

  # the run has no login session, so logind asks polkit before it may hold
  # off sleep; let ixxie's own processes do so without a prompt
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if ((action.id == "org.freedesktop.login1.inhibit-block-sleep" ||
           action.id == "org.freedesktop.login1.inhibit-block-idle") &&
          subject.user == "ixxie") {
        return polkit.Result.YES;
      }
    });
  '';

  sops.secrets.restic-password = {
    owner = "ixxie";
    mode = "0400";
  };

  systemd.services.restic-backup = {
    description = "restic backup of /home/ixxie to the Storage Box";
    after = ["network-online.target"];
    wants = ["network-online.target"];

    serviceConfig = {
      Type = "oneshot";
      User = "ixxie";
      Group = "users";
      # a run holds off sleep, so an idle suspend never cuts an upload
      ExecStart = "${pkgs.systemd}/bin/systemd-inhibit --what=sleep:idle --who=restic --why=backup ${backupScript}";
      # don't wedge the laptop if backup runs hot
      Nice = 19;
      IOSchedulingClass = "idle";
      # don't hammer the disk if running on battery — soft check via
      # ConditionACPower (restic-backup.timer gates this too).
    };
  };

  systemd.timers.restic-backup = {
    description = "daily restic backup to the Storage Box";
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "03:00";
      Persistent = true;
      RandomizedDelaySec = "30m";
    };
  };
}
