{ ... }:

{
  home.file.".local/bin/daily-note.sh" = {
    source = ./tmux/daily-note.sh;
    executable = true;
  };

  home.file.".local/bin/tmux-daily-finder.sh" = {
    source = ./tmux/tmux-daily-finder.sh;
    executable = true;
  };
}
