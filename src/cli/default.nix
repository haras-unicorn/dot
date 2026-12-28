{
  self,
  selfLib,
  lib,
  ...
}:

{
  self.lib.cli = {
    /**
      The Nushell modules of the CLI, which scripts outside of it may use too.
    */
    libraries = [ ./library ];

    /**
      The `dot` CLI from its parts, in their order, with the output templates
      of all of them and the defaults of its environment.
    */
    makePackage =
      pkgs: parts: defaultEnvironment:
      let
        templatesIn =
          directory:
          builtins.path {
            name = "dot-cli-templates";
            path = directory;
            filter = path: type: type == "regular" && lib.hasSuffix ".mustache" path;
          };

        templates = pkgs.symlinkJoin {
          name = "dot-cli-templates";
          paths = builtins.map templatesIn (
            builtins.filter (directory: directory != null) (builtins.map (part: part.outputDir or null) parts)
          );
        };

        textOf =
          part:
          if (part.textVariables or { }) == { } then
            builtins.readFile part.textFile
          else
            pkgs.harasPackages.renderMustacheText {
              name = "dot-cli-part";
              text = builtins.readFile part.textFile;
              vars = part.textVariables;
            };
      in
      pkgs.harasPackages.writeNushellApplication {
        name = "dot";
        inherit (selfLib.cli) libraries;
        runtimeInputs = [
          pkgs.nushell
          pkgs.mustache-go
          pkgs.glow
          pkgs.gum
        ]
        ++ builtins.concatMap (part: part.runtimeInputs or [ ]) parts;
        defaultEnvironment = {
          DOT_CLI_TEMPLATES = "${templates}";
        }
        // defaultEnvironment;
        text = lib.concatMapStringsSep "\n\n" textOf parts;
      };

    /**
      The parts of the CLI by name, which every owner of commands registers
      next to its `cli.nu`, with what needs no `pkgs` and no `config`. Its
      module merges this into `dot.cli.parts.<name>` with its `runtimeInputs`
      and `textVariables`, and `dev preview` puts the CLI together from all of
      them, with the fakes of each in `previews.<name>`.

      The part that the CLI always has: its help, its version and the commands
      that run another command in a mode, like `dot json`.
    */
    parts.dot = {
      textFile = ./cli.nu;
      outputDir = ./.;
      textVariables = {
        DOT_CLI_VERSION = builtins.toJSON (self.shortRev or self.dirtyShortRev or "unknown");
      };
    };
  };

  self.homeModules.dot-cli.value =
    {
      pkgs,
      config,
      ...
    }:
    {
      dot.cli.parts.dot = selfLib.cli.parts.dot;

      home.packages = [
        (selfLib.cli.makePackage pkgs (builtins.attrValues config.dot.cli.parts) {
          DOT_CLI_STATE_HOME = config.dot.folders.state;
        })
      ];
    };
}
