const domain_pattern = '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+([a-z]{2,63}|xn--[a-z0-9-]{1,59})$'

# Allow a domain for the web MCP server in the project of the current directory
def main [
  domain?: string # A domain like example.com, subdomains are allowed too
] {
  let config = r#'{{{config}}}'#

  let cwd = $env.PWD | path expand
  let home = $env.HOME | path expand

  if $cwd == $home {
    fail "this is the home directory, go to a project"
  }
  if not (is-below $cwd $home) {
    fail "this is not in the home directory, go to a project"
  }
  let projects = $env.XDG_PROJECTS_DIR? | default ""
  if $projects == "" {
    fail "XDG_PROJECTS_DIR is not set"
  }
  let projects = $projects | path expand
  if $cwd != $projects and not (is-below $cwd $projects) {
    fail $"this is not in ($projects), go to a project"
  }
  if $cwd == $projects {
    fail "this is the projects directory itself, go to a project"
  }

  if $domain == null {
    fail "pass the domain to allow as the first argument"
  }
  let domain = $domain | str lowercase
  if not ($domain =~ $domain_pattern) {
    fail $"'($domain)' is not a domain like example.com"
  }

  let project = $cwd | path split | skip ($home | path split | length)
    | str join "-"
  add-domain $config $project $domain
}

def add-domain [config: path, project: string, domain: string] {
  let current = if ($config | path exists) { open $config } else { {} }
  let allowed = $current
    | get --optional projects
    | default {}
    | get --optional $project
    | default {}
    | get --optional domains
    | default []

  if $domain in $allowed {
    print $"($domain) is already allowed in ($project)"
    return
  }

  mkdir ($config | path dirname)
  $current
    | upsert ([projects $project domains] | into cell-path) ($allowed | append $domain)
    | to toml
    | save --force $config

  print $"($domain) is now allowed in ($project)"
}

def is-below [path: path, parent: path]: nothing -> bool {
  let path_parts = $path | path split
  let parent_parts = $parent | path split
  let parent_length = $parent_parts | length

  let is_longer = ($path_parts | length) > $parent_length
  let starts_with_parent = ($path_parts | take $parent_length) == $parent_parts

  $is_longer and $starts_with_parent
}

def fail [message: string] {
  print --stderr $"mcp-server-web-config: ($message)"
  exit 1
}
