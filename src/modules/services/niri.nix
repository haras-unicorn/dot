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

      compositor = selfLib.compositor;
      borderColors = compositor.borderColors colors;

      presets = builtins.map (proportion: {
        inherit proportion;
      }) compositor.extentPresets;

      actions = {
        close-window.close-window = { };
        next-layout.switch-layout = "next";

        focus-left.focus-column-left = { };
        focus-down.focus-window-or-workspace-down = { };
        focus-up.focus-window-or-workspace-up = { };
        focus-right.focus-column-right = { };

        move-left.move-column-left = { };
        move-down.move-window-down-or-to-workspace-down = { };
        move-up.move-window-up-or-to-workspace-up = { };
        move-right.move-column-right = { };

        previous-width.switch-preset-column-width-back = { };
        next-height.switch-preset-window-height = { };
        previous-height.switch-preset-window-height-back = { };
        next-width.switch-preset-column-width = { };

        stack-or-split-left.consume-or-expel-window-left = { };
        stack-or-split-right.consume-or-expel-window-right = { };

        toggle-floating.toggle-window-floating = { };
        toggle-fullscreen.fullscreen-window = { };
      };

      workspaceActions = {
        focus-workspace = index: { focus-workspace = index; };
        move-to-workspace = index: { move-column-to-workspace = index; };
      };

      translate =
        bind:
        if bind.command != null then
          { spawn = lib.splitString " " bind.command; }
        else if bind.workspace != null then
          workspaceActions.${bind.action} bind.workspace
        else
          actions.${bind.action};

      translatedBinds = builtins.listToAttrs (
        builtins.map (bind: {
          name = selfLib.keyboard.chord bind;
          value = translate bind;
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
            else if windowrule.rule == "corner" then
              {
                open-floating = true;
                default-floating-position._props = {
                  x = 0;
                  y = 0;
                  relative-to = "bottom-right";
                };
              }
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
            if windowrule.selector == "class" then
              "app-id"
            else if windowrule.selector == "title" then
              "title"
            else
              builtins.throw "Unknown window selector";
        in
        {
          window-rule = rule // {
            match._props.${selector} = windowrule.arg;
          };
        }
      ) cfg.windowrules;

      layerRuleSettings = {
        backdrop.place-within-backdrop = true;
        live-blur.background-effect.xray = false;
        hide-from-capture.block-out-from = "screencast";
      };

      layerRules = builtins.map (layerrule: {
        layer-rule = layerRuleSettings.${layerrule.rule} // {
          match._props.namespace = layerrule.arg;
        };
      }) cfg.layerrules;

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
        # NOTE: lets clicking a notification focus the window it came from
        debug.honor-xdg-activation-with-invalid-serial = { };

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

        overview.zoom = compositor.overviewZoom;
        gestures.hot-corners.off = { };

        layout = {
          focus-ring.width = 0;
          border = {
            width = compositor.borderWidth;
            active-gradient._props = {
              from = borderColors.gradientStart;
              to = borderColors.focused;
              angle = 45;
              relative-to = "workspace-view";
            };
            inactive-color = borderColors.unfocused;
          };
          gaps = compositor.gap;
          struts = {
            top = compositor.strut;
            bottom = compositor.strut;
            left = compositor.strut;
            right = compositor.strut;
          };
          preset-column-widths._children = presets;
          preset-window-heights._children = presets;
        };

        recent-windows.off = { };

        _children = [
          {
            window-rule = {
              geometry-corner-radius = builtins.genList (_: compositor.cornerRadius) 4;
              clip-to-geometry = true;
              background-effect = {
                blur = true;
                xray = true;
              };
            };
          }
        ]
        ++ spawnAtStartup
        ++ layerRules
        ++ windowRules
        # NOTE: after the other window rules, so the border of a shared window
        # always wins
        ++ [
          {
            window-rule = {
              match._props.is-window-cast-target = true;
              border = {
                active-color = borderColors.cast;
                inactive-color = borderColors.cast;
              };
            };
          }
        ]
        # NOTE: until mcp-desktop gets built
        ++ [
          {
            window-rule = {
              match._props = {
                app-id = "^io.github.haras_unicorn.mcp_desktop$";
                title = "^Window [0-9]+ of the agent$";
              };
              open-focused = false;
            };
          }
        ];

        binds = translatedBinds;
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
