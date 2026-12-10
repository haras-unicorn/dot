{
  # NOTE: the names are the ones noctalia-greeter takes
  self.lib.noctalia.palette = colors: {
    primary = colors.base0D;
    on_primary = colors.base00;
    secondary = colors.base0E;
    on_secondary = colors.base00;
    tertiary = colors.base0C;
    on_tertiary = colors.base00;
    error = colors.base08;
    on_error = colors.base00;
    surface = colors.base00;
    on_surface = colors.base05;
    hover = colors.base0C;
    on_hover = colors.base00;
    surface_variant = colors.base01;
    on_surface_variant = colors.base04;
    outline = colors.base03;
    shadow = colors.base00;
  };

  # NOTE: the names luciole takes on top of the ones above. base16 has no muted
  # accents, so the containers share the selection background
  self.lib.noctalia.lucioleExtras = colors: {
    primary_container = colors.base02;
    on_primary_container = colors.base05;
    secondary_container = colors.base02;
    on_secondary_container = colors.base05;
    tertiary_container = colors.base02;
    on_tertiary_container = colors.base05;
    error_container = colors.base02;
    on_error_container = colors.base08;
    surface_container_low = colors.base01;
    surface_container = colors.base01;
    surface_container_high = colors.base02;
    surface_container_highest = colors.base02;
    outline_variant = colors.base03;
    scrim = colors.base00;
  };
}
