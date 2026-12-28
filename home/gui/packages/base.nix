{
  pkgs,
  lib,
  inputs,
  myvars,
  profileLevel,
  isDarwin,
  ...
}:
let
  inherit (myvars) archSystem;
  ## The OCR helper (libexec/mark-shot/mark-shot-ocr) is a python script that
  ## needs rapidocr; without it every OCR action fails as "helper not found".
  markShotOcrPython = pkgs.python314.withPackages (ps: [ ps.rapidocr ]);
  markShot = inputs.mark-shot.packages.${archSystem}.default.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
    buildInputs = (old.buildInputs or [ ]) ++ [
      pkgs.onnxruntime
      pkgs.onnxruntime.dev
      pkgs.oniguruma
    ];
    postInstall = (old.postInstall or "") + ''
      lib="$out/lib/mark-shot/mark-shot"
      bin="$out/bin/mark-shot"
      mkdir -p "$out/bin"
      if [ -e "$lib" ]; then
        makeWrapper "$lib" "$bin" \
          --set QT_QPA_PLATFORMTHEME generic \
          --prefix PATH : ${markShotOcrPython}/bin \
          --set MARK_SHOT_OCR_PYTHON ${markShotOcrPython}/bin/python
      else
        wrapProgram "$bin" \
          --set QT_QPA_PLATFORMTHEME generic \
          --prefix PATH : ${markShotOcrPython}/bin \
          --set MARK_SHOT_OCR_PYTHON ${markShotOcrPython}/bin/python
      fi
    '';
  });

  ## Upstream netcatty still calls the deprecated appimageTools.extractType2
  ## alias. Re-instantiate its package with the alias mapped to extract; the
  ## resulting derivation is unchanged and the eval warning goes away.
  netcattyPackage = pkgs.callPackage (inputs.netcatty.outPath + "/nix/package.nix") {
    appimageTools = pkgs.appimageTools // {
      extractType2 = pkgs.appimageTools.extract;
    };
  };

  ## buildFHSEnv builds via buildCommand, so postInstall is skipped: the wrapper
  ## must go through extraInstallCommands. Pin the store explicitly because
  ## Chromium's autodetection does not know niri and falls back to plaintext.
  netcattyPkg = netcattyPackage.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
    extraInstallCommands = (old.extraInstallCommands or "") + ''
      wrapProgram $out/bin/netcatty --add-flags --password-store=gnome-libsecret
    '';
  });
in
lib.mkIf profileLevel.guiBase {
  home.packages =
    with pkgs;
    [
      moonlight-qt # Moonlight client; sunshine host is set up per-host via services.sunshine
      obsidian
    ]
    ++ lib.optionals (!isDarwin) [
      filezilla
      nwg-look
      pavucontrol
      gnome-disk-utility
      mission-center
      kdePackages.filelight
      obs-studio
      wayclip
      waynergy
      wdisplays
      wineWow64Packages.stable

      ## WPS China has the best compatibility with Chinese Office documents
      ## and the macOS WPS installations used by colleagues.
      wpsoffice-cn
      ## Okular handles PDF annotations and navigation well on Wayland.
      kdePackages.okular

      peazip
      meld
      appimage-run
      telegram-desktop
      rustdesk-flutter
      rayburst
      markShot
      netcattyPkg
      inputs.strata.packages.${archSystem}.default
    ]
    ++ lib.optionals isDarwin [ utm ];
}
