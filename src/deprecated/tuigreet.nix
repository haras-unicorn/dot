{
  self.lib.deprecated.nixosModules.tuigreet =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    let
      theme = "border=magenta;text=cyan;prompt=green;time=red;action=blue;button=yellow;container=black;input=red";
      hardware = config.dot.hardware;
      # NOTE: tuigreet remembers a session by its path, so the path has to stay
      # the same across rebuilds, which a store path does not
      sessions = "tuigreet/wayland-sessions";
    in
    lib.mkIf (hardware.visual && hardware.wayland) {
      environment.etc.${sessions}.source = "${config.dot.desktop.sessions}/share/wayland-sessions";

      # NOTE: no --user-menu because together with --remember and a single user
      # it breaks the login: https://github.com/tuigreet/tuigreet/issues/216
      dot.desktop.login =
        lib.getExe pkgs.tuigreet
        + " --sessions '/etc/${sessions}'"
        + " --theme '${theme}'"
        + " --asterisks"
        + " --remember"
        + " --remember-user-session";

      # This directory is not configurable in tuigreet, so if tuigreet changes it,
      # this breaks.
      stolon.keep.directories = [ "/var/cache/tuigreet" ];
    };
}
