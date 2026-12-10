{
  self.nixosModules.desktop.value =
    { lib, ... }:
    {
      options.dot = {
        desktop = {
          login = lib.mkOption {
            type = lib.types.str;
            description = ''
              Login command.
            '';
          };

          startup = lib.mkOption {
            type = lib.types.listOf (
              lib.types.submodule {
                options.name = lib.mkOption {
                  type = lib.types.str;
                  description = ''
                    Desktop environement label (Wayland) or identifier (XServer).
                  '';
                };
                options.type = lib.mkOption {
                  type = lib.types.enum [
                    "wayland"
                    "xserver"
                  ];
                  default = "wayland";
                  description = ''
                    Session type.
                  '';
                };
                options.command = lib.mkOption {
                  type = lib.types.str;
                  description = ''
                    Command to launch the desktop environment;
                  '';
                };
              }
            );
          };

          sessions = lib.mkOption {
            type = lib.types.package;
            description = ''
              Session startup files directory.
            '';
          };

          portal = lib.mkOption {
            type = lib.types.attrsOf (lib.types.listOf lib.types.str);
            description = ''
              Portal backends by interface, in order of preference.
            '';
          };
        };
      };
    };

  self.homeModules.desktop.value =
    {
      lib,
      config,
      ...
    }:
    {
      options.dot = {
        desktop = {
          sessionVariables = lib.mkOption {
            type = lib.types.lazyAttrsOf (
              lib.types.oneOf [
                lib.types.str
                lib.types.path
                lib.types.int
                lib.types.float
              ]
            );
            default = { };
            description = ''
              Environment variables to set on session start with Hyprland.
            '';
          };

          sessionStartup = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = ''
              Commands to execute on session start with Hyprland.
            '';
          };

          fullscreenChecks = lib.mkOption {
            type = lib.types.attrsOf lib.types.package;
            default = { };
            description = ''
              Packages that exit 0 if active window is fullscreen
              and 1 if active window is not fullscreen.
            '';
          };

          keybinds = lib.mkOption {
            type = lib.types.listOf (
              lib.types.submodule {
                options.mods = lib.mkOption {
                  type = lib.types.listOf lib.types.str;
                  description = ''
                    Modifiers to hold: super, ctrl, shift or alt.
                  '';
                };
                options.key = lib.mkOption {
                  type = lib.types.str;
                  description = ''
                    Key to press.
                  '';
                };
                options.command = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = ''
                    Command to run. Give either this or an action.
                  '';
                };
                options.action = lib.mkOption {
                  type = lib.types.nullOr (
                    lib.types.enum [
                      "close-window"
                      "next-layout"
                      "focus-left"
                      "focus-down"
                      "focus-up"
                      "focus-right"
                      "move-left"
                      "move-down"
                      "move-up"
                      "move-right"
                      "previous-width"
                      "next-width"
                      "previous-height"
                      "next-height"
                      "stack-or-split-left"
                      "stack-or-split-right"
                      "toggle-floating"
                      "toggle-fullscreen"
                      "focus-workspace"
                      "move-to-workspace"
                    ]
                  );
                  default = null;
                  description = ''
                    What the desktop environment does itself. Give either this
                    or a command.
                  '';
                };
                options.workspace = lib.mkOption {
                  type = lib.types.nullOr lib.types.ints.positive;
                  default = null;
                  description = ''
                    Workspace number, for the workspace actions.
                  '';
                };
              }
            );
            default = [ ];
            description = ''
              Keybinds to set with the selected desktop environment.
            '';
          };

          windowrules = lib.mkOption {
            type = lib.types.listOf (
              lib.types.submodule {
                options.rule = lib.mkOption {
                  type = lib.types.str;
                  description = "Window rule to apply";
                };
                options.selector = lib.mkOption {
                  type = lib.types.str;
                  description = "Selector with which to match";
                };
                options.arg = lib.mkOption {
                  type = lib.types.str;
                  description = ''
                    Regular expression the selector has to match. It can match
                    anywhere in the value unless anchored.
                  '';
                };
              }
            );
            default = [ ];
          };

          layerrules = lib.mkOption {
            type = lib.types.listOf (
              lib.types.submodule {
                options.rule = lib.mkOption {
                  type = lib.types.enum [
                    "backdrop"
                    "live-blur"
                    "hide-from-capture"
                  ];
                  description = ''
                    What to do with a layer surface, like a bar or a
                    notification. "backdrop" shows it behind the workspaces in
                    the overview, "live-blur" blurs the windows behind it and
                    not just the wallpaper, and "hide-from-capture" keeps it out
                    of screen sharing.
                  '';
                };
                options.arg = lib.mkOption {
                  type = lib.types.str;
                  description = ''
                    Regular expression the namespace of the surface has to
                    match.
                  '';
                };
              }
            );
            default = [ ];
          };

          volume = lib.mkOption {
            type = lib.types.str;
            description = ''
              Volume command.
            '';
          };

          monitor = lib.mkOption {
            type = lib.types.str;
            description = ''
              Monitor command.
            '';
          };

          network = lib.mkOption {
            type = lib.types.str;
            description = ''
              Network command.
            '';
          };

          logout = lib.mkOption {
            type = lib.types.str;
            description = ''
              Logout command.
            '';
          };

          screenshots = lib.mkOption {
            type = lib.types.path;
            default = "${config.xdg.userDirs.pictures}/screenshots";
            description = ''
              Screenshot location.
            '';
          };

          capture = lib.mkOption {
            type = lib.types.path;
            default = "${config.xdg.userDirs.videos}/capture";
            description = ''
              Video capture location.
            '';
          };

          recording = lib.mkOption {
            type = lib.types.path;
            default = "${config.xdg.userDirs.music}/recording";
            description = ''
              Audio recording location.
            '';
          };

          timestamp = lib.mkOption {
            type = lib.types.str;
            default = "%Y-%m-%d_%H-%M-%S";
            description = ''
              Screenshot/capture/recording timestamp format.
            '';
          };
        };
      };
    };
}
