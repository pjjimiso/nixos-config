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

  programs.bash.initExtra = ''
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
  '';
}
