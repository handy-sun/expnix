{ lib, ... }:

{
  ## Re-sign nix-built apps with one stable local identity: ad-hoc signatures hash
  ## the whole binary, so macOS TCC forgets folder/disk grants on every update.
  nixpkgs.overlays = [
    (
      final: prev:
      let
        identity = "Nix Local Signing";
        signApps =
          pkg:
          pkg.overrideAttrs (old: {
            postFixup = (old.postFixup or "") + ''

              for app in "$out"/Applications/*.app; do
                [ -e "$app" ] || continue
                /usr/bin/codesign --force --deep --preserve-metadata=entitlements \
                  --sign ${lib.escapeShellArg identity} "$app"
              done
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
