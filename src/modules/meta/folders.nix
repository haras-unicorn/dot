{
  self.homeModules.folders.value =
    { lib, config, ... }:
    {
      options.dot.folders = {
        config = lib.mkOption {
          type = lib.types.str;
          default = "${config.xdg.configHome}/dot";
          description = "Folder of the config files of dot";
        };

        cache = lib.mkOption {
          type = lib.types.str;
          default = "${config.xdg.cacheHome}/dot";
          description = "Folder of what dot can make again";
        };

        state = lib.mkOption {
          type = lib.types.str;
          default = "${config.xdg.stateHome}/dot";
          description = "Folder of what dot keeps between runs, like logs";
        };
      };
    };
}
