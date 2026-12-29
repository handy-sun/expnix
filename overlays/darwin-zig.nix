{ lib, ... }:

{
  nixpkgs.overlays = [
    (
      final: prev:
      lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
        ## Clang 23 promotes incompatible-pointer-types to an error. Zig 0.16's
        ## bootstrap-generated zig2.c passes uintptr_t * where uint64_t * is
        ## expected (different types on aarch64-darwin); demote that diagnostic.
        zig_0_16 = prev.zig_0_16.overrideAttrs (old: {
          env = (old.env or { }) // {
            NIX_CFLAGS_COMPILE = (old.env.NIX_CFLAGS_COMPILE or "") + " -Wno-error=incompatible-pointer-types";
          };
        });
      }
    )
  ];
}
