{ inputs, selfLib, ... }:

# NOTE: the stylix release in use has no noctalia target yet, so the theme is
# built here https://github.com/nix-community/stylix/commit/831414670d6b5b3aebb99e5ee6d3dac73f2a3f02

{
  self.homeModules.noctalia.value =
    {
      pkgs,
      lib,
      config,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      package = config.programs.noctalia.package;

      colors = config.lib.stylix.colors.withHashtag;
      palette = selfLib.noctalia.palette colors;
      fonts = config.stylix.fonts;
      opacity = config.stylix.opacity;
      polarity = if config.stylix.polarity == "dark" then "dark" else "light";
      wallpaper = config.stylix.image;
      theme = "stylix";
      margin = selfLib.compositor.strut;
      spacing = margin * 2;
      thickness = margin * 3;
      surfaces = "^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd)$";
      notifications = "^noctalia-notification$";

      makeCommand =
        name: text:
        pkgs.writeShellApplication {
          name = "noctalia-${name}";
          runtimeInputs = [ package ];
          text = ''exec noctalia ${text} "$@"'';
        };
    in
    {
      imports = [ inputs.noctalia.homeModules.default ];

      config = lib.mkIf (hardware.visual && hardware.wayland) {
        dot.commands = {
          launcher = makeCommand "launcher" "msg panel-toggle launcher";
          emoji = makeCommand "emoji" "msg panel-toggle launcher /emo";
          clipboard-history = makeCommand "clipboard-history" "msg panel-toggle clipboard";
          window-switcher = makeCommand "window-switcher" "msg window-switcher hold";
          window-switcher-reverse = makeCommand "window-switcher-reverse" "msg window-switcher hold reverse";
          dmenu = makeCommand "dmenu" "dmenu";
          screenshot = makeCommand "screenshot" "msg screenshot-fullscreen pick";
          regionshot = makeCommand "regionshot" "msg screenshot-region";
          volume-up = makeCommand "volume-up" "msg volume-up";
          volume-down = makeCommand "volume-down" "msg volume-down";
          volume-mute-unmute = makeCommand "volume-mute-unmute" "msg volume-mute";
          brightness-up = makeCommand "brightness-up" "msg brightness-up";
          brightness-down = makeCommand "brightness-down" "msg brightness-down";
        };

        programs.noctalia = {
          enable = true;
          systemd.enable = true;
          settings = {
            shell = {
              setup_wizard_enabled = false;
              external_ip_enabled = true;
              polkit_agent = false;
              avatar_path = osConfig.dot.user.image;
              panel = {
                transparency_mode = "soft";
                floating_offset = margin;
              };
              window_switcher.mru = true;
              screenshot = {
                filename_pattern = config.dot.desktop.timestamp;
                directory = config.dot.desktop.screenshots;
                copy_to_clipboard = true;
              };
            };

            bar.main = {
              thickness = thickness;
              margin_ends = margin;
              margin_edge = margin;
              margin_opposite_edge = margin;
              padding = spacing;
              position = "top";
              widget_spacing = spacing;
              start = [
                "control-center"
                "settings"
                "gap"
                "launcher"
                "screenshot"
                "gap"
                "media"
                "volume"
                "gap"
                "battery"
                "power_profile"
                "brightness"
                "nightlight"
                "weather"
                "gap"
                "keyboard_layout"
                "lock_keys"
                "gap"
                "workspaces"
              ];
              center = [ "clock" ];
              end = [
                "tray"
                "gap"
                "monitor"
                "gap"
                "network"
                "bluetooth"
                "gap"
                "privacy"
                "caffeine"
                "notifications"
                "gap"
                "session"
              ];
            };

            widget = {
              gap = {
                type = "spacer";
                length = thickness;
              };
              privacy = {
                type = "privacy";
                icon_spacing = spacing;
                mic_filter_regex = "^easyeffects$";
              };
              monitor = {
                type = "sysmon";
                stat = "cpu_usage";
                network_speed_compact = true;
                interface = hardware.interface;
              };
            };

            idle = {
              behavior = {
                lock = {
                  action = "lock";
                  timeout = 180;
                  enabled = true;
                };
                screen-off = {
                  action = "screen_off";
                  timeout = 300;
                  enabled = true;
                };
                suspend = {
                  action = "lock_and_suspend";
                  timeout = 900;
                  enabled = true;
                };
              };
            };

            notification = {
              enable_daemon = true;
              position = "bottom_right";
              offset_x = spacing;
              offset_y = margin;
            };

            audio = {
              enable_notification_sounds = false;
            };

            dock = {
              enabled = true;
              position = "bottom";
              auto_hide = true;
              reserve_space = false;
            };

            lockscreen = {
              blurred_desktop = true;
            };

            nightlight = {
              enabled = true;
            };

            battery = {
              warning_threshold = 20;
            };

            location = {
              address = osConfig.dot.location.address;
            };

            backdrop = {
              enabled = true;
            };
          };

          customPalettes.${theme}.${polarity} = {
            mPrimary = palette.primary;
            mOnPrimary = palette.on_primary;
            mSecondary = palette.secondary;
            mOnSecondary = palette.on_secondary;
            mTertiary = palette.tertiary;
            mOnTertiary = palette.on_tertiary;
            mError = palette.error;
            mOnError = palette.on_error;
            mSurface = palette.surface;
            mOnSurface = palette.on_surface;
            mHover = palette.hover;
            mOnHover = palette.on_hover;
            mSurfaceVariant = palette.surface_variant;
            mOnSurfaceVariant = palette.on_surface_variant;
            mOutline = palette.outline;
            mShadow = palette.shadow;
            terminal = {
              foreground = colors.base05;
              background = colors.base00;
              cursor = colors.base05;
              cursorText = colors.base00;
              selectionFg = colors.base05;
              selectionBg = colors.base02;
              normal = {
                black = colors.base00;
                red = colors.base08;
                green = colors.base0B;
                yellow = colors.base0A;
                blue = colors.base0D;
                magenta = colors.base0E;
                cyan = colors.base0C;
                white = colors.base05;
              };
              bright = {
                black = colors.base03;
                red = colors.base08;
                green = colors.base0B;
                yellow = colors.base0A;
                blue = colors.base0D;
                magenta = colors.base0E;
                cyan = colors.base0C;
                white = colors.base07;
              };
            };
          };
          settings = {
            shell.font_family = fonts.sansSerif.name;
            theme = {
              mode = polarity;
              source = "custom";
              custom_palette = theme;
            };
            bar.main.background_opacity = opacity.desktop;
            dock.background_opacity = opacity.desktop;
            notification.background_opacity = opacity.popups;
            osd.background_opacity = opacity.popups;
            wallpaper = {
              enabled = true;
              default.path = wallpaper;
            };
          };
        };

        systemd.user.services.noctalia = {
          Service.Environment = [
            "NOCTALIA_LOG_LEVEL=warn"
          ];
        };

        # NOTE: noctalia tells systemd it started too early
        # breaking qt apps that want systray
        systemd.user.services.noctalia-tray-ready = {
          Install.WantedBy = [
            "tray.target"
            "graphical-session.target"
          ];
          Unit = {
            Description = "Wait for noctalia tray to become ready";
            PartOf = [
              "graphical-session.target"
              "tray.target"
            ];
            Requires = [ "noctalia.service" ];
            After = [
              "noctalia.service"
              "graphical-session.target"
            ];
            Before = [ "tray.target" ];
          };
          Service = {
            Type = "oneshot";
            RemainAfterExit = true;
            TimeoutStartSec = 30;
            ExecStart = lib.getExe (
              pkgs.writeShellApplication {
                name = "wait-for-noctalia-tray";
                text = ''
                  while ! ${lib.getExe package} msg status \
                    | grep -q '"barVisible": true'; do
                    sleep 0.1
                  done
                  sleep 1
                '';
              }
            );
          };
        };

        programs.noctalia.settings.shell.niri_overview_type_to_launch_enabled = true;
        programs.noctalia.settings.shell.umbriel_overview_type_to_launch_enabled = true;

        dot.desktop.layerrules = [
          {
            rule = "backdrop";
            arg = "^noctalia-backdrop";
          }
          {
            rule = "live-blur";
            arg = surfaces;
          }
          {
            rule = "hide-from-capture";
            arg = notifications;
          }
        ];

        dot.desktop.windowrules = [
          {
            rule = "float";
            selector = "class";
            arg = "dev.noctalia.Noctalia";
          }
        ];
      };
    };
}
