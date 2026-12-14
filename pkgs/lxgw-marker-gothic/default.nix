{
  lib,
  stdenvNoCC,
  fetchzip,
  installFonts,
  nix-update-script,
}: let
  version = "1.015";
in
  stdenvNoCC.mkDerivation {
    pname = "lxgw-marker-gothic";
    inherit version;

    src = fetchzip {
      url = "https://github.com/lxgw/LxgwMarkerGothic/releases/download/v${version}/LxgwMarkerGothic-v${version}.zip";
      hash = "sha256-o264UOCjVz1YzczLpC1z8o0GyDunY0bOCqNArEcpA9c=";
    };

    nativeBuildInputs = [installFonts];

    # fonts/gf is a Google Fonts-styled duplicate that collides with fonts/ttf in installFonts
    preInstall = "rm -r fonts/gf";

    passthru.updateScript = nix-update-script {};

    preferLocalBuild = true;

    meta = {
      homepage = "https://github.com/lxgw/LxgwMarkerGothic";
      description = "Open-source Chinese font derived from Tanugo";
      license = lib.licenses.ofl;
      platforms = lib.platforms.all;
    };
  }
