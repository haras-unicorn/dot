{ selfLib, ... }:

{
  self.homeModules.keybinds.value =
    {
      lib,
      config,
      ...
    }:
    let
      programs = config.dot.programs;

      commands = config.dot.commands;

      actionBinds = [
        {
          mods = [ "super" ];
          key = "escape";
          action = "close-window";
        }
        {
          mods = [ "super" ];
          key = "space";
          action = "next-layout";
        }
        {
          mods = [ "super" ];
          key = "h";
          action = "focus-left";
        }
        {
          mods = [ "super" ];
          key = "j";
          action = "focus-down";
        }
        {
          mods = [ "super" ];
          key = "k";
          action = "focus-up";
        }
        {
          mods = [ "super" ];
          key = "l";
          action = "focus-right";
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "h";
          action = "move-left";
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "j";
          action = "move-down";
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "k";
          action = "move-up";
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "l";
          action = "move-right";
        }
        {
          mods = [
            "super"
            "ctrl"
          ];
          key = "h";
          action = "previous-width";
        }
        {
          mods = [
            "super"
            "ctrl"
          ];
          key = "j";
          action = "next-height";
        }
        {
          mods = [
            "super"
            "ctrl"
          ];
          key = "k";
          action = "previous-height";
        }
        {
          mods = [
            "super"
            "ctrl"
          ];
          key = "l";
          action = "next-width";
        }
        {
          mods = [ "super" ];
          key = "comma";
          action = "stack-or-split-left";
        }
        {
          mods = [ "super" ];
          key = "period";
          action = "stack-or-split-right";
        }
        {
          mods = [ "super" ];
          key = "f";
          action = "toggle-floating";
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "f";
          action = "toggle-fullscreen";
        }
      ];

      workspaceBinds = builtins.concatMap (
        workspace:
        let
          key = builtins.toString workspace;
        in
        [
          {
            mods = [ "super" ];
            inherit key workspace;
            action = "focus-workspace";
          }
          {
            mods = [
              "super"
              "shift"
            ];
            inherit key workspace;
            action = "move-to-workspace";
          }
        ]
      ) (builtins.genList (offset: offset + 1) 9);

      commandBinds = [
        {
          mods = [ "super" ];
          key = "w";
          package = programs.browser.package;
        }
        {
          mods = [ "super" ];
          key = "t";
          package = programs.terminal.package;
        }
        {
          mods = [ "super" ];
          key = "p";
          package = commands.screenshot;
        }
        {
          mods = [
            "super"
            "ctrl"
          ];
          key = "p";
          package = commands.regionshot;
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "p";
          package = commands.screenrecord;
        }
        {
          mods = [
            "super"
            "shift"
            "ctrl"
          ];
          key = "p";
          package = commands.regionrecord;
        }
        {
          mods = [ "super" ];
          key = "return";
          package = commands.launcher;
        }
        {
          mods = [ "super" ];
          key = "e";
          package = commands.emoji;
        }
        {
          mods = [ "super" ];
          key = "c";
          package = commands.clipboard-history;
        }
        {
          mods = [ "super" ];
          key = "tab";
          package = commands.window-switcher;
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "tab";
          package = commands.window-switcher-reverse;
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "v";
          package = commands.volume-up;
        }
        {
          mods = [
            "super"
            "alt"
          ];
          key = "v";
          package = commands.volume-down;
        }
        {
          mods = [
            "super"
            "ctrl"
          ];
          key = "v";
          package = commands.volume-mute-unmute;
        }
        {
          mods = [ "super" ];
          key = "v";
          package = commands.play-pause;
        }
        {
          mods = [
            "super"
            "shift"
          ];
          key = "b";
          package = commands.brightness-up;
        }
        {
          mods = [
            "super"
            "alt"
          ];
          key = "b";
          package = commands.brightness-down;
        }
      ];

      binds = config.dot.desktop.keybinds;
    in
    {
      dot.desktop.keybinds =
        actionBinds
        ++ workspaceBinds
        ++ builtins.map (bind: {
          inherit (bind) mods key;
          command = lib.getExe bind.package;
        }) (builtins.filter (bind: bind.package != null) commandBinds);

      assertions = [
        {
          assertion = lib.allUnique (builtins.map selfLib.keyboard.chord binds);
          message = "dot.desktop.keybinds binds the same chord twice";
        }
        {
          assertion = builtins.all (bind: (bind.command == null) != (bind.action == null)) binds;
          message = "a keybind needs either a command or an action";
        }
      ];
    };
}
