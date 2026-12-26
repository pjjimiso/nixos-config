{ ... }:

let
  # Switch an attached tmux client, or give the session a new terminal.
  dailyNoteShortcut = day: key: {
    name = "Daily Note (${day})";
    binding = [ "<Control>${key}" ];
    command =
      "bash -c 'if tmux list-clients 2>/dev/null | grep -q .; "
      + "then exec ~/.local/bin/daily-note.sh switch ${day}; "
      + "else exec ghostty -e ~/.local/bin/daily-note.sh attach ${day}; fi'";
  };
  # Lock cinnamond and blank the screen. Any key or mouse input will wake it
  lockAndBlankShortcut = {
    name = "Lock and blank screen";
    binding = [ "<Super>l" ];
    command = "bash -c 'cinnamon-screensaver-command --lock; sleep 1; xset dpms force off'";
  };
  keys = "org/cinnamon/desktop/keybindings";
in
{
  dconf.settings = {
    "${keys}" = {
      custom-list = [ "custom0" "custom1" "custom2" "custom3" ];
      # Defaults to <Super>l, which now locks the screen.
      looking-glass-keybinding = [ "<Super><Shift>l" ];
    };
    "${keys}/custom-keybindings/custom0" = dailyNoteShortcut "today" "period";
    "${keys}/custom-keybindings/custom1" = dailyNoteShortcut "yesterday" "comma";
    "${keys}/custom-keybindings/custom2" = dailyNoteShortcut "tomorrow" "slash";
    "${keys}/custom-keybindings/custom3" = lockAndBlankShortcut;
  };
}
