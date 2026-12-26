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
    gnumake # avante.nvim's build step downloads prebuilt Rust libs via make
    go
    python3
    uv
    neovim
    nodejs # needed for GitHub Copilot
    unzip # needed for stylua
    lua-language-server
    stylua
    pyright

    # External and locally packaged tools
    inputs.claude-code.packages.${pkgs.system}.default
    (pkgs.callPackage ../pkgs/ccstatusline.nix { })
    inputs.liftoff.packages.x86_64-linux.default
    util-linux # script provides the pseudo-terminal used by bootdev_run
    (pkgs.callPackage ../pkgs/bootdev.nix { src = inputs.bootdev-src; })
  ] ++ lib.optionals gui [
    bitwarden
  ];
}
