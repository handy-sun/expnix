{
  appimageTools,
  fetchurl,
  lib,
}:

let
  pname = "misterdownloadmanager";
  version = "0.5.2";
  src = fetchurl {
    url = "https://github.com/anefzaoui/misterdownloadmanager/releases/download/v${version}/MisterDownloadManager-${version}-linux-x86_64.AppImage";
    hash = "sha256-cLytlne3VN//0RjOoenwvLS38o+PcL0xKPvBs61qdPQ=";
  };
  appimageContents = appimageTools.extract {
    inherit pname version src;
  };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -m 444 -D ${appimageContents}/misterdownloadmanager.desktop \
      $out/share/applications/misterdownloadmanager.desktop
    install -m 444 -D ${appimageContents}/misterdownloadmanager.png \
      $out/share/icons/hicolor/256x256/apps/misterdownloadmanager.png
  '';

  meta = {
    description = "Download manager for HTTP, magnet links and web video";
    homepage = "https://misterdownloadmanager.com";
    license = lib.licenses.gpl3Plus;
    mainProgram = "misterdownloadmanager";
    platforms = [ "x86_64-linux" ];
  };
}
