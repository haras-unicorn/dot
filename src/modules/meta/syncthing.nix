{
  self.nixosModules.syncthing-options.value =
    { lib, ... }:
    {
      options.dot = {
        syncthing = {
          ipv4 = lib.mkOption {
            type = lib.types.str;
            description = "Address of the machine in the Syncthing VPN.";
          };
        };
      };
    };
}
