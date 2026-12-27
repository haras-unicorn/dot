# The core of the `dot` CLI, which its parts build on with `use dot-cli`. A
# command is one action, whose body runs through `dot-cli action`: it reads and
# writes with `dot-cli external`, changes with `dot-cli change`, which a dry run
# skips, shows with `dot-cli output` and asks for what is missing with
# `dot-cli pick`, `dot-cli pick-many` and `dot-cli ask`.
#
# The modes are environment variables, which the commands that enter a mode
# set with `dot-cli rerun`:
#
# - `DOT_CLI_OUTPUT`: `text` (the default), `json`, `yaml` or `toml`
# - `DOT_CLI_CHANGES`: `apply` (the default) or `dry-run`
# - `DOT_CLI_INTERACTION`: `terminal` (the default) or `script`, for no prompts
#   and no log file, with the log lines on stderr instead
#
# Every command that reaches outside of the CLI is named `external <command>`
# and takes the id of its call site first, a fixed string that no data makes.
# `dev preview` picks its fake answer by it: it swaps `system.nu`, through which
# all of them reach the system, for a fake, and `dev check` checks that it has
# an answer for every id.

use system.nu

# NOTE: the message of the error that stops the CLI, by which every catch
# finds it again, also inside the error of a closure that wraps it; a const
# comes before its first use in Nushell
const stopped = "Stopped by Ctrl+C"

# Runs the body of a command as one action. When the body fails, it says what
# went wrong and where the whole log is, and exits with 1.
export def action [
  body: closure # What the command does
] {
  open-log
  # NOTE: after Ctrl+C stopped a program, the first catch around it is stopped
  # too, before its body runs, so the outer catch takes what the inner one
  # could not
  try {
    try {
      do --env $body | ignore
    } catch {|error|
      exit-on-interrupt $error
      fail $error
    }
  } catch {|error|
    exit-on-interrupt $error
    fail $error
  }
}

# Raises the error that ends the CLI when the person pressed Ctrl+C. Every
# catch of the CLI starts with it, because Nushell raises Ctrl+C as an error
# that a catch would take for a failure of what it tried, and go on.
export def stop-on-interrupt [
  error: record # The error a catch got
] {
  if (interrupted $error) {
    error make { msg: $stopped }
  }
}

# Makes one change, which a dry run only shows, as the output `dry-run`.
export def --env change [
  what: string # The change, like "Saving the project config"
  make: closure # What makes it, which returns what the command needs of it
] {
  if (mode).changes == "dry-run" {
    log $"Dry run, skipped: ($what)"
    output "dry-run" { change: $what }
    return null
  }

  log $"($what)..."
  let result = do --env $make
  log $"($what): done"
  $result
}

# Shows one thing a command found. In the text mode, the template of its tag
# makes Markdown of the record, which glow shows in the terminal; elsewhere,
# like in a pipe, the Markdown is shown as it is. The other output modes show
# the record with its tag.
#
# The tag is a fixed string like the id of a call site, and its template is
# `<tag>.mustache` in DOT_CLI_TEMPLATES, which `dev check` checks is there.
export def output [
  tag: string # The tag of the output, like "harness-config"
  record: record # What it shows
] {
  log --fields { tag: $tag } ($record | to json --raw)
  let mode = (mode).output
  if $mode == "text" {
    show-output $tag $record
  } else {
    let tagged = { tag: $tag, record: $record }
    print (match $mode {
      "json" => ($tagged | to json --raw)
      "yaml" => $"---\n($tagged | to yaml)"
      _ => ({ output: [$tagged] } | to toml)
    })
  }
}

# What a file holds, empty when there is none.
export def "external read" [
  id: string # The id of the call site, like "harness-config"
  what: string # What the read does, like "Reading the project config"
  path: string # The path of the file
]: nothing -> string {
  log --fields { call: $id } $"($what)..."
  system read-file $id $path
}

# Replaces what a file holds, and makes its folder when there is none.
export def "external write" [
  id: string # The id of the call site, like "harness-config-write"
  what: string # What the write does, like "Writing the project config"
  path: string # The path of the file
  content: string # What the file holds from then on
] {
  log --fields { call: $id } $"($what)..."
  system write-file $id $path $content
}

# Hands the process over to a program, which ends the CLI, so it is the last
# thing a command does.
export def "external become" [
  id: string # The id of the call site, like "harness-run"
  what: string # What the program does, like "Starting claude-code"
  command: list<string> # The program and its arguments
] {
  log --fields { call: $id } $"($what)..."
  # NOTE: the program may run the CLI itself, which should then start its own
  # log and use its own templates
  hide-env --ignore-errors DOT_CLI_LOG DOT_CLI_TEMPLATES
  system become $id $command
}

# One of the options: the value the person gave, the only option there is, or
# picked through gum.
export def pick [
  what: string # What to pick, like "harness"
  options: list<string> # What there is to pick from
  --value: string # What the person gave
]: nothing -> string {
  if $value != null {
    if $value in $options {
      return $value
    }
    error make {
      msg: (
        $"There is no ($what) ($value); there is"
        + $" ($options | str join ', ')"
      )
    }
  }

  if ($options | is-empty) {
    error make { msg: $"There is no ($what) to pick" }
  }
  if ($options | length) == 1 {
    return ($options | first)
  }
  refuse-no-terminal $"the ($what)"
  prompt { ^gum choose --header $"Pick the ($what):" ...$options }
}

# Any number of the options: the values the person gave, or picked through gum.
export def pick-many [
  what: string # What to pick, like "domains to remove"
  options: list<string> # What there is to pick from
  --values: list<string> = [] # What the person gave
]: nothing -> list<string> {
  if ($values | is-not-empty) {
    let unknown = $values | where {|value| $value not-in $options }
    if ($unknown | is-not-empty) {
      error make {
        msg: (
          $"Not among the ($what): ($unknown | str join ', '); there is"
          + $" ($options | str join ', ')"
        )
      }
    }
    return $values
  }

  refuse-no-terminal $"the ($what)"
  prompt { ^gum choose --no-limit --header $"Pick the ($what):" ...$options }
    | lines
}

# Text, either what the person gave or typed into gum.
export def ask [
  what: string # What to ask for, like "domains separated by spaces"
  --value: string # What the person gave
]: nothing -> string {
  if $value != null {
    return $value
  }

  refuse-no-terminal $what
  prompt { ^gum input --placeholder $what }
}

# Writes one line in logfmt, to stderr in script mode and to the log file of
# the run otherwise.
export def log [
  message: string # What happened
  --level: string = "info" # How bad it is, `info` or `error`
  --fields: record = {} # More about it, like the id of a call site
] {
  let time = date now | format date "%Y-%m-%dT%H:%M:%S%.3f%:z"
  let line = logfmt (
    { time: $time, level: $level, msg: $message } | merge $fields
  )

  if (script) {
    print -e $line
  } else if $env.DOT_CLI_LOG? != null {
    $"($line)\n" | save --append $env.DOT_CLI_LOG
  }
}

# The modes of the run, from their environment variables, which fail when they
# hold a value that is no mode.
export def mode []: nothing -> record {
  {
    output: (choose DOT_CLI_OUTPUT [text json yaml toml])
    changes: (choose DOT_CLI_CHANGES [apply dry-run])
    interaction: (choose DOT_CLI_INTERACTION [terminal script])
  }
}

# Runs the script again with one mode set, for the commands that enter a mode,
# like `dot json`. It fails when the mode is set to something else already.
export def rerun [
  script: string # The script to run again
  variable: string # The variable of the mode, like DOT_CLI_OUTPUT
  value: string # The value of the mode, like json
  ...arguments: string # The rest of the command line
] {
  let current = $env | get --optional $variable
  if $current != null and $current != $value {
    error make {
      msg: $"($variable) is ($current) already, so it cannot be ($value) too"
    }
  }

  with-env { ($variable): $value } {
    exec $script ...$arguments
  }
}

def interrupted [error: record]: nothing -> bool {
  let debug = $error.debug? | default ""
  ($debug | str contains "Interrupted {") or ($debug | str contains $stopped)
}

# The catch of `dot-cli action`, which no other catch is around, so it exits
def exit-on-interrupt [error: record] {
  if (interrupted $error) {
    print -e $stopped
    exit 130
  }
}

def fail [error: record] {
  report $error
  exit 1
}

# NOTE: in script mode the log line on stderr says what failed already
def report [error: record] {
  let message = $error.msg? | default "something went wrong"
  log --level error $"Failed: ($message)"
  $error.rendered?
    | default ""
    | ansi strip
    | lines
    | each {|line| log --level error $line }
    | ignore

  if not (script) {
    show-problem "failed" { message: $message, log: $env.DOT_CLI_LOG? }
  }
}

# Runs gum and returns what the person answered
#
# NOTE: gum reads Ctrl+C as a key and exits with 130, so no signal reaches
# Nushell and it is turned into the interrupt here
def prompt [program: closure]: nothing -> string {
  try {
    do $program | str trim
  } catch {|error|
    if $error.exit_code? == 130 {
      error make { msg: $stopped }
    }
    stop-on-interrupt $error
    error make { msg: $"gum failed: ($error.msg)" }
  }
}

def refuse-no-terminal [what: string] {
  if not (interactive) {
    error make { msg: $"Missing ($what): pass it as an argument" }
  }
}

def interactive []: nothing -> bool {
  not (script) and (is-terminal --stdin) and (is-terminal --stderr)
}

def script []: nothing -> bool {
  $env.DOT_CLI_INTERACTION? == "script"
}

def choose [variable: string, values: list<string>]: nothing -> string {
  let value = $env | get --optional $variable | default ($values | first)
  if $value not-in $values {
    error make {
      msg: (
        $"($variable) is ($value), but it can only be one of"
        + $" ($values | str join ', ')"
      )
    }
  }
  $value
}

# NOTE: glow styles only what goes to a terminal, so it gets the terminal
# itself, as a program that is no last statement and whose output goes into no
# pipe
def show-output [tag: string, record: record] {
  let markdown = markdown $tag $record
  if (is-terminal --stdout) {
    $markdown | ^glow -
    null
  } else {
    print $"($markdown)\n"
  }
}

# Shows on stderr what went wrong, like an output
#
# NOTE: glow styles only what it writes to a terminal, so its stdout is the
# terminal of stderr
def show-problem [tag: string, record: record] {
  let markdown = markdown $tag $record
  if (is-terminal --stderr) {
    $markdown | ^glow - o> /dev/stderr
  } else {
    print -e $"($markdown)\n"
  }
}

# The Markdown the template of a tag makes of a record
def markdown [tag: string, record: record]: nothing -> string {
  let directory = $env.DOT_CLI_TEMPLATES? | default ""
  let template = $directory | path join $"($tag).mustache"
  if $directory == "" or not ($template | path exists) {
    error make { msg: $"There is no template for ($tag)" }
  }
  $record | to json | ^mustache $template | str trim
}

def --env open-log [] {
  if (script) or $env.DOT_CLI_LOG? != null {
    return
  }

  let directory = $env.XDG_STATE_HOME?
    | default ($env.HOME | path join ".local" "state")
    | path join "dot"
  mkdir $directory

  let name = $"(date now | format date '%Y-%m-%dT%H-%M-%S')-($nu.pid).log"
  $env.DOT_CLI_LOG = $directory | path join $name
}

# One line of logfmt, with the values quoted where they need it
def logfmt [fields: record]: nothing -> string {
  $fields
    | items {|name, value|
        let text = if ($value | describe) == "string" {
          $value
        } else {
          $value | to json --raw
        }
        let quoted = if $text =~ '^$|[\s="\\]' {
          $text | to json --raw
        } else {
          $text
        }
        $"($name)=($quoted)"
      }
    | str join " "
}
