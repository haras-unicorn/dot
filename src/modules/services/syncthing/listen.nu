def main [] {
  let interface = r#'{{{interface}}}'# | from json
  let port = r#'{{{port}}}'# | from json

  let address = wait-for-address $interface

  syncthing cli config options raw-listen-addresses 0 set $"tcp://($address):($port)"
}

def wait-for-address [interface: string] {
  loop {
    let addresses = ip -json -4 address show
      | from json
      | where ifname == $interface
      | get addr_info
      | flatten

    if ($addresses | is-not-empty) {
      return ($addresses | first | get local)
    }

    sleep 1sec
  }
}
