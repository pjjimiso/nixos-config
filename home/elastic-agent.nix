{ config, lib, corporate ? false, ... }:

# elastic-agent (mfg-github pjjimiso/elastic-agent): the `elastic` OpenCode agent
# and the plugin that registers one Elasticsearch MCP server per cluster, linked
# from a clone outside the store so `git pull` there takes effect without a
# rebuild. Its skills are linked by ./skills.nix. The clone also holds the
# gitignored key file (.env). The MCP servers need rootless podman
# (virtualisation.podman in hosts/wsl; the distro's podman on non-NixOS).
#
# Bootstrap: see README.md, "elastic-agent (corporate)".
let
  cloneDir = "${config.home.homeDirectory}/Projects/agents/elastic-agent";
  link = path: config.lib.file.mkOutOfStoreSymlink "${cloneDir}/${path}";
in
lib.mkIf corporate {
  # Read by the agent's shell commands, the plugin and ./skills.nix. The OpenCode
  # service inherits it only when started from a shell that has it.
  home.sessionVariables.ELASTIC_AGENT_DIR = cloneDir;

  xdg.configFile."opencode/agents/elastic.md".source = link "opencode/agents/elastic.md";
  xdg.configFile."opencode/plugins/elastic-mcp".source = link "opencode/plugins/elastic-mcp";
}
