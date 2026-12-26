{ config, pkgs, ... }:

{
  # nixpkgs 25.05's Copilot login hardcodes github.com and cannot reach
  # the corporate GitHub Enterprise tenant. Use the same V2 pin on every host.
  home.packages = [ (pkgs.callPackage ../pkgs/opencode.nix { }) ];

  # Link individual files so OpenCode can write cli.json and dependencies
  # and the corporate Elastic module can add its own agent and plugin.
  xdg.configFile = {
    "opencode/opencode.jsonc".source =
      (pkgs.formats.json { }).generate "opencode.jsonc" {
        "$schema" = "https://opencode.ai/config.json";
      };

    "opencode/plugins" = {
      source = ./opencode/plugins;
      recursive = true;
    };

    "opencode/agents" = {
      source = ./opencode/agents;
      recursive = true;
    };

    "opencode/AGENTS.md".source = ./opencode/AGENTS.md;
  };

  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/opencode/AGENTS.md";
}
