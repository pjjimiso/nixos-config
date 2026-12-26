{ config, lib, pkgs, ... }:

{
  config = lib.mkIf config.host.corporate {
    networking.proxy = import ../lib/corporate-proxy.nix;
    networking.hosts."127.0.1.1" = lib.mkBefore [ "nixos.clients.intel.com" ];
    security.pki.certificateFiles = pkgs.callPackage ../pkgs/intel-root-cas.nix { };

    # The corporate Elastic agent runs its MCP servers with rootless Podman.
    virtualisation.podman.enable = true;
  };
}
