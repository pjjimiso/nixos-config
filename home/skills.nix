{ config, lib, pkgs, inputs, corporate ? false, nixos ? true, ... }:

# Agent skills, installed globally so every project on every machine sees them.
#
# The one real copy lives in ~/.agents/skills/<name>, the cross-tool path opencode
# scans. Claude Code only reads ~/.claude/skills, so each skill also gets a
# symlink there pointing back at ~/.agents/skills/<name>. opencode scans
# ~/.claude/skills too, but it picks skills by ID (later sources win), so the same
# skill found in both places loads once.
#
# Don't install skills with `npx skills`: it writes real directories into
# ~/.agents/skills, and Home Manager won't replace them on the next switch.
#
# To install another skill (e.g. an Elasticsearch one), either:
#   * add its repo as a `flake = false` input in flake.nix and one line in
#     `extraSkills` below pointing at the directory containing its SKILL.md, or
#   * commit it to this repo under home/skills/<name>/SKILL.md -- the local
#     directory is auto-discovered.
#
# Skills that should only exist on the corp network go in `corporateSkills`.
# elastic-agent's skills are linked from its clone (see ./elastic-agent.nix) by
# `elasticAgentSkills`.
let
  # name -> source for every skill subdirectory of `dir` (README.md etc. ignored).
  skillsIn = dir:
    lib.mapAttrs' (name: _: lib.nameValuePair name "${dir}/${name}")
      (lib.filterAttrs (_: type: type == "directory") (builtins.readDir dir));

  # mattpocock/skills: same set as upstream's Claude Code plugin ships -- all of
  # engineering/ and productivity/. The repo's misc/, in-progress/ and deprecated/
  # categories are excluded from the plugin upstream too.
  mattpocockSkills =
    skillsIn "${inputs.mattpocock-skills}/skills/engineering"
    // skillsIn "${inputs.mattpocock-skills}/skills/productivity";

  extraSkills = {
    find-skills = "${inputs.vercel-skills}/skills/find-skills";
  };

  # Corp-network only. Their sources live on internal hosts a personal machine can't
  # reach, and are only fetched when evaluated, so keep them inside this guard.
  corporateSkills = lib.optionalAttrs corporate {
    # Microsoft 365 via Graph. Update with scripts/update-m365-skill.sh.
    m365 = "${pkgs.callPackage ../pkgs/m365-skill.nix { }}";
  };

  localSkills = lib.optionalAttrs (builtins.pathExists ./skills) (skillsIn ./skills);

  # Out-of-store links into the elastic-agent clone, so they follow its checkout.
  elasticAgentSkills = lib.optionalAttrs (corporate && nixos)
    (lib.genAttrs [ "elastic-triage" "query-lamas" ] (name:
      config.lib.file.mkOutOfStoreSymlink
        "${config.home.sessionVariables.ELASTIC_AGENT_DIR}/skills/${name}"));

  allSkills = mattpocockSkills // extraSkills // corporateSkills // localSkills
    // elasticAgentSkills;

  agentsDir = "${config.home.homeDirectory}/.agents/skills";
in
{
  home.file =
    lib.mapAttrs' (name: source:
      lib.nameValuePair ".agents/skills/${name}" { inherit source; }) allSkills
    // lib.mapAttrs' (name: _:
      lib.nameValuePair ".claude/skills/${name}" {
        source = config.lib.file.mkOutOfStoreSymlink "${agentsDir}/${name}";
      }) allSkills;
}
