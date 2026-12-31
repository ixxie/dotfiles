# corpus:article/architecture
# What an agent assumes on any Linux dev box, with no version worth pinning,
# installed for every user and service. Toolchains and versioned runtimes
# stay in project and scope flakes, whose devShells come first on PATH, so a
# project's own python or node still wins. Chosen from what agents ran, and
# what they failed to find, across the Claude transcripts.
{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    # search and text
    ripgrep
    fd
    jq
    yq-go
    bc
    # files, archives and bytes
    file
    tree
    unzip
    zip
    xxd
    binutils
    # network
    curl
    wget
    socat
    openssl
    # processes and hardware
    tmux
    psmisc
    usbutils
    pciutils
    # scripting runtimes, stdlib only: projects pin their own
    python3
    uv
    nodejs
    sqlite-interactive
    imagemagick
    gh
  ];
}
