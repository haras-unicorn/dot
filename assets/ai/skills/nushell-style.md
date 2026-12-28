---
name: nushell-style
description:
  Use before writing, editing or reviewing Nushell code (.nu files and Nushell
  inline in Nix), on my own projects. My three kinds of scripts (wrappers, tasks
  and jobs), how each takes input, stops, fails, prints output and logs, and how
  a project's CLI is put together.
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

A task that a person runs is a command of the project's CLI (see The CLI), when
the project has one or has enough of them to be worth one.

## Every script

### Input

Ask the person with [gum](https://github.com/charmbracelet/gum), always. In a
terminal every argument is optional. Take a value from the first of these that
has it:

1. the argument,
2. the config file, in a script that has one,
3. a gum prompt.

There is no environment variable per argument. Environment variables are for
modes and settings of the whole script.

Without a terminal there is nobody to ask, so fail and name the argument that is
missing.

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

Every way out of the script, to a program or a file, goes through one module,
`system.nu`, apart from the logic. A preview swaps that module for a fake that
answers with made-up data, so that the real script can be tried without doing
anything. Each call takes a fixed id first, which picks its answer, and a check
makes sure that every id has one. There is no `--mock`.

Every change goes through one function, so that a dry run can show it instead of
making it.

### Progress

Show slow steps with `gum spin`, only in a terminal. It runs a program, not a
Nushell closure.

### Output

A result is a record with a fixed tag. In the text mode, the mustache template
of the tag makes Markdown of it, which
[glow](https://github.com/charmbracelet/glow) renders in a terminal and which
goes as it is into a pipe. Do not `return` what glow prints, because it then
gets a pipe instead of the terminal.

The other modes print the record as JSON, TOML or YAML.

### Logging

Always log. The terminal only shows results and failures, so the log goes to a
file of its own for each run, in the state folder. A script run by another
program logs to stderr instead. One event is one
[logfmt](https://brandur.org/logfmt) line:

```text
time=2026-01-01T12:00:00+01:00 level=info msg="copied files" count=3
```

## The CLI

A project has at most one CLI, made of parts, so that every command takes input,
prints and fails the same way. Copy the core of one that exists, from `dot` or
`tower-of-ha`, and do not write it again.

- A part is a `cli.nu` with its output templates and a `preview.toml`, next to
  the module that owns the commands.
- The core runs a command as one action, and gives it the prompts, the outputs,
  the log, the changes and the ways out.
- A mode is a command in front of another one, like `dot json ...` or
  `dot dry-run ...`, and not a flag of every command. Script mode asks nothing.
- The dev shell previews the CLI from the working tree, against the fakes.

## Failures in jobs

A job keeps running through everything that is not fatal. It runs programs with
`complete`, reads what they printed, and reports each error in the log format,
not as the raw output of the program.

A fatal error is caught too. Check that it really is the fatal one, report it
the same way, and exit with a failure.
