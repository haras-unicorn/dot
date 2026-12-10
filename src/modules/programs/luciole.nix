{ inputs, selfLib, ... }:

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
      pkgs,
      config,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      package = config.programs.luciole.package;

      colors = config.lib.stylix.colors.withHashtag;

      # NOTE: https://github.com/noctalia-dev/luciole/blob/cachix/docs/user/theming.md
      colorsFile = (pkgs.formats.toml { }).generate "luciole-colors.toml" {
        # NOTE: luciole does not list the two removed names, which are only
        # for noctalia-greeter
        colors =
          builtins.removeAttrs (selfLib.noctalia.palette colors // selfLib.noctalia.lucioleExtras colors)
            [
              "outline"
              "surface_variant"
            ];
      };
    in
    {
      imports = [ inputs.luciole.homeModules.default ];

      config = lib.mkIf hardware.browser {
        programs.luciole.enable = true;
        programs.luciole.settings.browser.background_opacity = config.stylix.opacity.applications;

        xdg.configFile."luciole/colors.toml".source = colorsFile;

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
