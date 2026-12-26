{
  imports = [ ../../modules/common.nix ];

  host.corporate = true;

  networking.hostName = "wsl";

  wsl.enable = true;
  wsl.defaultUser = "pjjimiso";
  wsl.wslConf.network.generateHosts = false;

  nixpkgs.config.allowUnfree = true;

  users.users.pjjimiso.extraGroups = [ "docker" ];

  # Lingering starts user@1000.service at boot and creates the runtime dir which this
  # config relies on. Without it, sometimes /run/user/1000 doesn't get created at boot 
  # and things writing to XDG_RUNTIME_DIR fail until the user logs in.
  users.users.pjjimiso.linger = true;

  home-manager.extraSpecialArgs.gui = true;
  home-manager.users.pjjimiso = { pkgs, lib, corporate, ... }:
  let 
      worknotesSync = pkgs.writeShellApplication {
        name = "worknotes-sync";
        runtimeInputs = [ pkgs.rsync pkgs.coreutils ];
        text = ''
          src="$HOME/work_notes/"
          dst="/mnt/c/Users/pjjimiso/OneDrive - Intel Corporation/work_notes/"
          mkdir -p "$dst"
          rsync -rlt --delete --modify-window=2 \
            --no-perms --no-owner --no-group \
            --exclude='.git/' --exclude='*.swp' --exclude='*~' \
            --exclude='.DS_Store' --exclude='4913' \
            "$src" "$dst"
        '';
      };
    in { 
      imports = [
        ../../home/default.nix
        ../../home/wsl.nix
      ];
      home.sessionPath = [
        "/mnt/c/win32yank/"
      ];

      systemd.user.services.worknotes-sync = lib.mkIf corporate {
        Unit.Description = "Mirror ~/work_notes to Intel OneDrive";
        Service = { Type = "oneshot"; ExecStart = "${worknotesSync}/bin/worknotes-sync"; };
      };

      systemd.user.timers.worknotes-sync = lib.mkIf corporate {
        Unit.Description = "work_notes -> Intel OneDrive every 5 minutes";
        Timer = { OnBootSec = "2min"; OnUnitActiveSec = "5min"; Persistent = true; };
        Install.WantedBy = [ "timers.target" ];
      };

      # Auto-start Obsidian
      # WSL/WSLg: only default.target is reached in the USER instance
      # Also systemd --user has no DISPLAY so we need to set it explicitly
      systemd.user.services.obsidian = {
        Unit.Description = "Obsidian (drives Obsidian Sync for pj_notes)";
        Service = {
          ExecStart = "${pkgs.obsidian}/bin/obsidian";
          Environment = [ "DISPLAY=:0" ];
          Restart = "on-failure";
          RestartSec = 10;
        };
        Install.WantedBy = [ "default.target" ];
      };

  };

  system.stateVersion = "25.05";
}

