{
  lib,
  fetchFromGitHub,
  fetchurl,
  stdenv,
  python3,
  python3Packages,
  wineWow64Packages,
  unzip,
  makeWrapper,
  nix-update-script,
  protontricks,
  cabextract,
  p7zip,
  winetricks,
}: let
  version = "7.1.0+hf1";

  mo2-lint-src = fetchFromGitHub {
    owner = "Furglitch";
    repo = "modorganizer2-linux-installer";
    tag = version;
    hash = "sha256-6OJvNb9JC8O/uLDgdjWco8n5vMWYT7/4Huy9eTtpUr4=";
  };

  python-embed = fetchurl {
    url = "https://www.python.org/ftp/python/3.13.0/python-3.13.0-embed-amd64.zip";
    hash = "sha256-AcMtBzdDIkCtzwu8HTIyfwl206HhQnd0vI/ryPHAMRE=";
  };

  get-pip-script = fetchurl {
    url = "https://raw.githubusercontent.com/pypa/get-pip/refs/tags/26.1.1/public/get-pip.py";
    hash = "sha256-ZpBLzLh442PbYjbqkA5pNeUH3LiH6fF49iEu3+f0anY=";
  };

  windows-python-deps = stdenv.mkDerivation {
    name = "mo2-win-pip-wheels";

    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-n9/lI0r3vi0KzkXlkKImOLBOBJu8OT2lYSr/l2gY+dI=";

    nativeBuildInputs = [python3 python3Packages.pip];

    buildCommand = ''
      mkdir -p $out
      export PIP_CACHE_DIR=$TMPDIR/pip-cache

      pip download \
        --platform win_amd64 \
        --python-version 3.13 \
        --only-binary=:all: \
        --dest $out \
        altgraph==0.17.5 \
        colorama==0.4.6 \
        loguru==0.7.3 \
        packaging==26.2 \
        pefile==2024.8.26 \
        pip==26.1.2 \
        pyinstaller==6.21.0 \
        pyinstaller_hooks_contrib==2026.6 \
        pywin32-ctypes==0.2.3 \
        pyyaml==6.0.3 \
        setuptools==82.0.1 \
        win32-setctime==1.2.0
    '';
  };

  mo2-redirector = stdenv.mkDerivation {
    name = "mo2-redirector.exe";

    src = mo2-lint-src;

    nativeBuildInputs = [wineWow64Packages.stable unzip];

    buildPhase = ''
      runHook preBuild

      export XDG_CACHE_HOME=$TMPDIR/.cache
      export FONTCONFIG_CACHE=$XDG_CACHE_HOME/fontconfig
      mkdir -p $FONTCONFIG_CACHE

      export WINEPREFIX=$TMPDIR/wine
      export WINEARCH=win64
      export WINEDEBUG=-all

      wineboot --init
      wineserver -w

      mkdir -p $WINEPREFIX/drive_c/python313

      unzip -q ${python-embed} -d $WINEPREFIX/drive_c/python313
      sed -i 's/#import site/import site/' $WINEPREFIX/drive_c/python313/python313._pth

      wine "C:\\python313\\python.exe" Z:${get-pip-script} --no-index \
        --find-links=Z:${windows-python-deps} \
        --no-warn-script-location

      wine "C:\\python313\\python.exe" -m pip install --no-index \
        --find-links=Z:${windows-python-deps} \
        pyinstaller loguru pyyaml

      wine "C:\\python313\\python.exe" -m PyInstaller \
        --onefile \
        --noconsole \
        --name mo2-redirector.exe \
        --paths src \
        --hidden-import loguru \
        --hidden-import yaml \
        --add-data "configs;cfg" \
        --icon Z:$PWD/.github/README/logo.ico \
        Z:$PWD/src/redirector/__init__.py

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out/dist
      cp dist/mo2-redirector.exe $out/dist/

      runHook postInstall
    '';
  };

  runtime-python-deps = python3.withPackages (ps:
    with ps; [
      certifi
      click
      inquirerpy
      loguru
      packaging
      patool
      psutil
      pydantic
      pyyaml
      requests
      send2trash
      textual
      tomlkit
      vdf
      websockets
      (python3Packages.toPythonModule protontricks)
    ]);

  mo2-lint = stdenv.mkDerivation (finalAttrs: {
    pname = "mo2-lint";

    inherit version;
    src = mo2-lint-src;

    passthru.updateScript = nix-update-script {};

    nativeBuildInputs = [makeWrapper];

    dontBuild = true;

    postPatch = ''
      # pre_init() hardcodes a TRACE level LOGURU_LEVEL cannot override.
      substituteInPlace src/mo2-lint/__init__.py \
        --replace-fail 'add_loggers(log_level="TRACE", script="mo2-lint", process="pre-check")' \
                       'add_loggers(log_level="WARNING", script="mo2-lint", process="pre-check")'

      # Settings defaults load before settings.toml is seeded; startup must not
      # reach GitHub, and Nix owns the app version.
      substituteInPlace src/mo2-lint/util/variables.py \
        --replace-fail 'check_updates: bool = True' \
                       'check_updates: bool = False' \
        --replace-fail 'check_updates=installer.get("check_updates", True)' \
                       'check_updates=installer.get("check_updates", False)' \
        --replace-fail 'refresh_configs: bool = True' \
                       'refresh_configs: bool = False' \
        --replace-fail 'refresh_configs=installer.get("refresh_configs", True)' \
                       'refresh_configs=installer.get("refresh_configs", False)'

      substituteInPlace configs/settings.toml \
        --replace-fail 'check_updates = true' 'check_updates = false' \
        --replace-fail 'refresh_configs = true' 'refresh_configs = false'

      # Wine runs inside steam-run's bubblewrap sandbox, where /tmp is a
      # private tmpfs. Keep the tweaks file in the cache the sandbox mounts.
      substituteInPlace src/mo2-lint/__init__.py src/mo2-lint/step/configure_prefix.py \
        --replace-fail 'Path(tempfile.gettempdir()) / "mo2-lint-tweaks.reg"' \
                       'Path("~/.cache/mo2-lint").expanduser() / "mo2-lint-tweaks.reg"'

      substituteInPlace src/mo2-lint/__init__.py \
        --replace-fail '        copy2(tweaks_file, edit_file)' \
                       '        edit_file.parent.mkdir(parents=True, exist_ok=True)
              copy2(tweaks_file, edit_file)'

      # The download cache takes priority over PATH
      substituteInPlace src/mo2-lint/step/external_resources.py \
        --replace-fail '    logger.info("Starting download process for Winetricks")' \
                       '    if shutil.which("winetricks"): logger.debug("Using winetricks from PATH; skipping download."); return'
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out/share/mo2-lint/dist
      cp -r src configs $out/share/mo2-lint/
      cp ${mo2-redirector}/dist/mo2-redirector.exe $out/share/mo2-lint/dist/
      install -Dm644 ${./launcher.py} $out/share/mo2-lint/launcher.py

      # remove_loggers() logs through loguru's default handler (LOGURU_LEVEL).
      mkdir -p $out/bin
      makeWrapper ${runtime-python-deps}/bin/python $out/bin/${finalAttrs.pname} \
        --add-flags "$out/share/mo2-lint/launcher.py" \
        --set MO2_MAIN "$out/share/mo2-lint/src/mo2-lint/__init__.py" \
        --set MO2_PROG "${finalAttrs.pname}" \
        --prefix PYTHONPATH : "$out/share/mo2-lint/src" \
        --prefix PATH : ${lib.makeBinPath [cabextract p7zip winetricks]} \
        --set WINETRICKS "${winetricks}/bin/winetricks" \
        --set-default LOGURU_LEVEL "INFO"
      makeWrapper ${runtime-python-deps}/bin/python $out/share/mo2-lint/dist/nxm-handler \
        --add-flags "$out/share/mo2-lint/launcher.py" \
        --set MO2_MAIN "$out/share/mo2-lint/src/nxm-handler/__init__.py" \
        --set MO2_PROG "nxm-handler" \
        --prefix PYTHONPATH : "$out/share/mo2-lint/src" \
        --prefix PATH : ${lib.makeBinPath [cabextract p7zip winetricks]} \
        --set WINETRICKS "${winetricks}/bin/winetricks" \
        --set-default LOGURU_LEVEL "INFO"

      runHook postInstall
    '';

    meta = {
      description = "An easy-to-use Mod Organizer 2 installer for Linux";
      homepage = "https://github.com/Furglitch/modorganizer2-linux-installer";
      license = lib.licenses.gpl3Only;
      platforms = ["x86_64-linux"];
    };
  });
in
  mo2-lint
