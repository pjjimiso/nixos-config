{ gui, ... }:

{
  programs.ghostty = {
    enable = gui;
    settings = {
      theme = "TokyoNight Night";
      keybind = "shift+insert=paste_from_clipboard";
    };
  };
}
