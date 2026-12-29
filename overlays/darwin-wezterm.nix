{ lib, ... }:

{
  nixpkgs.overlays = [
    (
      final: prev:
      lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
        ## Clang 23 promotes incompatible-pointer-types to an error. WezTerm's
        ## vendored cairo-sys-rs still passes pixman_image_t ** cast-free to
        ## __cairo_atomic_ptr_cmpxchg; demote that diagnostic for this build.
        wezterm = prev.wezterm.overrideAttrs (old: {
          env = (old.env or { }) // {
            NIX_CFLAGS_COMPILE = (old.env.NIX_CFLAGS_COMPILE or "") + " -Wno-error=incompatible-pointer-types";
          };
        });
      }
    )
  ];
}
