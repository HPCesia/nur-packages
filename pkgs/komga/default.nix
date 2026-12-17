{
  lib,
  stdenv,
  fetchFromGitHub,
  callPackage,
  gradle_9,
  jdk21_headless,
  jdk25_headless,
  makeWrapper,
  libwebp,
  libjxl,
  libheif,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "komga";
  version = "1.30.3";

  src = fetchFromGitHub {
    owner = "gotson";
    repo = "komga";
    tag = finalAttrs.version;
    hash = "sha256-Y3zH506rViWquRE34w9ilotpBuvj+bOy/5YLlsRRusA=";
  };

  webui = callPackage ./webui.nix {
    inherit (finalAttrs) src version;
  };

  next-ui = callPackage ./next-ui.nix {
    inherit (finalAttrs) src version;
  };

  strictDeps = true;
  __structuredAttrs = true;

  nativeBuildInputs = [
    gradle_9
    jdk21_headless
    makeWrapper
  ];

  mitmCache = gradle_9.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = ./deps.json;
  };

  __darwinAllowLocalNetworking = true;

  gradleFlags = [
    "-Dorg.gradle.java.home=${jdk21_headless.home}"
    "-Dfile.encoding=utf-8"
  ];

  gradleBuildTask = "webuiCopyIndex nextuiCopyIndex bootJar";
  gradleUpdateTask = "nixDownloadDeps webuiCopyIndex nextuiCopyIndex bootJar";

  postPatch = ''
    substituteInPlace settings.gradle \
      --replace-fail "include 'komga-tray'" ""

    cat >> komga/build.gradle.kts <<'EOF'

    gitProperties {
      failOnNoGitDirectory = false
    }
    EOF
  '';

  preConfigure = ''
    mkdir -p komga-webui/dist next-ui/dist
    cp -r ${finalAttrs.webui}/* komga-webui/dist/
    cp -r ${finalAttrs.next-ui}/* next-ui/dist/
    chmod -R u+w komga-webui/dist next-ui/dist
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/komga
    cp komga/build/libs/komga-${finalAttrs.version}.jar $out/share/komga/komga.jar

    makeWrapper ${jdk25_headless}/bin/java $out/bin/komga \
      --add-flags "-jar $out/share/komga/komga.jar" \
      --prefix LD_LIBRARY_PATH : ${
      lib.makeLibraryPath [
        libwebp
        libjxl
        libheif
      ]
    }

    runHook postInstall
  '';

  passthru = {
    inherit (finalAttrs) webui next-ui;
    updateScript = [(toString ./update.sh)];
  };

  meta = {
    description = "Free and open source comics/mangas server";
    homepage = "https://komga.org/";
    changelog = "https://github.com/gotson/komga/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "komga";
    sourceProvenance = with lib.sourceTypes; [
      fromSource
      binaryBytecode
    ];
  };
})
