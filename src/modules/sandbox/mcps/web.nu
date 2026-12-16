def --wrapped main [...rest] {
  let server = r#'{{{server}}}'#
  let sandbox = r#'{{{sandbox}}}'# | from json
  let base_domains = r#'{{{domains}}}'# | from json
  let config = r#'{{{config}}}'#

  let project = project-name ($env.PWD | path expand) ($env.HOME | path expand)
  let domains = $base_domains | append (project-domains $config $project)

  let args = $sandbox
    | append ["--setenv" "MCP_WEB_ALLOW_DOMAINS" ($domains | str join ",")]
    | append $server
    | append $rest

  exec bwrap ...$args
}

# The name of a project is its path in the home directory with dashes for
# slashes. Anything outside the home directory or the home directory itself is
# no project.
def project-name [cwd: path, home: path]: nothing -> string {
  let cwd_parts = $cwd | path split
  let home_parts = $home | path split
  let home_length = $home_parts | length
  let is_longer = ($cwd_parts | length) > $home_length
  let starts_with_home = ($cwd_parts | take $home_length) == $home_parts

  if not ($is_longer and $starts_with_home) {
    return ""
  }

  $cwd_parts | skip $home_length | str join "-"
}

def project-domains [config: path, project: string]: nothing -> list<string> {
  if $project == "" or not ($config | path exists) {
    return []
  }

  open $config
    | get --optional projects
    | default {}
    | get --optional $project
    | default {}
    | get --optional domains
    | default []
}
