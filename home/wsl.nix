{ config, lib, ... }:

{
  # Install the AutoHotkey v1 launcher in the Windows Startup folder.
  home.activation.installDailyNoteHotkey =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      startup="/mnt/c/Users/${config.home.username}/AppData/Roaming/Microsoft/Windows/Start Menu/Programs/Startup"
      if [ -d "$startup" ]; then
        cat > "$startup/daily-note.ahk" <<'AHK'
; Managed by nixos-config (home/wsl.nix) -- do not edit by hand.
; Daily-note hotkeys (switch the attached WSL/tmux client, else open a new tab):
;   Ctrl+.  -> today
;   Ctrl+,  -> yesterday
;   Ctrl+/  -> tomorrow
; The note is created from the template if it doesn't exist yet.
^.::OpenDaily("today")
^,::OpenDaily("yesterday")
^/::OpenDaily("tomorrow")
return

OpenDaily(day) {
    ; The WSL distro is a singleton, so this hidden call shares the tmux server
    ; the visible terminal is attached to. If a client is attached, "switch"
    ; redirects it to the chosen day's session and the call exits 0.
    RunWait, wsl.exe -d NixOS -- bash -lc "tmux list-clients 2>/dev/null | grep -q . && exec ~/.local/bin/daily-note.sh switch %day%" ,, Hide UseErrorLevel
    if (ErrorLevel = 0) {
        WinActivate, ahk_exe WindowsTerminal.exe
        return
    }
    ; No attached client: open a tab that attaches, in the most recent window
    ; (or a new window if none is open).
    Run, wt.exe -w 0 nt wsl.exe -d NixOS -- bash -lc "exec ~/.local/bin/daily-note.sh attach %day%"
}
AHK
      fi
    '';
}
