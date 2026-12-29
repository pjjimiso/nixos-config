{ config, lib, pkgs, ... }:

{
  home.packages = with pkgs; [
    neovim
    gnumake # avante.nvim's build step downloads prebuilt Rust libs via make
    nodejs # needed for GitHub Copilot
    unzip # needed for stylua
    tree-sitter # nvim-treesitter compiles parsers with it
    lua-language-server
    stylua
    pyright
  ];

  # Clone Neovim config if not already present
  home.activation.cloneNvimConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] (config.lib.corporate.withNetwork ''
    if [ ! -d "$HOME/.config/nvim" ]; then
      ${pkgs.git}/bin/git clone https://github.com/pjjimiso/kickstart.nvim "$HOME/.config/nvim"
    fi
  '');

  # npm's default prefix is the read-only nix store, so here's a writable one
  home.sessionPath = [ "${config.home.homeDirectory}/.npm-global/bin" ];

  home.sessionVariables = {
    EDITOR = "nvim";
    # Currently needed for claude-agent-acp adapter avante.nvim spawns to
    # drive Claude Code.
    NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.npm-global";
  };
}
