# AGENTS.md

NixOS configuration flake built with `haraspkgs.lib.makeFlake` over the `src`
directory. Haraspkgs provides the `flake-parts` and `import-tree` plumbing.

## Structure

- `src/` — the flake module tree; `flake.nix` passes it to `makeFlake`
  - `machines/` — one file per machine; each registers a
    `self.nixosConfigurations.<name>` with `flake = true`
  - `modules/` — shared NixOS and home-manager modules, grouped by category:
    - `meta/` — defines the `dot.*` option interface the rest consumes
    - `critical/`, `desktop/`, `hardware/`, `nix/`, `programs/`, `sandbox/`,
      `services/` — module implementations
    - `hardware/facter.nix` — shared facter report and `nixpkgs.system` wiring
    - `critical/stolon.nix` — imports stolon (one encrypted btrfs disk on
      `dot.hardware.disk`, the root wiped on every boot, daily garbage
      collection); it is on for every machine except WSL ones, and each module
      adds what it needs kept to `stolon.keep`
    - `sandbox/mcps/` — fills `dot.ai.mcps`, the MCP servers that the harness
      modules read, and puts it in the `programs.mcp` registry that Claude Code
      and OpenCode consume, with the sandboxed git, filesystem, nix (with
      containers through `mcp-nix-podman`), web, and Path of Exile 2
      (`mcp-poe-2`, with the project writable and the network shared) MCP
      servers (all started through nushell wrappers), and the plan (`mcp-plan`
      on SQLite) MCP server, which only touches its own database and is not
      sandboxed; the web wrapper adds the domains of the project it starts in
      (see Harness config)
    - `ai/` — Claude Code and OpenCode home modules, which fill
      `dot.ai.harnesses` with the command line of each of their agents, the
      `harness/` part that adds `dot harness` to the CLI, and supporting AI
      services (`corm`, `jan`, `learnharness`, `piper`, `tesseract`,
      `whisper-cpp`); `jan` and `learnharness` run whole inside bwrap through
      the `jan-bwrap` and `learnharness-bwrap` packages of haraspkgs, with an
      empty home and only their own data folders, both get their tool and
      privacy settings merged into their `settings.json` on every start, Jan
      gets no MCP server but `web`, and LearnHarness gets a read-only workspace
      folder; `corm` also adds the memory MCP server (`mcp-semantic-memory` on
      SQLite, embedding through the corm embedding server), and it is switched
      off by `enabled` at the top of its file for now, because its models do not
      fit the offline images
  - `cli/` — the `dot` command (see CLI): `default.nix` builds it from its parts
    and installs it, `cli.nu` is the part it always has, `library/dot-cli/`
    holds the core of the parts and, in `project.nu`, the project config, and
    `preview/` the fake that `dev preview` runs it with
  - `resurrected/` — where `dev resurrect` puts a deleted module; it only exists
    while one is being brought back
  - `lib/` — `self.lib` helpers shared across the flake; `self.lib.ai` loads the
    global agent instructions, skills and agents from `assets/ai/` for the
    Claude Code and OpenCode modules (an agent is one markdown file in
    `assets/ai/agents/`, with TOML front matter for its description, whether it
    keeps or drops the default prompt of the harness, and optionally the MCP
    servers it gets on top of git, filesystem, nix and web; Claude Code gets an
    agent file for the ones that drop the default prompt and appends the prompt
    of the others, OpenCode gets an agent file for each), and the sizes and
    border colors niri and Umbriel share are in `self.lib.compositor`
  - `overlays/` — standalone packages, general wrappers, and overlays; each
    registers `self.overlays.overlays.<name>.value = final: prev: { … }` and is
    available as `pkgs.dotPackages.<name>` (namespace from `dev/default.nix`)
    - `installer.nix` — the stolon installer made from the machines: the
      installer, `installer-image`, and the offline `<machine>-image` of every
      stolon machine, all with the RTL88x2BU Wi-Fi driver from
      `lib/rtl88x2bu.nix`. They are all under one key, so they are in
      `self.lib.<system>.overlays.other.installer` and not in the packages of
      the flake, because the offline images build their machines while the flake
      is evaluated
    - `claude-code/` — overrides `claude-code` with the release manifest in
      `manifest.zst.json`, because nixpkgs lags behind the releases; replacing
      that file with the one from
      `downloads.claude.ai/claude-code-releases/<version>/` moves to a release
  - `dev/` — `default.nix` configures the haraspkgs dev shell and generates
    repository files (see below), and sets the supported systems
    (`x86_64-linux`, `aarch64-linux`) and the overlay namespace `dotPackages`,
    apart from the `harasPackages` that haraspkgs itself adds to `pkgs`;
    `resurrect.nu` is the script behind `dev resurrect`, and `preview.nu` the
    one behind `dev preview`
- `assets/` — static files referenced by modules (hardware reports, wallpapers,
  presets, and the global `AGENTS.md`, skill and agent files under `ai/`; every
  markdown file in `ai/skills/` is a skill named after the file)
- `.github/workflows/` — generated mirror for `check`; CI runs `nix flake check`
  on pull requests

Modules register themselves under `self.nixosModules.<name>.value` or
`self.homeModules.<name>.value`: `meta/` files declare the `dot.*` options,
everything else consumes them and defines the concrete NixOS or home-manager
configuration. Every `self.nixosModules.*` entry is included automatically, and
every `self.homeModules.*` entry becomes a home-manager shared module.

A module is self-contained: it does not set another program's options or mention
its module. Modules meet in the `dot.*` options (for example `dot.commands` and
`dot.desktop.layerrules`) and in `self.lib`.

Every keybind goes into `dot.desktop.keybinds` as `mods` and `key`, with either
a `command` to run or an `action` that the desktop environment does itself. Each
compositor module translates both into its own syntax, so the binds do not
depend on which compositor is in use.

Retired modules are deleted. Git history keeps them, and `dev resurrect` brings
one back.

### Packages and overlays

Overlays register `self.overlays.overlays.<name>.value`. With the default
`self = true` the result is available as `pkgs.dotPackages.<name>` in NixOS,
home-manager, and the dev shell. The haraspkgs packages and helpers, like
`writeNushellApplication`, are in `pkgs.harasPackages`. Set `flake = true` to
export the overlay as `flake.overlays.<name>`; only those overlays feed
`packages.<system>.<name>`, and a package also becomes `apps.<system>.<name>`
when its `meta` has both `mainProgram` and `description`.

Standalone packages, general-purpose tools, and reusable wrappers live in
`src/overlays/` (for example `utils` and `clipboard`). Overlay values are
evaluated outside the NixOS and home-manager module system, so they cannot read
`config`; they take what they need as arguments. A wrapper that depends on one
module's `config`, a host device, a service unit, or a session stays a local
binding in that module, like the MCP server sandboxes in
`modules/sandbox/mcps/`.

### Folders

Whatever dot itself keeps as config, cache or state goes under
`dot.folders.config`, `dot.folders.cache` and `dot.folders.state`, which are
`dot` under the XDG folders.

### Harness config

`~/.config/dot/harness.yml` holds what I set for a project without putting it in
the project. `projects` maps a folder, as a path relative to home, to any of
`harness`, `agent` and `web.domains`. A folder takes the entry of the nearest
folder at or above it that has one. `src/cli/library/dot-cli/project.nu` reads
it for `dot harness` and the web server wrapper. `dot harness config` changes
it, and `dot harness run` only saves a harness or agent that is not set yet.
Both rewrite the whole file, so comments in it are lost. It is outside every
sandbox, so agents cannot widen their own access.

### CLI

`dot` is one Nushell script made of parts. The owner of a command keeps a
`cli.nu`, its output templates and a `preview.toml` next to its module,
registers them in `self.lib.cli.parts.<name>` and
`self.lib.cli.previews.<name>`, and its module merges the part into
`dot.cli.parts.<name>` with what needs `config` or `pkgs`. `dot harness run`
runs an agent of a harness, taking each of the two from its arguments, the
project config, or a `gum` menu.

What every part holds to:

- a command runs through `dot-cli action`, and has no required positionals: what
  is missing comes from `dot-cli pick`, `pick-many` or `ask`
- it reaches the system only through `dot-cli external`, with a fixed call-site
  id on the same line, which `preview.toml` answers under `answers`
- it changes things only inside `dot-cli change`, which `dot dry-run` skips
- it shows only through `dot-cli output`, with a fixed tag and `<tag>.mustache`
  next to its `cli.nu`
- mustache values are JSON, read with `from json`; `preview.toml` fakes them
  under `variables`

The dev shell has `src/cli/library/` in `NU_LIB_DIRS`, and built scripts get it
from `self.lib.cli.libraries`.

## Style deviations

This repository is only my own NixOS configurations. It is not a product, a
library or a monorepo, and nobody else consumes it. So it strays from the
defaults in these ways, on purpose:

- **No mdbook in `docs/`.** There is no one to write documentation for, and the
  `dot.*` options are used only by the machines in this repository.
- **All Nix lives in `src/`, not `src/nix/`.** Nix is the whole repository, so a
  `nix` subfolder would add a level and separate nothing. `flake.nix` passes
  `./src` to `makeFlake`.
- **No tests.** Anything that needs tests belongs in another repository, as a
  package or a module with its own tests. What is left here is thin glue: small
  overlays and modules that wire other things together. These are hard to test
  on their own, so they are tested by hand after switching to the new
  configuration.
- **Magic values are allowed, but never repeated.** The whole repository is the
  configuration, so a literal like a port or a timeout is already the value
  wanted, and an option with one reader is only indirection. A value used once
  stays a literal. A value used in several places in one file is bound once in
  that file's `let`. A value used in several files is defined once in `src/lib/`
  and read through `selfLib`.

## Development

Enter the development shell with `nix develop` (or `direnv` via `.envrc`). It
provides the `dev` command (a bash CLI from haraspkgs; `dev -h` lists
everything):

- `dev format` — format the repository with treefmt (`nixfmt` + `prettier`)
- `dev check` — run cspell, markdownlint, markdown-link-check, nil diagnostics
  and `dev preview --check` in the checkout
- `dev preview <command...>` — run `dot` from the working tree against the fake
  data of the parts, without building it and without touching anything;
  `--check` checks that every call site has an answer and every output a
  template
- `nix flake check` — build the same checks as `dev check` plus the format,
  generated-workflow, and `nix-unit` checks; CI runs this on pull requests.
  Markdown link checks are skipped inside the Nix build sandbox.
- `dev rebuild report|switch|boot` — `nixos-rebuild` for the current host
  (hostname read from `/etc/hostname`), with `NIX_CONFIG` kept through `sudo`
- `dev why <regex> [machine]` — list the derivations of a machine (default: the
  current host) whose names match the regex, then print why the machine depends
  on each one; nothing is built
- `dev detect` — run `nixos-facter` and save the hardware report to
  `assets/hardware/<hostname>.json`
- `dev image [machine]` — build `installer-image`, or the offline
  `<machine>-image`
- `dev installer [command]` — run the stolon installer of the checkout as root;
  without a command it opens the menu, and `install <machine> --yes-wipe-disk`
  writes a machine onto its disk
- `dev resurrect <regex>` — restore a deleted module from git history into
  `src/resurrected/`; a gum prompt picks one when several paths match. Nothing
  is added to git, so the flake ignores the module until it is

`.gitignore`, `.gitattributes`, `.github/workflows/*.yaml`, and `LICENSE.md` are
generated by the dev shell. Commit their mirrors; the dev module is the source
of truth. `.envrc` is committed and is not regenerated on shell entry. The
CSpell, EditorConfig, and Prettier-ignore configs are generated in the Nix store
and bound into the sandboxed tools, so they are not committed. The `hx` wrapper
receives a generated `.helix/languages.toml`.
