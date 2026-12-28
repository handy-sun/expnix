{ ... }:

{
  nixpkgs.overlays = [
    (final: prev: {
      ## nixpkgs bumped this to 0.1.1, but the v0.1.1 tag still declares
      ## 0.1.0 in setup.py, which fails pythonMetadataCheckPhase. Upstream
      ## nixpkgs already carries this patch; drop the overlay after the lock
      ## picks it up.
      npm-lockfile-fix = prev.npm-lockfile-fix.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace setup.py \
            --replace-fail 'version="0.1.0"' 'version="${old.version}"'
        '';
      });
    })
  ];
}
