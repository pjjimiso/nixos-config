{ lib, corporate, ... }:

{
  programs.bash = {
    enable = true;
    enableCompletion = true;
    historyControl = [ "ignoredups" ];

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
    '' + lib.optionalString corporate ''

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

  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    options = [ "--cmd cd" ];
  };
}
