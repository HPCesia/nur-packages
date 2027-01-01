{
  lib,
  buildGoModule,
  fetchFromGitHub,
  ffmpeg-headless,
  makeWrapper,
  nix-update-script,
  desktop ? false,
}: let
  version = "2.0.0";
  webModule = "github.com/monbooru/monbooru/internal/web";
  ffmpegWithJxl = ffmpeg-headless.override {withJxl = true;};
in
  buildGoModule (finalAttrs: {
    pname = "monbooru";
    inherit version;

    src = fetchFromGitHub {
      owner = "monbooru";
      repo = "monbooru";
      tag = "v${version}";
      hash = "sha256-xfYHXs1bsPN/Wq2gYmmG6P1NvarI9yZ1y3YJ9da9IGk=";
    };

    vendorHash = "sha256-nTBPY+MdrfMq184TTFWde3tuwIll9ZJ1USqe6NJDFVc=";

    subPackages = ["./cmd/monbooru"];

    env.CGO_ENABLED = "1";

    tags = [
      "sqlite_fts5"
      "sqlite_stat4"
      "sqlite_omit_load_extension"
    ];

    nativeBuildInputs = [makeWrapper];

    ldflags =
      [
        "-s"
        "-w"
        "-X ${webModule}.Version=v${version}"
        "-X ${webModule}.RepoURL=https://github.com/monbooru/monbooru"
        "-X ${webModule}.DocURL=https://monbooru.github.io/mondocs/index.html"
        "-X ${webModule}.Package=nix"
      ]
      ++ lib.optional desktop "-X main.defaultDesktop=true";

    postInstall = ''
      install -Dm644 packaging/monbooru.desktop $out/share/applications/monbooru.desktop
      for size in 48 64 128 256; do
        install -Dm644 "packaging/icons/monbooru-$size.png" \
          "$out/share/icons/hicolor/''${size}x''${size}/apps/monbooru.png"
      done
      wrapProgram $out/bin/monbooru \
        --prefix PATH : ${ffmpegWithJxl}/bin
    '';

    passthru.updateScript = nix-update-script {};

    meta = {
      description = "Private, lightweight and fast booru for a local media collection";
      homepage = "https://github.com/monbooru/monbooru";
      changelog = "https://github.com/monbooru/monbooru/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.agpl3Only;
      mainProgram = "monbooru";
      platforms = lib.platforms.linux;
    };
  })
