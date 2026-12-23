# Flags (set via extraSpecialArgs; every config must pass all three --
# the module system ignores `? default` for missing args):
#   corporate -> Intel network: proxy, corp ssh config, corp MCP servers/skills
#   nixos     -> false on a non-NixOS host with standalone Nix (e.g. RHEL)
#   gui       -> false on a headless machine
{ pkgs, lib, config, inputs, corporate ? false, nixos ? true, gui ? true, ... }:

let
  corporateProxy = {
    http_proxy = "http://proxy-chain.intel.com:912";
    https_proxy = "http://proxy-chain.intel.com:912";
    no_proxy = "127.0.0.1,localhost,intel.com";
  };
in
{
  imports = [ ./skills.nix ./opencode.nix ./elastic-agent.nix ];

  # Fixes XDG_DATA_DIRS, locales, etc. on non-NixOS distros
  targets.genericLinux.enable = !nixos;

  home.username = "pjjimiso";
  home.homeDirectory = "/home/pjjimiso";
  home.stateVersion = "25.05";

  # Clone Neovim config if not already present
  home.activation.cloneNvimConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -d "$HOME/.config/nvim" ]; then
      ${pkgs.git}/bin/git clone https://github.com/pjjimiso/kickstart.nvim $HOME/.config/nvim
    fi
  '';

  # sops-nix secrets
  sops.age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
  sops.defaultSopsFile = ../secrets/secrets.yaml;
  sops.secrets.github_pat = {};

  # Authenticate gh CLI after sops-nix has decrypted the PAT
  systemd.user.services.gh-auth = {
    Unit = {
      Description = "Authenticate gh CLI with GitHub PAT";
      After = [ "sops-nix.service" ];
      Requires = [ "sops-nix.service" ];
    };
    Service = {
      Type = "oneshot";
      # Session variables don't reach systemd user services
      Environment = lib.optionals corporate
        (lib.mapAttrsToList (name: value: "${name}=${value}") corporateProxy);
      # Without --hostname, gh picks the only logged-in host, e.g. mfg-github
      ExecStart = pkgs.writeShellScript "gh-auth" ''
        if ! ${pkgs.gh}/bin/gh auth status --hostname github.com &>/dev/null; then
          ${pkgs.gh}/bin/gh auth login --hostname github.com --with-token < ${config.sops.secrets.github_pat.path}
        fi
      '';
      RemainAfterExit = true;
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  # Git configuration
  programs.git = {
    enable = true;
    userName  = "Patrick Jimison";
    userEmail = "pat.jimison@gmail.com";
    extraConfig = {
      credential.helper = "store";
      "credential \"https://github.com\"".helper      = [ "" "!gh auth git-credential" ];
      "credential \"https://gist.github.com\"".helper = [ "" "!gh auth git-credential" ];
      http.sslverify = "false";
    };
  };

  # Home-manager packages
  home.packages = with pkgs; [
    tmux
    tmuxinator
    neovim
    bash-completion
    gh
    btop
    bat
    uv
    bitwarden-cli
    inputs.claude-code.packages.${pkgs.system}.default
    # Claude Code status line built by pkgs/ccstatusline.nix
    (pkgs.callPackage ../pkgs/ccstatusline.nix { })
    inputs.liftoff.packages.x86_64-linux.default
    nodejs # needed for github copilot
    unzip # needed for stylua
    lua-language-server # Lua LSP
    stylua # Lua formatter
    pyright # Python LSP
    util-linux # script provides the pseudo-terminal used by bootdev_run
    (pkgs.callPackage ../pkgs/bootdev.nix { src = inputs.bootdev-src; })
  ] ++ lib.optionals gui [
    bitwarden
  ] ++ lib.optionals (!nixos) [
    # NixOS hosts get these from modules/common.nix
    gcc
    gnumake
    go
    python3
    ripgrep
    fd
    fzf
    jq
    comma
  ];

  # Opencode V2
  programs.opencode = {
    enable = true;
    package = pkgs.callPackage ../pkgs/opencode.nix { };
  };

  xdg.configFile."opencode/plugins" = {
    source = ./opencode/plugins;
    recursive = true;
  };

  # Opencode Agents
  xdg.configFile."opencode/agents" = {
    source = ./opencode/agents;
    recursive = true;
  };

  # Corp ssh config comes from flake input `corp-dotfiles`
  home.file.".ssh/config" = lib.mkIf corporate {
    source = "${inputs.corp-dotfiles}/.ssh/config";
  };

  # Link ~/.claude/CLAUDE.md to ~/.config/opencode/AGENTS.md for Claude Code
  xdg.configFile."opencode/AGENTS.md".source = ./opencode/AGENTS.md;
  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/opencode/AGENTS.md";

  # npm's default prefix is the read-only nix store, so here's a writable one
  home.sessionPath = [ "${config.home.homeDirectory}/.npm-global/bin" ];

  home.file.".config/tmux/tmux.conf".source = ./tmux/tmux.conf;

  # Agent skills are installed into ~/.agents/skills by ./skills.nix
  # Also symlinks to ~/.claude/skills for Claude Code

  # opencode still writes package.json and node_modules into this directory itself
  home.file.".config/opencode/opencode.jsonc".source =
    (pkgs.formats.json { }).generate "opencode.jsonc" ({
      "$schema" = "https://opencode.ai/config.json";
    } // lib.optionalAttrs corporate {
      # Xymon MCP server, built in place from ~/Projects/rosetta
      mcp.rosetta = {
        type = "local";
        command = [ "${config.home.homeDirectory}/Projects/rosetta/rosetta" ];
        enabled = true;
        environment.ROSETTA_XYMON_HOST = "xymon.intel.com";
      };
    });

  # ccstatusline's widget layout - the `statusLine` command lives in
  # ~/.claude/settings.json
  home.file.".config/ccstatusline/settings.json".source =
    (pkgs.formats.json { }).generate "ccstatusline-settings.json" {
      # Upstream bumps this when the settings schema changes
      version = 4;
      lines = [
        [
          { id = "1"; type = "model"; color = "cyan"; }
          { id = "2"; type = "separator"; }
          # git-changes below still say "no git" there -- add the same hide if that bugs you.
          { id = "3"; type = "git-root-dir"; color = "ansi256:117"; metadata.hide = "no-git"; }   # light blue   #87d7ff
          { id = "4"; type = "separator"; }
          { id = "5"; type = "git-branch"; color = "ansi256:120"; }   # light green  #87ff87
          { id = "6"; type = "separator"; }
          { id = "7"; type = "git-changes"; color = "ansi256:230"; }   # cream        #ffffd7
          { id = "8"; type = "separator"; }
          # "Context: [##--------------] 100k/1.0M (10%)"
          { id = "9"; type = "context-bar"; color = "yellow"; metadata.display = "progress-short"; }
          #{ id = "10"; type = "context-percentage"; color = "yellow"; bold = true; rawValue = true; }
        ]
        [ ]
        [ ]
      ];
      flexMode = "full";
      compactThreshold = 60;
      colorLevel = 2;
      defaultPaddingSide = "both";
      inheritSeparatorColors = false;
      globalBold = false;
      gitCacheTtlSeconds = 5;
      terminalWidthCacheTtlSeconds = 5;
      customCommandCacheTtlSeconds = 0;
      minimalistMode = false;
      powerline = {
        enabled = false;
        separators = [ "" ];
        separatorInvertBackground = [ false ];
        startCaps = [ ];
        endCaps = [ ];
        autoAlign = false;
        continueThemeAcrossLines = false;
      };
    };

  # After linkGeneration so tmux.conf (which declares the plugins) is in place on a fresh
  # machine. TPM shells out to tmux, git and awk, which aren't on the activation PATH.
  home.activation.installTpm = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
      ${pkgs.git}/bin/git clone https://github.com/tmux-plugins/tpm \
        "$HOME/.tmux/plugins/tpm"
    fi
    PATH="${lib.makeBinPath [ pkgs.tmux pkgs.git pkgs.gawk ]}:$PATH" \
      "$HOME/.tmux/plugins/tpm/bin/install_plugins" || true
  '';

  home.file.".local/bin/tmux-kill-session.sh" = {
    source = ./tmux/tmux-kill-session.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-ssh-finder.sh" = {
    source = ./tmux/tmux-ssh-finder.sh;
    executable = true;
  };

  home.file.".local/bin/note-vaults.sh" = {
    source = ./tmux/note-vaults.sh;
    executable = false;
  };

  home.file.".local/bin/tmux-note-finder.sh" = {
    source = ./tmux/tmux-note-finder.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-note-name-finder.sh" = {
    source = ./tmux/tmux-note-name-finder.sh;
    executable = true;
  };

  home.file.".local/bin/daily-note.sh" = {
    source = ./tmux/daily-note.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-daily-finder.sh" = {
    source = ./tmux/tmux-daily-finder.sh;
    executable = true;
  };

  programs.ghostty = {
    enable = gui;
    settings = {
      theme = "tokyonight_night";
      keybind = "shift+insert=paste_from_clipboard";
    };
  };

  # Bash
  programs.bash = {
    enable = true;
    enableCompletion = true;
    historyControl = [ "ignoredups" ];

    # Launch tmux on SSH login only; local shells start plain (use `ta` to attach).
    # Guards:
    #   $- == *i*                 -> interactive shells only.
    #   -t 1                      -> real terminal (skip pipes/scp/etc.).
    #   -n $SSH_TTY               -> ssh logins only
    #   -z $TMUX                  -> don't nest inside an existing tmux
    #   -z BASH_EXECUTION_STRING  -> skip `bash -lc/-lic '<cmd>'` (i.e. daily-note.sh)
    initExtra = ''
      # Print the newest github-copilot/claude-<family>-X.Y model (skips variants like -fast).
      # $1 = family (sonnet|opus), $2 = fallback if the lookup comes back empty.
      _latest_claude() {
        local latest
        latest=$(opencode models 2>/dev/null \
          | grep -E "^github-copilot/claude-$1-[0-9]+(\.[0-9]+)*$" \
          | sort -V | tail -n1)
        echo "''${latest:-$2}"
      }

      # ocr <prompt...>: one-shot opencode run on the latest Claude Sonnet.
      ocr() {
        opencode run --model "$(_latest_claude sonnet github-copilot/claude-sonnet-5.5)" "$@"
      }

      # ingest <work|personal>: librarian agent on the latest Claude Opus.
      ingest() {
        if [[ $# -ne 1 ]]; then
          echo "usage: ingest <work|personal>" >&2
          return 1
        fi
        opencode mini --agent librarian \
          -m "$(_latest_claude opus github-copilot/claude-opus-5.5)" \
          --prompt "ingest new files in $1"
      }

      # dev: ssh to the dev box and attach its tmux. Inside local tmux, plain ssh
      # gets the nested `ssh`-socket session (prefix C-s, see below). Outside tmux,
      # attach the default `main` session (prefix C-a). `bash -lc` loads the login
      # profile so ~/.nix-profile/bin is on PATH for tmux and its plugins.
      dev() {
        if [[ -n "''${TMUX:-}" ]]; then
          ssh pjjimiso-dev1.ltdauto.intel.com
        else
          ssh -t -o RemoteCommand='bash -lc "tmux -2 new-session -A -s main"' \
            pjjimiso-dev1.ltdauto.intel.com
        fi
      }

      # Launch tmux on SSH login (see guards above). It runs a separate server on
      # the `ssh` socket; tmux.conf keys off that socket name to use prefix C-s,
      # so nested remote sessions don't collide with local C-a.
      if [[ $- == *i* ]] && [[ -t 1 ]] && [[ -n "''${SSH_TTY:-}" ]] \
         && [[ -z "''${TMUX:-}" ]] && [[ -z "''${BASH_EXECUTION_STRING:-}" ]] \
         && command -v tmux >/dev/null; then
        exec tmux -L ssh new-session -A -s remote
      fi
    '';

    shellAliases = {
      vim     = "nvim";
      mux     = "tmuxinator";
      ls      = "ls --color=auto";
      ll      = "ls -lA --color";
      grep    = "grep --color=auto";
      fgrep   = "fgrep --color=auto";
      egrep   = "egrep --color=auto";
      tmux    = "tmux -2";
      ta      = "tmux -2 new-session -A -s main";
      python  = "python3";
      bdshell = "nix shell $HOME/nixos-config#bootdev";
      ansible_2_8 = "nix-shell -p ansible -I nixpkgs=https://github.com/NixOS/nixpkgs/archive/nixos-19.09.tar.gz";
    };
  };

  # Zoxide
  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    options = [ "--cmd cd" ];
  };

  # Environment variables
  home.sessionVariables = lib.mkMerge [
    {
      EDITOR = "nvim";
      # npm's default prefix is the read-only nix store, so `npm install -g` fails.
      # Currently needed for claude-agent-acp, the ACP adapter avante.nvim spawns to
      # drive Claude Code.
      NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.npm-global";
    }
    (lib.mkIf corporate corporateProxy)
    # A non-NixOS host's trust store may lack the Intel root CAs (and fixing it there
    # needs root), so point TLS clients at a Mozilla bundle with them added.
    (lib.mkIf (corporate && !nixos) (
      let
        bundle = "${pkgs.cacert.override {
          extraCertificateFiles = pkgs.callPackage ../pkgs/intel-root-cas.nix { };
        }}/etc/ssl/certs/ca-bundle.crt";
      in {
        SSL_CERT_FILE = bundle;
        NIX_SSL_CERT_FILE = bundle;
        REQUESTS_CA_BUNDLE = bundle;
        NODE_EXTRA_CA_CERTS = bundle;
      }
    ))
  ];
}
