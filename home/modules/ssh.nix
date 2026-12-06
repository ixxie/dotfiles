# corpus:article/architecture
# ssh: the laptop's P-384 key, unlocked once per login by the gcr agent,
# and the host aliases the workshop's permissions name.
{
  home-manager.users.ixxie.programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    matchBlocks = {
      "*" = {
        addKeysToAgent = "yes";
        identityFile = "~/.ssh/id_ecdsa";
      };
      # the workshop's dev box; the name is what the workshop's Claude
      # permissions allow (ssh ixxie@bacillus, root@, git@)
      bacillus = {
        hostname = "89.167.41.205";
        user = "ixxie";
      };
      # the laptop's backup on the Storage Box (restic-backup.nix)
      storagebox = {
        hostname = "u719998.your-storagebox.de";
        port = 23;
        user = "u719998-sub2";
        identityFile = "~/.ssh/storagebox";
        identitiesOnly = true;
      };
    };
  };

  programs.ssh.knownHosts.bacillus = {
    hostNames = ["bacillus.corpus.pub" "89.167.41.205"];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBd2sr1MdrzgD8ahYZXLBP+YzloYvdroz5ElFJ3rzW1s";
  };
}
