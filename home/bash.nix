{ lib, corporate, ... }:

{
  programs.bash = {
    enable = true;
    enableCompletion = true;
    historyControl = [ "ignoredups" ];

    initExtra = lib.optionalString corporate ''
      # dev: ssh to the dev box and attach its tmux. Inside local tmux, plain ssh
      # gets the nested `ssh`-socket session (prefix C-s, see tmux.nix). Outside tmux,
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
      ansible_2_8 = "nix-shell -p ansible -I nixpkgs=https://github.com/NixOS/nixpkgs/archive/nixos-19.09.tar.gz";
    };
  };

  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    options = [ "--cmd cd" ];
  };
}
