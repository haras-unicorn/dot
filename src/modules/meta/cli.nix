let
  partSubmodule = { lib, ... }: {
    options = {
      runtimeInputs = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = "Packages the commands of the part run";
      };

      textFile = lib.mkOption {
        type = lib.types.path;
        description = "Nushell file of the part";
      };

      textVariables = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
        description = "Mustache variables the file is rendered with, as JSON";
      };

      outputDir = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        description = ''
          Folder of the output templates of the part, one `<tag>.mustache` for
          every tag it gives `dot-cli output`. Only the `.mustache` files right
          in it count.
        '';
      };
    };
  };
in
{
  self.homeModules.cli.value = { lib, ... }: {
    options.dot.cli.parts = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule partSubmodule);
      default = { };
      description = "Parts of the dot CLI, joined in the order of their names";
    };
  };
}
