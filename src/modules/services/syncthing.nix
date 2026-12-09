let
  port = 8384;
  address = "127.0.0.1:${builtins.toString port}";
in
{
  self.nixosModules.syncthing.value =
    {
      lib,
      config,
      ...
    }:
    let
      hardware = config.dot.hardware;
    in
    lib.mkIf (hardware.network && hardware.browser) {
      networking.firewall.allowedTCPPorts = [
        port
      ];
    };

  self.homeModules.syncthing.value =
    {
      lib,
      pkgs,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;
    in
    lib.mkIf (hardware.network && hardware.browser) {
      services.syncthing.enable = true;
      services.syncthing.guiAddress = address;
      services.syncthing.tray.enable = lib.mkIf hardware.graphics true;
      # NOTE: some tests require network which the nix sandbox
      # doesn't allow
      services.syncthing.tray.package = pkgs.syncthingtray.overrideAttrs { doCheck = false; };
    };
}
