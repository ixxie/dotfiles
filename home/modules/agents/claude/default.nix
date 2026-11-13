# corpus:article/architecture
{
  pkgs,
  inputs,
  ...
}: let
  seccomp =
    pkgs.runCommand "claude-seccomp" {
      src = pkgs.fetchurl {
        url = "https://registry.npmjs.org/@anthropic-ai/sandbox-runtime/-/sandbox-runtime-0.0.37.tgz";
        hash = "sha256-DuANvt7rBcRubDINPTPeREy6+i3TNFyvwVsG9Un2X6A=";
      };
    } ''
      mkdir -p $out
      tar xzf $src --strip-components=4 package/vendor/seccomp/x64/
      cp * $out/
      chmod +x $out/apply-seccomp
    '';

  # Playwright's bundled Chromium trails upstream security fixes (1.64.1 ships
  # 156.0.8078.4, open to CVE-2026-118306 et al.), so its revision paths point
  # at nixpkgs' own, patched and sandboxed, Chromium instead.
  pwBrowsers = let
    rev = name: pkgs.playwright-driver.browsersJSON.${name}.revision;
    bin = "${pkgs.chromium}/bin/chromium";
  in
    pkgs.linkFarm "playwright-browsers-patched" {
      "chromium-${rev "chromium"}/chrome-linux64/chrome" = bin;
      "chromium_headless_shell-${rev "chromium-headless-shell"}/chrome-headless-shell-linux64/chrome-headless-shell" = bin;
    };
in {
  imports = [
    ./personal.nix
    ./qualia.nix
  ];

  config.home-manager.users.ixxie = {
    home.packages = with pkgs; [
      inputs.claude-code.packages.x86_64-linux.default
      (pkgs.callPackage ./usage-record.nix {})
      curl
      wget
      jq
      yq-go
      ripgrep
      fd
      tree
      file
      unzip
      (writeShellScriptBin "playwright" ''
        export PLAYWRIGHT_BROWSERS_PATH="${pwBrowsers}"
        export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
        export PATH="${nodejs_22}/bin:$PATH"
        exec ${nodejs_22}/bin/npx playwright@${playwright-driver.version} "$@"
      '')
    ];
    home.file.".npm/lib/node_modules/@anthropic-ai/sandbox-runtime/vendor/seccomp/x64".source = seccomp;
  };

  # This laptop's usage rows, shipped to bacillus every ten minutes for the
  # usage page (https://corpus.pub/usage/): usage fields only, workshop
  # projects only (the extractor in the workshop's .claude/tools).
  config.systemd.user.services.claude-telemetry = {
    description = "ship Claude Code usage rows to bacillus";
    path = with pkgs; [bash jq findutils coreutils rsync openssh];
    serviceConfig = {
      Type = "oneshot";
      Nice = 10;
      ExecStart = "${pkgs.bash}/bin/bash -c '%h/projects/workshop/.claude/tools/usage-extract.sh 1 && rsync -a --mkpath --exclude readings.jsonl -e \"ssh -o BatchMode=yes -o ConnectTimeout=10\" %h/.local/state/telemetry/ ixxie@89.167.41.205:telemetry/contingent/'";
    };
  };
  config.systemd.user.timers.claude-telemetry = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitInactiveSec = "10min";
    };
  };
}
