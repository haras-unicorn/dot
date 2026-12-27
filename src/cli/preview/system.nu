# The fake of `dot-cli/system.nu` that `dev preview` runs the CLI with: every
# call gets the answer of its id from the `preview.toml` of its part, which
# `dev preview` hands it in DOT_CLI_PREVIEW_ANSWERS. It touches nothing.

# What the answer says the file holds, in `stdout`
export def read-file [
  id: string # The id of the call site, like "harness-config"
  path: string # The path of the file
]: nothing -> string {
  (answer $id).stdout? | default ""
}

# Writes nothing
export def write-file [
  id: string # The id of the call site, like "harness-config-write"
  path: string # The path of the file
  content: string # What the file would hold
] {
  answer $id | ignore
}

# Says what would take over the terminal
export def become [
  id: string # The id of the call site, like "harness-run"
  command: list<string> # The program and its arguments
] {
  answer $id | ignore
  print $"\(preview\) this would take over here: ($command | str join ' ')"
}

def answer [id: string]: nothing -> record {
  let answer = open $env.DOT_CLI_PREVIEW_ANSWERS | get --optional $id
  if $answer == null {
    error make {
      msg: (
        $"The preview has no answer for ($id); add one to the"
        + " preview.toml of its part"
      )
    }
  }
  $answer
}
