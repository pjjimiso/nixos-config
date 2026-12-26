{ ... }:

{
  home.file.".local/bin/daily-note.sh" = {
    source = ./notes/daily-note.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-daily-finder.sh" = {
    source = ./notes/tmux-daily-finder.sh;
    executable = true;
  };

  home.file.".local/bin/note-vaults.sh" = {
    source = ./notes/note-vaults.sh;
    executable = false;
  };

  home.file.".local/bin/tmux-note-finder.sh" = {
    source = ./notes/tmux-note-finder.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-note-name-finder.sh" = {
    source = ./notes/tmux-note-name-finder.sh;
    executable = true;
  };
}
