{ config, lib, pkgs, ... }:

let
  version = "1.2.0";

  # Upstream ships prebuilt Go binaries per platform; there is no nixpkgs
  # package and no source build here, so pin each release zip by hash.
  asset = {
    aarch64-darwin = { slug = "darwin_arm64"; hash = "sha256-jc9c7Z/cLmiRF1TYSC06pJO2LPw+vbXOQiUuj1B9h8A="; };
    x86_64-darwin = { slug = "darwin_amd64"; hash = "sha256-Vd8wIghOMTYuUYEp4o4A44MdId3mdYzPGWXbglRhFLQ="; };
    x86_64-linux = { slug = "linux_amd64"; hash = "sha256-pnxpF5vB4lvbCl9tcn6ELUp7wCTTXd/3ZWlAmM9MWnQ="; };
  }.${pkgs.stdenv.hostPlatform.system};

  twe = pkgs.stdenvNoCC.mkDerivation {
    pname = "twe";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://github.com/kgoettler/twe/releases/download/v${version}/twe_v${version}_${asset.slug}.zip";
      inherit (asset) hash;
    };

    nativeBuildInputs = [ pkgs.unzip ]
      # Cross-compiled arm64 Mach-O binaries ship without the ad-hoc signature
      # that Apple Silicon requires in order to exec them.
      ++ lib.optional pkgs.stdenv.hostPlatform.isDarwin pkgs.darwin.autoSignDarwinBinariesHook;

    # `zip -j` stores the binaries flat, so there is no directory to descend into.
    sourceRoot = ".";

    installPhase = ''
      runHook preInstall
      install -Dm755 twe $out/bin/twe
      # `echo` is a Timewarrior extension (a stdin->stdout passthrough that
      # `twe timecard` reads raw interval data from), not a user-facing command.
      # Keep it out of $out/bin so it cannot shadow coreutils' echo on PATH.
      install -Dm755 echo $out/libexec/twe/echo
      runHook postInstall
    '';

    meta = {
      description = "Timewarrior extensions for power users, including an interactive TUI";
      homepage = "https://github.com/kgoettler/twe";
      license = lib.licenses.gpl3Only;
      mainProgram = "twe";
      platforms = [ "aarch64-darwin" "x86_64-darwin" "x86_64-linux" ];
    };
  };
in
{
  home.packages = [ twe ];

  # Mirrors the upstream Makefile `install` target, which copies `echo` into
  # $TIMEWARRIORDB/extensions/ so `timew report echo` can emit raw data.
  home.file.".config/timewarrior/extensions/echo".source = "${twe}/libexec/twe/echo";
}
