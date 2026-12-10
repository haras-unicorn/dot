{
  self.nixosModules.desktop-commands.value = { config, ... }: {
    environment.systemPackages = builtins.filter (package: package != null) (
      builtins.attrValues config.dot.commands
    );
  };

  self.homeModules.desktop-commands.value =
    {
      lib,
      pkgs,
      config,
      osConfig,
      ...
    }:
    let
      copy = pkgs.writeShellApplication {
        name = "copy";
        text = ''
          mkdir -p '${config.xdg.dataHome}'
          cat > '${config.xdg.dataHome}/clipboard'
        '';
      };

      paste-text = pkgs.writeShellApplication {
        name = "paste-text";
        text = ''
          if [ -f '${config.xdg.dataHome}/clipboard' ]; then
            cat '${config.xdg.dataHome}/clipboard'
          fi
        '';
      };

      type-text = pkgs.writeShellApplication {
        name = "type-text";
        text = ''
          cat /dev/stdin
        '';
      };

      screenshot = pkgs.writeShellApplication {
        name = "screenshot";
        runtimeInputs = [
          pkgs.fbcat
          config.dot.commands.copy
        ];
        text = ''
          tmp="$(mktemp -d)"
          mkdir -p "$tmp"
          trap 'rm -rf "$tmp"' EXIT

          name="$(date +${config.dot.desktop.timestamp})"
          type="png"
          fbgrab "$tmp/$name.$type"
          copy -t image/$type < "$tmp/$name.$type"

          dir='${config.dot.desktop.screenshots}'
          mkdir -p "$dir"
          mv -f "$tmp/$name.$type" "$dir/$name.$type"
        '';
      };

      tree = pkgs.writeShellApplication {
        name = "tree";
        runtimeInputs = [
          pkgs.tree
        ];
        text = ''
          tree
        '';
      };

      list = pkgs.writeShellApplication {
        name = "list";
        text = ''
          ls -la
        '';
      };
    in
    {
      dot.commands = {
        copy = lib.mkDefault copy;
        paste-text = lib.mkDefault paste-text;
        type-text = lib.mkDefault type-text;
        screenshot = lib.mkDefault screenshot;
        regionshot = lib.mkDefault screenshot;
        tree = lib.mkDefault tree;
        list = lib.mkDefault list;
      };

      home.packages = builtins.filter (package: package != null) (
        builtins.attrValues config.dot.commands ++ builtins.attrValues osConfig.dot.commands
      );
    };
}
