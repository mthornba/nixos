{ config, pkgs, lib, ... }:

let
  # Derive short tap names for `brew trust` from the declarative tap set.
  # Filters out official homebrew/* taps (auto-trusted) and strips the
  # "homebrew-" prefix from repo names (e.g. "herald-email/homebrew-herald"
  # → "herald-email/herald").
  thirdPartyTaps = lib.filter (t: !(lib.hasPrefix "homebrew/" t))
    (builtins.attrNames config.nix-homebrew.taps);
  tapTrustNames = map (t:
    let
      parts = lib.splitString "/" t;
      user  = builtins.elemAt parts 0;
      repo  = lib.removePrefix "homebrew-" (builtins.elemAt parts 1);
    in "${user}/${repo}"
  ) thirdPartyTaps;

  brewUser = config.nix-homebrew.user;
in
{
  # Trust all third-party taps before brew bundle runs (Homebrew requires
  # explicit trust for non-homebrew/* taps).
  #
  # Must hook preActivation: nix-darwin interpolates a fixed, hardcoded list of
  # activation scripts, so an arbitrarily named script (e.g. "brewTrust") is
  # defined but never executed.
  #
  # Trust is stored per-user in ~/.homebrew/trust.json and `brew bundle` runs as
  # ${brewUser}, so the trust entries must be written as that user, not as root.
  system.activationScripts.preActivation.text = ''
    for BREW in /opt/homebrew/bin/brew /usr/local/bin/brew; do
      [ -x "$BREW" ] || continue
      ${lib.concatMapStrings (tap: ''
        sudo --user=${brewUser} --set-home "$BREW" trust --tap "${tap}" >/dev/null 2>&1 || true
      '') tapTrustNames}
      break
    done
  '';

  users.users.matt = {
    name = "matt";
    home = "/Users/matt";
    isHidden = false;
    shell = pkgs.zsh;
  };

  homebrew = {
    enable = true;

    # List of Homebrew formulae to install
    brews = [
      "bookokrat"
      "mijowi/tap/edamame"
      "ekphos"
      "herald"
      "as-foss/mandible/mandible"
      "mas"
      "oatmeal"
      "purple"
      "pvetui"
      "siggy"
      "splashboard"
      "ttl"
    ] ++ lib.optionals pkgs.stdenv.hostPlatform.isAarch64 [
      # Apple Silicon only: the formula ships no x86_64-darwin release artifact
      "WindustH/tap/pdf-tui"
    ];
    
    casks = [
      # Migrated from homebrew/core to homebrew/cask upstream
      "azure-cli"
      "browserino"
      "finicky"
      "firefox"
      "logseq"
      "orbstack"
      "plexamp"
      "truetree"
      "utm"
      "vivaldi"
      # Self-updating cask; Homebrew's recorded version will drift from the
      # installed app. Notes vault lives at ~/Documents/zennotes.
      "zennotes"
    ] ++ lib.optionals pkgs.stdenv.hostPlatform.isx86_64 [
      # Intel-only casks
      "virtualbox"
    ];
    
    taps = builtins.attrNames config.nix-homebrew.taps;
    
    onActivation = {
      cleanup = "uninstall";
      autoUpdate = false; # make darwin-rebuild switch idempotent
      upgrade = false;
    };

    # Mac App Store apps - commented out due to SSH permission issues
    # Install manually via App Store or grant Full Disk Access
    masApps = {
      "azure-vpn-client" = 1553936137;
      "bitwarden" = 1352778147;
      "Microsoft Excel" = 462058435;
      "Microsoft Outlook" = 985367838;
      "Microsoft PowerPoint" = 462062816;
      "OneDrive" = 823766827;
      "wireguard" = 1451685025;
    };
  };
}
