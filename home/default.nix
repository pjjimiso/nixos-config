# Flags supplied by NixOS or the standalone Home Manager configuration:
#   corporate -> Corporate network: proxy, corp ssh config, corp MCP servers/skills
#   nixos     -> false on a non-NixOS host with standalone Nix (e.g. RHEL)
#   gui       -> false on a headless machine
{ config, nixos, ... }:

{
  imports = [
    ./packages.nix
    ./corporate.nix
    ./tmux.nix
    ./notes.nix
    ./bash.nix
    ./git.nix
    ./neovim.nix
    ./ghostty.nix
    ./skills.nix
    ./opencode.nix
    ./ccstatusline.nix
    ./elastic-agent.nix
  ];

  # Fixes XDG_DATA_DIRS, locales, etc. on non-NixOS distros
  targets.genericLinux.enable = !nixos;

  programs.home-manager.enable = true;

  home.username = "pjjimiso";
  home.homeDirectory = "/home/pjjimiso";
  home.stateVersion = "25.05";

  # sops-nix secrets
  sops.age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
  sops.defaultSopsFile = ../secrets/secrets.yaml;
}
