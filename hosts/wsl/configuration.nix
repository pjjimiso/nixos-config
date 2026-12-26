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
  home-manager.users.pjjimiso.imports = [
    ../../home/default.nix
    ../../home/wsl.nix
  ];

  system.stateVersion = "25.05";
}
