{ selfLib, ... }:

{
  self.homeModules.media.value =
    {
      pkgs,
      lib,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;
    in
    lib.mkIf hardware.browser {
      dot.desktop.windowrules = [
        {
          rule = "corner";
          selector = "title";
          arg = "^(Picture-in-Picture|Picture in picture)$";
        }
        {
          rule = "float";
          selector = "class";
          arg = "org.gnome.Loupe";
        }
        {
          rule = "float";
          selector = "class";
          arg = "org.kde.okular";
        }
        {
          rule = "float";
          selector = "class";
          arg = "vlc";
        }
        {
          rule = "float";
          selector = "class";
          arg = "xarchiver";
        }
      ];

      dot.mime.apps = [
        {
          package = pkgs.transmission_4-gtk;
          types = selfLib.mime.torrent;
        }
        {
          package = pkgs.libreoffice-stable;
          types = selfLib.mime.office;
        }
        {
          package = pkgs.loupe;
          types = selfLib.mime.image;
        }
        {
          package = pkgs.kdePackages.okular;
          types = selfLib.mime.pdf;
        }
        {
          package = pkgs.vlc;
          types = selfLib.mime.audio ++ selfLib.mime.video;
        }
        {
          package = pkgs.xarchiver;
          types = selfLib.mime.archive;
        }
      ];
    };
}
