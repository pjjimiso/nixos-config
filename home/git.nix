{ config, lib, pkgs, corporate, nixos, ... }:

let
  # Both activation and user systemd can run before the first login shell.
  networkEnv = lib.optionalAttrs corporate (lib.getAttrs [
    "http_proxy" "https_proxy" "no_proxy" "SSL_CERT_FILE"
  ] config.home.sessionVariables);
in
{
  # Scope the proxy and CA settings to each activation-time download.
  lib.git.withNetwork = script: if !corporate then script else ''
    (
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList
        (name: value: "export ${name}=${lib.escapeShellArg value}") networkEnv)}
      export GIT_SSL_CAINFO="$SSL_CERT_FILE"
      ${script}
    )
  '';

  programs.git = {
    enable = true;
    userName = "Patrick Jimison";
    userEmail = "pat.jimison@gmail.com";
    extraConfig = {
      credential.helper = "store";
      "credential \"https://github.com\"".helper = [ "" "!gh auth git-credential" ];
      "credential \"https://gist.github.com\"".helper = [ "" "!gh auth git-credential" ];
    } // lib.optionalAttrs (corporate && !nixos) {
      # Git's HTTPS transport needs its own CA setting on the RHEL VM.
      http.sslCAInfo = config.home.sessionVariables.SSL_CERT_FILE;
    };
  };

  sops.secrets.github_pat = {};

  systemd.user.services.gh-auth = {
    Unit = {
      Description = "Authenticate gh CLI with GitHub PAT";
      After = [ "sops-nix.service" ];
      Requires = [ "sops-nix.service" ];
    };
    Service = {
      Type = "oneshot";
      Environment = lib.mapAttrsToList (name: value: "${name}=${value}") networkEnv;
      # Without --hostname, gh may pick the internal GitHub host.
      ExecStart = pkgs.writeShellScript "gh-auth" ''
        if ! ${pkgs.gh}/bin/gh auth status --hostname github.com &>/dev/null; then
          ${pkgs.gh}/bin/gh auth login --hostname github.com --with-token < ${config.sops.secrets.github_pat.path}
        fi
      '';
      RemainAfterExit = true;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
