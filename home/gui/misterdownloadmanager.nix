{
  lib,
  pkgs,
  myutils,
  profileLevel,
  isLinux,
  ...
}:

let
  misterdownloadmanager =
    pkgs.callPackage (myutils.relativeToRoot "packages/misterdownloadmanager.nix")
      { };
in
lib.mkIf (profileLevel.guiBase && isLinux) {
  home.packages = [ misterdownloadmanager ];
}
