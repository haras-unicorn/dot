{ selfLib, ... }:

{
  self.homeModules.harness.value =
    {
      lib,
      osConfig,
      config,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;
    in
    lib.mkIf hardware.editor {
      dot.cli.parts.harness = lib.mkMerge [
        selfLib.cli.parts.harness
        {
          textVariables = {
            DOT_CLI_HARNESSES = builtins.toJSON config.dot.ai.harnesses;
            DOT_CLI_PROJECT_CONFIG = builtins.toJSON "${config.xdg.configHome}/${selfLib.ai.projectConfigFile}";
          };
        }
      ];
    };

  self.lib.cli = {
    parts.harness = {
      textFile = ./cli.nu;
      outputDir = ./.;
    };

    previews.harness = ./preview.toml;
  };
}
