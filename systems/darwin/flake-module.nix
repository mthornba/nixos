{ inputs, ... }:

let
  mkDarwinSystem = hostname: inputs.nix-darwin.lib.darwinSystem {
    modules = [
      ./common
      ./common/brew.nix
      ./hosts/${hostname}.nix
      inputs.nix-homebrew.darwinModules.nix-homebrew
      {
        nixpkgs.overlays = [
          # Overlay to provide unstable packages
          (final: prev: {
            unstable = import inputs.nixpkgs-unstable {
              system = final.system;
              config.allowUnfree = true;
            };
          })
        ];
        
        nix-homebrew = {
          enable = true;
          user = "matt";
          
          # Optional: Declarative tap management
          taps = {
            "homebrew/homebrew-core" = inputs.homebrew-core;
            "homebrew/homebrew-cask" = inputs.homebrew-cask;
            "homebrew/homebrew-bundle" = inputs.homebrew-bundle;
            "homebrew/homebrew-services" = inputs.homebrew-services;
            "dustinblackman/homebrew-tap" = inputs.homebrew-dustinblackman;
            "devnullvoid/homebrew-pvetui" = inputs.homebrew-devnullvoid;
            "johnsideserf/homebrew-siggy" = inputs.homebrew-johnsideserf;
            "erickochen/homebrew-purple" = inputs.homebrew-erickochen;
            "AlexStrNik/homebrew-Browserino" = inputs.homebrew-alexstrnik;
            "unhappychoice/homebrew-tap" = inputs.homebrew-unhappychoice;
            "herald-email/homebrew-herald" = inputs.homebrew-herald;
            "as-foss/homebrew-mandible" = inputs.homebrew-as-foss;
            "ZenNotes/homebrew-tap" = inputs.homebrew-zennotes;
            "WindustH/homebrew-tap" = inputs.homebrew-windusth;
            "mijowi/homebrew-tap" = inputs.homebrew-mijowi;
          };

          mutableTaps = false;
        };
      }
    ];
  };
in
{
  # Intel MacBook Pro
  "Matts-MacBook-Pro" = mkDarwinSystem "Matts-MacBook-Pro";
  
  # M5 MacBook
  "Matts-M5" = mkDarwinSystem "Matts-M5";
}
