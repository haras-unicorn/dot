use dot-cli/project.nu *

def --wrapped main [...rest] {
  let server = r#'{{{server}}}'# | from json
  let sandbox = r#'{{{sandbox}}}'# | from json
  let base_domains = r#'{{{domains}}}'# | from json
  let harness_config_file = r#'{{{harnessConfigFile}}}'# | from json
  let project = project-config $harness_config_file

  let domains = $base_domains | append ($project.web?.domains? | default [])

  let args = $sandbox
    | append ["--setenv" "MCP_WEB_ALLOW_DOMAINS" ($domains | str join ",")]
    | append $server
    | append $rest

  exec bwrap ...$args
}
