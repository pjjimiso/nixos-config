{ pkgs, lib, inputs, gui, ... }:

{
  home.packages = with pkgs; [
    # Shell and command-line tools
    tmux
    tmuxinator
    bash-completion
    gh
    btop
    bat
    bitwarden-cli
    ripgrep
    fd
    fzf
    jq
    comma

    # Development tools
    gcc
    go
    python3
    uv

    # External and locally packaged tools
    inputs.claude-code.packages.${pkgs.system}.default
    inputs.liftoff.packages.x86_64-linux.default
    util-linux # script provides the pseudo-terminal used by bootdev_run
    (pkgs.callPackage ../pkgs/bootdev.nix { src = inputs.bootdev-src; })
  ] ++ lib.optionals gui [
    bitwarden
    chromium
    obsidian
    inputs.nixpkgs-unstable.legacyPackages.${pkgs.system}.handy # not in 25.05
  ];
}
