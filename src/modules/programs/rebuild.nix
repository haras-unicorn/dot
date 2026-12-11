{
  self.homeModules.rebuild.value =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.dotPackages.rebuild
        pkgs.dotPackages.rebuild-trace
        pkgs.dotPackages.rebuild-chroot
      ];
    };
}
