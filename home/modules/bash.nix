# corpus:article/architecture
# bash, so the lines agents hand over run as given, with fish's comforts
# back through ble.sh: highlighting, inline suggestions, a completion menu.
# atuin and carapace wire in by hand because home-manager's integrations
# source bash-preexec and `_carapace bash`, where ble.sh wants its own
# preexec emulation and `_carapace bash-ble` (completions with descriptions).
{
  pkgs,
  lib,
  config,
  ...
}:
let
  s = config.scheme;
  hx-open = pkgs.writeShellScriptBin "hx-open" ''
    exec ghostty -e hx "$@"
  '';
  yo = pkgs.writeShellScriptBin "yo" ''
    exec ${pkgs.bun}/bin/bun /home/ixxie/config/cli/src/index.ts "$@"
  '';
  # Everything under here is a qualia clone, so everything under here
  # belongs to the qualia Claude Code profile.
  workTree = "$HOME/projects/office";
in
{
  home-manager.users.ixxie = {
    home.packages = [
      hx-open
      yo
    ];

    home.sessionPath = [ "$HOME/.local/bin" ];
    home.sessionVariables = {
      DOTFILES = "/home/ixxie/config";
      QT_QPA_PLATFORM = "wayland";
      LAUNCH_EDITOR = "hx-open";
    };
    home.shellAliases = {
      ls = "eza --icons=auto";
      ll = "eza -lh --icons=auto";
      la = "eza -lah --icons=auto";
      tree = "eza --tree --icons=auto";
      cat = "bat";
      "repo.root" = "cd \"$(git rev-parse --show-toplevel)\"";
    };

    programs = {
      bash = {
        enable = true;
        enableCompletion = true;
        historySize = 100000;
        historyFileSize = 200000;
        historyControl = [
          "ignoreboth"
          "erasedups"
        ];
        shellOptions = [
          "histappend"
          "checkwinsize"
          "extglob"
          "globstar"
          "checkjobs"
          "autocd"
          "cdspell"
          "dirspell"
        ];
        initExtra = lib.mkMerge [
          # first, so every integration below sees it; attached last
          (lib.mkOrder 50 ''
            source -- ${pkgs.blesh}/share/blesh/ble.sh --attach=none
          '')
          ''
            source <(${lib.getExe pkgs.carapace} _carapace bash-ble)
            eval "$(ATUIN_NO_BUILTIN_PREEXEC=1 ${lib.getExe pkgs.atuin} init bash --disable-up-arrow)"

            # The work tree decides which Claude Code account is in play:
            # every repo under ~/projects/office belongs to qualia, and that
            # profile carries its own login, plugins and settings. Unset
            # elsewhere, because unset is what Claude Code reads as ~/.claude.
            # The terminal is tinted while the qualia profile is in play.
            # Runs at each prompt, acting only when the directory changed,
            # so it also catches a terminal opened directly in a work repo.
            _claude_profile() {
              [[ $PWD == "''${_claude_pwd-}" ]] && return
              _claude_pwd=$PWD
              local prev=''${CLAUDE_CONFIG_DIR-}
              case $PWD in
                ${workTree} | ${workTree}/*) export CLAUDE_CONFIG_DIR=$HOME/.claude-qualia ;;
                *) unset CLAUDE_CONFIG_DIR ;;
              esac
              if [[ ''${CLAUDE_CONFIG_DIR-} != "$prev" || -z ''${_claude_tinted-} ]]; then
                _claude_tinted=1
                if [[ ''${CLAUDE_CONFIG_DIR-} == $HOME/.claude-qualia ]]; then
                  printf '\e]11;#332b27\a'
                else
                  printf '\e]111\a'
                fi
              fi
            }
            PROMPT_COMMAND="_claude_profile''${PROMPT_COMMAND:+;$PROMPT_COMMAND}"

            if [[ -f $DOTFILES/secrets/github_token.txt ]]; then
              export CR_PAT=$(<"$DOTFILES/secrets/github_token.txt")
            fi

            mkcd() {
              mkdir -p "$1" && cd "$1"
            }

            # show keypresses as notifications
            showkeys() {
              showmethekey-cli | while read -r line; do
                notify-send -t 1000 "$line"
              done
            }

            _yo() {
              local cur=''${COMP_WORDS[COMP_CWORD]}
              if (( COMP_CWORD == 1 )); then
                mapfile -t COMPREPLY < <(yo completions "" "$cur")
              else
                case ''${COMP_WORDS[1]} in
                  cd | sys | cell | open | noir)
                    mapfile -t COMPREPLY < <(yo completions "''${COMP_WORDS[1]}" "$cur")
                    ;;
                  *)
                    mapfile -t COMPREPLY < <(compgen -f -- "$cur")
                    ;;
                esac
              fi
            }
            complete -F _yo yo
          ''
          (lib.mkOrder 9000 ''
            [[ ! ''${BLE_VERSION-} ]] || ble-attach
          '')
        ];
      };

      atuin = {
        enable = true;
        enableBashIntegration = false;
        settings = {
          auto_sync = false;
          update_check = false;
          style = "compact";
          inline_height = 16;
        };
      };
      carapace = {
        enable = true;
        enableBashIntegration = false;
      };

      starship = {
        enable = true;
        settings = {
          nix_shell.disabled = true;
          gcloud.disabled = true;
          env_var.DEVSHELL_NAME = {
            format = "[$env_value]($style) ";
            style = "bold blue";
          };
          nodejs.format = "[$symbol$version]($style) ";
          python.format = "[$symbol$version]($style) ";
          rust.format = "[$symbol$version]($style) ";
          golang.format = "[$symbol$version]($style) ";
          java.format = "[$symbol$version]($style) ";
        };
      };

      eza.enable = true;
      bat.enable = true;
      zoxide.enable = true;
    };

    xdg.configFile."blesh/init.sh".text = ''
      bleopt history_share=1
      bleopt exec_restore_pipestatus=1
      # starship already shows the exit status and the elapsed time
      bleopt exec_errexit_mark=
      bleopt exec_elapsed_mark=
      bleopt prompt_eol_mark=$'\e[2m⏎\e[m'
      # past prompts collapse to starship's character
      bleopt prompt_ps1_final='$(${pkgs.starship}/bin/starship module character)'
      bleopt prompt_ps1_transient=always
      bleopt complete_menu_style=desc
      ble-face auto_complete='fg=#${s.base03}'
      ble-face syntax_comment='fg=#${s.base03}'
      ble-import -d integration/zoxide
    '';
  };
}
