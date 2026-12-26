{ config, lib, pkgs, inputs, corporate, nixos, ... }:

let
  proxy = import ../lib/corporate-proxy.nix;
  # WSL trusts the Intel roots system-wide. RHEL needs a user-owned bundle.
  caBundle = if nixos then "/etc/ssl/certs/ca-bundle.crt" else
    "${pkgs.cacert.override {
      extraCertificateFiles = pkgs.callPackage ../pkgs/intel-root-cas.nix { };
    }}/etc/ssl/certs/ca-bundle.crt";
  networkEnv = lib.optionalAttrs corporate {
    http_proxy = proxy.default;
    https_proxy = proxy.default;
    no_proxy = proxy.noProxy;
    SSL_CERT_FILE = caBundle;
  };
in
{
  # Available on every host; both are no-ops on personal machines.
  lib.corporate = {
    # Activation and user systemd can run before the first login shell.
    inherit networkEnv;

    # Scope the proxy and CA settings to each activation-time download.
    withNetwork = script: if !corporate then script else ''
      (
        ${lib.concatStringsSep "\n" (lib.mapAttrsToList
          (name: value: "export ${name}=${lib.escapeShellArg value}") networkEnv)}
        export GIT_SSL_CAINFO="$SSL_CERT_FILE"
        ${script}
      )
    '';
  };

  home.sessionVariables = networkEnv // lib.optionalAttrs (corporate && !nixos) {
    NIX_SSL_CERT_FILE = caBundle;
    REQUESTS_CA_BUNDLE = caBundle;
    NODE_EXTRA_CA_CERTS = caBundle;
  };

  # Corp ssh config comes from flake input `corp-dotfiles`
  home.file.".ssh/config" = lib.mkIf corporate {
    source = "${inputs.corp-dotfiles}/.ssh/config";
  };
}
