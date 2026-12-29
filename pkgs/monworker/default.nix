{
  lib,
  buildGoModule,
  fetchFromGitHub,
  fetchurl,
  makeWrapper,
  nix-update-script,
  onnxruntime,
  stdenv,
  unzip,
  vulkan-loader,
  variant ? (
    if onnxruntime.cudaSupport or false
    then "cuda"
    else "webgpu"
  ),
}: let
  version = "1.1.1";
  webgpuPluginVersion = "0.6.0";
  webgpuRuntimeId =
    {
      x86_64 = "linux-x64";
      aarch64 = "linux-arm64";
    }
    .${stdenv.hostPlatform.parsed.cpu.name}
    or (throw "monworker: WebGPU plugin is unavailable for ${stdenv.hostPlatform.parsed.cpu.name}");
  webgpuPlugin = fetchurl {
    url = "https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime.ep.webgpu/${webgpuPluginVersion}/microsoft.ml.onnxruntime.ep.webgpu.${webgpuPluginVersion}.nupkg";
    hash = "sha256-7BEj2F7f891Kpu1Arc9V321pxgMZ9EMHMtkw49tfg+c=";
  };
in
  assert lib.assertMsg (builtins.elem variant ["cpu" "webgpu" "cuda"]) "monworker: variant must be cpu, webgpu or cuda";
  assert lib.assertMsg (variant != "cuda" || (onnxruntime.cudaSupport or false)) "monworker: variant cuda needs an onnxruntime built with cudaSupport";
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

    nativeBuildInputs =
      [makeWrapper]
      ++ lib.optionals (variant == "webgpu") [unzip];

    ldflags = [
      "-s"
      "-w"
      "-X main.version=v${version}"
    ];

    postInstall = ''
      ${lib.optionalString (variant == "webgpu") ''
        install -d "$out/lib/monworker/ort"
        for f in ${onnxruntime}/lib/*; do
          ln -s "$f" "$out/lib/monworker/ort/$(basename "$f")"
        done
        unzip -p ${webgpuPlugin} "runtimes/${webgpuRuntimeId}/native/libonnxruntime_providers_webgpu.so" \
          > "$out/lib/monworker/ort/libonnxruntime_providers_webgpu.so"
        chmod 755 "$out/lib/monworker/ort/libonnxruntime_providers_webgpu.so"
      ''}
      wrapProgram $out/bin/monworker \
        --set-default ORT_LIB_PATH "${
          if variant == "webgpu"
          then "$out/lib/monworker/ort/libonnxruntime.so"
          else "${onnxruntime}/lib/libonnxruntime.so"
        }" \
        --set-default MONWORKER_PROVIDER "${variant}" \
        ${lib.optionalString (variant == "webgpu") ''
          --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [vulkan-loader stdenv.cc.cc.lib]}"
        ''}
    '';

    passthru.updateScript = nix-update-script {};

    meta = {
      description = "Machine Learning worker for monbooru";
      homepage = "https://github.com/monbooru/monworker";
      changelog = "https://github.com/monbooru/monworker/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.agpl3Only;
      sourceProvenance = with lib.sourceTypes;
        [fromSource]
        ++ lib.optional (variant == "webgpu") binaryNativeCode;
      mainProgram = "monworker";
      platforms = lib.platforms.linux;
    };
  })
