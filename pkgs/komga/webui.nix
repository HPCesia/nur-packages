{
  stdenv,
  fetchNpmDeps,
  nodejs_22,
  npmHooks,
  src,
  version,
}: let
  hooks = npmHooks.override {nodejs = nodejs_22;};
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "komga-webui";
    inherit version;
    src = "${src}/komga-webui";

    strictDeps = true;

    npmDeps = fetchNpmDeps {
      inherit (finalAttrs) src;
      hash = "sha256-cD9xxMSO5Z4d0mgg05RAlDrcEylPZ/ytMZCRT1B2qWU=";
    };

    makeCacheWritable = true;

    nativeBuildInputs = [
      nodejs_22
      hooks.npmConfigHook
    ];

    env.NODE_OPTIONS = "--max-old-space-size=4096";

    buildPhase = ''
      runHook preBuild
      npm run build
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir $out
      cp -r dist/* $out/
      runHook postInstall
    '';
  })
