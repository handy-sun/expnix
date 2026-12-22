{
  config,
  lib,
  pkgs,
  myvars,
  myutils,
  profileLevel,
  ...
}:

{
  imports =
    lib.map myutils.relativeToRoot (
      [
        "nixos"
      ]
      ++ lib.optionals profileLevel.guiBase [
        "modules/niri"
        "modules/umbriel"
      ]
    )
    ++ (myutils.scanPaths ./.);

  users.users.${myvars.user} = {
    extraGroups = [
      "wheel"
      "networkmanager"
      ## sunshine (Moonlight host) injects input via /dev/uinput and reads
      ## /dev/input/*; needs both groups or key/mouse events silently fail
      "input"
      "uinput"
    ];
  };

  hardware = {
    graphics = {
      enable = true;
      extraPackages = [
        pkgs.intel-media-driver
      ];
    };
    bluetooth.enable = true;
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    jack.enable = true;
  };

  boot.tmp.useTmpfs = true;
  ## Keep the boot console clean so nothing smears over ly. `quiet` is
  ## absent on purpose (kernel output is already capped by consoleLogLevel=3);
  ## show_status must be `no`, since `auto` means "show status unless quiet".
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "systemd.show_status=auto"
    "udev.log_level=3"
  ];
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.grub = {
    enable = false;
    efiSupport = true;
  };

  services = {
    fprintd.enable = true;
    ## pam_fprintd sits before pam_unix and owns the PAM conversation, so ly's password is dropped.
    fprintd.enablePam = false;
    fwupd.enable = true;
    xserver.enable = true;
  };

  ## oo7 replaces gnome-keyring, which the niri module enables and pins the Secret portal to.
  services.gnome.gnome-keyring.enable = false;
  services.oo7.enable = true;
  xdg.portal.config.niri."org.freedesktop.impl.portal.Secret" = lib.mkForce "oo7-portal";
  xdg.portal.config.umbriel."org.freedesktop.impl.portal.Secret" = lib.mkForce "oo7-portal";

  security.pam.services.swaylock.fprintAuth = true;

  services.openssh = {
    enable = true;
    settings = {
      PubkeyAuthentication = "yes";
      MaxSessions = "20";
      TCPKeepAlive = "yes";
    };
  };

  sops = {
    defaultSopsFile = myutils.relativeToRoot "secrets/beszel-agent.env";
    defaultSopsFormat = "dotenv";
    age.keyFile = myvars.sopsAgeKeyFile;
    secrets.beszel-agent-env = {
      key = "";
      restartUnits = [ "beszel-agent.service" ];
    };
  };

  services.beszel.agent = {
    enable = true;
    environmentFile = config.sops.secrets.beszel-agent-env.path;
    openFirewall = true;
  };

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
  };

  ## Foreign NTP pool is slow from CN networks; domestic servers shrink
  ## the boot window where the clock is still unsynced (ly shows it).
  services.timesyncd.servers = [
    "ntp.aliyun.com"
    "ntp.tencent.com"
  ];

  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;
  services.xserver.windowManager.i3.enable = true;
  ## Plasma 6: ly lists "Plasma (Wayland)" and "Plasma (X11)" (xserver on).
  services.desktopManager.plasma6.enable = true;
  ## Replaces hm duplicates: kitty/zed/mpv/okular/peazip/markShot.
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    # konsole
    kate
    elisa
    okular
    ark
    spectacle
    discover # software center; can't manage NixOS, fwupd via fwupdmgr CLI
  ];
  ## No PIM usage; akonadi drags in mariadb.
  programs.kde-pim.enable = false;
  ## plasma6/niri both mkDefault this; keep niri preselected.
  services.displayManager.defaultSession = "niri";

  networking.networkmanager.enable = true;

  system.stateVersion = "26.05";
  ## ------ other optional services ------
  ## ly: standalone TUI display manager. Keep x11Support on: the module
  ## wires generated session dirs (wayland-sessions: niri + Plasma; xsessions:
  ## i3 + Plasma X11) into ly, and this host exposes both kinds of session.
  services.displayManager.ly = {
    enable = true;
    x11Support = true;
    package = pkgs.ly; # https://codeberg.org/AnErrupTion/ly
    settings = {
      ## Persist the selected user and desktop session across logins.
      save = true;
      clock = "%H:%M:%S - %m/%d";
      asterisk = "*"; # password masking behavior.
      ## Match tuigreet's explicit session lists (no shell/xinitrc entries).
      shell = false;
      xinitrc = null;
      ## ly 1.x else touches $HOME/ly-session.log on every graphical login.
      session_log = null;

      bg = "0x02000000";
      fg = "0x01FFFFFF";
      error_bg = "0x02000000";
      error_fg = "0x01FF0000";
      # border_fg = "0x01FFFFFF";

      # animation = "colormix"; # "doom", "matrix", "colormix"
      animation_timeout_sec = 300; # 5 minutes
      ## This nixpkgs revision writes x_vt to config.ini but still reads
      ## finalConfig.tty for TTYPath. ly 1.5 ignores the old key, so keep it
      ## defined until the module switches TTYPath to x_vt.
      tty = 1;
    };
  };
  ## Fix `graphical-session.target` too early issue.
  ## Ref: https://github.com/NixOS/nixpkgs/pull/297434#issuecomment-2348783988
  # systemd.services.display-manager.environment.XDG_CURRENT_DESKTOP = "X-NIXOS-SYSTEMD-AWARE";
}
