## Flake configurations
- Name `nixosConfigurations` and `homeConfigurations` outputs after actual
  machines or installations. Set `corporate`, `nixos` and `gui` independently
  for each host.
- Keep comments within flake and configuration files very brief. 

## NixOS
- Shared system settings go in `modules/common.nix`.
- Host-specific system settings go in `hosts/<host>/configuration.nix`.
- For complex configurations, put them into separate module files and then import them instead of cluttering `configuration.nix`. For example: 

Create `hosts/legion/nvidia.nix` with nvidia settings:
```nix
{ config, lib, pkgs, ... }:

{
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    dynamicBoost.enable = true;
    powerManagement.enable = false;
    open = true;
    nvidiaSettings = true;

    prime = {
      offload.enable = lib.mkForce false;
      sync.enable = true;
    };
  };
}
```

Enable the module in `hosts/legion/configuration.nix`:
```nix
{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware.nix
    ./nvidia.nix
    ../../modules/common.nix
  ];

  # Remaining system configuration
}
```

## Upstream Bug & Package Troubleshooting
Before writing custom overlays, `overrideAttrs` patches, or local workarounds for a broken package or module, always check upstream first:

1. **Check Merged Fixes:** Search `NixOS/nixpkgs` (`master` and `nixos-unstable` branches) or the upstream repository to see if the bug is already fixed.
2. **Check Open PRs & Issues:** Search open pull requests and issues in `NixOS/nixpkgs` (or `home-manager` / the upstream repo) for existing fixes or workarounds.
3. **Prefer Upstream Pulls Over Patches:** 
   - If the fix is already in `unstable`, pull the package from your `unstable` flake input rather than patching it locally.
   - If the fix is in an unmerged PR, reference or fetch that PR's patch/commit rather than writing one from scratch.
4. **Document Temporary Workarounds:** If no upstream fix exists and a local overlay/patch is strictly necessary, add a comment linking to the relevant upstream GitHub issue/PR so it can be cleanly removed later.

## Home Manager
- Organize configuration by application or functionality, with one module per concern (e.g. `home/bash.nix`, `home/git.nix`, `home/tmux.nix`).
- Keep `home/default.nix` focused on imports and core Home Manager settings.
- Extend existing modules when applicable. Otherwise, create a new module.
  Import modules shared across all environments in `home/default.nix`.
- Keep standalone user packages in `home/packages.nix`.
- Keep application-specific settings, dotfiles, scripts, and activation
  hooks together in their respective modules.
- Organize environment-specific user settings into reusable Home Manager
  modules (e.g. `home/cinnamon.nix`, `home/wsl.nix`).
- Import the applicable environment-specific modules in each host's
  `home-manager.users` configuration.
- Reserve host-specific settings for configuration unique to an
  individual machine.
- Prefer Home Manager for personal tools and preferences to maintain
  portability across NixOS and non-NixOS machines.
- Declare each package in a single location. Avoid installing the same
  package through both `home.packages` and `environment.systemPackages`.
  Prefer Home Manager for personal tools and NixOS for system-wide
  utilities or packages requiring system integration.

## Verification
- After every change, run `nix eval` from the repository root for every
  affected flake output. For shared changes, check all hosts and profiles
  that use the changed code. Examples:
  - NixOS: `nix eval --raw .#nixosConfigurations.legion.config.system.build.toplevel.drvPath`
  - Standalone Home Manager: `nix eval --raw .#homeConfigurations.pjjimiso-dev1.activationPackage.drvPath`
  - Package: `nix eval --raw .#packages.x86_64-linux.bootdev.drvPath`
- Report any failed or skipped checks. `nix eval` verifies evaluation;
  use `nix build` to confirm a build succeeds.
