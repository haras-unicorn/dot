---
name: nushell-style
description:
  Use before writing, editing or reviewing Nushell code (.nu files and Nushell
  inline in Nix), on my own projects. My three kinds of scripts (wrappers, tasks
  and jobs) and how each takes input, stops, fails, prints output and logs.
---

# Nushell style

This adds to `coding-style`, which applies too. It is my style, for my projects.
On a project that is not mine, follow that project's own style.

## Kinds of scripts

Decide the kind first, because it says how much engineering the script gets.
Ideally nothing long-running is written in Nushell, but sometimes it has to be.

- **Wrapper**: takes input and calls a program in a slightly more automated way,
  and that is all. As little engineering as possible: the program reports its
  own errors. End with `exec` where you can. Only the rules under Every script
  apply.
- **Task**: a one-off job, run by hand or on a timer. It gets the full
  engineering: everything in this file. When a program fails, the task fails and
  the error shows the way the program printed it.
- **Job**: long-running. Everything a task does, and it also catches as much as
  it can (see Failures in jobs).

## Every script

### Input

Ask the person with [gum](https://github.com/charmbracelet/gum), always. In a
terminal every argument is optional. Take a value from the first of these that
has it:

1. the argument,
2. the environment variable `<COMMAND>_<ARGUMENT>`, in upper case with `_` for
   `-`,
3. the config file, in a script that has one,
4. a gum prompt.

```nu
let name = $name
  | default ($env | get --optional DEPLOY_NAME)
  | default { gum input --header "Name" | str trim }
```

Without a terminal there is nobody to ask, so fail and name the argument and the
variable that are missing.

A `def --wrapped` command puts flags into its optional parameters. So when a
script passes arguments on, take `...args` and split them yourself.

### Stopping

Ctrl+c and its friends end the script at once. `try` also catches a program that
was interrupted, so a `catch` never carries on after one. The exit codes of an
interrupted program are 130 and 143, or a negative number when the signal killed
it. gum exits with 130 when the person presses ctrl+c.

The simplest `catch` passes the code on:

```nu
try {
  gum choose ...$choices | str trim
} catch {|error|
  exit $error.exit_code
}
```

### Shared code

Code that more than one script needs is a module in a library folder, usually
`src/nu/`, and a script brings it in by name, with `use name.nu *`. The dev
shell and the Nix package point at the same folder, so that it works both in the
editor, through the language server, and in the built script. With haraspkgs:

- for the dev shell, `nushell.libraries` next to `nushell.enable`, relative to
  the repository root, which puts it in `NU_LIB_DIRS`,
- for the package, the `libraries` argument of `writeNushellApplication`, as a
  Nix path.

## Tasks and jobs

### The outside world

Put input, output and every external command in functions of their own, apart
from the logic. Each can be told to return made-up data, so that the script can
be tried and previewed without doing anything. The script takes `--mock`, or
`<COMMAND>_MOCK=true`.

### Progress

Show slow steps with `gum spin`, only in a terminal. It runs a program, not a
Nushell closure.

### Output

- In a terminal, write Markdown and render it with
  [glow](https://github.com/charmbracelet/glow). Do not `return` what glow
  prints, because it then gets a pipe instead of the terminal.
- Otherwise, print data as JSON, TOML or YAML.

`--format json|toml|yaml` or `<COMMAND>_FORMAT` picks the data format, also in a
terminal. Without it the default outside a terminal is JSON. Check for a
terminal with `is-terminal --stdout`, and `--stdin` for prompts.

### Logging

Always log. In a terminal the log goes to
`$XDG_STATE_HOME/<command>/<command>.log` (`~/.local/state` when the variable is
not set), so it does not mix with the output. Otherwise it goes to stderr. One
event is one [logfmt](https://brandur.org/logfmt) line:

```text
time=2026-01-01T12:00:00+01:00 level=info msg="copied files" count=3
```

## Failures in jobs

A job keeps running through everything that is not fatal. It runs programs with
`complete`, reads what they printed, and reports each error in the log format,
not as the raw output of the program.

A fatal error is caught too. Check that it really is the fatal one, report it
the same way, and exit with a failure.
