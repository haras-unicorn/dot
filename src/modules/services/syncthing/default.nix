{ inputs, selfLib, ... }:

let
  interface = "syncthing";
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
      config,
      lib,
      pkgs,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      # NOTE: the haraspkgs helpers are not in pkgs.harasPackages of a
      # downstream flake yet, so this extends pkgs with them like stolon does
      harasPackages = (pkgs.extend inputs.haraspkgs.overlays.default).harasPackages;

      listen = harasPackages.writeNushellApplication {
        name = "syncthing-listen";
        runtimeInputs = [
          pkgs.iproute2
          config.services.syncthing.package
        ];
        text = harasPackages.renderMustacheText {
          name = "syncthing-listen.nu";
          text = builtins.readFile ./listen.nu;
          vars = {
            inherit interface;
            port = builtins.toString syncPort;
          };
        };
      };
    in
    lib.mkIf (hardware.network && hardware.browser) {
      services.syncthing.enable = true;
      services.syncthing.guiAddress = "127.0.0.1:8384";

      # NOTE: devices and folders are added in the GUI, and declaring any
      # setting would otherwise delete them
      services.syncthing.overrideDevices = false;
      services.syncthing.overrideFolders = false;

      services.syncthing.settings.options = {
        # NOTE: a placeholder until syncthing-listen sets the VPN address,
        # because the default is to listen on every interface
        listenAddresses = [ "tcp://127.0.0.1:${builtins.toString syncPort}" ];
        globalAnnounceEnabled = false;
        localAnnounceEnabled = false;
        relaysEnabled = false;
        natEnabled = false;
        stunKeepaliveStartS = 0;
        urAccepted = -1;
        crashReportingEnabled = false;
      };

      # The address comes from EasyTier, so it is only known at runtime
      systemd.user.services.syncthing-listen = {
        Unit = {
          Description = "Make Syncthing listen on its VPN address";
          Requires = [ "syncthing-init.service" ];
          After = [ "syncthing-init.service" ];
        };
        Service = {
          ExecStart = lib.getExe listen;
          RemainAfterExit = true;
        };
        Install.WantedBy = [ "default.target" ];
      };

      services.syncthing.tray.enable = lib.mkIf hardware.graphics true;
      # NOTE: some tests require network which the nix sandbox
      # doesn't allow
      services.syncthing.tray.package = pkgs.syncthingtray.overrideAttrs { doCheck = false; };
    };
}
