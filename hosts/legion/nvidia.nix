{ config, lib, ... }:

{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
    nvidiaSettings = true;

    # nvidia-powerd lets the Legion's RTX 5060 boost from ~50W to 115W.
    dynamicBoost.enable = true;

    # NVIDIA power management can interfere with suspend on this laptop.
    powerManagement.enable = false;
    powerManagement.finegrained = false;

    # Stay on 595: RTX 50 users report frequent Xid 109 GPU hangs on 620.x, the
    # nixpkgs default. 595.112.13 fixes CVE-2026-65152. Unpin once 620 is stable:
    # https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1628
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
      version = "595.112.13";
      # NVIDIA did not tag these two for 595.112.13.
      settingsVersion = "595.112.07";
      persistencedVersion = "595.112.07";
      sha256_64bit = "sha256-eGve3LL+5T3KxifNve6aJfysUMesfGYLI5gzTCXMgz8=";
      openSha256 = "sha256-9n9MVztvpVGfCaJ5trPabAHq0ytU/lWpvaXULnauuW8=";
      settingsSha256 = "sha256-2bWSou/9J3EojhSRXBol/+yGGu2XZ6EuCptb5qXHM14=";
      persistencedSha256 = "sha256-cGMEUXN7WPu822zZDLTSu6Owj8VXG4PNmhe9oKqMMKI=";
    };

    # Override the hardware preset to use PRIME sync on the hybrid Intel/NVIDIA GPU.
    prime = {
      offload.enable = lib.mkForce false;
      offload.enableOffloadCmd = lib.mkForce false;
      sync.enable = true;
    };
  };
}
