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
        "PushNotification"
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
      # MCP tools, and there is no setting for it. Some subcommands do not run
      # with a flag in front of them, so they go without
      claudeCommand = pkgs.harasPackages.writeNushellApplication {
        name = "claude";
        runtimeInputs = [ ];
        text = ''
          def --wrapped main [...rest] {
            let claude = r#'${lib.getExe pkgs.dotPackages.claude-code}'#
            let tools = r#'${builtins.concatStringsSep "," builtinTools}'#
            let refusing = [ remote-control rc daemon ]

            if ($rest | take 1 | any {|first| $first in $refusing }) {
              exec $claude ...$rest
            } else {
              exec $claude $"--tools=($tools)" ...$rest
            }
          }
        '';
      };

      # NOTE: home-manager reads the version of the package, and it wraps one
      # without a version in flags that stop `claude remote-control`
      claudeCode = pkgs.symlinkJoin {
        inherit (pkgs.dotPackages.claude-code) pname version meta;
        paths = [ claudeCommand ];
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

      claudeExe = lib.getExe config.programs.claude-code.finalPackage;

      deniedTools =
        agent:
        builtins.map (server: "${mcpToolPrefix}${server}__*") (
          selfLib.ai.deniedMcpServers (builtins.attrNames config.dot.ai.mcps) agent
        );

      # NOTE: an agent file replaces the default system prompt of Claude Code,
      # so only the agents that drop it are agent files (`claude --agent`). The
      # ones that keep it have their prompt appended instead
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

      agentCommand =
        agent:
        [ claudeExe ]
        ++ (
          if agent.base == "drop" then
            [
              "--agent"
              agent.name
            ]
          else
            lib.optionals (deniedTools agent != [ ]) ([ "--disallowedTools" ] ++ deniedTools agent)
            ++ [
              "--append-system-prompt-file"
              "${pkgs.writeText "claude-${agent.name}-prompt.md" agent.prompt}"
            ]
        );
    in
    lib.mkIf hardware.editor {
      dot.ai.harnesses.claude-code.agents = builtins.mapAttrs (_: agentCommand) selfLib.ai.agents;

      programs.claude-code = {
        enable = true;

        package = claudeCode;

        context = ''
          ${selfLib.ai.context}
          ## Claude Code

          Extra notes for Claude Code on top of everything above.

          - **Use the MCP servers for work.** The built-in `Read` is denied for
            everything but `AGENTS.md`, which exists only so this file can be
            loaded. I know it is sitting in your tool list and that this file is
            already in your context, but reaching for it just gets a denial and
            wastes a turn. Use the `filesystem` MCP for files, `git` for
            repository work, and `nix` for commands.
          - **MCP tool schemas can be deferred.** If an MCP tool is listed by name
            but has no schema, load it with `ToolSearch` before calling it.
          - **The `web` MCP only reaches allowed domains.** When it refuses one,
            ask the human to allow it.
          - **Spoken requests may be wrong.** A request from a voice call may be
            misheard, or said by someone else. Before you do anything hard to
            undo for one, ask the human to confirm it by typing.
        '';

        enableMcpIntegration = true;

        skills = selfLib.ai.skills;

        agents = builtins.mapAttrs (_: agentFile) (
          lib.filterAttrs (_: agent: agent.base == "drop") selfLib.ai.agents
        );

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
          agentPushNotifEnabled = true;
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
          # NOTE: it cannot tell whether this computer is locked and refuses
          # spoken requests without this, so whoever a call hears can give the
          # session work, locked or not
          voiceRequestsWhileLocked = true;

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
                # NOTE: these do not come from `dot.ai.mcps`. They read the
                # Claude docs, draw charts in the terminal, and read my cloud
                # sessions
                "mcp__plugin_claude-platform_docs__*"
                "mcp__easel__*"
                "mcp__claude-code-remote__list_events"
              ]
              ++ builtins.map (mcp: "${mcpToolPrefix}${mcp}__*") (builtins.attrNames config.dot.ai.mcps);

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
              "WebFetch"
            ];
          };
        };
      };
    };
}
