# AGENTS.md

NixOS configuration flake built with `haraspkgs.lib.makeFlake` over the `src`
directory. Haraspkgs provides the `flake-parts` and `import-tree` plumbing.

## Structure

- `src/` — the flake module tree
  - `machines/` — one file per machine
  - `modules/` — NixOS and home-manager modules, grouped by category; `meta/`
    declares the `dot.*` options and the rest implements them
  - `overlays/` — standalone packages, general wrappers and overlays
  - `lib/` — `self.lib` helpers shared across the flake
  - `cli/` — the `dot` command (see CLI)
  - `dev/` — the dev shell, the `dev` commands and the generated files
  - `resurrected/` — only exists while `dev resurrect` brings a module back
- `assets/` — static files used by modules, including the global agent
  instructions, skills and agents under `ai/`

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

The root is wiped on every boot (stolon), so a module adds what it needs kept to
`stolon.keep`.

Retired modules are deleted. Git history keeps them, and `dev resurrect` brings
one back.

### Packages and overlays

Overlays register `self.overlays.overlays.<name>.value` and are available as
`pkgs.dotPackages.<name>`. The haraspkgs packages and helpers are in
`pkgs.harasPackages`.

Standalone packages, general-purpose tools, and reusable wrappers live in
`src/overlays/`. Overlay values are evaluated outside the NixOS and home-manager
module system, so they cannot read `config`; they take what they need as
arguments. A wrapper that depends on one module's `config`, a host device, a
service unit, or a session stays a local binding in that module, like the MCP
server sandboxes in `modules/sandbox/mcps/`.

### Folders

Whatever dot itself keeps as config, cache or state goes under
`dot.folders.config`, `dot.folders.cache` and `dot.folders.state`, which are
`dot` under the XDG folders.

### Harness config

`~/.config/dot/harness.yml` holds what I set for a project without putting it in
the project, like its agent and allowed web domains. `dot harness config`
changes it. It is outside every sandbox, so agents cannot widen their own
access.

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

- `dev format` — format the repository
- `dev check` — run the checks in the checkout
- `dev preview <command...>` — run `dot` from the working tree against fake
  data, without touching anything
- `dev rebuild report|switch|boot` — rebuild the current machine

Pull requests are checked by the workflows in `.github/workflows/`. The dev
shell must not import from derivation, which `dev check-ifd` verifies.

Some repository files are generated by the dev shell, like the workflows and
`.gitignore`. Commit them, but change them in `src/dev/`. Tool configs that need
no repository file are not committed.
