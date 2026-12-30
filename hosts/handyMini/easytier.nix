{
  config,
  pkgs,
  myvars,
  myutils,
  ...
}:
let
  easytierConfig = (pkgs.formats.toml { }).generate "easytier-handyMini.toml" {
    instance_name = "handyMini";
    hostname = "handyMini";
    ## Keep the original ZeroTier address for handyMini; future peers use the
    ## same 10.144.x.y addresses inside this /16.
    ipv4 = "10.144.2.8/16";
    dhcp = false;
    listeners = [
      "tcp://0.0.0.0:11010"
      "udp://0.0.0.0:11010"
    ];
    network_identity.network_name = "handysun";
    flags.dev_name = "easytier0";
    ## Community shared nodes for bootstrap/discovery. They only carry control
    ## traffic when P2P succeeds; chosen from the community monitor for high
    ## uptime and proximity to Qingdao/Shandong.
    peer = [
      { uri = "tcp://225284.xyz:11010"; }
      { uri = "wss://eo.w0m.top:443"; }
      { uri = "wss://bja-etpbc.teleseon.cn:443"; }
    ];
  };
in
{
  ## The handyMini age key lives at /var/lib/sops-nix/key.txt and its public
  ## key is listed in .sops.yaml (specific rule for secrets/easytier.yaml).
  sops = {
    age.keyFile = myvars.sopsAgeKeyFile;

    secrets.easytier-network-secret = {
      sopsFile = myutils.relativeToRoot "secrets/easytier.yaml";
      format = "yaml";
      key = "network_secret";
    };

    ## Keep the network secret out of the world-readable Nix store and pass it
    ## through the service environment instead.
    templates."easytier.env" = {
      mode = "0400";
      content = ''
        ET_NETWORK_SECRET=${config.sops.placeholder.easytier-network-secret}
      '';
    };
  };

  ## EasyTier needs root to create utun on macOS; launchd.daemons runs as root.
  launchd.daemons.easytier = {
    script = ''
      set -eu
      set -a
      . ${config.sops.templates."easytier.env".path}
      set +a
      exec ${pkgs.easytier}/bin/easytier-core -c ${easytierConfig}
    '';
    serviceConfig = {
      KeepAlive = true;
      RunAtLoad = true;
      ThrottleInterval = 5;
      StandardOutPath = "/var/log/easytier.out.log";
      StandardErrorPath = "/var/log/easytier.err.log";
    };
  };
}
