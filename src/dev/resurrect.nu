# Restore a deleted module from git history into src/resurrected
def main [
  pattern: string # Regex matched against the paths of deleted modules
] {
  let modules = deleted-modules $pattern

  if ($modules | is-empty) {
    print --stderr $"no deleted module matches ($pattern)"
    exit 1
  }

  restore-module (choose-module $modules)
}

# The newest deletion of every matching .nix file that is still gone
def deleted-modules [pattern: string] {
  ^git log --no-renames --diff-filter=D --name-only "--format=%x01%h %cs"
  | split row "\u{1}"
  | skip 1
  | each {|entry|
    let lines = $entry | lines | where $it != ""
    let header = $lines | first | split row " "
    $lines
    | skip 1
    | each {|path| { path: $path, commit: $header.0, date: $header.1 } }
  }
  | flatten
  | where path ends-with ".nix"
  | where path =~ $pattern
  | uniq-by path
  | where {|module| not ($module.path | path exists) }
}

def choose-module [modules: table] {
  if ($modules | length) == 1 {
    return ($modules | first)
  }

  let labels = $modules | each {|module| module-label $module }
  let choice = try {
    $labels | str join "\n" | ^gum choose --header "Pick a module to resurrect"
  } catch {
    exit 1
  }

  $modules
  | where {|module| (module-label $module) == ($choice | str trim) }
  | first
}

def module-label [module: record] {
  $"($module.path) \(deleted ($module.date) in ($module.commit))"
}

# A default.nix brings its whole folder, so its assets come with it
def restore-module [module: record] {
  let is_folder = ($module.path | path basename) == "default.nix"
  let source = if $is_folder { $module.path | path dirname } else { $module.path }
  let destination = "src/resurrected" | path join ($source | path basename)

  if ($destination | path exists) {
    print --stderr $"($destination) already exists"
    exit 1
  }

  let revision = $"($module.commit)^"
  for file in (^git ls-tree -r --name-only $revision -- $source | lines) {
    let target = if $is_folder {
      $destination | path join ($file | path relative-to $source)
    } else {
      $destination
    }
    mkdir ($target | path dirname)
    ^git show $"($revision):($file)" | save $target
  }

  print $"restored ($source) from ($revision) into ($destination)"
  print "git does not track it yet, so the flake ignores it until you add it"
}
