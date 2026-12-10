{
  self.nixosModules.nvidia.value =
    { lib, ... }:
    {
      options.dot = {
        nvidia = {
          profiles = lib.mkOption {
            type = lib.types.listOf (
              lib.types.submodule {
                options.name = lib.mkOption {
                  type = lib.types.str;
                  description = ''
                    Name of the application profile file.
                  '';
                };
                options.index = lib.mkOption {
                  type = lib.types.ints.between 0 99;
                  description = ''
                    Position of the file among the others, lower loads first.
                  '';
                };
                options.value = lib.mkOption {
                  type = lib.types.attrs;
                  description = ''
                    Contents of the file, with `rules` and `profiles`.
                  '';
                };
              }
            );
            default = [ ];
            description = ''
              NVIDIA application profiles.
            '';
          };
        };
      };
    };
}
