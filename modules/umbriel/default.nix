{
  pkgs,
  ...
}:
{
  programs.umbriel.enable = true;

  ## Umbriel runs session services under the user manager, which polkit can
  ## treat as outside the active login session; upstream recommends starting
  ## the agent from [general].autostart instead.
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "umbriel-polkit-agent" ''
      exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
    '')
  ];
}
