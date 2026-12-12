{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
  pkg-config,
  sqlite,
  zstd,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "elio";
  version = "1.16.0";

  src = fetchFromGitHub {
    owner = "elio-fm";
    repo = "elio";
    tag = "v${finalAttrs.version}";
    hash = "sha256-eLByrbkUhTfUVClm+FZStpuZ5sESbjYboU7CApznxV0=";
  };

  cargoHash = "sha256-BBslBLnO7Ax1RL5aV+HK8G6UlC6E/kwvSUwgwsabGKA=";
  doCheck = false;

  nativeBuildInputs = [pkg-config];
  buildInputs = [
    sqlite
    zstd
  ];

  passthru.updateScript = nix-update-script {};

  meta = {
    description = "Snappy, batteries-included terminal file manager with rich previews, inline images, bulk actions, and trash support";
    homepage = "https://github.com/elio-fm/elio";
    license = lib.licenses.mit;
    mainProgram = "elio";
    platforms = lib.platforms.linux;
  };
})
