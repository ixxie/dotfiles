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
  c = n: "#${s."base${n}"}";
  # ble.sh's defaults are fixed 256-colour indexes with background blocks;
  # these follow the base16 roles fish used: commands green, strings yellow,
  # operators blue, errors red, comments and suggestions base03
  bleFaces = {
    auto_complete = "fg=${c "03"}";
    disabled = "fg=${c "03"}";
    syntax_default = "none";
    syntax_command = "fg=${c "0B"}";
    syntax_quoted = "fg=${c "0A"}";
    syntax_quotation = "fg=${c "0A"},bold";
    syntax_escape = "fg=${c "0C"}";
    syntax_expr = "fg=${c "0D"}";
    syntax_error = "fg=${c "08"},underline";
    syntax_varname = "fg=${c "08"}";
    syntax_delimiter = "fg=${c "0D"}";
    syntax_param_expansion = "fg=${c "0E"}";
    syntax_history_expansion = "fg=${c "0E"},bold";
    syntax_function_name = "fg=${c "0D"},bold";
    syntax_comment = "fg=${c "03"}";
    syntax_glob = "fg=${c "0C"},bold";
    syntax_brace = "fg=${c "0C"}";
    syntax_tilde = "fg=${c "0D"},bold";
    syntax_document = "fg=${c "0A"}";
    syntax_document_begin = "fg=${c "0A"},bold";
    command_builtin = "fg=${c "0B"}";
    command_builtin_dot = "fg=${c "0B"},bold";
    command_alias = "fg=${c "0B"}";
    command_function = "fg=${c "0B"}";
    command_file = "fg=${c "0B"}";
    command_keyword = "fg=${c "0E"}";
    command_jobs = "fg=${c "0B"},bold";
    command_directory = "fg=${c "0D"},underline";
    command_suffix = "fg=${c "00"},bg=${c "0B"}";
    command_suffix_new = "fg=${c "00"},bg=${c "08"}";
    argument_option = "fg=${c "0C"}";
    argument_error = "fg=${c "08"},underline";
    filename_directory = "underline,fg=${c "0D"}";
    filename_directory_sticky = "underline,fg=${c "0D"},bold";
    filename_link = "underline,fg=${c "0C"}";
    filename_executable = "underline,fg=${c "0B"}";
    filename_other = "underline";
    filename_orphan = "underline,fg=${c "08"}";
    filename_warning = "underline,fg=${c "08"}";
    filename_url = "underline,fg=${c "0D"}";
    filename_pipe = "underline,fg=${c "0A"}";
    filename_socket = "underline,fg=${c "0C"}";
    filename_block = "underline,fg=${c "0A"}";
    filename_character = "underline,fg=${c "0A"}";
    filename_setuid = "underline,fg=${c "09"}";
    filename_setgid = "underline,fg=${c "09"}";
    varname_array = "fg=${c "09"},bold";
    varname_empty = "fg=${c "04"}";
    varname_export = "fg=${c "0E"},bold";
    varname_expr = "fg=${c "0E"}";
    varname_hash = "fg=${c "09"},bold";
    varname_new = "fg=${c "0B"}";
    varname_number = "fg=${c "09"}";
    varname_readonly = "fg=${c "0E"}";
    varname_transform = "fg=${c "0C"}";
    varname_unset = "fg=${c "03"}";
    region = "fg=${c "05"},bg=${c "02"}";
    region_target = "fg=${c "07"},bg=${c "02"}";
    region_match = "fg=${c "0A"},bg=${c "02"}";
    region_insert = "fg=${c "0D"},bg=${c "01"}";
    overwrite_mode = "fg=${c "00"},bg=${c "0C"}";
    menu_filter_input = "fg=${c "00"},bg=${c "0A"}";
    cmdinfo_cd_cdpath = "fg=${c "0D"},bg=${c "01"}";
    prompt_status_line = "fg=${c "05"},bg=${c "01"}";
    vbell_erase = "bg=${c "01"}";
  };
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
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (n: v: "ble-face ${n}='${v}'") bleFaces)}
      ble-import -d integration/zoxide
    '';
  };
}
