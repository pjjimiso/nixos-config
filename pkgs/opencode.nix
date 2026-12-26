{ lib, stdenvNoCC, fetchurl, patchelf, makeBinaryWrapper, glibc, ripgrep }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "opencode";
  version = "2.6.4";

  # Fetch the platform binary directly.
  src = fetchurl {
    url = "https://registry.npmjs.org/@opencode/cli-linux-x64/-/cli-linux-x64-${finalAttrs.version}.tgz";
    # Hash: npm's dist.integrity for this platform package.
    hash = "sha512-HN/a2dY8YmULNDTHm13A322DFUSpI8/XmQs2oZeRTiTsiIuJf8fRfhf+tJBq555Ez9YuqMoMBjHUBMIcwUCk+Q==";
  };

  nativeBuildInputs = [ patchelf makeBinaryWrapper ];

  dontBuild = true;
  # Stripping would discard the bun payload appended to the executable.
  dontStrip = true;
  dontPatchELF = true;

  # Bun finds its payload via /proc/self/exe, so patch the loader in place.
  installPhase = ''
    runHook preInstall

    install -Dm755 bin/opencode $out/libexec/opencode/opencode
    patchelf --set-interpreter ${glibc}/lib/ld-linux-x86-64.so.2 \
      $out/libexec/opencode/opencode

    # Add Ctrl+N while keeping cli.json writable.
    makeBinaryWrapper $out/libexec/opencode/opencode $out/bin/opencode \
      --prefix PATH : ${lib.makeBinPath [ ripgrep ]} \
      --set OPENCODE_DISABLE_AUTOUPDATE true \
      --set-default OPENCODE_CLI_CONFIG_CONTENT '${builtins.toJSON {
        keybinds."input.newline" = [ "ctrl+n" "shift+return" "ctrl+return" "alt+return" "ctrl+j" ];
      }}'

    runHook postInstall
  '';

  meta = {
    description = "AI coding agent for the terminal";
    homepage = "https://opencode.ai";
    license = lib.licenses.mit;
    mainProgram = "opencode";
    platforms = [ "x86_64-linux" ];
  };
})
