{
  self.nixosModules.pinentry.value =
    { config, pkgs, ... }:
    let
      hardware = config.dot.hardware;
    in
    {
      dot.commands.pinentry = if hardware.graphics then pkgs.pinentry-gnome3 else pkgs.pinentry-curses;
    };
}
