# See https://github.com/NixOS/nixpkgs/blob/4d086f5972639c94a1e805a8aa9c4ddd024bc2c1/pkgs/development/compilers/dart/package-source-builders/sqlite3/default.nix
{
  lib,
  stdenv,
  fetchurl,
  sqlite,
}: {
  version,
  src,
  ...
}: let
  packageRoot = src.passthru.packageRoot or ".";

  sqlcipher = let
    system-alias = {
      x86_64-linux = "x64.linux";
      aarch64-linux = "arm64.linux";
    };
  in
    stdenv.mkDerivation {
      name = "libsqlcipher.so";
      src = fetchurl {
        url = "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-${version}/libsqlcipher.${
          system-alias.${stdenv.hostPlatform.system}
          or (throw "Unsupported system for pub 'sqlite3' ('sqlcipher' dependency)")
        }.so";
        sha256 =
          {
            _3_5_2-x86_64-linux = "sha256-RdsYQ+ujyR16Ip72A7u2o7uavqtDC72V26pAJAxxOAk=";
            _3_5_2-aarch64-linux = "sha256-LMKxM9hJXdCGytVuYSro3iYbMuDwDk6fcqvzVYHD7s0=";
            _3_6_0-x86_64-linux = "sha256-zQkSbJ6FGR8rT1fmwLzSMsdIH1b7HWWbeTdMytIb/vk=";
            _3_6_0-aarch64-linux = "sha256-MHt26xqayuRRfM6iJTAiC6Pe7ez7FuWiY1ZLaqEwwp8=";
            _3_9_1-x86_64-linux = "sha256-4Dw8iqUZzlgb/4jXIDv37xAfh2dQrNTgp78s8FWq4PE=";
            _3_9_1-aarch64-linux = "sha256-scnT0Lcjjc1YKwLNTbyh3x7FtN2HhpJaTauHQOZevVk=";
          }
          .${
            "_" + (lib.replaceStrings ["."] ["_"] version) + "-" + stdenv.hostPlatform.system
          }
          or (throw "Unsupported version of pub 'sqlite3' ('sqlcipher' dependency '${version}')");
      };
      unpackPhase = ":";
      installPhase = "mkdir -p $out/lib && cp $src $out/lib/libsqlcipher.so";
    };
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "sqlite3";
    inherit version src;
    inherit (src) passthru;

    # nixpkgs' dart-fixup-hook injects a literal quote into LD_LIBRARY_PATH,
    # so point at absolute store paths instead of relying on it.
    postPatch = ''
      substituteInPlace "${packageRoot}/lib/src/hook/compile/description.dart" \
        --replace-fail "return fromGitHub(LibraryType.sqlite3);" "return LookupSystem('${lib.getLib sqlite}/lib/libsqlite3.so');"
      substituteInPlace "${packageRoot}/lib/src/hook/compile/description.dart" \
        --replace-fail "return fromGitHub(LibraryType.sqlcipher);" "return LookupSystem('${sqlcipher}/lib/libsqlcipher.so');"
    '';

    installPhase = ''
      runHook preInstall

      cp --recursive . "$out"

      runHook postInstall
    '';
  })
