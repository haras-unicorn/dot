{
  self.nixosModules.speechd-espeak.value =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    let
      hardware = config.dot.hardware;

      espeak = pkgs.symlinkJoin {
        name = "espeak-ng";
        paths = [ pkgs.espeak-ng ];
        postBuild = ''
          rm $out/bin/speak
          rm $out/bin/speak-ng
        '';
      };
    in
    lib.mkIf hardware.sound {
      services.speechd.enable = true;

      environment.systemPackages = [ espeak ];
    };
}
