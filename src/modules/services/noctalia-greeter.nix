{ inputs, selfLib, ... }:

{
  self.nixosModules.noctalia-greeter.value =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    let
      hardware = config.dot.hardware;

      cfg = config.services.displayManager.noctalia-greeter;

      colors = config.lib.stylix.colors.withHashtag;
    in
    {
      imports = [ inputs.noctalia-greeter.nixosModules.default ];

      config = lib.mkIf (hardware.visual && hardware.wayland) {
        services.displayManager.noctalia-greeter = {
          enable = true;
          settings = {
            user.default = config.dot.user.user;
            appearance = {
              scheme = "Synced";
              scheme_selector_position = "hidden";
              theme_mode = config.stylix.polarity;
              font_family = config.stylix.fonts.sansSerif.name;
              palette = selfLib.noctalia.palette colors;
              wallpaper = {
                path = "${config.stylix.image}";
                fill_mode = "crop";
              };
            };
            cursor = {
              theme = config.stylix.cursor.name;
              size = config.stylix.cursor.size;
              path = "${config.stylix.cursor.package}/share/icons";
            };
            keyboard.layout = selfLib.keyboard.layout;
          };
        };

        dot.desktop.login =
          lib.getExe' pkgs.coreutils "env"
          + " XDG_DATA_DIRS=${config.dot.desktop.sessions}/share"
          + " ${cfg.package}/bin/noctalia-greeter-session";

        # NOTE: this is where it remembers the last session
        stolon.keep.directories = [ "/var/lib/noctalia-greeter" ];
      };
    };
}
