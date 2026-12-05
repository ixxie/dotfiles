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
    };
  };
}
