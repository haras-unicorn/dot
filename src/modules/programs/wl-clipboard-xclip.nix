{
  self.homeModules.wl-clipboard-xclip.value =
    {
      pkgs,
      lib,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      wl-clipboard = pkgs.wl-clipboard;
      xclip = pkgs.xclip;
    in
    lib.mkMerge [
      (lib.mkIf (hardware.graphics && hardware.wayland) {
        dot.commands.copy = pkgs.dotPackages.copy-wl;
        dot.commands.paste-text = pkgs.dotPackages.paste-wl;

        home.packages = [
          wl-clipboard
          xclip
        ];
      })
      (lib.mkIf (hardware.graphics && !hardware.wayland) {
        dot.commands.copy = pkgs.dotPackages.copy-x;
        dot.commands.paste-text = pkgs.dotPackages.paste-x;

        home.packages = [
          xclip
        ];
      })
    ];
}
