{ selfLib, ... }:

{
  self.homeModules.opencode.value =
    {
      pkgs,
      lib,
      osConfig,
      config,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      theme = "stylix";

      opencodeExe = lib.getExe config.programs.opencode.package;

      # NOTE: the tools of an MCP server are named after it, like `git_git_push`
      deniedTools =
        agent:
        lib.genAttrs (builtins.map (server: "${server}_*") (
          selfLib.ai.deniedMcpServers (builtins.attrNames config.dot.ai.mcps) agent
        )) (_: false);

      agentFile =
        agent:
        builtins.concatStringsSep "\n" (
          [
            "---"
            "description: ${builtins.toJSON agent.description}"
            "mode: primary"
          ]
          ++ lib.optional (deniedTools agent != { }) "tools: ${builtins.toJSON (deniedTools agent)}"
          ++ [
            "---"
            ""
            agent.prompt
          ]
        );
    in
    lib.mkIf hardware.editor {
      home.sessionVariables = {
        OPENCODE_DISABLE_LSP_DOWNLOAD = true;
      };

      dot.ai.harnesses.opencode.agents = builtins.mapAttrs (name: _: [
        opencodeExe
        "--agent"
        name
      ]) selfLib.ai.agents;

      programs.opencode = {
        enable = true;

        package = pkgs.dotPackages.opencode;

        enableMcpIntegration = true;

        skills = selfLib.ai.skills;

        agents = builtins.mapAttrs (_: agentFile) selfLib.ai.agents;

        tui = {
          theme = theme;
          scroll_acceleration = true;
        };

        settings = {
          autoupdate = false;
          share = "disabled";
          compaction.prune = true;
          provider = {
            openrouter.options = selfLib.openrouter.profiles.dev.options // {
              session_id = "{env:OPENCODE__PROVIDER__OPENROUTER__OPTIONS__SESSION_ID}";
            };
          };
          enabled_providers = [ "openrouter" ];
          model = selfLib.openrouter.profiles.dev.model;
          small_model = selfLib.openrouter.profiles.dev.model;
          lsp = true;
          permission = {
            websearch = "allow";
          };
          tools = {
            # NOTE: the web MCP's `web_fetch` replaces the built-in one
            webfetch = false;
            web_web_search = false;
            question = false;
            bash = false;
            shell = false;
            read = false;
            glob = false;
            grep = false;
            list = false;
            edit = false;
            write = false;
            patch = false;
            apply_patch = false;
            task = false;
            task_status = false;
            todo = false;
            todowrite = false;
            repo_clone = false;
            repo_overview = false;
            lsp = false;
            plan = false;
            git_git_push = false;
            git_git_tag = false;
            git_git_remote = false;
          };
        };

        context = selfLib.ai.context;

        themes.${theme}.theme.background = lib.mkForce "none";
      };
    };
}
