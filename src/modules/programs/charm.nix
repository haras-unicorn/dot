{
  self.homeModules.charm.value =
    {
      lib,
      pkgs,
      config,
      osConfig,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;
      colors = config.lib.stylix.colors.withHashtag;
      yaml = pkgs.formats.yaml { };

      # NOTE: the nushell module evaluates each session variable as an
      # expression, and an unquoted hex color would start a comment
      nushellString = value: "'${value}'";

      accent = colors.cyan;
      highlight = colors.magenta;
      heading = colors.blue;
      muted = colors.base03;
      text = colors.base05;
      surface = colors.base01;
      onAccent = colors.base00;

      gumStyle = {
        GUM_INPUT_PROMPT_FOREGROUND = accent;
        GUM_INPUT_CURSOR_FOREGROUND = highlight;
        GUM_INPUT_PLACEHOLDER_FOREGROUND = muted;
        GUM_INPUT_HEADER_FOREGROUND = heading;

        GUM_CHOOSE_CURSOR_FOREGROUND = highlight;
        GUM_CHOOSE_SELECTED_FOREGROUND = accent;
        GUM_CHOOSE_HEADER_FOREGROUND = heading;

        GUM_FILE_CURSOR_FOREGROUND = highlight;
        GUM_FILE_SELECTED_FOREGROUND = accent;
        GUM_FILE_DIRECTORY_FOREGROUND = heading;
        GUM_FILE_SYMLINK_FOREGROUND = accent;
        GUM_FILE_PERMISSIONS_FOREGROUND = muted;
        GUM_FILE_FILE_SIZE_FOREGROUND = muted;
        GUM_FILE_HEADER_FOREGROUND = heading;

        GUM_FILTER_INDICATOR_FOREGROUND = highlight;
        GUM_FILTER_MATCH_FOREGROUND = accent;
        GUM_FILTER_PROMPT_FOREGROUND = accent;
        GUM_FILTER_PLACEHOLDER_FOREGROUND = muted;
        GUM_FILTER_HEADER_FOREGROUND = heading;

        GUM_CONFIRM_PROMPT_FOREGROUND = heading;
        GUM_CONFIRM_SELECTED_FOREGROUND = onAccent;
        GUM_CONFIRM_SELECTED_BACKGROUND = accent;
        GUM_CONFIRM_UNSELECTED_FOREGROUND = text;
        GUM_CONFIRM_UNSELECTED_BACKGROUND = surface;
      };

      glowStylePath = "${config.xdg.configHome}/glow/style.json";

      glowStyle = {
        document = {
          block_prefix = "\n";
          block_suffix = "\n";
          color = text;
          margin = 2;
        };
        block_quote = {
          indent = 1;
          indent_token = "│ ";
          color = muted;
        };
        paragraph = { };
        list.level_indent = 2;
        heading = {
          block_suffix = "\n";
          color = heading;
          bold = true;
        };
        h1 = {
          prefix = " ";
          suffix = " ";
          color = onAccent;
          background_color = accent;
          bold = true;
        };
        h2.prefix = "## ";
        h3.prefix = "### ";
        h4.prefix = "#### ";
        h5.prefix = "##### ";
        h6 = {
          prefix = "###### ";
          color = muted;
          bold = false;
        };
        text = { };
        strikethrough.crossed_out = true;
        emph.italic = true;
        strong.bold = true;
        hr = {
          color = muted;
          format = "\n--------\n";
        };
        item.block_prefix = "• ";
        enumeration.block_prefix = ". ";
        task = {
          ticked = "[✓] ";
          unticked = "[ ] ";
        };
        link = {
          color = accent;
          underline = true;
        };
        link_text = {
          color = highlight;
          bold = true;
        };
        image = {
          color = accent;
          underline = true;
        };
        image_text = {
          color = muted;
          format = "Image: {{.text}} →";
        };
        code = {
          prefix = " ";
          suffix = " ";
          color = highlight;
          background_color = surface;
        };
        code_block = {
          color = text;
          margin = 2;
          chroma = {
            text.color = text;
            error = {
              color = onAccent;
              background_color = colors.red;
            };
            comment.color = muted;
            comment_preproc.color = colors.cyan;
            keyword.color = colors.magenta;
            keyword_reserved.color = colors.magenta;
            keyword_namespace.color = colors.red;
            keyword_type.color = colors.yellow;
            operator.color = colors.cyan;
            punctuation.color = text;
            name.color = text;
            name_builtin.color = colors.cyan;
            name_tag.color = colors.red;
            name_attribute.color = colors.blue;
            name_class.color = colors.yellow;
            name_constant.color = colors.orange;
            name_decorator.color = colors.yellow;
            name_function.color = colors.blue;
            literal_number.color = colors.orange;
            literal_string.color = colors.green;
            literal_string_escape.color = colors.cyan;
            generic_deleted.color = colors.red;
            generic_emph.italic = true;
            generic_inserted.color = colors.green;
            generic_strong.bold = true;
            generic_subheading.color = colors.blue;
            background.background_color = surface;
          };
        };
        table = { };
        definition_list = { };
        definition_term = { };
        definition_description.block_prefix = "\n🠶 ";
        html_block = { };
        html_span = { };
      };
    in
    lib.mkIf hardware.editor {
      dot.programs.shell.sessionVariables = builtins.mapAttrs (_: nushellString) gumStyle;

      xdg.configFile."glow/style.json".text = builtins.toJSON glowStyle;
      xdg.configFile."glow/glow.yml".source = yaml.generate "glow.yml" {
        style = glowStylePath;
      };

      home.packages = [
        config.dot.programs.gum.package
        pkgs.glow
      ];
    };
}
