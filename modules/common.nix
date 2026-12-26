{ config, pkgs, inputs, ... }:

{
  imports = [ ./corporate.nix ];

  home-manager.useGlobalPkgs = true;
  home-manager.backupFileExtension = "bak";
  home-manager.extraSpecialArgs = {
    inherit inputs;
    inherit (config.host) corporate;
    nixos = true;
  };

  environment.systemPackages = with pkgs; [
    vim
    xclip
    chromium
    obsidian
    handy
  ];

  # Loader for generic prebuilt binaries that npm/pip download (e.g. the
  # claude-agent-acp SDK), which are dynamically linked against paths NixOS
  # doesn't have. Without this they hit the stub-ld error.
  programs.nix-ld.enable = true;

  time.timeZone = "America/Phoenix";

  # Allow unfree packages (required for NVIDIA drivers pulled in by nixos-hardware
  # and for Obsidian)
  nixpkgs.config.allowUnfree = true;

  nixpkgs.overlays = [
    (final: prev: {
      # Get packages from unstable if they aren't in 25.05
      handy = inputs.nixpkgs-unstable.legacyPackages.${final.system}.handy;
    })
  ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  networking.hosts."127.0.1.1" = [ config.networking.hostName ];

  # Running `ssh <host>` creates/attaches to a tmux session on the remote server 
  # Remote sessions are nested and use C-s instead of C-a 
  programs.ssh.extraConfig = ''
    Match sessiontype shell !host *uts*
        RequestTTY yes
        RemoteCommand command -v tmux >/dev/null && exec tmux -L ssh new-session -A -s remote \; set -g prefix C-s \; bind C-s send-prefix \; set -g status-position top || exec $SHELL -l
  '';

  virtualisation.docker.enable = true;

  security.sudo.extraRules= [
    {  users = [ "pjjimiso" ];
      commands = [
         { command = "ALL" ;
           options= [ "NOPASSWD" ]; # "SETENV" # Adding the following could be a good idea
        }
      ];
    }
  ];
}
