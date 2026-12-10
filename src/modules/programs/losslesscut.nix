{
  self.homeModules.losslesscut.value =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      package = pkgs.losslesscut;
    in
    lib.mkIf hardware.browser {
      dot.desktop.windowrules = [
        {
          rule = "float";
          selector = "class";
          arg = "lossless-?cut|LosslessCut";
        }
      ];

      home.packages = [
        package
      ];
    };
}
