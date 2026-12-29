{
  lib,
  buildGoModule,
  fetchFromGitHub,
  gallery-dl,
  makeWrapper,
  nix-update-script,
  desktop ? false,
}: let
  version = "1.15.1";
  webModule = "github.com/monbooru/monloader/internal/web";
in
  buildGoModule (finalAttrs: {
    pname = "monloader";
    inherit version;

    src = fetchFromGitHub {
      owner = "monbooru";
      repo = "monloader";
      tag = "v${version}";
      hash = "sha256-P4DwTjQdClmKV2CZELSXHBji5wvORtypguBgFWVc+cw=";
    };

    vendorHash = "sha256-Tfej+Mdrfe029FSo5On77AkEHhtgCQBK4vPfKvd7dOI=";

    subPackages = ["./cmd/monloader"];

    env.CGO_ENABLED = "0";

    nativeBuildInputs = [makeWrapper];

    ldflags =
      [
        "-s"
        "-w"
        "-X ${webModule}.Version=v${version}"
        "-X ${webModule}.RepoURL=https://github.com/monbooru/monloader"
        "-X ${webModule}.DocURL=https://monbooru.github.io/mondocs/addons/monloader/index.html"
        "-X ${webModule}.Package=nix"
      ]
      ++ lib.optional desktop "-X main.defaultDesktop=true";

    postInstall = ''
      install -Dm644 packaging/monloader.desktop $out/share/applications/monloader.desktop
      for size in 48 64 128 256; do
        install -Dm644 "packaging/icons/monloader-$size.png" \
          "$out/share/icons/hicolor/''${size}x''${size}/apps/monloader.png"
      done
      wrapProgram $out/bin/monloader \
        --prefix PATH : ${lib.makeBinPath [gallery-dl]}
    '';

    passthru.updateScript = nix-update-script {};

    meta = {
      description = "Downloader companion for monbooru, wrapping gallery-dl";
      homepage = "https://github.com/monbooru/monloader";
      changelog = "https://github.com/monbooru/monloader/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.agpl3Only;
      mainProgram = "monloader";
      platforms = lib.platforms.linux;
    };
  })
