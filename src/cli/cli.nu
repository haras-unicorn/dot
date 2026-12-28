use dot-cli

let version = r#'{{{DOT_CLI_VERSION}}}'# | from json

# Get help from the dot CLI
def main []: nothing -> nothing {
  exec nu -c $"(application file) --help"
}

# Get help from the dot CLI
def "main help" []: nothing -> nothing {
  exec nu -c $"(application file) --help"
}

# Get the name and version of the dot CLI
def "main version" [] {
  dot-cli action {
    dot-cli output "version" { name: (application name), version: $version }
  }
}

# Run a command with its result in JSON
def --wrapped "main json" [...arguments: string] {
  dot-cli rerun (application file) DOT_CLI_OUTPUT json ...$arguments
}

# Run a command with its result in YAML
def --wrapped "main yaml" [...arguments: string] {
  dot-cli rerun (application file) DOT_CLI_OUTPUT yaml ...$arguments
}

# Run a command with its result in TOML
def --wrapped "main toml" [...arguments: string] {
  dot-cli rerun (application file) DOT_CLI_OUTPUT toml ...$arguments
}

# Run a command that changes nothing and shows what it would change
def --wrapped "main dry-run" [...arguments: string] {
  dot-cli rerun (application file) DOT_CLI_CHANGES dry-run ...$arguments
}

# Run a command for a script: no questions, no log file, the log on stderr
def --wrapped "main script" [...arguments: string] {
  dot-cli rerun (application file) DOT_CLI_INTERACTION script ...$arguments
}

# NOTE: the help of the script lists every command whose name starts with its
# name, `dot`, as one of its commands, so the commands for the script itself
# are named apart from it

# The name of the script, like `dot`
def "application name" [] {
  application file | path basename
}

# The file of the script, which runs it again
def "application file" [] {
  $env.CURRENT_FILE
}
