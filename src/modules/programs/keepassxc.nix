{
  self.homeModules.keepassxc.value =
    {
      osConfig,
      config,
      lib,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;
    in
    lib.mkIf hardware.browser {
      dot.desktop.windowrules = [
        {
          rule = "float";
          selector = "class";
          arg = "org.keepassxc.KeePassXC";
        }
      ];

      programs.keepassxc.enable = true;
      programs.keepassxc.settings = {
        General = {
          ConfigVersion = 2;
          NumberOfRememberedLastDatabases = 1;
          LastActiveDatabase = "${config.home.homeDirectory}/.keepassxc.kdbx";
          LastOpenedDatabases = "${config.home.homeDirectory}/.keepassxc.kdbx";
          LastDatabases = "${config.home.homeDirectory}/.keepassxc.kdbx";
        };
        GUI = {
          ApplicationTheme = "classic";
          ColorPasswords = true;
          MinimizeOnClose = true;
          MinimizeToTray = true;
          MinimizeOnStartup = true;
          MonospaceNotes = true;
          ShowTrayIcon = true;
          TrayIconAppearance = "monochrome-light";
        };
        PasswordGenerator = {
          AdvancedMode = true;
          Length = 32;
          Logograms = true;
        };
        Security = {
          Security_HideNotes = true;
        };
        Browser = {
          Enabled = true;
          CustomBrowserType = 2;
          # NOTE: home-manager already installs these files read-only
          UpdateBinaryPath = false;
        };
      };

      systemd.user.services.keepassxc = {
        Install.WantedBy = [ "graphical-session.target" ];
        Unit.PartOf = [ "graphical-session.target" ];
        Unit.Requires = [ "tray.target" ];
        Unit.After = [
          "tray.target"
          "graphical-session.target"
        ];
        Service.ExecStart = lib.getExe config.programs.keepassxc.package;
      };
    };
}
