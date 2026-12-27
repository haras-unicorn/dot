# Everything of the CLI that reaches the system outside of it, apart from gum,
# glow and mustache, which `dev preview` runs for real. The rest of `dot-cli`
# goes through these and nothing else, so that `dev preview` swaps this module
# for one that answers with fake data and runs the real commands against it.
#
# Each takes the id of its call site, which only the fake reads, to pick its
# answer.

export def read-file [
  id: string # The id of the call site, like "harness-config"
  path: string # The path of the file
]: nothing -> string {
  if not ($path | path exists) {
    return ""
  }

  open --raw $path
}

export def write-file [
  id: string # The id of the call site, like "harness-config-write"
  path: string # The path of the file
  content: string # What the file holds from then on
] {
  mkdir ($path | path dirname)
  $content | save --force $path
}

export def become [
  id: string # The id of the call site, like "harness-run"
  command: list<string> # The program and its arguments
] {
  exec ($command | first) ...($command | skip 1)
}
