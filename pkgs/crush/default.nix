# Copied from https://github.com/NixOS/nixpkgs/blob/f05535a0efcb2134c478d1e88434fadf486d42b5/pkgs/by-name/cr/crush/package.nix
{
  lib,
  stdenv,
  buildGo127Module,
  fetchFromGitHub,
  gitMinimal,
  installShellFiles,
  nix-update-script,
  procps,
  writableTmpDirAsHomeHook,
  versionCheckHook,
}:
buildGo127Module (finalAttrs: {
  pname = "crush";
  version = "1.2.1";

  src = fetchFromGitHub {
    owner = "charmbracelet";
    repo = "crush";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ZJlETzt2vtiFf2j71K1qEpmDFp7YsDrykxA8D9os7m0=";
  };

  vendorHash = "sha256-GxAC/bST//dly9bZw2KJm0fij6PClZrk2IP/hhM5z/E=";

  ldflags = [
    "-s"
    "-X=github.com/charmbracelet/crush/internal/version.Version=${finalAttrs.version}"
  ];

  nativeBuildInputs = [
    installShellFiles
  ];

  checkFlags = let
    # these tests fail in the sandbox
    skippedTests = [
      "TestCoderAgent"
      "TestOpenAIClientStreamChoices"
      "TestGrepWithIgnoreFiles"
      "TestSearchImplementations"
      "TestDispatch_BinaryPassthroughExecutes"
    ];
  in ["-skip=^${builtins.concatStringsSep "$|^" skippedTests}$"];

  __darwinAllowLocalNetworking = true;

  nativeCheckInputs = [
    gitMinimal
    # TestServiceDetectsRealProcess lists the process table via ps(1).
    procps
    writableTmpDirAsHomeHook
  ];

  nativeInstallCheckInputs = [versionCheckHook];
  doInstallCheck = true;

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd crush \
      --bash <($out/bin/crush completion bash) \
      --fish <($out/bin/crush completion fish) \
      --zsh <($out/bin/crush completion zsh)
  '';

  passthru.updateScript = nix-update-script {};

  meta = {
    description = "Glamourous AI coding agent for your favourite terminal";
    homepage = "https://github.com/charmbracelet/crush";
    changelog = "https://github.com/charmbracelet/crush/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.fsl11Mit;
    mainProgram = "crush";
  };
})
