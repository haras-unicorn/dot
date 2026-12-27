{
  self.overlays.overlays.claude-code.value = _: prev: {
    # NOTE: nixpkgs lags behind the releases of Claude Code, so the manifest of
    # the release wanted is pinned here. To move to another release, replace
    # manifest.zst.json with the one at
    # https://downloads.claude.ai/claude-code-releases/<version>/manifest.zst.json
    claude-code = prev.claude-code.override {
      manifest = builtins.fromJSON (builtins.readFile ./manifest.zst.json);
    };
  };
}
