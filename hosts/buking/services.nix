{
  pkgs,
  lib,
  config,
  inputs,
  myutils,
  ...
}:
let
  reverseFilter = "~^(?!.*(kooya|流量|套餐|重置)).*$";
  storePathConfig = inputs.sbtpl + "/substore/real-dns-nosniff.json";
  # storePathConfig = pkgs.writeText "real-dns-nosniff.json" (
  #   builtins.readFile (inputs.sbtpl + "/substore/real-dns-nosniff.json")
  # );
  subsSopsFile = myutils.relativeToRoot "secrets/sb-subs.yaml";
  mihomoSubsSopsFile = myutils.relativeToRoot "secrets/mhm-subs.yaml";
  honkSubsSopsFile = myutils.relativeToRoot "secrets/honk-subs.dae";
in
{
  disabledModules = [ "services/networking/sing-box.nix" ];
  imports = [
    (myutils.relativeToRoot "modules/mihomo")
    (myutils.relativeToRoot "modules/sing-box")
    inputs.daeuniverse.nixosModules.honk
  ];

  sops.secrets = {
    subs-main = {
      sopsFile = subsSopsFile;
      format = "yaml";
      key = "main";
      restartUnits = [ "sing-box.service" ];
    };

    mihomo-subscription-url = {
      sopsFile = mihomoSubsSopsFile;
      format = "yaml";
      key = "main";
      restartUnits = [ "mihomo.service" ];
    };

    honk-subs = {
      sopsFile = honkSubsSopsFile;
      format = "binary";
      restartUnits = [ "honk.service" ];
    };
  };

  environment.etc."honk/honk-config.dae" = {
    source = inputs.my-dotfiles + "/honk-core/honk-config.dae";
    mode = "0600";
  };

  services = {
    sunshine = {
      enable = true;
      autoStart = false;
      openFirewall = true;
      capSysAdmin = true; # required for KMS/DRM screen capture on Wayland (niri)
    };

    honk-proxy = {
      enable = true;
      configFile = "/etc/honk/honk-config.dae";
      ## Kernel 7.4's BPF verifier rejects the eBPF object from the pinned
      ## honk 2026-10-24 release; PR #488 fixed the packet memmove. Use the
      ## merge commit (Rust 1.99.1) until daeuniverse's flake metadata advances.
      package = inputs.daeuniverse.packages.${pkgs.stdenv.hostPlatform.system}.honk.override {
        version = "unstable-2026-11-12.3fb832b";
        src = pkgs.fetchFromGitHub {
          owner = "daeuniverse";
          repo = "honk";
          rev = "3fb832b56cb6bdfc20703bf69833b60505960d4c";
          hash = "sha256-fOlcubNkLmyH52UWZoaABkeObcj76g0RJX0qPHzwK4M=";
        };
      };
    };

    sing-box = {
      enable = false;
      configGeneration = {
        enable = true;
        sourceUrlFile = config.sops.secrets.subs-main.path;
        policyFilter = "@🌐Proxy@⚡UrlTest-${reverseFilter}@💬AI@🚀LowLatency@🎮Steam";
        extraArgs = [
          "--template"
          "${storePathConfig}"
          "--icmp"
        ];
      };
    };

    mihomo = {
      enable = false;
      subscriptionUrlFile = config.sops.secrets.mihomo-subscription-url.path;
      tunMode = true;
    };
  };

  systemd.services.libvirt-guests.wantedBy = lib.mkForce [ ];

  systemd.services.honk = {
    ## dae and honk attach eBPF to the same TC/dae0 datapath; never run both.
    conflicts = [ "dae.service" ];
    serviceConfig = {
      ## Materialize the sops secret as a real file: sops-nix only deploys
      ## symlinks, which honk's include confinement rejects. Fresh on every
      ## (re)start, so restartUnits above keeps it in sync.
      ExecStartPre = "${pkgs.coreutils}/bin/install -Dm0600 ${config.sops.secrets.honk-subs.path} /etc/honk/honk-subs.dae";
      ## Upstream's unit is minimal; keep the limits our old unit had.
      LimitNOFILE = 1048576;
      UMask = "0077";
      ExecStart = lib.mkForce [
        ""
        "${lib.getExe config.services.honk-proxy.package} --disable-timestamp -c /etc/honk/honk-config.dae"
      ];
    };
  };
}
