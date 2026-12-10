{ inputs, ... }:

{
  self.nixosModules.luciole.value =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    lib.mkIf config.dot.hardware.browser {
      dot.desktop.portal."org.freedesktop.impl.portal.FileChooser" = lib.mkBefore [
        "luciole"
      ];

      xdg.portal.extraPortals = [
        inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };

  self.homeModules.luciole.value =
    {
      lib,
      config,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      package = config.programs.luciole.package;
    in
    {
      imports = [ inputs.luciole.homeModules.default ];

      config = lib.mkIf hardware.browser {
        programs.luciole.enable = true;

        dot.programs.files.package = package;

        dot.desktop.windowrules = [
          {
            rule = "float";
            selector = "class";
            arg = "dev.noctalia.luciole";
          }
        ];

        xdg.portal.extraPortals = [ package ];
      };
    };
}
