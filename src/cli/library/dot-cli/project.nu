# The config entry of the current folder, or of the nearest folder above it that
# has one, empty when none has
export def project-config [file: string]: nothing -> record {
  project-entry (read-config $file)
}

# The same from a config that is already read
export def project-entry [config: record]: nothing -> record {
  let folder = project-folder
  if $folder == null {
    return {}
  }

  project-entry-of $config $folder
}

# The config entry that applies to a folder, empty when none does
export def project-entry-of [
  config: record
  folder: string
]: nothing -> record {
  let source = source-folder $config $folder
  if $source == null {
    return {}
  }

  $config.projects | get $source
}

# The current folder as the config names it, null for home and outside of it
export def project-folder []: nothing -> any {
  let folder = $env.PWD | path expand
  let home = $env.HOME | path expand

  if not ($folder | str starts-with $"($home)/") {
    return null
  }

  $folder | path relative-to $home
}

export def read-config [file: string]: nothing -> record {
  if not ($file | path exists) {
    return {}
  }

  open $file | default {}
}

# The folder whose entry applies to a folder: itself or the nearest one above it
# that has one, null when none has
export def source-folder [config: record, folder: string]: nothing -> any {
  let projects = $config.projects? | default {}
  let parts = $folder | path split

  ($parts | length)..1
    | each {|depth| $parts | take $depth | path join }
    | where {|name| ($projects | get --optional $name) != null }
    | get --optional 0
}
