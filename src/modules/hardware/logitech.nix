{
  self.nixosModules.hardware-logitech.value =
    { config, ... }:
    {
      hardware.logitech.wireless.enable = config.hardware.facter.detection.logitech.enable;
      programs.solaar.enable =
        config.hardware.facter.detection.logitech.enable
        && config.hardware.facter.detection.capabilities.graphics;
    };
}
