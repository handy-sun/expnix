{
  lib,
  username,
  myvars,
}:

let
  inherit (lib)
    attrNames
    concatLists
    concatStringsSep
    filterAttrs
    foldl'
    hasInfix
    optionalAttrs
    genAttrs
    groupBy
    mapAttrs
    mapAttrsToList
    optional
    unique
    ;

  # hasAddresses = host: (host.addresses or { }) != { };

  addressAttrNames = host: attrNames (host.addresses or { });

  hasSingleAddress = host: builtins.length (addressAttrNames host) == 1;

  addressTarget =
    address:
    if address ? hostName then
      address.hostName
    else if address ? ipv4 then
      address.ipv4
    else
      address.ipv6;

  preferredAddressName =
    host:
    if host ? preferredAddress then
      host.preferredAddress
    else if hasSingleAddress host then
      builtins.head (addressAttrNames host)
    else
      null;

  preferredAddress =
    host:
    let
      name = preferredAddressName host;
    in
    if name != null then host.addresses.${name} else null;

  resolveCanonicalNameWithDns = host: host.resolveCanonicalNameWithDns or false;

  preferredTarget =
    name: host:
    if resolveCanonicalNameWithDns host then
      name
    else
      let
        address = preferredAddress host;
      in
      if address != null then addressTarget address else null;

  useCanonicalName = host: (host.useCanonicalName or false) || hasSingleAddress host;

  hostNames = name: host: unique ([ name ] ++ (host.aliases or [ ]));

  addressNamesFor =
    hostName: addressName: address:
    if address ? names then address.names else [ "${hostName}.${addressName}" ];

  addressNames =
    name: host:
    unique (
      concatLists (
        mapAttrsToList (
          addressName: address:
          (addressNamesFor name addressName address)
          ++ optional (address ? hostName) address.hostName
          ++ optional (address ? ipv4) address.ipv4
          ++ optional (address ? ipv6) address.ipv6
        ) (host.addresses or { })
      )
    );

  knownHostNames = name: host: unique ((hostNames name host) ++ (addressNames name host));

  sshCommon =
    host: target:
    {
      hostname = target;
      user = host.user or username;
      port = host.port or 22;
      identityFile = "~/.ssh/id_ed25519";
    }
    // optionalAttrs (hasInfix "orb.local" target) {
      checkHostIP = false;
    };

  sshSettingsCommon =
    host: target:
    {
      HostName = target;
      User = host.user or username;
      Port = host.port or 22;
      IdentityFile = "~/.ssh/id_ed25519";
    }
    // optionalAttrs (hasInfix "orb.local" target) {
      CheckHostIP = false;
    };

  sshBlocksForHost =
    name: host:
    let
      target = preferredTarget name host;
      canonicalBlocks =
        if target != null && useCanonicalName host then
          genAttrs (hostNames name host) (_: sshCommon host target)
        else
          { };
      addressBlocks = foldl' (
        acc: addressName:
        let
          names = addressNamesFor name addressName address;
          address = host.addresses.${addressName};
        in
        acc // genAttrs names (_: sshCommon host (addressTarget address))
      ) { } (addressAttrNames host);
    in
    canonicalBlocks // addressBlocks;

  sshSettingsForHost =
    name: host:
    let
      target = preferredTarget name host;
      canonicalBlocks =
        if target != null && useCanonicalName host then
          genAttrs (hostNames name host) (_: sshSettingsCommon host target)
        else
          { };
      addressBlocks = foldl' (
        acc: addressName:
        let
          address = host.addresses.${addressName};
          names = addressNamesFor name addressName address;
        in
        acc // genAttrs names (_: sshSettingsCommon host (addressTarget address))
      ) { } (addressAttrNames host);
    in
    canonicalBlocks // addressBlocks;

  ## All hosts ssh keys should be added to known_hosts to prevent ssh asking for confirmation when connecting for the first time, which is especially important for hosts with dynamic IPs. However, we still want to have github.com in known_hosts to prevent MITM attack, so we add it manually here.
  hostDefinitions = {
    handy = {
      user = username;
      addresses = {
        lan = {
          ipv4 = "192.168.1.27";
        };
        zt = {
          ipv4 = "10.144.2.8";
        };
      };
      userPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDXv7vJ9dWH6CY/xKzB6qjpWCcTlhxI17BHn8/g+zI9x qi@handyMini";
      sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFuKM3DmTBChkXQOokBv1w8vGr4tsU/bQ1BYqGMyLF+k";
    };

    buking = {
      user = username;
      addresses = {
        lan = {
          ipv4 = "192.168.48.114";
        };
        zt = {
          ipv4 = "10.144.2.9";
        };
      };
      preferredAddress = "lan";
      resolveCanonicalNameWithDns = true;
      useCanonicalName = true;
      userPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMizFfVaUfb6gY10IXqG7dguFa3P5Z8OwLiU8n4Q+SvG qi@buking";
      sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOC5Ip/vr7Pao1prc/T08AtUNWQycXaze8rtthg/2/Nd root@buking";
    };

    reinsvps = {
      user = username;
      port = 23512;
      addresses.lan = {
        ipv4 = myvars.reinsvpsNetwork.ipv4Address;
      };
    };

    txsh011 = {
      user = username;
      port = 23512;
      addresses.lan = {
        ipv4 = myvars.txsh011Network.ipv4Address;
        ipv6 = myvars.txsh011Network.ipv6Address;
      };
      userPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEFBKOBZv98Vv59sgkpS78DkPw2QgYJYaVCwGzpRkltW qi@txsh011";
    };

    nixwsl = {
      user = username;
      userPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA4enUIMLYr8hinZIAy8NM7uqtwAJO8Ts1H/pB0h9b+S qi@nixwsl";
    };

    ms7d = {
      addresses = {
        lan = {
          ipv4 = "192.168.1.29";
        };
        zt = {
          ipv4 = "10.144.2.37";
        };
      };
      userPublicKey = "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBB7ZnRR8sF38eSwf67aDEeBnL+O74iNDfnQnJ9Qxr6chte2bZv4p9q9nb3LDx1ZRNCGEQmB1k36NFbMrFixCCqs= sunqi@MS-7D17-SQ";
    };

    p600qi = {
      user = "cheer";
      addresses = {
        lan = {
          ipv4 = "192.168.55.165";
        };
        zt = {
          ipv4 = "10.144.7.6";
        };
      };
      resolveCanonicalNameWithDns = true;
      useCanonicalName = true;
      userPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHV2n5spE7gV6tnspfAqMXs/siviXqj5e34PWCn75SrP qi@p600qi";
      sshHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDA/QWK/rav8cNqFk2fYpLMn1/C3WW/Op+v9gMKtqQgm system@p600qi";
    };

    htqd = {
      user = "root";
      addresses = {
        lan = {
          ipv4 = "192.168.48.16";
        };
        zt = {
          ipv4 = "10.144.7.16";
        };
      };
    };

    dowrt = {
      user = "root";
      addresses = {
        lan = {
          ipv4 = "192.168.48.18";
        };
      };
    };

    fngo = {
      user = username;
      addresses = {
        lan = {
          ipv4 = "192.168.77.62";
        };
        zt = {
          ipv4 = "10.144.8.71";
        };
      };
      resolveCanonicalNameWithDns = true;
      useCanonicalName = true;
    };

    tc4600 = {
      user = username;
      addresses = {
        lan = {
          ipv4 = "10.245.142.204";
        };
      };
      resolveCanonicalNameWithDns = true;
      useCanonicalName = true;
    };

    fer2s = {
      user = "root";
      addresses = {
        zt = {
          ipv4 = "10.144.9.1";
        };
      };
      resolveCanonicalNameWithDns = true;
      useCanonicalName = true;
    };
  };

  hostsFileEntries = concatLists (
    mapAttrsToList (
      name: host:
      let
        preferred = preferredAddress host;
        canonicalEntry =
          optional (!resolveCanonicalNameWithDns host && preferred != null && preferred ? ipv4)
            {
              ip = preferred.ipv4;
              names = hostNames name host;
            };
        addressEntries = concatLists (
          mapAttrsToList (
            addressName: address:
            let
              names = addressNamesFor name addressName address;
            in
            optional (address ? ipv4 && names != [ ]) {
              ip = address.ipv4;
              inherit names;
            }
          ) (host.addresses or { })
        );
      in
      canonicalEntry ++ addressEntries
    ) hostDefinitions
  );

  groupedHostsFileEntries = groupBy (entry: entry.ip) hostsFileEntries;

  externalKnownHosts = {
    "github.com" = {
      hostNames = [
        "github.com"
        "ssh.github.com"
      ];
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl"; # TODO: other key type
    };
    "codeberg.org" = {
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIVIC02vnjFyL+I4RHfvIGNtOgJMe769VTF1VR4EB3ZB";
    };
  };

  extraUserAuthorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH3OY9BaZt4/C5Dxo733g21yHwBb7Id9kRoEZTY6MrF3 replace-old-id_rsa"
  ];

  sshUserAuthorizedKeysFor =
    localHostName:
    mapAttrsToList (_: host: host.userPublicKey) (
      filterAttrs (
        name: host: host ? userPublicKey && !(builtins.elem localHostName (knownHostNames name host))
      ) hostDefinitions
    );
in
rec {
  userAuthorizedKeysFor =
    localHostName: unique (extraUserAuthorizedKeys ++ sshUserAuthorizedKeysFor localHostName);

  userAuthorizedKeys = userAuthorizedKeysFor null;

  hosts = hostDefinitions;

  hostsFile = mapAttrs (
    _: entries: unique (concatLists (map (entry: entry.names) entries))
  ) groupedHostsFileEntries;

  hostsText = concatStringsSep "\n" (
    mapAttrsToList (ip: names: "${ip} ${concatStringsSep " " names}") hostsFile
  );

  ssh = {
    matchBlocks = foldl' (acc: name: acc // sshBlocksForHost name hosts.${name}) { } (attrNames hosts);

    settings = foldl' (acc: name: acc // sshSettingsForHost name hosts.${name}) { } (attrNames hosts);

    knownHosts =
      (mapAttrs (name: host: {
        hostNames = knownHostNames name host;
        publicKey = host.sshHostKey;
      }) (filterAttrs (_: host: host ? sshHostKey) hosts))
      // externalKnownHosts;

    knownHostsText = concatStringsSep "\n" (
      mapAttrsToList (
        name: value: "${concatStringsSep "," (value.hostNames or [ name ])} ${value.publicKey}"
      ) ssh.knownHosts
    );
  };
}
