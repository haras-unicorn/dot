{
  self.homeModules.tenacity.value =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      package = pkgs.tenacity;
    in
    lib.mkIf hardware.browser {
      dot.desktop.windowrules = [
        {
          rule = "float";
          selector = "class";
          arg = "tenacity|Tenacity";
        }
      ];

      home.packages = [
        package
      ];
    };
}
