{
  config,
  myutils,
  ...
}:

{
  sops.secrets.easytier-network-secret = {
    sopsFile = myutils.relativeToRoot "secrets/easytier.yaml";
    format = "yaml";
    key = "network_secret";
    restartUnits = [ "easytier-buking.service" ];
  };

  ## Keep the network secret out of the world-readable Nix store and pass it
  ## through the service environment instead.
  sops.templates."easytier.env" = {
    mode = "0400";
    content = ''
      ET_NETWORK_SECRET=${config.sops.placeholder.easytier-network-secret}
    '';
  };

  services.easytier = {
    enable = true;
    instances.buking = {
      settings = {
        hostname = "buking";
        network_name = "handysun";
        ## Keep the original ZeroTier address for buking; future peers use the
        ## same 10.144.x.y addresses inside this /16.
        ipv4 = "10.144.2.9/16";
        ## No bootstrap peer yet: the self-hosted txsh011 shared node will be
        ## added here once it exists.
      };
      environmentFiles = [ config.sops.templates."easytier.env".path ];
      extraSettings = {
        flags.dev_name = "easytier0";
      };
    };
  };
}
