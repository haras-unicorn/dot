{ lib, ... }:

let
  modifiers = {
    super = "Mod";
    alt = "Alt";
    ctrl = "Ctrl";
    shift = "Shift";
  };
in
{
  self.lib.keyboard.layout = "us,hr";

  self.lib.keyboard.chord =
    bind:
    lib.concatStringsSep "+" (
      builtins.map (mod: modifiers.${mod} or mod) bind.mods ++ [ (lib.strings.toSentenceCase bind.key) ]
    );
}
