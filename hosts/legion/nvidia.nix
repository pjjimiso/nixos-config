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

    # Override the hardware preset to use PRIME sync on the hybrid Intel/NVIDIA GPU.
    prime = {
      offload.enable = lib.mkForce false;
      offload.enableOffloadCmd = lib.mkForce false;
      sync.enable = true;
    };
  };
}
