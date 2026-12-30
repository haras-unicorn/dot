{ inputs, selfLib, ... }:

{
  self.homeModules.mcps.value =
    {
      pkgs,
      lib,
      osConfig,
      config,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;
      system = pkgs.stdenv.hostPlatform.system;

      sshDir = "${config.dot.folders.cache}/git-mcp";
      planDir = "${config.home.homeDirectory}/.local/share/mcp-plan";

      bwrapBase = [
        "--die-with-parent"
        "--unshare-all"
        "--ro-bind-try"
        "/nix/store"
        "/nix/store"
        "--ro-bind"
        "/usr"
        "/usr"
        "--ro-bind"
        "/bin"
        "/bin"
        "--ro-bind-try"
        "/sbin"
        "/sbin"
        "--ro-bind-try"
        "/lib"
        "/lib"
        "--ro-bind-try"
        "/lib64"
        "/lib64"
        "--ro-bind-try"
        "/etc/passwd"
        "/etc/passwd"
        "--ro-bind-try"
        "/etc/group"
        "/etc/group"
        "--ro-bind-try"
        "/etc/nsswitch.conf"
        "/etc/nsswitch.conf"
        "--ro-bind-try"
        "/etc/hosts"
        "/etc/hosts"
        "--ro-bind-try"
        "/etc/resolv.conf"
        "/etc/resolv.conf"
        "--tmpfs"
        "/tmp"
        "--proc"
        "/proc"
        "--dev"
        "/dev"
      ];

      nixMcpServer = inputs.mcp-nix.packages.${system}.mcp-nix-podman;
      # NOTE: the default sandbox of the server has the network, and this one
      # stays off it
      gitMcpServerBwrap = inputs.haraspkgs.packages.${system}.git-mcp-server-bwrap.override {
        nixpakModule.bubblewrap.network = false;
      };
      filesystemMcpServer = inputs.haraspkgs.packages.${system}.mcp-server-filesystem-bwrap;
      planMcpServer = inputs.mcp-plan.packages.${system}.mcp-plan;
      webMcpServer = inputs.mcp-server-web.packages.${system}.mcp-server-web;
      poeMcpServer = inputs.mcp-poe-2.packages.${system}.mcp-poe-2;

      # NOTE: this replaces the default sandbox of the server, so it has to
      # keep what the default has: --new-session stops a program from pushing
      # input into the terminal the server runs in. Overlay mounts cannot nest
      # in this sandbox, so haraspkgs tools copy their generated files into
      # the tree instead
      nixSandbox = builtins.concatStringsSep " " (
        bwrapBase
        ++ [
          "--new-session"
          "--setenv"
          "HARASPKGS_MATERIALIZE"
          "1"
          "--bind"
          "@ROOT@"
          "@ROOT@"
        ]
        ++ lib.optionals hardware.cuda selfLib.nvidiaBwrap
      );

      # NOTE: the stdio servers are scoped to the directory the harness was
      # started in. The package adds the container sandbox to these
      # arguments, and the sandbox of the nix commands comes with the server
      #
      # NOTE: the sandbox of nix binds only the cwd of the call, so a call with
      # a cwd below the root hides the rest of the repository, and flakes like
      # git+file://<root> fail with "not a git repository". The extra argument
      # binds the whole root read-only
      #
      # NOTE: the podman service of the server does not clear its environment,
      # and podman prefers XDG_CONFIG_HOME of the harness over the HOME the
      # service sets. It cannot see that folder, so it finds no policy.json and
      # cannot load images. The variable is dropped here until mcp-nix clears
      # the environment of its service itself (issue 173)
      nixMcpServerWrapper = pkgs.harasPackages.writeNushellApplication {
        name = "dot-nix-mcp-server";
        text = ''
          def --wrapped main [...rest] {
            let root = $env.PWD | path expand
            let sandbox = r#'${nixSandbox}'#
            let server = r#'${lib.getExe nixMcpServer}'#
            $env.MCP_NIX__BWRAP_ARGS = $sandbox | str replace --all '@ROOT@' $root
            $env.MCP_NIX__NIX_BWRAP_ARGS_EXTRA = $"--ro-bind ($root) ($root)"
            hide-env --ignore-errors XDG_CONFIG_HOME
            exec $server ...$rest
          }
        '';
      };

      gitMcpServerWrapper = pkgs.harasPackages.writeNushellApplication {
        name = "dot-git-mcp-server";
        text = ''
          def --wrapped main [...rest] {
            let server = r#'${lib.getExe gitMcpServerBwrap}'#
            $env.GIT_BASE_DIR = $env.PWD | path expand
            exec $server ...$rest
          }
        '';
      };

      filesystemMcpServerWrapper = pkgs.harasPackages.writeNushellApplication {
        name = "dot-filesystem-mcp-server";
        text = ''
          def --wrapped main [...rest] {
            let server = r#'${lib.getExe filesystemMcpServer}'#
            $env.FS_BASE_DIR = $env.PWD | path expand
            exec $server ...$rest
          }
        '';
      };

      # NOTE: the plan server is not sandboxed, because it only answers tool
      # calls with what is in its own database
      #
      # NOTE: the config is passed explicitly, because otherwise the server
      # reads the config.toml of the project the harness starts it in, and
      # every task needs a source, which only the config can add. The server
      # creates the folder of the database itself
      planConfig = (pkgs.formats.toml { }).generate "mcp-plan.toml" {
        database.url = "sqlite://${planDir}/data.db";
        sources = [
          {
            id = "manual";
            title = "Manual";
            description = "Tasks added by hand, by the human or by an agent in a session.";
            type = "manual";
          }
        ];
      };

      # NOTE: the server matches subdomains of every entry
      webAllowedDomains = [
        "claude.com"
        "opencode.ai"
        "github.com"
        "github.io"
        "githubusercontent.com"
        "codeberg.org"
        "sr.ht"
        "arxiv.org"
        "rfc-editor.org"
        "developer.mozilla.org"
        "man7.org"
        "kernel.org"
        "stackoverflow.com"
        "stackexchange.com"
        "wikipedia.org"
        "wikimedia.org"
        "index.hr"
        "arstechnica.com"
        "bleepingcomputer.com"
        "404media.co"
        "lwn.net"
        "ycombinator.com"
        "nixos.org"
        "nix.dev"
      ];

      # NOTE: nothing is writable, the network is shared, the CA bundle is
      # already visible through the store bind, and the environment is cleared
      # so no harness secrets leak into it. The web and poe wrappers add what
      # else their server needs
      onlineSandbox = bwrapBase ++ [
        "--share-net"
        "--clearenv"
        "--setenv"
        "HOME"
        "/tmp"
        "--setenv"
        "LANG"
        "C.UTF-8"
        "--setenv"
        "SSL_CERT_FILE"
        "${osConfig.security.pki.caBundle}"
      ];

      # NOTE: the wrapper runs outside the sandbox, so it can read the config
      # and pass the domains of the project it was started in to the server
      webMcpServerWrapper = pkgs.harasPackages.writeNushellApplication {
        name = "dot-web-mcp-server";
        runtimeInputs = [ pkgs.bubblewrap ];
        inherit (selfLib.cli) libraries;
        text = pkgs.harasPackages.renderMustacheText {
          name = "dot-web-mcp-server.nu";
          text = builtins.readFile ./web.nu;
          vars = {
            server = builtins.toJSON (lib.getExe webMcpServer);
            sandbox = builtins.toJSON onlineSandbox;
            domains = builtins.toJSON webAllowedDomains;
            # NOTE: the file is outside every sandbox, so the agents cannot
            # read or change the extra domains of a project
            harnessConfigFile = builtins.toJSON "${config.dot.folders.config}/${selfLib.ai.harnessConfigFile}";
          };
        };
      };

      # NOTE: the project is writable, because builds are files that the server
      # reads and changes
      poeMcpServerWrapper = pkgs.harasPackages.writeNushellApplication {
        name = "dot-poe-mcp-server";
        runtimeInputs = [ pkgs.bubblewrap ];
        text = ''
          def --wrapped main [...rest] {
            let server = r#'${lib.getExe poeMcpServer}'#
            let sandbox = r#'${builtins.toJSON onlineSandbox}'# | from json
            let root = $env.PWD | path expand
            exec bwrap ...$sandbox --bind $root $root --chdir $root $server ...$rest
          }
        '';
      };

      # NOTE: the config is passed explicitly, because otherwise the server
      # reads the mcp-poe-2.toml of the project, which can point it at Lua code
      # to run
      poeConfig = (pkgs.formats.toml { }).generate "mcp-poe-2.toml" { };
    in
    lib.mkIf hardware.editor {
      programs.mcp = {
        enable = true;
        servers = config.dot.ai.mcps;
      };

      dot.ai.mcps = {
        # NOTE: signing is off because the sandbox has no gpg, so every
        # commit would come out unsigned with a warning anyway
        git = {
          command = lib.getExe gitMcpServerWrapper;
          env = {
            GIT_SSH_DIR = sshDir;
            GIT_SIGN_COMMITS = "false";
          };
        };

        filesystem.command = lib.getExe filesystemMcpServerWrapper;

        nix = {
          command = lib.getExe nixMcpServerWrapper;
          env = {
            MCP_NIX__ALLOW_SYSTEM_SUBSTITUTERS = "true";
          };
        };

        web.command = lib.getExe webMcpServerWrapper;

        poe2 = {
          command = lib.getExe poeMcpServerWrapper;
          args = [
            "--config"
            "${poeConfig}"
          ];
        };

        plan = {
          command = lib.getExe planMcpServer;
          args = [
            "--config"
            "${planConfig}"
            "run"
          ];
        };
      };
    };
}
