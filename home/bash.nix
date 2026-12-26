{ lib, corporate, ... }:

let
  devBox = import ../lib/dev-box.nix;
in
{
  programs.bash = {
    enable = true;
    enableCompletion = true;
    historyControl = [ "ignoredups" ];

    initExtra = lib.optionalString corporate ''
      # dev [host]: ssh to a dev box and attach its tmux. The default host is set
      # in lib/dev-box.nix. Inside local tmux, plain ssh
      # gets the nested `ssh`-socket session (prefix C-s, see tmux.nix). Outside tmux,
      # attach the default `main` session (prefix C-a). `bash -lc` loads the login
      # profile so ~/.nix-profile/bin is on PATH for tmux and its plugins.
      dev() {
        local host="''${1:-${devBox.default}}.${devBox.domain}"
        if [[ -n "''${TMUX:-}" ]]; then
          ssh "$host"
        else
          ssh -t -o RemoteCommand='bash -lc "tmux -2 new-session -A -s main"' \
            "$host"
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
