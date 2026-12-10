{
  self.homeModules.pinta.value =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      package = pkgs.pinta;
    in
    lib.mkIf hardware.browser {
      dot.desktop.windowrules = [
        {
          rule = "float";
          selector = "class";
          arg = "pinta|Pinta";
        }
      ];

      home.packages = [
        package
      ];
    };
}
