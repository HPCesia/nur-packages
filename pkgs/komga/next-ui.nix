{
  stdenv,
  fetchNpmDeps,
  nodejs_24,
  npmHooks,
  src,
  version,
}: let
  hooks = npmHooks.override {nodejs = nodejs_24;};
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "komga-next-ui";
    inherit version;
    src = "${src}/next-ui";

    strictDeps = true;

    npmDeps = fetchNpmDeps {
      inherit (finalAttrs) src;
      hash = "sha256-WRYPD4Rgah+3SFa+9A+Ir8MujsdCCf7eFS3Vm65xyNU=";
    };

    nativeBuildInputs = [
      nodejs_24
      hooks.npmConfigHook
    ];

    buildPhase = ''
      runHook preBuild
      rm -rf node_modules/sass-embedded
      npm run build:with-i18n
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir $out
      cp -r dist/* $out/
      runHook postInstall
    '';
  })
