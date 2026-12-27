{ config, lib, pkgs, corporate, nixos, ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user.name = "Patrick Jimison";
      user.email = "pat.jimison@gmail.com";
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
      Environment = lib.mapAttrsToList (name: value: "${name}=${value}") config.lib.corporate.networkEnv;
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
