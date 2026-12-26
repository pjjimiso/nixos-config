{ gui, ... }:

{
  programs.ghostty = {
    enable = gui;
    settings = {
      theme = "tokyonight_night";
      keybind = "shift+insert=paste_from_clipboard";
    };
  };
}
