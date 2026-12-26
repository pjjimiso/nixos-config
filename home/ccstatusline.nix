{ pkgs, ... }:

{
  home.packages = [ (pkgs.callPackage ../pkgs/ccstatusline.nix { }) ];

  # ccstatusline's widget layout - the `statusLine` command lives in
  # ~/.claude/settings.json
  home.file.".config/ccstatusline/settings.json".source =
    (pkgs.formats.json { }).generate "ccstatusline-settings.json" {
      # Upstream bumps this when the settings schema changes
      version = 4;
      lines = [
        [
          { id = "1"; type = "model"; color = "cyan"; }
          { id = "2"; type = "separator"; }
          # git-changes below still say "no git" there -- add the same hide if that bugs you.
          { id = "3"; type = "git-root-dir"; color = "ansi256:117"; metadata.hide = "no-git"; }   # light blue   #87d7ff
          { id = "4"; type = "separator"; }
          { id = "5"; type = "git-branch"; color = "ansi256:120"; }   # light green  #87ff87
          { id = "6"; type = "separator"; }
          { id = "7"; type = "git-changes"; color = "ansi256:230"; }   # cream        #ffffd7
          { id = "8"; type = "separator"; }
          # "Context: [##--------------] 100k/1.0M (10%)"
          { id = "9"; type = "context-bar"; color = "yellow"; metadata.display = "progress-short"; }
          #{ id = "10"; type = "context-percentage"; color = "yellow"; bold = true; rawValue = true; }
        ]
        [ ]
        [ ]
      ];
      flexMode = "full";
      compactThreshold = 60;
      colorLevel = 2;
      defaultPaddingSide = "both";
      inheritSeparatorColors = false;
      globalBold = false;
      gitCacheTtlSeconds = 5;
      terminalWidthCacheTtlSeconds = 5;
      customCommandCacheTtlSeconds = 0;
      minimalistMode = false;
      powerline = {
        enabled = false;
        separators = [ "" ];
        separatorInvertBackground = [ false ];
        startCaps = [ ];
        endCaps = [ ];
        autoAlign = false;
        continueThemeAcrossLines = false;
      };
    };
}
