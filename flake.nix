{
  description = "My NixOS configurations.";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    haraspkgs.url = "github:haras-unicorn/haraspkgs/v3.0.0";
    haraspkgs.inputs.nixpkgs.follows = "nixpkgs";

    nixos-facter-detection-modules.url = "github:haras-unicorn/nixos-facter-detection-modules/refs/tags/v1.1.4";
    nixos-facter-detection-modules.inputs.nixpkgs.follows = "nixpkgs";

    stolon.url = "github:haras-unicorn/stolon/refs/tags/v1.2.0";
    stolon.inputs.nixpkgs.follows = "nixpkgs";
    stolon.inputs.home-manager.follows = "home-manager";

    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    stylix.url = "github:danth/stylix/release-26.11";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    nur.url = "github:nix-community/NUR";
    nur.inputs.nixpkgs.follows = "nixpkgs";

    musnix.url = "github:musnix/musnix";
    musnix.inputs.nixpkgs.follows = "nixpkgs";

    certilia-overlay.url = "github:marijanp/certilia-overlay";
    certilia-overlay.inputs.nixpkgs.follows = "nixpkgs";

    spicetify-nix.url = "github:Gerg-L/spicetify-nix";

    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    umbriel.url = "github:noctalia-dev/umbriel/cachix";
    noctalia-greeter.url = "github:noctalia-dev/noctalia-greeter/cachix";
    luciole.url = "github:noctalia-dev/luciole/cachix";

    septabee.url = "github:Ap6661/septabee-flake";
    septabee.inputs.nixpkgs.follows = "nixpkgs";

    corm.url = "github:haras-unicorn/corm";
    corm.inputs.nixpkgs.follows = "nixpkgs";

    mcp-nix.url = "github:haras-unicorn/mcp-nix/refs/tags/v0.4.0";
    mcp-nix.inputs.nixpkgs.follows = "nixpkgs";

    mcp-server-web.url = "github:haras-unicorn/mcp-server-web/refs/tags/v0.2.0";
    mcp-server-web.inputs.nixpkgs.follows = "nixpkgs";

    mcp-semantic-memory.url = "github:haras-unicorn/mcp-semantic-memory/refs/tags/v0.1.2";
    mcp-semantic-memory.inputs.nixpkgs.follows = "nixpkgs";

    mcp-plan.url = "github:haras-unicorn/mcp-plan/refs/tags/v0.1.10";
    mcp-plan.inputs.nixpkgs.follows = "nixpkgs";

    mcp-poe-2.url = "github:haras-unicorn/mcp-poe-2/refs/tags/v0.1.1";
    mcp-poe-2.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    { haraspkgs, ... }@inputs:
    haraspkgs.lib.makeFlake {
      inherit inputs;
      modules = [ ./src ];
    };

  nixConfig = {
    extra-substituters = [
      "https://haras.cachix.org"
      "https://haras-releases.cachix.org"
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://cache.nixos-cuda.org"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      # cspell:disable
      "haras.cachix.org-1:/HIo1JYqOIH1Nwk1EGXhuPPvDW0WekxIbY5CiXUZbYw="
      "haras-releases.cachix.org-1:DK1D4cU3v6GUkdjynBsjk0cCMtLaueSUCD7wJBPxyMM="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      # cspell:enable
    ];
  };
}
