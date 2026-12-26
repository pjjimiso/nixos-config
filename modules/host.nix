{ lib, ... }:

{
  options.host = {
    corporate = lib.mkOption {
      type = lib.types.bool;
      description = "Enable corporate settings for both NixOS and Home Manager.";
    };

    gui = lib.mkOption {
      type = lib.types.bool;
      description = "Install desktop applications through Home Manager.";
    };
  };
}
