{
  self.nixosModules.nixpkgs.value =
    { config, ... }:
    let
      hardware = config.dot.hardware;
    in
    {
      nixpkgs.config = {
        cudaSupport = hardware.cuda;
        rocmSupport = hardware.rocm;
      };
    };
}
