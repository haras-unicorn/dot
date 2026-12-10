{ selfLib, ... }:

{
  self.nixosModules.niri.value =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      package = pkgs.niri;

      hardware = config.dot.hardware;
    in
    lib.mkIf (hardware.visual && hardware.wayland) {
      dot.nvidia.profiles = [
        {
          name = "limit-free-buffer-pool-niri";
          index = 50;
          value = selfLib.nvidia.limitFreeBufferPool {
            feature = "procname";
            matches = "niri";
          };
        }
      ];

      dot.desktop.startup = lib.mkBefore [
        {
          name = "Niri";
          type = "wayland";
          command = lib.getExe' package "niri-session";
        }
      ];
    };

  self.homeModules.niri.value =
    {
      pkgs,
      lib,
      config,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      colors = config.lib.stylix.colors.withHashtag;

      cfg = config.dot.desktop;

      spawnBinds = builtins.listToAttrs (
        builtins.map (bind: {
          name = selfLib.keyboard.chord bind;
          value.spawn = lib.splitString " " bind.command;
        }) cfg.keybinds
      );

      spawnAtStartup = builtins.map (command: {
        spawn-at-startup = lib.splitString " " command;
      }) cfg.sessionStartup;

      windowRules = builtins.map (
        windowrule:
        let
          rule =
            if windowrule.rule == "float" then
              { open-floating = true; }
            else if windowrule.rule == "hide" then
              {
                open-floating = true;
                default-column-width.fixed = 0;
                default-window-height.fixed = 0;
                max-width = 0;
                max-height = 0;
                default-floating-position._props = {
                  x = 0;
                  y = 0;
                  relative-to = "bottom-left";
                };
              }
            else
              builtins.throw "Unknown window rule";

          selector =
            if windowrule.selector == "class" then "app-id" else builtins.throw "Unknown window selector";
        in
        {
          window-rule = rule // {
            match._props.${selector} = windowrule.arg;
          };
        }
      ) cfg.windowrules;

      fullscreenCheck = pkgs.writeShellApplication {
        name = "niri-fullscreen-check";
        runtimeInputs = [
          pkgs.niri
          pkgs.jq
        ];
        text = ''
          window_info=$(niri msg --json focused-window 2>/dev/null)
          window_width=$(echo "$window_info" | jq -r '.layout.window_size[0]')
          window_height=$(echo "$window_info" | jq -r '.layout.window_size[1]')

          # check if window size matches monitor (with small margin for rounding)
          if [ "$window_width" -ge ${builtins.toString (hardware.width - 5)} ] && \
             [ "$window_height" -ge ${builtins.toString (hardware.height - 5)} ]; then
            exit 0  # is fullscreen
          else
            exit 1  # not fullscreen
          fi
        '';
      };
    in
    lib.mkIf (hardware.visual && hardware.wayland) {
      dot.desktop.fullscreenChecks = {
        niri = fullscreenCheck;
      };

      wayland.windowManager.niri.enable = true;

      wayland.windowManager.niri.settings = {
        screenshot-path = config.dot.desktop.screenshots;
        prefer-no-csd = { };
        hotkey-overlay.skip-at-startup = { };

        environment = lib.mapAttrs (_: builtins.toString) cfg.sessionVariables;

        input = {
          focus-follows-mouse = { };
          keyboard = {
            track-layout = "global";
            xkb.layout = selfLib.keyboard.layout;
          };
          touchpad.tap = { };
        };

        output = {
          _args = [ hardware.display ];
          variable-refresh-rate = { };
        };

        cursor = {
          xcursor-theme = config.stylix.cursor.name;
          xcursor-size = config.stylix.cursor.size;
        };

        overview.zoom = 0.25;

        layout = {
          focus-ring.width = 0;
          border = {
            width = 2;
            active-gradient._props = {
              from = colors.yellow;
              to = colors.magenta;
              angle = 45;
              relative-to = "workspace-view";
            };
            inactive-color = colors.cyan;
          };
          gaps = 4;
          struts = {
            top = 8;
            bottom = 8;
            left = 8;
            right = 8;
          };
        };

        _children = [
          {
            window-rule = {
              geometry-corner-radius = [
                8
                8
                8
                8
              ];
              clip-to-geometry = true;
              background-effect = {
                blur = true;
                xray = true;
              };
            };
          }
        ]
        ++ spawnAtStartup
        ++ windowRules;

        binds = lib.mkMerge [
          {
            "Mod+Escape".close-window = { };
            "Mod+Space".switch-layout = "next";

            "Mod+H".focus-column-left = { };
            "Mod+J".focus-window-or-workspace-down = { };
            "Mod+K".focus-window-or-workspace-up = { };
            "Mod+L".focus-column-right = { };

            "Mod+Shift+H".move-column-left = { };
            "Mod+Shift+J".move-window-down-or-to-workspace-down = { };
            "Mod+Shift+K".move-window-up-or-to-workspace-up = { };
            "Mod+Shift+L".move-column-right = { };

            "Mod+1".focus-workspace = 1;
            "Mod+2".focus-workspace = 2;
            "Mod+3".focus-workspace = 3;
            "Mod+4".focus-workspace = 4;
            "Mod+5".focus-workspace = 5;
            "Mod+6".focus-workspace = 6;
            "Mod+7".focus-workspace = 7;
            "Mod+8".focus-workspace = 8;
            "Mod+9".focus-workspace = 9;
            "Mod+Shift+1".move-column-to-workspace = 1;
            "Mod+Shift+2".move-column-to-workspace = 2;
            "Mod+Shift+3".move-column-to-workspace = 3;
            "Mod+Shift+4".move-column-to-workspace = 4;
            "Mod+Shift+5".move-column-to-workspace = 5;
            "Mod+Shift+6".move-column-to-workspace = 6;
            "Mod+Shift+7".move-column-to-workspace = 7;
            "Mod+Shift+8".move-column-to-workspace = 8;
            "Mod+Shift+9".move-column-to-workspace = 9;

            "Mod+F".toggle-window-floating = { };
            "Mod+Shift+F".fullscreen-window = { };

            "Mod+Ctrl+H".set-window-width = "-10%";
            "Mod+Ctrl+J".set-window-height = "+10%";
            "Mod+Ctrl+K".set-window-height = "-10%";
            "Mod+Ctrl+L".set-window-width = "+10%";
          }
          spawnBinds
        ];
      };

      xdg.portal.config.niri = osConfig.dot.desktop.portal // {
        default = [
          "gnome"
          "gtk"
        ];
        "org.freedesktop.impl.portal.Access" = [ "gtk" ];
        "org.freedesktop.impl.portal.Notification" = [ "gtk" ];
      };
    };
}
