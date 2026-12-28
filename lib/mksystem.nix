# This function creates a NixOS/Darwin system based on our setup for a particular system(architecture).
{
  nixpkgs,
  inputs,
  self,
  myvars,
  myutils,
  networkingVars,
}:

hostName:
{
  system,
  username ? "${myvars.user}",
  isWSL ? false,
  profileLevelOver ? { },
}:

let
  pkgs = nixpkgs.legacyPackages.${system};
  profileLevel = myvars.profileLevel // profileLevelOver;
  ## Derived from the target platform instead of being passed in by callers.
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  ## Shared vars plus the resolved target platform, exposed to modules as `myvars`.
  hostVars = myvars // {
    archSystem = pkgs.stdenv.hostPlatform.system;
  };
  isHmSingle = false;
  homeDir =
    if "${username}" == "root" then
      "/root"
    else if isDarwin then
      "/Users/${username}"
    else
      "/home/${username}";
  ## True if Linux, which is a heuristic for not being Darwin.
  isHeLinux = !isDarwin && !isWSL;
  ## Config repo short rev: clean tree uses shortRev, dirty tree uses dirtyShortRev.
  configRepoRev = self.shortRev or self.dirtyShortRev;

  ## NixOS vs nix-darwin functionst
  systemFunc = if isDarwin then inputs.nix-darwin.lib.darwinSystem else nixpkgs.lib.nixosSystem;
  home-manager =
    if isDarwin then inputs.home-manager.darwinModules else inputs.home-manager.nixosModules;
  sopsModule =
    if isDarwin then inputs.sops-nix.darwinModules.sops else inputs.sops-nix.nixosModules.sops;
  ## Expose some extra arguments so that our modules can parameterize better based on these values.
  specialArgs = {
    myvars = hostVars;
    inherit
      inputs
      hostName
      username
      myutils
      networkingVars
      homeDir
      isDarwin
      isLinux
      isWSL
      isHeLinux
      isHmSingle
      profileLevel
      ;
  };
in
systemFunc rec {
  inherit system specialArgs;
  modules = [
    ## Bring in WSL if this is a WSL build
    (if isWSL then inputs.nixos-wsl.nixosModules.wsl else { })
    (if !isDarwin then inputs.daeuniverse.nixosModules.dae else { })
    (
      if !isDarwin then
        { lib, ... }:
        {
          system.nixos.tags = lib.mkOverride 99 [ "gitrev-${configRepoRev}" ];
        }
      else
        { config, ... }:
        {
          system.darwinLabel = "${config.system.darwinVersion}.gitrev-${configRepoRev}";
        }
    )
    ../machines/nix-core.nix
    ../overlays/rldd.nix
    ../overlays/netwatch.nix
    ../overlays/rustdesk.nix
    ../overlays/beszel.nix
    ../overlays/nginx.nix
    ../overlays/npm-lockfile-fix.nix
    ../hosts/${hostName}
    sopsModule
    home-manager.home-manager
    {
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.users.${username} = import ../home;
      home-manager.extraSpecialArgs = specialArgs;
      # home-manager.backupFileExtension = "hmbak";
    }
  ];
}
