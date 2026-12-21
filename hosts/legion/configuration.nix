{ config, lib, pkgs, inputs, ... }:

let
  # Launcher for the daily-note keybinds. If a tmux client is already attached,
  # redirect that (focused) client to the daily-note session in place — no new
  # window. Otherwise fall back to opening a fresh ghostty window that attaches.
  # `day` (today / yesterday / tomorrow) is passed through to daily-note.sh.
  # NB: run as a plain `bash -c` (not through `ghostty -e`, which re-joins its
  # args via `sh -c` and would mangle the nested command).
  dailyNoteCmd = day:
    "bash -c 'if tmux list-clients 2>/dev/null | grep -q .; "
    + "then exec ~/.local/bin/daily-note.sh switch ${day}; "
    + "else exec ghostty -e ~/.local/bin/daily-note.sh attach ${day}; fi'";
in
{
  imports = [
    ./hardware.nix
    ../../modules/common.nix
  ];

  # Allow unfree packages (required for NVIDIA drivers pulled in by nixos-hardware)
  nixpkgs.config.allowUnfree = true;

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Networking
  networking.networkmanager.enable = true;

  # Cinnamon desktop environment
  services.xserver.enable = true;
  services.xserver.desktopManager.cinnamon.enable = true;
  services.xserver.displayManager.lightdm.enable = true;

  # Enable OpenGL
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # Load nvidia driver for Xorg and Wayland
  services.xserver.videoDrivers = ["nvidia"];

  hardware.nvidia = {

    # Modesetting is required.
    modesetting.enable = true;

    # Runs nvidia-powerd so the GPU can boost past its ~50W base TGP (up to
    # 115W on this Legion's RTX 5060). Without it, games are power-capped in
    # P4 at roughly half performance.
    dynamicBoost.enable = true;

    # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
    powerManagement.enable = false;
    # Fine-grained power management. Turns off GPU when not in use.
    # Experimental and only works on modern Nvidia GPUs (Turing or newer).
    powerManagement.finegrained = false;

    # Use the NVidia open source kernel module (not to be confused with the
    # independent third-party "nouveau" open source driver).
    # Support is limited to the Turing and later architectures. Full list of 
    # supported GPUs is at: 
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus 
    # Only available from driver 515.43.04+
    # Currently alpha-quality/buggy, so false is currently the recommended setting.
    open = true;

    # Enable the Nvidia settings menu,
      # accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # Optionally, you may need to select the appropriate driver version for your specific GPU.
    # 570.x/575.x cause Xid 109 (CTX SWITCH TIMEOUT) GPU hangs on Blackwell
    # (RTX 5060) under DXVK/vkd3d. Pin the 595 production driver (version and
    # hashes from nixpkgs unstable) until the nixpkgs input catches up.
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
      version = "595.99.02";
      sha256_64bit = "sha256-6HR3lYv3YwcFSTJL1a1slI66btIQ5EAFs+/4SUD24ew=";
      sha256_aarch64 = "sha256-CCqHZTN2KNOZ4yZp2rDcuRJp9pHfRw47k4m4dWnS/2w=";
      openSha256 = "sha256-T36x/jx8yQ8l3LFp1rZIrTfcSwbGy8YSAvXOUSptpb4=";
      settingsSha256 = "sha256-GYCcnxfKPrTCrsmd25sMyzfC5cqJQJx0c31haooyTYM=";
      persistencedSha256 = "sha256-VyKtF/HdHPQrHHK6opSO69M72LmnGZtauuchj9uuje8=";
    };

    # Force PRIME (Hybrid Intel + Nvidia GPU) to use sync instead of offload
    prime = {
      offload.enable = lib.mkForce false;
      offload.enableOffloadCmd = lib.mkForce false;
      sync.enable = true;
    };
  };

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
  home-manager.users.pjjimiso = {
    imports = [ ../../home/default.nix ];

    # Cinnamon custom shortcuts: open a daily note in a ghostty window (which
    # runs the shared ~/.local/bin/daily-note.sh). These live here, not in the
    # shared home/default.nix, because they are specific to this host's desktop
    # environment. The Windows/WSL equivalents are the AHK hotkeys deployed by
    # hosts/wsl/configuration.nix; both pass the same symbolic day to the same
    # shared script.
    #   Ctrl+.  -> today      Ctrl+,  -> yesterday      Ctrl+/  -> tomorrow
    # The command (see `dailyNoteCmd` above) switches the already-focused tmux
    # client to the daily-note session in place, or opens a new ghostty window
    # if nothing is attached.
    dconf.settings = {
      "org/cinnamon/desktop/keybindings".custom-list = [ "custom0" "custom1" "custom2" ];
      "org/cinnamon/desktop/keybindings/custom-keybindings/custom0" = {
        name = "Daily Note (today)";
        command = dailyNoteCmd "today";
        binding = [ "<Control>period" ];
      };
      "org/cinnamon/desktop/keybindings/custom-keybindings/custom1" = {
        name = "Daily Note (yesterday)";
        command = dailyNoteCmd "yesterday";
        binding = [ "<Control>comma" ];
      };
      "org/cinnamon/desktop/keybindings/custom-keybindings/custom2" = {
        name = "Daily Note (tomorrow)";
        command = dailyNoteCmd "tomorrow";
        binding = [ "<Control>slash" ];
      };
    };
  };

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
