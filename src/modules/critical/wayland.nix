{
  self.homeModules.wayland.value =
    {
      lib,
      config,
      osConfig,
      pkgs,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;
    in
    lib.mkIf (hardware.graphics && hardware.wayland) {
      dot.desktop.sessionVariables = {
        QT_QPA_PLATFORM = "wayland;xcb";
        NIXOS_OZONE_WL = "1";
        WLR_NO_HARDWARE_CURSORS = "1";
        XDG_SESSION_TYPE = "wayland";
        MOZ_ENABLE_WAYLAND = "1";
        # NOTE: xwayland uses x11 anyway and this breaks gnome xdg portal
        # GDK_BACKEND = "wayland,x11";
        CLUTTER_BACKEND = "wayland";
        SDL_VIDEODRIVER = "wayland";
        _JAVA_AWT_WM_NONREPARENTING = "1";
      };

      home.sessionVariables = config.dot.desktop.sessionVariables;
      systemd.user.sessionVariables = config.dot.desktop.sessionVariables;

      home.packages = [
        pkgs.egl-wayland

        pkgs.libsForQt5.qt5ct
        pkgs.qt6.qtwayland
        pkgs.qt5.qtwayland

        pkgs.wev

        pkgs.wl-clipboard
        pkgs.xclip

        pkgs.libnotify

        pkgs.libdecor
      ];
    };
}
