{ pkgs, inputs, ... }:

{
  imports = [
    ./hardware.nix
    ./nvidia.nix
    ../../modules/common.nix
  ];

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Networking
  networking.networkmanager.enable = true;

  # Cinnamon desktop environment
  services.xserver.enable = true;
  services.xserver.desktopManager.cinnamon.enable = true;
  services.xserver.displayManager.lightdm.enable = true;

  # Audio
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;

    # Keep Bluetooth headphones in A2DP (high quality) when an app opens a mic;
    # voice chat uses the USB Yeti instead of the headset mic.
    wireplumber.extraConfig."51-bluetooth-no-autoswitch" = {
      "wireplumber.settings" = {
        "bluetooth.autoswitch-to-headset-profile" = false;
      };
    };
  };

  # User account
  users.users.pjjimiso = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "docker" ];
  };

  home-manager.useGlobalPkgs = true;
  home-manager.extraSpecialArgs = { inherit inputs; corporate = false; nixos = true; gui = true; };
  home-manager.backupFileExtension = ".bak";
  home-manager.users.pjjimiso.imports = [
    ../../home/default.nix
    ../../home/cinnamon.nix
  ];

  # This value should match the NixOS release used during installation.
  # Check /etc/nixos/configuration.nix on the laptop if unsure.
  system.stateVersion = "25.05";

  programs.chromium = {
    enable = true;
    homepageLocation = "https://www.google.com";
    extensions = [
      "dbepggeogbaibhgnhhndojpepiihcmeb" # vimium
      "khncfooichmfjbepaaaebmommgaepoid" # unhook
      "nngceckbapebfimnlniiiahkandclblb" # bitwarden
    ];
  };

  environment.systemPackages = with pkgs; [
    lutris
    spotify
    discord
    (callPackage ../../pkgs/wowup-cf.nix { })
  ];

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = false; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = false; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = false; # Open ports in the firewall for Steam Local Network Game Transfers
  };

  services.flatpak.enable = true;

  # Remap the Razer Naga's 12-button side pad to numpad keys.
  # Scoped to the Naga USB IDs (Chroma 1532:0053, V2 HyperSpeed dongle
  # 1532:00b4) and leaves the real keyboard number row untouched.
  services.keyd = {
    enable = true;
    keyboards.naga = {
      ids = [ "k:1532:0053" "k:1532:00b4" ];
      settings.main = {
        "1" = "kp1";
        "2" = "kp2";
        "3" = "kp3";
        "4" = "kp4";
        "5" = "kp5";
        "6" = "kp6";
        "7" = "kp7";
        "8" = "kp8";
        "9" = "kp9";
        "0" = "kp0";
        "minus" = "kpminus"; # side button 11
        "equal" = "kpplus";  # side button 12
      };
    };
  };

  # Do not suspend/hibernate when closing laptop lid
  services.logind.lidSwitch = "ignore";
}
