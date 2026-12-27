{ self, selfLib, ... }:

{
  self.nixpkgs.config.allowUnfreePackageNames = [ "claude-code" ];

  self.homeModules.claude-code.value =
    {
      pkgs,
      lib,
      osConfig,
      config,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      defaultModel = "claude-sonnet-5-6";
      fastModel = "claude-haiku-5-5";

      # NOTE: home-manager registers the MCP servers as a Claude Code plugin,
      # and the plugin name is part of every tool name
      mcpToolPrefix = "mcp__plugin_hm_";

      models = [
        "claude-opus-5-6"
        defaultModel
        fastModel
      ];

      autoAllowedTools = [
        "Agent"
        "AskUserQuestion"
        "ListMcpResourcesTool"
        "McpTaskCheck"
        "ReadMcpResourceDirTool"
        "ReadMcpResourceTool"
        "ToolSearch"
        "WebSearch"
      ];

      builtinTools = autoAllowedTools ++ [
        "Read"
        "Skill"
      ];

      # NOTE: a deny list lets every new built-in tool through until someone
      # names it, so only these built-ins exist at all. The flag does not touch
      # MCP tools, and there is no setting for it
      claudeCode = pkgs.symlinkJoin {
        inherit (pkgs.dotPackages.claude-code) pname version meta;
        paths = [ pkgs.dotPackages.claude-code ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/claude \
            --add-flags "--tools=${builtins.concatStringsSep "," builtinTools}"
        '';
      };

      # NOTE: the built-in terminal notification does not say which session it
      # came from, so this one is titled with the project folder instead
      notify = pkgs.writeShellApplication {
        name = "claude-code-notify";
        runtimeInputs = [
          pkgs.jq
          pkgs.libnotify
          pkgs.coreutils
        ];
        text = ''
          input="$(cat)"
          project="$(basename "$(jq -r '.cwd' <<<"$input")")"
          message="$(jq -r '.message // "Needs your attention"' <<<"$input")"
          notify-send --app-name "Claude Code" --icon ${self}/assets/icons/claude-code.svg "$project" "$message"
        '';
      };

      agentsWithBase = base: lib.filterAttrs (_: agent: agent.base == base) selfLib.ai.agents;

      deniedTools =
        agent:
        builtins.map (server: "${mcpToolPrefix}${server}__*") (
          selfLib.ai.deniedMcpServers (builtins.attrNames config.programs.mcp.servers) agent
        );

      # NOTE: an agent file replaces the default system prompt of Claude Code,
      # so only the agents that drop it are agent files (`claude --agent`). The
      # ones that keep it are launchers that append their prompt instead
      agentFile =
        agent:
        builtins.concatStringsSep "\n" (
          [
            "---"
            "name: ${agent.name}"
            "description: ${builtins.toJSON agent.description}"
          ]
          ++ lib.optional (deniedTools agent != [ ]) "disallowedTools: ${builtins.toJSON (deniedTools agent)}"
          ++ [
            "---"
            ""
            agent.prompt
          ]
        );

      agentLauncher =
        agent:
        pkgs.writeShellApplication {
          name = "claude-${agent.name}";
          text = ''
            exec ${
              lib.escapeShellArgs (
                [ (lib.getExe config.programs.claude-code.finalPackage) ]
                ++ lib.optionals (deniedTools agent != [ ]) ([ "--disallowedTools" ] ++ deniedTools agent)
                ++ [
                  "--append-system-prompt-file"
                  "${pkgs.writeText "claude-${agent.name}-prompt.md" agent.prompt}"
                ]
              )
            } "$@"
          '';
        };
    in
    lib.mkIf hardware.editor {
      home.packages = builtins.map agentLauncher (builtins.attrValues (agentsWithBase "keep"));

      programs.claude-code = {
        enable = true;

        package = claudeCode;

        context = ''
          ${selfLib.ai.context}
          ## Claude Code

          Extra notes for Claude Code on top of everything above.

          - **Use the MCP servers, not the denied built-in tools.** Built-in tools
            like `Read`, `Edit`, `Write`, `Glob`, `Grep` and `Bash` are denied by
            the harness. The one exception is `Read` on `AGENTS.md`, which exists
            only so this file can be loaded. I know it is sitting in your tool
            list and that this file is already in your context, but reaching for
            it just gets a denial and wastes a turn. Use the `filesystem` MCP for
            files, `git` for repository work, and `nix` for commands.
          - **MCP tool schemas can be deferred.** If an MCP tool is listed by name
            but has no schema, load it with `ToolSearch` before calling it.
          - **Read web pages with the `web` MCP's `web_fetch`.** There is no
            built-in `WebFetch`. `web_fetch` returns the page itself, as markdown
            or as an image. Long pages come back in slices: keep calling with the
            returned `next_offset` (and the same `mode`) until it is gone. Use
            `mode: full` when the readable extraction might drop something you
            need. It only reaches allowed domains, so ask the human to allow one
            that is refused.
        '';

        enableMcpIntegration = true;

        skills = selfLib.ai.skills;

        agents = builtins.mapAttrs (_: agentFile) (agentsWithBase "drop");

        settings = {
          hooks.Notification = [
            {
              hooks = [
                {
                  type = "command";
                  command = lib.getExe notify;
                }
              ];
            }
          ];

          editorMode = "vim";
          theme = "dark-ansi";

          autoUpdaterStatus = "disabled";
          disableAutoMode = "disable";
          disableBundledSkills = true;
          disableWorkflows = true;
          disableArtifact = true;
          feedbackSurveyRate = 0;
          includeGitInstructions = false;
          inputNeededNotifEnabled = true;
          preferredNotifChannel = "notifications_disabled";
          promptSuggestionEnabled = false;
          respectGitignore = true;
          wheelScrollAccelerationEnabled = true;
          env = {
            DISABLE_AUTOUPDATER = "1";
          };

          language = "english";
          emojiCompletionEnabled = false;
          syntaxHighlightingDisabled = false;
          showThinkingSummaries = true;

          spellcheck = {
            enabled = true;
            checker = "hunspell";
            language = "en_US";
          };
          availableModels = models;
          model = defaultModel;
          fallbackModel = [ fastModel ];
          modelSettings = builtins.listToAttrs (
            builtins.map (model: {
              name = model;
              value = {
                effortLevel = "high";
              };
            }) models
          );

          idleCompaction = true;
          autoCompactEnabled = true;
          autoCompactWindow = 400000;
          autoContinueAtUsageLimit = true;

          autoMemoryEnabled = true;

          voice = {
            enabled = true;
            autoSubmit = true;
            mode = "hold";
          };

          disableClaudeAiConnectors = true;
          strictPluginOnlyCustomization = true;
          strictKnownMarketplaces = [ ];

          sandbox.enabled = false;

          permissions = {
            defaultMode = "manual";
            enableAllProjectMcpServers = false;
            blockReadsOutsideWorkingDirectories = true;
            disableBypassPermissionsMode = "disable";

            allow =
              autoAllowedTools
              ++ [
                # NOTE: these two come from plugins and not from `programs.mcp`,
                # one reads the Claude docs and one draws charts in the terminal
                "mcp__plugin_claude-platform_docs__*"
                "mcp__easel__*"
              ]
              ++ builtins.map (mcp: "${mcpToolPrefix}${mcp}__*") (builtins.attrNames config.programs.mcp.servers);

            deny = [
              # NOTE: only `web_fetch` is wanted from the web MCP, searching
              # stays with the built-in tool
              "${mcpToolPrefix}web__web_search"
              # NOTE: otherwise it can't read AGENTS.md...
              "Read(**/*)"
              "Read(!AGENTS.md)"
              "Artifact"
              "Bash"
              "CronCreate"
              "CronDelete"
              "CronList"
              "Edit"
              "EnterPlanMode"
              "EnterWorktree"
              "ExitPlanMode"
              "ExitWorktree"
              "Glob"
              "Grep"
              "ListAgents"
              "LSP"
              "Monitor"
              "NotebookEdit"
              "PowerShell"
              "RemoteTrigger"
              "ReportFindings"
              "ScheduleWakeup"
              "SendFeedback"
              "SendMessage"
              "SendUserFile"
              "ShareOnboardingGuide"
              # NOTE: doesn't match any tool anymore
              # "SubagentHandback"
              "TaskStop"
              "TodoWrite"
              "Workflow"
              "Write"
              "PushNotification"
              "WebFetch"
              "mcp__claude-code-remote__*"
            ];
          };
        };
      };
    };
}
