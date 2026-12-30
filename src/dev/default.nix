{ selfLib, ... }:

{
  self.overlays.namespace = "dotPackages";

  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];

  self.devShells.default = {
    flake = true;

    value =
      {
        config,
        lib,
        pkgs,
        self,
        ...
      }:
      let
        system = pkgs.stdenv.hostPlatform.system;

        resurrect = pkgs.harasPackages.writeNushellApplication {
          name = "resurrect";
          runtimeInputs = [
            pkgs.git
            pkgs.gum
          ];
          text = builtins.readFile ./resurrect.nu;
        };

        # NOTE: the preview reads the files of the parts from the working tree,
        # so it gets their paths from the root of the repository and not the
        # ones of the store, and a change of a part shows without a reload
        relativeToRoot =
          path:
          let
            root = "${builtins.toString self}/";
            absolute = builtins.toString path;
          in
          if path == null then
            null
          else if lib.hasPrefix root absolute then
            lib.removePrefix root absolute
          else
            builtins.throw "The file ${absolute} of a part of the CLI is not in the repository.";

        cliParts = (pkgs.formats.json { }).generate "dot-cli-parts.json" (
          lib.mapAttrsToList (name: part: {
            inherit name;
            file = relativeToRoot part.textFile;
            outputDir = relativeToRoot (part.outputDir or null);
            preview = relativeToRoot (selfLib.cli.previews.${name} or null);
            variables = part.textVariables or { };
          }) selfLib.cli.parts
        );

        # NOTE: gum and glow, because the preview runs the pickers and shows the
        # outputs of the CLI for real
        preview = pkgs.harasPackages.writeNushellApplication {
          name = "dev-preview";
          runtimeInputs = [
            pkgs.git
            pkgs.harasPackages.flake-root
            pkgs.nushell
            pkgs.mustache-go
            pkgs.gum
            pkgs.glow
          ];
          text = builtins.readFile ./preview.nu;
        };

        lineWidth = 80;
        indentWidth = 2;

        prettierConfig = (pkgs.formats.yaml { }).generate "prettier.yaml" {
          printWidth = lineWidth;
          tabWidth = indentWidth;
          useTabs = false;
          trailingComma = "all";
          endOfLine = "lf";
          proseWrap = "always";
        };

        markdownlintConfig = (pkgs.formats.json { }).generate "markdownlint.json" {
          "$schema" =
            "https://raw.githubusercontent.com/DavidAnson/markdownlint/main/schema/markdownlint-config-schema.json";
          "no-duplicate-heading" = false;
        };

        markdownLinkCheckConfig = (pkgs.formats.json { }).generate "markdown-link-check.json" {
          ignorePatterns = [
            { pattern = "^#"; }
            { pattern = "^https://localhost"; }
            { pattern = "^http://localhost"; }
            { pattern = "^https://haras-unicorn.github.io/dot"; }
            { pattern = "^https://github.com/haras-unicorn/dot"; }
          ];
        };

        prettierIgnore = pkgs.writeText "prettierignore" ''
          .direnv
          .env
          *.lock
        '';

        cspellWords = lib.filter (word: word != "") (
          lib.splitString " " (
            lib.replaceStrings [ "\n" ] [ " " ] ''
              GCRA GETPIN Tunables aarch64 abiword activewindow agentic ahmia aieos
              alpinelinux alsa amdgpu ananicy anthropic anythingllm aplay appimage
              appname arcanis archlinux aspnetcorerazor asrouter astimezone asyncio
              attrset attrsets autohide avahi bbenoist behaviour betterlockscreen
              binde bindm binfmt bitburner bitwarden blueman bmalehorn bookworm
              breakpad brightnessctl bruh btrfs bubblewrap bwrap cachix cachyos captioner
              captivedetect cdrom certilia charliermarsh chdir chrony chronyd
              ckgqnyjqy claude clawhub clearsitedata cmdline codeberg codegen
              codezombiech comfyui compiz conntrack contentblocking controld conv
              convo coredns corelocation coreutils coreweave creds crlite crosspipe
              crossref csdevkit ctcuff ctstate cuda danth darkreader datareporting
              davidanson davidwang dbaeumer dbeaver dbus dconf ddccontrol ddcutil
              debugpy deepinfra deepseek direnv dmenu dnssec doas dont dotenv
              dotnettools downspeed dpms driversi drun duckduckgo dunst dunstrc
              earlyoom easyeffects eeprom eglinfo elif ellipsize emilast emptively
              environement envrc envsubst erikreider errorlens esac esbenp espeak
              expanduser extlinux ezdd facter fakespot fancontrol fastmod fbcat
              fbgrab fenix ferdium fetchgit fetchurl findutils firstparty flac
              flakehub flatseal foldfix foldl fontsize forkstat formfill foxundermoon fract
              freedns freesound freetube gabi gadiguibou gameid gamemode gamescope
              gammaray gammastep gamunu geoclue gerg gguf ghostty gitc gitea
              github-mcp-server gitui gles glsl glxinfo gnugrep gnused gpsd grayscale
              greetd gstreamer gsync gtklock gvfs hackernews hackr haras haraspkgs
              healthreport helvum hexeditor highligh highlightedyank highrr hlsearch
              homeserver htmlaboutaddons huggingface hwmon hyprctl hyprcursor
              hyprpicker hyprpolkitagent iconname identityfile ifname imap inputbar
              ints iseconds isoformat jasew jitless journalctl kawase kdbx
              keepassxc keepmenu keybind keybinds keyboar keyboardlayout keymap
              killactive langservers lazydocker lazyjournal lazymc lazysql lcpxfnx libav
              libdecor libexec libinput libnotify libqtile libraspberrypi librechat
              librewolf libuuid libva libvdpau libvirtd libx linecap linejoin
              listview llama-moe-cache llamacpp lldb lnav localip localipv localtimed
              lockscreen logfilehighlighter loglevel losslesscut lutris magick
              mainbox makoctl mangohud marijanp matroska meganrogge meilisearch
              menues mesg metacharacters mgnt middlemouse mijorus mimetypes mioi
              missioncenter mistralrs mktemp mlock mmap mmproj modelcontextprotocol
              modeset modesetting monadtall morgan movefocus movetoworkspace
              movewindow mozlz mstone msvideo msword mtok multimodal musnix mxpbmm
              nari naumovs nemo netlink netns networkmanager networkmanagerapplet
              newtabpage newwindow nftables niks niri nixboot nixfmt nixos nixpkgs
              nixroot nmaster nochatui noctalia noctalia-dev nodev noerror
              nofriendsui nomacs nonreparenting nonsponsored noto novita npmjs nruu
              nspawn nsswitch ntfs nufmt numlock numtide nushell nvenc nvidiactl
              nvtop ocsp officedocument oflag okular ollama omarchy omnisharp oneshot
              ongunm onnx openclaw opencode opendocument openfang openlibrary openpage
              openrouter opensearch opensearchdescription openwebui openxmlformats
              optimise optimus optoutstudies otxt passthru pbmode pcmanfm pdfjs
              peerconnection performatively pgrep pgxz picom pinentry pipefail pipewire
              piratebay pkgs pkief pkill playerctl playerctld pname polkit polybar
              postrouting powermenu poweroff powersave powertop presentationml
              privatebrowsing procname procps progressbar protonpath protontricks
              psutil pulseaudio purescript pushback pwtku pwvucontrol pyenv pylsp
              pypi qtgraphicaleffects qtile qtwayland quickactions quickemu quickget
              quicksuggest qwen radeon rasi raspberrypi rawvideo readlink realtek
              recentsearches redmi reflog regdom regionrecord regionshot regreet
              relace rels remmina remotetab renice rerere resizeactive resizewindow
              resolv rlang roboto rocm rofi rtcip rtkit rustc rustscan rycee
              safetensors saivert sandboxed sandboxing screenchange screenrecord
              screenrecords scrolloff searchform searx searxng selcukermaya septabee
              serviceworker sessionstorage setgid setuid shadertoy shellcheck shfmt
              shlvl shotcut shuf signon signons sigusr sissel skellock socat
              sourcehut speechd spicetify startpage statusline stdenv stdrename
              steamcompattool strikethrough stylix submap substituters suidsgid
              supermaven swapfile swaybg swayidle swayosd switchxkblayout swtpm syncthing
              syscalls systray taesd tamasfe taplo tasklist teamviewer terminfo
              tesseract textwidth thenuprojectcontributors timespec timesyncd
              timonwong tmpfiles tmpfs tmpin tmpout todowrite togglefloating togroup
              tokei tomoki toolsai toolsets toplevel topsites totp treefmt
              tuigreet tulwn ubatch ublock uids uitour undrawn ungoogled unifiedjs
              unmute unsloth unstar unsubmitted upower upspeed urlbar usbutils
              usernamehw userprefs usql uuidgen uwsgi vaapi vadimcn vainfo valkey
              vcodec vdpau vdpauinfo venv vesktop veth vfat vicmd videodriver
              vimium virt virtio virtualenv virtualisation visio vlang vscodevim
              vsync vulkaninfo waybar wayou wayprompt webchannel webcompat webfetch
              webgl webgpu webp webrender webrtc websearch webui wezterm wgbibhngv
              widevinecdm windowrule windowrules windowrulev winearch winecfg
              wineprefix winetricks wiremix wireplumber wlogout wlrobs wmname woeusb
              wofi wordprocessingml worktree wpctl wrapup wtype wwmm x86_64
              xarchiver xclip xcompmgr xcursor xinerama xlink xmonad xsessions xtask
              xvxl xwayland xwaylandvideobridge xworkspaces yapf yazi ydotool zeditor
              zenity zeroclaw zeroclawlabs zipfs zlibrary zram editorconfig
              prettierignore cspell markdownlint markdown-link-check hx shfmt tidy
              nixos-rebuild MEMLOCK arstechnica autoupdater bleepingcomputer
              handback notif unsandboxed wakeup unreviewed mcps rerank reranking
              RERANK clearenv streamable pyproject pypa scikit aiofiles aiohttp
              aiosqlite apscheduler authlib certifi chardet fastapi httpx numpy
              pyjwt pypdf pyyaml starlette uvicorn zeroconf onnxruntime testkey
              ycombinator stackoverflow stackexchange wearedevelopers workingnomads
              mdbook gsettings Solaar pwmconfig Coolbits oneline mimeapps keyseq
              sonus bluez pactl zstd xcompression easytier prismlauncher
              learnharness linuxdeploy libgpg tauri localtime kalker syncthingtray
              adventofcode luciole cheatsheet screencast layerrules layerrule
              keepalive nixpak pgid poppler emph unticked preproc unspanned logfmt
            ''
          )
        );

        cspellConfig = (pkgs.formats.yaml { }).generate "cspell.yaml" {
          useGitignore = true;
          version = "0.2";
          language = "en";
          ignorePaths = [
            "assets/**/*"
            "**/*.patch"
            "src/modules/services/searxng/engines.json"
          ];
          ignoreWords = cspellWords;
        };

        toml = pkgs.formats.toml { };

        helixServers = lib.mapAttrs (
          _: server:
          {
            inherit (server) command;
          }
          // lib.optionalAttrs (server.arguments != [ ]) {
            args = server.arguments;
          }
          // lib.optionalAttrs (server.config != { }) {
            inherit (server) config;
          }
        ) config.languages.servers;

        helixLanguages = lib.mapAttrsToList (
          name: language:
          {
            inherit name;
            auto-format = language.auto-format;
          }
          // lib.optionalAttrs (language.servers != [ ]) {
            language-servers = language.servers;
          }
          // lib.optionalAttrs (language.formatter != null) {
            formatter = {
              inherit (language.formatter) command;
            }
            // lib.optionalAttrs (language.formatter.arguments != [ ]) {
              args = language.formatter.arguments;
            };
          }
        ) config.languages.languages;

        helixLanguagesToml = toml.generate "languages.toml" (
          lib.optionalAttrs (helixServers != { }) {
            language-server = helixServers;
          }
          // lib.optionalAttrs (helixLanguages != [ ]) {
            language = helixLanguages;
          }
        );

        nixfmtWrapped = pkgs.harasPackages.makeBubblewrapWrapper {
          name = "nixfmt";
          package = pkgs.nixfmt;
        };

        prettierWrapped = pkgs.harasPackages.makeBubblewrapWrapper {
          name = "prettier";
          package = pkgs.prettier;
          env.NODE_OPTIONS = "--jitless";
        };

        taploWrapped = pkgs.harasPackages.makeBubblewrapWrapper {
          name = "taplo";
          package = pkgs.taplo;
        };

        cspellWrapped = pkgs.harasPackages.makeBubblewrapWrapper {
          name = "cspell";
          package = pkgs.cspell;
        };

        shfmtWrapped = pkgs.harasPackages.makeBubblewrapWrapper {
          name = "shfmt";
          package = pkgs.shfmt;
        };

        tidyWrapped = pkgs.harasPackages.makeBubblewrapWrapper {
          name = "tidy";
          package = pkgs.html-tidy;
        };

        hxWrapped = pkgs.harasPackages.makeBubblewrapWrapper {
          name = "hx";
          package = pkgs.helix;
          nixpakModule.bubblewrap.sharePgid = true;
          files = {
            "~/.cache/helix" = {
              mode = "rw";
            };
            ".helix/languages.toml" = {
              mode = "ro";
              source = helixLanguagesToml;
            };
          };
        };
      in
      {
        name = "dot";

        packages = [
          pkgs.nil
          pkgs.nixos-facter
          pkgs.nixos-rebuild

          pkgs.github-cli
          pkgs.bashInteractive
          pkgs.helix
          pkgs.opencode
          pkgs.fd
          pkgs.ripgrep
          pkgs.fastmod
          pkgs.lazygit

          pkgs.bash-language-server
          pkgs.yaml-language-server
          pkgs.vscode-langservers-extracted
          pkgs.markdownlint-cli
          pkgs.markdown-link-check
          pkgs.marksman

          nixfmtWrapped
          prettierWrapped
          taploWrapped
          cspellWrapped
          shfmtWrapped
          tidyWrapped
          hxWrapped
        ];

        nushell = {
          enable = true;
          libraries = [ "src/cli/library" ];
        };

        file = {
          "cspell.yaml".bwrap.source = cspellConfig;
          ".prettierignore".bwrap.source = prettierIgnore;
        };

        direnv = {
          enable = true;
          extra = "dotenv_if_exists .env";
        };

        editorconfig = {
          enable = true;
          settings."*" = {
            end_of_line = "lf";
            charset = "utf-8";
            max_line_length = lineWidth;
            indent_style = "space";
            indent_size = indentWidth;
            tab_width = indentWidth;
            insert_final_newline = true;
            trim_trailing_whitespace = true;
          };
        };

        languages = {
          servers = {
            nil.command = "nil";

            bash-language-server = {
              command = "bash-language-server";
              arguments = [ "start" ];
            };

            taplo = {
              command = "taplo";
              arguments = [
                "lsp"
                "stdio"
              ];
            };

            yaml-language-server = {
              command = "yaml-language-server";
              arguments = [ "--stdio" ];
            };

            marksman = {
              command = "marksman";
              arguments = [ "server" ];
            };

            nu-lsp = {
              command = "nu";
              arguments = [ "--lsp" ];
            };

            vscode-json-language-server = {
              command = "vscode-json-language-server";
              arguments = [ "--stdio" ];
              config = {
                provideFormatter = true;
                format.enable = true;
                json.validate.enable = true;
              };
            };
          };

          languages = {
            nix = {
              servers = [ "nil" ];
              formatter = {
                command = lib.getExe pkgs.nixfmt;
                arguments = [
                  "--filename"
                  "%{buffer_name}"
                ];
              };
            };

            bash = {
              servers = [ "bash-language-server" ];
              formatter.command = lib.getExe pkgs.shfmt;
            };

            toml.servers = [ "taplo" ];

            yaml = {
              servers = [ "yaml-language-server" ];
              formatter = {
                command = lib.getExe pkgs.prettier;
                arguments = [
                  "--config"
                  (builtins.toString prettierConfig)
                  "--parser"
                  "yaml"
                ];
              };
            };

            json = {
              servers = [ "vscode-json-language-server" ];
              formatter = {
                command = lib.getExe pkgs.prettier;
                arguments = [
                  "--config"
                  (builtins.toString prettierConfig)
                  "--parser"
                  "json"
                ];
              };
            };

            markdown = {
              servers = [ "marksman" ];
              formatter = {
                command = lib.getExe pkgs.prettier;
                arguments = [
                  "--config"
                  (builtins.toString prettierConfig)
                  "--parser"
                  "markdown"
                ];
              };
            };

            xml.formatter = {
              command = lib.getExe pkgs.html-tidy;
              arguments = [
                "-xml"
                "-i"
              ];
            };

            nu.servers = [ "nu-lsp" ];
          };
        };

        cli.commands = {
          detect = {
            description =
              "Detect hardware for the current machine" + " and save the facter report in the repository.";
            packages = [
              pkgs.coreutils
              pkgs.nixos-facter
              prettierWrapped
            ];
            commands = ''
              mkdir -p assets/hardware
              sudo nixos-facter | prettier --parser json > "assets/hardware/$(hostname).json"
            '';
          };

          rebuild = {
            description = "<report|switch|boot> Rebuild the current machine.";
            packages = [
              pkgs.coreutils
              pkgs.nixos-rebuild
            ];
            commands = ''
              case "''${1:-}" in
                report) action=dry-build ;;
                switch|boot) action="$1" ;;
                *)
                  echo "usage: dev rebuild report|switch|boot" >&2
                  exit 1
                  ;;
              esac
              shift
              sudo --preserve-env=NIX_CONFIG \
                nixos-rebuild "$action" --flake "$PWD#$(cat /etc/hostname)" "$@"
            '';
          };

          why = {
            description = "<regex> [machine] Show why a machine depends on matching derivations.";
            packages = [
              pkgs.coreutils
              pkgs.gnugrep
            ];
            commands = ''
              regex="''${1:-}"
              if [ -z "$regex" ]; then
                echo "usage: dev why <regex> [machine]" >&2
                exit 1
              fi
              machine="''${2:-$(cat /etc/hostname)}"
              toplevel="$(nix path-info --derivation \
                "$PWD#nixosConfigurations.$machine.config.system.build.toplevel")"
              matches="$(nix-store --query --requisites "$toplevel" \
                | grep -E -- "$regex" || true)"
              if [ -z "$matches" ]; then
                echo "nothing in $machine matches $regex" >&2
                exit 1
              fi

              echo "== matches =="
              printf '%s\n' "$matches"
              echo
              echo "== why =="
              printf '%s\n' "$matches" | while IFS= read -r match; do
                echo "-- $match"
                # NOTE: why-depends fails for a match that is the toplevel itself
                nix why-depends --derivation "$toplevel" "$match" || true
              done
            '';
          };

          preview = {
            description = "<command...> Run the dot CLI against fake data.";
            packages = [ preview ];
            commands = ''
              dev-preview --parts ${cliParts} "$@"
            '';
          };

          resurrect = {
            description = "<regex> Restore a deleted module into src/resurrected.";
            commands = ''
              ${lib.getExe resurrect} "$@"
            '';
          };

          image = {
            description = "<machine> Build the offline installer image of a machine.";
            commands = ''
              image="''${1:+$1-image}"
              nix build "$PWD#lib.${system}.overlays.other.installer.''${image:-installer-image}"
            '';
          };

          installer = {
            description = "Run the stolon installer of this checkout (--help lists its commands).";
            commands = ''
              installer="$(nix build --no-link --print-out-paths \
                "$PWD#lib.${system}.overlays.other.installer.installer")"
              sudo \
                --preserve-env=STOLON_INSTALLER_DRY_RUN,STOLON_INSTALLER_FAKE \
                "$installer/bin/stolon-installer" \
                "$@"
            '';
          };
        };

        format.formatters = {
          nixfmt = {
            packages = [ nixfmtWrapped ];
            command = lib.getExe nixfmtWrapped;
            includes = [ "*.nix" ];
          };

          prettier = {
            packages = [ prettierWrapped ];
            command = lib.getExe prettierWrapped;
            options = [
              "--write"
              "--config"
              (builtins.toString prettierConfig)
            ];
            includes = [
              "*.json"
              "*.md"
              "*.yaml"
              "*.yml"
            ];
            excludes = [
              "flake.lock"
              "CHANGELOG.md"
              "LICENSE.md"
            ];
          };
        };

        check.checks = {
          preview = {
            packages = [
              pkgs.harasPackages.flake-root
              pkgs.nushell
            ];
            commands = ''
              nu src/dev/preview.nu --check --root "$PWD" --parts ${cliParts}
            '';
          };

          cspell = {
            packages = [ cspellWrapped ];
            commands = "cspell lint . --no-progress";
          };

          markdownlint = {
            packages = [ pkgs.markdownlint-cli ];
            commands = ''
              markdownlint \
                --config ${markdownlintConfig} \
                --ignore LICENSE.md \
                --ignore-path .gitignore \
                .
            '';
          };

          markdown-link-check = {
            packages = [
              pkgs.fd
              pkgs.markdown-link-check
            ];
            commands = ''
              if [ -z "''${NIX_BUILD_TOP:-}" ]; then
                fd --glob '*.md' . -0 | xargs -0 -r markdown-link-check \
                  --config ${markdownLinkCheckConfig} \
                  --quiet
              fi
            '';
          };

          nix-diagnostics = {
            packages = [
              pkgs.findutils
              pkgs.nil
            ];
            commands = ''
              # NOTE: nil exits 0 on warnings, so any output is a failure
              output="$(find . -name '*.nix' -type f -print0 \
                | xargs -0 -r -n 1 nil diagnostics 2>&1)" || {
                printf '%s\n' "$output" >&2
                exit 1
              }
              if [ -n "$output" ]; then
                printf '%s\n' "$output" >&2
                exit 1
              fi
            '';
          };
        };

        git = {
          enable = true;
          ignore = {
            templates = [ "Nix" ];
            patterns = ''
              # Repository

              .env
            '';
          };
          attributes = "* text=auto eol=lf";
        };

        license = {
          enable = true;
          spdx = "MIT";
          path = "LICENSE.md";
          attrs = {
            "<year>" = "2026";
            "<copyright holders>" = "github@haras-unicorn.net";
          };
        };

        workflows = {
          check = {
            on.pull_request = { };
            matrix.os = [
              "ubuntu-latest"
            ];
            installable = null;
            devShell = "default";
            jobName = "check";
            cachix = {
              name = "haras";
              extraPullNames = null;
              authToken = "\${{ secrets.CACHIX_AUTH_TOKEN }}";
            };
            steps = [
              {
                run = "nix flake check --max-jobs 1 --keep-going --show-trace";
              }
            ];
          };
        };
      };
  };
}
