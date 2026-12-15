{ lib, ... }:

{
  ## Re-sign nix-built apps with one stable local identity: ad-hoc signatures hash
  ## the whole binary, so macOS TCC forgets folder/disk grants on every update.
  ## nixpkgs already ad-hoc signs Mach-O files in postFixupHooks; append our hook
  ## so the stable signature replaces it on machines that have the identity, and
  ## leave nixpkgs' ad-hoc signature in place elsewhere (e.g. CI runners).
  nixpkgs.overlays = [
    (
      final: prev:
      let
        identity = "Nix Local Signing";
        signApps =
          pkg:
          pkg.overrideAttrs (old: {
            preFixup =
              (old.preFixup or "")
              + "\n"
              + ''
                signAppsWithLocalIdentity() {
                  local identity=${lib.escapeShellArg identity}
                  /usr/bin/security find-identity -v -p codesigning 2>/dev/null \
                    | grep -Fq "$identity" || return 0

                  for app in "$out"/Applications/*.app; do
                    [ -e "$app" ] || continue
                    /usr/bin/codesign --force --deep --preserve-metadata=entitlements \
                      --sign "$identity" "$app" \
                      || /usr/bin/codesign --force --deep --sign "$identity" "$app"
                  done
                  find "$out" -type f ! -path "*/Applications/*" -exec sh -c '
                    /usr/bin/file -b "$1" | grep -q "Mach-O" || exit 0
                    /usr/bin/codesign --force --sign "$2" "$1"
                  ' _ {} "$identity" \;
                }
                postFixupHooks+=(signAppsWithLocalIdentity)
              '';
          });
      in
      lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
        wezterm = signApps prev.wezterm;
        kitty = signApps prev.kitty;
      }
    )
  ];
}
