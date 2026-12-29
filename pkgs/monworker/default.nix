{
  lib,
  buildGoModule,
  fetchFromGitHub,
  makeWrapper,
  nix-update-script,
  onnxruntime,
}: let
  version = "1.1.1";
in
  buildGoModule (finalAttrs: {
    pname = "monworker";
    inherit version;

    src = fetchFromGitHub {
      owner = "monbooru";
      repo = "monworker";
      tag = "v${version}";
      hash = "sha256-rFEZEd95LQvMIVZgqgHAv99phtygEle96UqZ0/u7Wzw=";
    };

    vendorHash = "sha256-3DSv00t33P39yEr5gYgeqNDNBkWkJKHXDwV/hNXHgTc=";

    subPackages = ["./cmd/monworker"];

    env.CGO_ENABLED = "1";

    nativeBuildInputs = [makeWrapper];

    ldflags = [
      "-s"
      "-w"
      "-X main.version=v${version}"
    ];

    postInstall = ''
      wrapProgram $out/bin/monworker \
        --set-default ORT_LIB_PATH "${onnxruntime}/lib/libonnxruntime.so"
    '';

    passthru.updateScript = nix-update-script {};

    meta = {
      description = "Machine Learning worker for monbooru";
      homepage = "https://github.com/monbooru/monworker";
      changelog = "https://github.com/monbooru/monworker/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.agpl3Only;
      mainProgram = "monworker";
      platforms = lib.platforms.linux;
    };
  })
