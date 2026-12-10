{
  # NOTE: https://github.com/NVIDIA/egl-wayland/issues/126#issuecomment-2379945259
  self.lib.nvidia.limitFreeBufferPool =
    { feature, matches }:
    let
      profile = "Limit Free Buffer Pool For ${matches}";
    in
    {
      rules = [
        {
          pattern = { inherit feature matches; };
          inherit profile;
        }
      ];
      profiles = [
        {
          name = profile;
          settings = [
            {
              key = "GLVidHeapReuseRatio";
              value = 0;
            }
          ];
        }
      ];
    };
}
