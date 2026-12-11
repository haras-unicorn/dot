{ selfLib, ... }:

let
  syncPort = 22000;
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

      interface = "syncthing";
      # NOTE: not the EasyTier default of 11010, which another instance takes
      easytierPort = 11020;
    in
    lib.mkIf (hardware.network && hardware.browser) {
      services.easytier = {
        enable = true;
        instances.syncthing = {
          environmentFiles = [ "${selfLib.easytier.configDir}/syncthing/.env" ];
          settings = {
            hostname = config.networking.hostName;
            ipv4 = "${config.dot.syncthing.ipv4}/24";
            listeners = [
              "tcp://0.0.0.0:${builtins.toString easytierPort}"
              "udp://0.0.0.0:${builtins.toString easytierPort}"
            ];
          };
          extraSettings.flags = {
            dev_name = interface;
            private_mode = true;
          };
        };
      };

      # EasyTier is reachable from outside, Syncthing only through EasyTier
      networking.firewall.allowedTCPPorts = [ easytierPort ];
      networking.firewall.allowedUDPPorts = [ easytierPort ];
      networking.firewall.interfaces.${interface}.allowedTCPPorts = [
        syncPort
      ];

      stolon.keep.directories = [ selfLib.easytier.configDir ];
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
      ipv4 = osConfig.dot.syncthing.ipv4;
    in
    lib.mkIf (hardware.network && hardware.browser) {
      services.syncthing.enable = true;
      services.syncthing.guiAddress = "127.0.0.1:8384";

      # NOTE: devices and folders are added in the GUI, and declaring any
      # setting would otherwise delete them
      services.syncthing.overrideDevices = false;
      services.syncthing.overrideFolders = false;

      services.syncthing.settings.options = {
        listenAddresses = [ "tcp://${ipv4}:${builtins.toString syncPort}" ];
        globalAnnounceEnabled = false;
        localAnnounceEnabled = false;
        relaysEnabled = false;
        natEnabled = false;
        stunKeepaliveStartS = 0;
        urAccepted = -1;
        crashReportingEnabled = false;
      };

      services.syncthing.tray.enable = lib.mkIf hardware.graphics true;
      # NOTE: some tests require network which the nix sandbox
      # doesn't allow
      services.syncthing.tray.package = pkgs.syncthingtray.overrideAttrs { doCheck = false; };
    };
}
