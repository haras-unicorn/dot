{ selfLib, ... }:

{
  self.homeModules.xdg.value =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    let
      programs = builtins.filter (package: package != null) (
        builtins.map ({ package, ... }: package) (builtins.attrValues config.dot.programs)
      );

      entries = builtins.listToAttrs (
        builtins.map (
          { package, types, ... }:
          let
            name = "dot-${lib.getName package}";
          in
          {
            inherit name;
            value = {
              inherit name;
              exec = "${lib.getExe package} %U";
              terminal = false;
              mimeType = types;
              noDisplay = true;
            };
          }
        ) config.dot.mime.apps
      );

      mime = lib.mergeAttrsList (
        builtins.map (
          { package, types, ... }:
          builtins.listToAttrs (
            builtins.map (type: {
              name = type;
              value = "dot-${lib.getName package}.desktop";
            }) types
          )
        ) config.dot.mime.apps
      );

      apps = builtins.map ({ package, ... }: package) config.dot.mime.apps;
    in
    {
      dot.programs.shell.aliases = {
        cat = lib.getExe config.dot.programs.pager.package;
      };

      dot.mime.apps = lib.mkMerge [
        (lib.mkIf (config.dot.programs.browser.package != null) [
          {
            package = config.dot.programs.browser.package;
            types = selfLib.mime.browser;
          }
        ])
        (lib.mkIf (config.dot.programs.visual.package != null) [
          {
            package = config.dot.programs.visual.package;
            types = selfLib.mime.editor;
          }
        ])
        (lib.mkIf (config.dot.programs.editor.package != null) [
          {
            package = config.dot.programs.editor.package;
            types = selfLib.mime.editor;
          }
        ])
        (lib.mkIf (config.dot.programs.files.package != null) [
          {
            package = config.dot.programs.files.package;
            types = selfLib.mime.files;
          }
        ])
      ];

      home.packages = [
        pkgs.xdg-user-dirs
        pkgs.xdg-utils
        pkgs.shared-mime-info
        pkgs.file
      ]
      ++ programs
      ++ apps;

      home.sessionVariables = lib.mkMerge [
        {
          PAGER = lib.getExe config.dot.programs.pager.package;
        }
        (lib.mkIf (config.dot.programs.browser.package != null) {
          BROWSER = lib.getExe config.dot.programs.browser.package;
        })
        (lib.mkIf (config.dot.programs.visual.package != null) {
          VISUAL = lib.getExe config.dot.programs.visual.package;
        })
        (lib.mkIf (config.dot.programs.editor.package != null) {
          EDITOR = lib.getExe config.dot.programs.editor.package;
        })
      ];

      xdg.enable = true;
      xdg.userDirs.setSessionVariables = true;
      xdg.userDirs.enable = true;
      xdg.userDirs.createDirectories = true;
      xdg.userDirs.desktop = "${config.home.homeDirectory}/desktop";
      xdg.userDirs.download = "${config.home.homeDirectory}/download";
      xdg.userDirs.music = "${config.home.homeDirectory}/music";
      xdg.userDirs.pictures = "${config.home.homeDirectory}/pictures";
      xdg.userDirs.videos = "${config.home.homeDirectory}/videos";
      xdg.userDirs.templates = "${config.home.homeDirectory}/templates";
      xdg.userDirs.documents = "${config.home.homeDirectory}/documents";
      xdg.userDirs.publicShare = "${config.home.homeDirectory}/public";
      xdg.userDirs.projects = "${config.home.homeDirectory}/projects";

      xdg.mime.enable = true;
      xdg.mimeApps.enable = true;
      xdg.desktopEntries = entries;
      xdg.mimeApps.associations.added = mime;
      xdg.mimeApps.defaultApplications = mime;
    };
}
