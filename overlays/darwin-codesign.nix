{ lib, ... }:

{
  ## Re-sign nix-built apps with one stable local identity: ad-hoc signatures hash
  ## the whole binary, so macOS TCC forgets folder/disk grants on every update.
  ## autoSignDarwinBinariesHook re-signs ad-hoc after postFixup, so turn it off here
  ## and take over signing for these packages.
  nixpkgs.overlays = [
    (
      final: prev:
      let
        identity = "Nix Local Signing";
        signApps =
          pkg:
          pkg.overrideAttrs (old: {
            darwinDontCodeSign = "1";
            postFixup =
              (old.postFixup or "")
              + "\n"
              + ''
                for app in "$out"/Applications/*.app; do
                  [ -e "$app" ] || continue
                  /usr/bin/codesign --force --deep --preserve-metadata=entitlements \
                    --sign ${lib.escapeShellArg identity} "$app" \
                    || /usr/bin/codesign --force --deep --sign ${lib.escapeShellArg identity} "$app"
                done
                find "$out" -type f ! -path "*/Applications/*" -exec sh -c '
                  /usr/bin/file -b "$1" | grep -q "Mach-O" || exit 0
                  /usr/bin/codesign --force --sign "$2" "$1"
                ' _ {} ${lib.escapeShellArg identity} \;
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
