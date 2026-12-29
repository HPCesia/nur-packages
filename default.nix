# This file describes your repository contents.
# It should return a set of nix derivations
# and optionally the special attributes `lib`, `overlays`,
# `nixosModules`, `homeModules`, `darwinModules` and `flakeModules`.
# It should NOT import <nixpkgs>. Instead, you should take pkgs as an argument.
# Having pkgs default to <nixpkgs> is fine though, and it lets you use short
# commands such as:
#     nix-build -A mypackage
{
  pkgs ? import <nixpkgs> {},
}: let
  selfLib = import ./lib {inherit pkgs;};
  callPackage = pkgs.lib.callPackageWith (pkgs // {inherit selfLib;});
in rec {
  # The `lib`, `overlays`, `nixosModules`, `homeModules`,
  # `darwinModules` and `flakeModules` names are special
  lib = selfLib;
  nixosModules = import ./nixos-modules; # NixOS modules
  # homeModules = { }; # Home Manager modules
  # darwinModules = { }; # nix-darwin modules
  # flakeModules = { }; # flake-parts modules
  overlays = import ./overlays; # nixpkgs overlays

  cosmic-enroll = callPackage ./pkgs/cosmic-enroll {};

  crush = callPackage ./pkgs/crush {};

  dcg = callPackage ./pkgs/dcg {};

  elio = callPackage ./pkgs/elio {};

  # Mirrors nixpkgs' all-packages.nix so `.override` reaches the firefox
  # wrapper arguments (extraPolicies, nativeMessagingHosts, cfg, ...).
  floorp-bin = pkgs.wrapFirefox floorp-bin-unwrapped {pname = "floorp-bin";};

  floorp-bin-unwrapped = callPackage ./pkgs/floorp-bin-unwrapped {};

  flyline = callPackage ./pkgs/flyline {};

  gitmal = callPackage ./pkgs/gitmal {};

  hardware-quality = callPackage ./pkgs/hardware-quality {};

  hardware-quality-free = callPackage ./pkgs/hardware-quality {enableGeekBench = false;};

  harmonyos-cmdline-tools = callPackage ./pkgs/harmonyos-cmdline-tools {};

  harmonoid = callPackage ./pkgs/harmonoid {};

  helium = callPackage ./pkgs/helium {};

  hokit = callPackage ./pkgs/hokit {};

  kelivo = callPackage ./pkgs/kelivo {};

  komga = callPackage ./pkgs/komga {};

  lxgw-marker-gothic = callPackage ./pkgs/lxgw-marker-gothic {};

  lxgw-neozhisong = callPackage ./pkgs/lxgw-neozhisong {};

  miaomiaowu = callPackage ./pkgs/miaomiaowu {};

  localbooru-bin = callPackage ./pkgs/localbooru-bin {};

  mo2-lint = callPackage ./pkgs/mo2-lint {};

  monbooru = callPackage ./pkgs/monbooru {};

  monloader = callPackage ./pkgs/monloader {};

  monworker = callPackage ./pkgs/monworker {};

  musly-player = callPackage ./pkgs/musly-player {};

  navibeat = selfLib.removePackage "navibeat" "It updates frequently, but I neither used it nor reviewed its auto-update commits.";

  shimmie2 = callPackage ./pkgs/shimmie2 {};

  spritz-wine-bin = callPackage ./pkgs/spritz-wine-bin {};

  steelix = callPackage ./pkgs/steelix {};

  stinkpot = callPackage ./pkgs/stinkpot {};

  sylvakru = callPackage ./pkgs/sylvakru {};

  particle-music = selfLib.renamePackage "particle-music" "sylvakru" sylvakru;

  realitlscanner = callPackage ./pkgs/realitlscanner {};

  zhuque-fangsong = callPackage ./pkgs/zhuque-fangsong {};
}
