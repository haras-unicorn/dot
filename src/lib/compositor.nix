{
  self.lib.compositor = {
    gap = 4;
    strut = 8;
    borderWidth = 2;
    cornerRadius = 8;
    overviewZoom = 0.25;
    extentPresets = [
      0.33333
      0.5
      0.66667
      1.0
    ];

    borderColors = colors: {
      gradientStart = colors.yellow;
      focused = colors.magenta;
      unfocused = colors.base03;
      cast = colors.red;
    };
  };
}
