# Runs the real dot CLI of the repository against fake data, to see how its
# commands look: `dev preview harness config show` or
# `dev preview json harness config show`. It puts the script of the CLI
# together from every part that `self.lib.cli.parts` holds, renders the fake
# data of each part into it with mustache, and swaps the `system.nu` of its core
# for the fake one in `src/cli/preview/`, which answers every call that reaches
# outside. Every part fakes its own in its `preview.toml`, registered in
# `self.lib.cli.previews`: the answers of its call sites under `answers`, and
# the data its module gives it under `variables`. Nothing is built, so a change
# of the CLI shows right away. With `--check`, it checks instead that every call
# site has an answer in its part and every answer a call site, and that every
# tag of an output has a template and every template a tag.
def --wrapped main [
  --check # Check the answers instead of running the CLI
  --root: string # The root of the repository, the one of git by default
  --parts: string # The JSON file of the parts of the CLI, from the dev shell
  ...arguments: string # The command of the CLI and its arguments
] {
  if $parts == null {
    error make { msg: "Missing --parts, which the dev shell passes" }
  }
  let root = $root | default (flake-root | str trim)
  let parts = parts $root $parts
  if $check {
    check $root $parts
    return
  }

  let directory = directory
  let answers = $directory | path join answers.json
  $parts
    | get answers
    | reduce --fold {} {|answers, all| $all | merge $answers }
    | to json
    | save --force $answers

  let script = assemble $root $directory $parts
  let templates = templates $parts $directory
  with-env {
    DOT_CLI_PREVIEW_ANSWERS: $answers
    DOT_CLI_TEMPLATES: $templates
    DOT_CLI_STATE_HOME: ($directory | path join state)
  } {
    exec $script ...$arguments
  }
}

# The script of the CLI, with the library copied next to it and the fake
# `system.nu` in it
def assemble [
  root: string
  directory: string
  parts: list<record>
]: nothing -> string {
  let cli = $root | path join src cli
  let library = $directory | path join library
  rm --recursive --force $library
  cp --recursive ($cli | path join library) $library
  cp --force ($cli | path join preview system.nu) ($library
    | path join dot-cli system.nu)

  let template = $directory | path join dot.mustache
  $parts
    | each {|part| open --raw $part.file }
    | str join "\n\n"
    | save --force $template
  let variables = $parts
    | get variables
    | reduce --fold {} {|variables, all| $all | merge $variables }
  let text = $variables | to json | ^mustache $template

  # NOTE: nu reads no NU_LIB_DIRS of the environment for a script, so the
  # script names the library it uses itself
  let shebang = $"#!/usr/bin/env -S nu --include-path '($library)'"
  let script = $directory | path join dot
  $"($shebang)\n\n($text)" | save --force $script
  ^chmod 700 $script
  $script
}

# The templates of the outputs of every part, in one folder, like the package
# of the CLI has them
def templates [parts: list<record>, directory: string]: nothing -> string {
  let templates = $directory | path join templates
  rm --recursive --force $templates
  mkdir $templates
  template-files $parts | each {|file| cp $file $templates } | ignore
  $templates
}

# The parts of the CLI in their order, with their files from the root, the call
# sites of their text, and their fakes
#
# NOTE: the variables of a part are JSON, which its module makes, so the fakes
# become JSON here
def parts [root: string, file: string]: nothing -> list<record> {
  open $file
    | each {|part|
        let fakes = if $part.preview == null {
          {}
        } else {
          open ($root | path join $part.preview)
        }
        let fake_variables = $fakes.variables?
          | default {}
          | items {|name, value| { name: $name, value: ($value | to json --raw) } }
          | reduce --fold {} {|variable, variables|
              $variables | insert $variable.name $variable.value
            }
        let text = $root | path join $part.file
        {
          name: $part.name
          file: $text
          outputDir: (if $part.outputDir == null {
            null
          } else {
            $root | path join $part.outputDir
          })
          sites: (call-sites-in [$text])
          answers: ($fakes.answers? | default {})
          variables: ($part.variables | merge $fake_variables)
        }
      }
}

# Fails when a call site has no answer in its part, or an answer has no call
# site in its part, or the tags and templates do not match
def check [root: string, parts: list<record>] {
  let missing = $parts
    | each {|part|
        $part.sites
          | where {|id| $id not-in ($part.answers | columns) }
          | each {|id| $"No answer for the call site ($id) of ($part.name)" }
      }
    | flatten
  let unused = $parts
    | each {|part|
        $part.answers
          | columns
          | where {|id| $id not-in $part.sites }
          | each {|id| $"No call site for the answer ($id) of ($part.name)" }
      }
    | flatten

  let problems = [...$missing ...$unused ...(check-templates $root $parts)]
  if ($problems | is-not-empty) {
    $problems | each {|problem| print -e $problem } | ignore
    error make {
      msg: "The answers and templates of the preview do not match the CLI"
    }
  }
  let sites = $parts | get sites | flatten | length
  print $"Every one of the ($sites) call sites of the CLI has an answer"
  print "Every tag of an output of the CLI has a template"
}

# What is wrong with the templates of the outputs: a tag without a template, a
# template without a tag, or two templates of one tag
#
# NOTE: the core calls `output` without `dot-cli` in front, and shows what went
# wrong with templates too, through `show-problem`
def check-templates [root: string, parts: list<record>]: nothing -> list<string> {
  let core = $root | path join src cli library dot-cli mod.nu
  let tags = [$core ...($parts | get file)]
    | each {|file|
        open --raw $file
          | parse --regex (
              '(?:^|[\s(])(?:dot-cli )?(?:output|show-problem)'
              + ' "(?<tag>[a-z0-9-]+)"'
            )
          | get tag
      }
    | flatten
    | uniq
  let templates = template-files $parts
    | each {|file| $file | path parse | get stem }
  let doubled = $templates | uniq --repeated
  [
    ...($tags | where {|tag| $tag not-in $templates }
      | each {|tag| $"No template for the output ($tag)" })
    ...($templates | uniq | where {|tag| $tag not-in $tags }
      | each {|tag| $"No output for the template ($tag)" })
    ...($doubled | each {|tag| $"More than one template for the output ($tag)" })
  ]
}

# NOTE: like the package of the CLI, only the `.mustache` files right in the
# `outputDir` of a part, and not those of its folders
def template-files [parts: list<record>]: nothing -> list<string> {
  $parts
    | get outputDir
    | compact
    | each {|directory| glob ($directory | path join "*.mustache") }
    | flatten
    | sort
}

# The ids of the call sites of some files of the CLI
def call-sites-in [files: list<string>]: nothing -> list<string> {
  $files
    | each {|file|
        open --raw $file
          | parse --regex 'external [a-z-]+ "(?<id>[a-z0-9-]+)"'
          | get id
      }
    | flatten
    | uniq
    | sort
}

# NOTE: the log of a preview goes here too, and not with the logs of the real
# CLI
def directory []: nothing -> string {
  let runtime = $env.XDG_RUNTIME_DIR?
  if $runtime == null {
    error make {
      msg: "XDG_RUNTIME_DIR is not set, so there is no place for the script"
    }
  }
  let directory = $runtime | path join dot-dev-preview
  mkdir $directory
  ^chmod 700 $directory
  $directory
}
