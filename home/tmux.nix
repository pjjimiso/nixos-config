{ config, lib, pkgs, ... }:

{
  home.file.".config/tmux/tmux.conf".source = ./tmux/tmux.conf;

  # TPM reads the plugin list from the linked tmux.conf and needs these
  # commands on PATH even during the first Home Manager activation.
  home.activation.installTpm = lib.hm.dag.entryAfter [ "linkGeneration" ] (config.lib.git.withNetwork ''
    if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
      ${pkgs.git}/bin/git clone https://github.com/tmux-plugins/tpm \
        "$HOME/.tmux/plugins/tpm"
    fi
    PATH="${lib.makeBinPath [ pkgs.tmux pkgs.git pkgs.gawk ]}:$PATH" \
      "$HOME/.tmux/plugins/tpm/bin/install_plugins" || true
  '');

  home.file.".local/bin/tmux-kill-session.sh" = {
    source = ./tmux/tmux-kill-session.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-ssh-finder.sh" = {
    source = ./tmux/tmux-ssh-finder.sh;
    executable = true;
  };

  home.file.".local/bin/note-vaults.sh" = {
    source = ./tmux/note-vaults.sh;
    executable = false;
  };

  home.file.".local/bin/tmux-note-finder.sh" = {
    source = ./tmux/tmux-note-finder.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-note-name-finder.sh" = {
    source = ./tmux/tmux-note-name-finder.sh;
    executable = true;
  };

  # Only attach on interactive SSH logins with a terminal. Skip local shells,
  # nested tmux, file transfers and commands such as bash -lic '...'.
  programs.bash.initExtra = ''
    # Launch tmux on SSH login (see guards above). It runs a separate server on
    # the `ssh` socket; tmux.conf keys off that socket name to use prefix C-s,
    # so nested remote sessions don't collide with local C-a.
    if [[ $- == *i* ]] && [[ -t 1 ]] && [[ -n "''${SSH_TTY:-}" ]] \
       && [[ -z "''${TMUX:-}" ]] && [[ -z "''${BASH_EXECUTION_STRING:-}" ]] \
       && command -v tmux >/dev/null; then
      exec tmux -L ssh new-session -A -s remote
    fi
  '';
}
