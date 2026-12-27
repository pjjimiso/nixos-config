{
  # Running games and media hide Shut Down and Restart in Cinnamon 6.6 on systemd 257+.
  # Fixed upstream in 6.8; remove once nixpkgs has it:
  # https://github.com/linuxmint/cinnamon-session/pull/219
  nixpkgs.overlays = [
    (final: prev: {
      cinnamon-session = prev.cinnamon-session.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          (final.fetchpatch {
            url = "https://github.com/linuxmint/cinnamon-session/commit/2f256e0acf0130e16b156cd3e8f53dd576b2e31a.patch";
            hash = "sha256-viL6saNNcoaOqU2mg+XvnxDz8JiDc0PeOM9Zy6VUI4Y=";
          })
        ];
      });
    })
  ];
}
