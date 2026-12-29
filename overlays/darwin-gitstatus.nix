{ lib, ... }:

{
  nixpkgs.overlays = [
    (
      final: prev:
      let
        romkatvLibgit2 = prev.gitstatus.passthru.romkatv_libgit2.overrideAttrs (old: {
          ## Clang 23 promotes incompatible-pointer-types to an error; romkatv's
          ## pinned libgit2 fork has an uncast pointer passed to __atomic_store.
          ## Demote that diagnostic for this build instead of patching the fork.
          env = (old.env or { }) // {
            NIX_CFLAGS_COMPILE = (old.env.NIX_CFLAGS_COMPILE or "") + " -Wno-error=incompatible-pointer-types";
          };
        });
      in
      lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
        gitstatus = prev.gitstatus.overrideAttrs (old: {
          buildInputs = map (
            p: if (p.pname or "") == "romkatv_libgit2" then romkatvLibgit2 else p
          ) old.buildInputs;
        });
      }
    )
  ];
}
