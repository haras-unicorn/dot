{ inputs, selfLib, ... }:

{
  self.nixosModules.umbriel.value =
    {
      lib,
      config,
      ...
    }:
    let
      hardware = config.dot.hardware;
    in
    {
      imports = [ inputs.umbriel.nixosModules.default ];

      config = lib.mkIf (hardware.visual && hardware.wayland) {
        programs.umbriel.enable = true;

        dot.nvidia.profiles = [
          {
            name = "limit-free-buffer-pool-umbriel";
            index = 51;
            value = selfLib.nvidia.limitFreeBufferPool {
              feature = "cmdline";
              matches = "umbriel";
            };
          }
        ];

        dot.desktop.startup = lib.mkBefore [
          {
            name = "Umbriel";
            type = "wayland";
            command = lib.getExe' config.programs.umbriel.package "start-umbriel";
          }
        ];
      };
    };

  self.homeModules.umbriel.value =
    {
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
          value = "spawn ${bind.command}";
        }) cfg.keybinds
      );

      windowRules = builtins.map (
        windowrule:
        if windowrule.rule != "float" then
          builtins.throw "Unknown window rule"
        else if windowrule.selector != "class" then
          builtins.throw "Unknown window selector"
        else
          {
            match.app_id = windowrule.arg;
            default_floating = true;
          }
      ) cfg.windowrules;
    in
    {
      imports = [ inputs.umbriel.homeModules.default ];

      config = lib.mkIf (hardware.visual && hardware.wayland) {
        programs.umbriel.enable = true;

        programs.umbriel.settings = {
          general = {
            show_cheatsheet = false;
            autostart = cfg.sessionStartup;
          };

          # NOTE: umbriel sets XDG_SESSION_TYPE itself and refuses it here
          environment = lib.mapAttrs (_: builtins.toString) (
            builtins.removeAttrs cfg.sessionVariables [ "XDG_SESSION_TYPE" ]
          );

          input = {
            keyboard = {
              layout = selfLib.keyboard.layout;
              track_layout = "global";
            };
            touchpad.tap = true;
            focus.follows_mouse = "sloppy";
            cursor = {
              theme = config.stylix.cursor.name;
              size = config.stylix.cursor.size;
            };
          };

          output.${hardware.display}.vrr = "always";

          appearance = {
            prefer_no_csd = true;
            border_width = 2;
            corner_radius = 8;
          };

          colors.border = {
            focused = colors.magenta;
            unfocused = colors.cyan;
          };

          overview.zoom = 0.25;

          hot_corners.top_left = {
            enabled = true;
            delay_ms = 0;
            action = "overview-toggle";
          };

          layout = {
            gap = 4;
            struts = {
              top = 8;
              bottom = 8;
              left = 8;
              right = 8;
            };
          };

          window_rule = [
            {
              blur = true;
              blur_optimized = true;
            }
          ]
          ++ windowRules;

          keybinds = lib.mkMerge [
            {
              "Mod+Escape" = {
                action = "window-close";
                repeat = false;
              };
              "Mod+Space" = "keyboard-layout-next";

              "Mod+H" = "window-focus-left";
              "Mod+J" = "window-focus-or-workspace-down";
              "Mod+K" = "window-focus-or-workspace-up";
              "Mod+L" = "window-focus-right";

              "Mod+Shift+H" = "column-move-left";
              "Mod+Shift+J" = "window-move-or-workspace-down";
              "Mod+Shift+K" = "window-move-or-workspace-up";
              "Mod+Shift+L" = "column-move-right";

              "Mod+1" = "workspace-switch --index 1";
              "Mod+2" = "workspace-switch --index 2";
              "Mod+3" = "workspace-switch --index 3";
              "Mod+4" = "workspace-switch --index 4";
              "Mod+5" = "workspace-switch --index 5";
              "Mod+6" = "workspace-switch --index 6";
              "Mod+7" = "workspace-switch --index 7";
              "Mod+8" = "workspace-switch --index 8";
              "Mod+9" = "workspace-switch --index 9";
              "Mod+Shift+1" = "column-move-to-workspace --index 1";
              "Mod+Shift+2" = "column-move-to-workspace --index 2";
              "Mod+Shift+3" = "column-move-to-workspace --index 3";
              "Mod+Shift+4" = "column-move-to-workspace --index 4";
              "Mod+Shift+5" = "column-move-to-workspace --index 5";
              "Mod+Shift+6" = "column-move-to-workspace --index 6";
              "Mod+Shift+7" = "column-move-to-workspace --index 7";
              "Mod+Shift+8" = "column-move-to-workspace --index 8";
              "Mod+Shift+9" = "column-move-to-workspace --index 9";

              "Mod+F" = "window-toggle-floating";
              "Mod+Shift+F" = "window-toggle-fullscreen";

              "Mod+Ctrl+H" = "window-modify-primary-extent -0.1";
              "Mod+Ctrl+J" = "window-modify-secondary-extent +0.1";
              "Mod+Ctrl+K" = "window-modify-secondary-extent -0.1";
              "Mod+Ctrl+L" = "window-modify-primary-extent +0.1";
            }
            spawnBinds
          ];
        };

        xdg.portal.extraPortals = [ osConfig.programs.umbriel.portalPackage ];
        xdg.portal.config.umbriel = osConfig.dot.desktop.portal // {
          default = [
            "umbriel"
            "gtk"
          ];
        };
      };
    };
}
