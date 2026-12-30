use dot-cli
use dot-cli/project.nu *

let harnesses = r#'{{{DOT_CLI_HARNESSES}}}'# | from json
let harness_config_file = r#'{{{DOT_CLI_HARNESS_CONFIG}}}'# | from json

# Run AI coding harnesses and set them up per project
def "main harness" []: nothing -> nothing {
  exec nu -c $"(application file) harness --help"
}

# Run an agent of a harness, passing the rest of the arguments on to it
def --wrapped "main harness run" [...arguments: string] {
  dot-cli action {
    let config = read-harness-config
    let project = project-entry $config

    # NOTE: not optional parameters, because a wrapped command puts a flag like
    # --resume into the first one
    let names = $arguments
      | take 2
      | take while {|argument| not ($argument | str starts-with "-") }
    let passed = $arguments | skip ($names | length)

    let harness = (
      dot-cli pick "harness" ($harnesses | columns)
        --value ($names.0? | default $project.harness?)
    )
    let agents = $harnesses | get $harness | get agents
    let agent = (
      dot-cli pick "agent" ($agents | columns)
        --value ($names.1? | default $project.agent?)
    )

    save-unset-settings $config { harness: $harness, agent: $agent }

    let command = ($agents | get $agent) ++ $passed
    let what = $"Starting ($harness) with the ($agent) agent"
    dot-cli change $what {
      dot-cli external become "harness-run" $what $command
    }
  }
}

# Show or change what is set for the project of the current folder
def "main harness config" [
  action?: string # show, set or unset
  key?: string # harness, agent or web.domains
  ...values: string # What to set, or the domains to unset
] {
  dot-cli action {
    let folder = project-folder
    if $folder == null {
      error make { msg: "A project is a folder below home, go to one" }
    }

    let action = dot-cli pick "action" [show set unset] --value $action
    let config = read-harness-config

    let config = if $action == "show" {
      $config
    } else {
      let key = dot-cli pick "key" [harness agent web.domains] --value $key
      let changed = if $action == "set" {
        set-setting $config $folder $key $values
      } else {
        unset-setting $config $folder $key $values
      }
      write-harness-config $changed
      $changed
    }

    dot-cli output "harness-config" (describe-project $config $folder)
  }
}

def read-harness-config []: nothing -> record {
  (dot-cli external read "harness-config" "Reading the harness config"
    $harness_config_file)
    | from yaml
    | default {}
}

# NOTE: the whole file is written again, so comments in it are lost
def write-harness-config [config: record] {
  dot-cli change $"Saving ($harness_config_file)" {
    (dot-cli external write "harness-config-write"
      "Writing the harness config" $harness_config_file ($config | to yaml))
  }
}

# Saves what the project of the current folder has not set yet. What it has
# stays, so that another harness or agent given to a run holds for that run only
def save-unset-settings [config: record, used: record] {
  let folder = project-folder
  if $folder == null {
    return
  }

  let entry = project-entry-of $config $folder
  if $entry.harness? != null and $entry.agent? != null {
    return
  }

  # NOTE: what the entry has wins over what this run uses
  write-harness-config (with-entry $config $folder ($used | merge $entry))
}

def describe-project [config: record, folder: string]: nothing -> record {
  let source = source-folder $config $folder
  if $source == null {
    return { folder: $folder, entry: {} }
  }

  {
    folder: $folder
    from: $source
    inherited: ($source != $folder)
    entry: ($config.projects | get $source)
  }
}

def set-setting [
  config: record
  folder: string
  key: string
  values: list<string>
]: nothing -> record {
  # NOTE: a folder without its own entry starts from the one that applies to it,
  # so that a change here does not drop what a folder above has set
  let entry = project-entry-of $config $folder

  let entry = match $key {
    "harness" => {
      let choices = $harnesses | columns
      $entry | upsert harness (one-value $values "harness" $choices)
    }
    "agent" => {
      let choices = $harnesses
        | values
        | each {|harness| $harness.agents | columns }
        | flatten
        | uniq
      $entry | upsert agent (one-value $values "agent" $choices)
    }
    "web.domains" => {
      let added = if ($values | is-not-empty) {
        $values
      } else {
        dot-cli ask "domains to allow, separated by spaces"
          | split row --regex '\s+'
          | compact --empty
      }
      let allowed = $entry.web?.domains? | default []
      $entry | upsert web.domains ($allowed | append (to-domains $added) | uniq)
    }
  }

  with-entry $config $folder $entry
}

def unset-setting [
  config: record
  folder: string
  key: string
  values: list<string>
]: nothing -> record {
  let entry = $config.projects? | default {} | get --optional $folder
  if $entry == null {
    error make { msg: $"($folder) has no entry of its own to unset from" }
  }

  let entry = if $key == "web.domains" {
    let allowed = $entry.web?.domains? | default []
    if ($allowed | is-empty) {
      error make { msg: $"($folder) allows no domains" }
    }

    let removed = (
      dot-cli pick-many "domains to remove" $allowed --values $values
    )
    let kept = $allowed | where {|domain| $domain not-in $removed }
    if ($kept | is-empty) {
      $entry | reject web
    } else {
      $entry | upsert web.domains $kept
    }
  } else {
    $entry | reject --optional $key
  }

  with-entry $config $folder $entry
}

def one-value [
  values: list<string>
  setting: string
  choices: list<string>
]: nothing -> string {
  if ($values | length) > 1 {
    error make { msg: $"($setting) takes one value" }
  }

  dot-cli pick $setting $choices --value $values.0?
}

def to-domains [values: list<string>]: nothing -> list<string> {
  let pattern = '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+([a-z]{2,63}|xn--[a-z0-9-]{1,59})$'
  let domains = $values | str lowercase

  let invalid = $domains | where {|domain| $domain !~ $pattern }
  if ($invalid | is-not-empty) {
    error make {
      msg: $"Not a domain like example.com: ($invalid | str join ', ')"
    }
  }

  $domains
}

# An empty entry goes away, so that the one of a folder above applies again
def with-entry [
  config: record
  folder: string
  entry: record
]: nothing -> record {
  let projects = $config.projects? | default {}
  let projects = if ($entry | is-empty) {
    $projects | reject --optional $folder
  } else {
    $projects | upsert $folder $entry
  }

  $config | upsert projects $projects
}
