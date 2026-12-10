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
      pkgs,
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

      actions = {
        close-window = {
          action = "window-close";
          repeat = false;
        };
        next-layout = "keyboard-layout-next";

        focus-left = "window-focus-left";
        focus-down = "window-focus-or-workspace-down";
        focus-up = "window-focus-or-workspace-up";
        focus-right = "window-focus-right";

        move-left = "column-move-left";
        move-down = "window-move-or-workspace-down";
        move-up = "window-move-or-workspace-up";
        move-right = "column-move-right";

        previous-width = "window-cycle-primary-extent-back";
        next-height = "window-cycle-secondary-extent";
        previous-height = "window-cycle-secondary-extent-back";
        next-width = "window-cycle-primary-extent";

        stack-or-split-left = "window-consume-or-expel-left";
        stack-or-split-right = "window-consume-or-expel-right";

        toggle-floating = "window-toggle-floating";
        toggle-fullscreen = "window-toggle-fullscreen";
      };

      workspaceActions = {
        focus-workspace = index: "workspace-switch --index ${index}";
        move-to-workspace = index: "column-move-to-workspace --index ${index}";
      };

      translate =
        bind:
        if bind.command != null then
          "spawn ${bind.command}"
        else if bind.workspace != null then
          workspaceActions.${bind.action} (builtins.toString bind.workspace)
        else
          actions.${bind.action};

      translatedBinds = builtins.listToAttrs (
        builtins.map (bind: {
          name = selfLib.keyboard.chord bind;
          value = translate bind;
        }) cfg.keybinds
      );

      windowRules = builtins.map (
        windowrule:
        let
          rule =
            if windowrule.rule == "float" then
              { default_floating = true; }
            else if windowrule.rule == "corner" then
              {
                default_floating = true;
                # NOTE: measured from outside the struts
                default_position = {
                  x = compositor.strut;
                  y = compositor.strut;
                  anchor = "bottom_right";
                };
              }
            else
              builtins.throw "Unknown window rule";

          selector =
            if windowrule.selector == "class" then
              "app_id"
            else if windowrule.selector == "title" then
              "title"
            else
              builtins.throw "Unknown window selector";
        in
        rule // { match.${selector} = windowrule.arg; }
      ) cfg.windowrules;

      layerRuleSettings = {
        # NOTE: there is nothing to set for this one
        backdrop = [ ];
        live-blur = [
          {
            blur = true;
            blur_ignore_alpha = 0.6;
            blur_optimized = false;
          }
        ];
        hide-from-capture = [ { block_capture = true; } ];
      };

      layerRules = builtins.concatMap (
        layerrule:
        builtins.map (
          settings: settings // { match.namespace = layerrule.arg; }
        ) layerRuleSettings.${layerrule.rule}
      ) cfg.layerrules;

      # NOTE: umbriel's own module no longer checks the config, so a broken one
      # would only show up after logging in
      configCheck = pkgs.runCommandLocal "umbriel-config-validate" { } ''
        ${lib.getExe' osConfig.programs.umbriel.package "umbriel"} config validate \
          -c ${config.xdg.configFile."umbriel/config.toml".source}
        touch "$out"
      '';
    in
    {
      imports = [ inputs.umbriel.homeModules.default ];

      config = lib.mkIf (hardware.visual && hardware.wayland) {
        programs.umbriel.enable = true;

        home.checks = [ configCheck ];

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
            border_width = compositor.borderWidth;
            corner_radius = compositor.cornerRadius;
          };

          colors.border = {
            focused = borderColors.focused;
            unfocused = borderColors.unfocused;
          };

          overview.zoom = compositor.overviewZoom;

          layout = {
            gap = compositor.gap;
            extent_presets = compositor.extentPresets;
            struts = {
              top = compositor.strut;
              bottom = compositor.strut;
              left = compositor.strut;
              right = compositor.strut;
            };
          };

          layer_rule = layerRules;

          window_rule = [
            {
              blur = true;
              blur_optimized = true;
            }
          ]
          ++ windowRules
          # NOTE: after the other window rules, so the border of a shared window
          # always wins
          ++ [
            {
              match.is_cast_target = true;
              border_color_focused = borderColors.cast;
              border_color_unfocused = borderColors.cast;
            }
          ];

          keybinds = translatedBinds;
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
