# Modify from https://github.com/bet4it/nur-packages/blob/cad7c4585ef10f189352ca894866d345081a44ce/pkgs/kelivo/package.nix
{
  lib,
  selfLib,
  flutter347,
  fetchFromGitHub,
  copyDesktopItems,
  makeDesktopItem,
  gst_all_1,
  keybinder3,
  libappindicator,
  libsecret,
}:
flutter347.buildFlutterApplication (finalAttrs: {
  pname = "kelivo";
  version = "1.3.10";

  src = fetchFromGitHub {
    owner = "Chevey339";
    repo = "kelivo";
    tag = "v${finalAttrs.version}";
    hash = "sha256-SXPvvfkWTjtKLwZosGfODsrw96Rzm1zITNeTqxvKM/s=";
  };

  passthru.updateScript = [(toString ./update.sh)];

  pubspecLock = lib.importJSON ./pubspec.lock.json;

  gitHashes.sqlite3 = "sha256-UGpFt/3j+Udmdb8SS/dY0r0C9i+E9Qhu6sGvEt2RIzE=";

  customSourceBuilders.sqlite3 = selfLib.sqlite3SourceBuilder;

  nativeBuildInputs = [
    copyDesktopItems
  ];

  buildInputs = [
    gst_all_1.gst-plugins-base
    gst_all_1.gstreamer
    keybinder3
    libappindicator
    libsecret
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "com.psyche.kelivo";
      exec = "kelivo";
      icon = "com.psyche.kelivo";
      desktopName = "Kelivo";
      startupWMClass = "com.psyche.kelivo";
      comment = "An LLM chat client";
      categories = [
        "Network"
        "Chat"
      ];
    })
  ];

  postInstall = ''
    install -Dm644 assets/app_icon.png \
      $out/share/icons/hicolor/512x512/apps/com.psyche.kelivo.png
    ln -s com.psyche.kelivo.png \
      $out/share/icons/hicolor/512x512/apps/kelivo.png
  '';

  meta = {
    description = "LLM chat client";
    homepage = "https://github.com/Chevey339/kelivo";
    license = lib.licenses.agpl3Only;
    platforms = ["x86_64-linux" "aarch64-linux"];
  };
})
