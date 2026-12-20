{
  config,
  lib,
  pkgs,
  profileLevel,
  isLinux,
  ...
}:
let
  ## Custom palette for theme.source = "custom"; dark and light share the same
  ## Tokyo Night Storm roles, matching the former nocsh-cfg palette file.
  tokyoNightStorm = {
    mError = "#f7768e";
    mHover = "#9ece6a";
    mOnError = "#16161e";
    mOnHover = "#16161e";
    mOnPrimary = "#16161e";
    mOnSecondary = "#16161e";
    mOnSurface = "#c0caf5";
    mOnSurfaceVariant = "#9aa5ce";
    mOnTertiary = "#16161e";
    mOutline = "#353d57";
    mPrimary = "#7aa2f7";
    mSecondary = "#bb9af7";
    mShadow = "#15161e";
    mSurface = "#1a1b26";
    mSurfaceVariant = "#24283b";
    mTertiary = "#9ece6a";
    terminal = {
      foreground = "#c0caf5";
      background = "#1a1b26";
      cursor = "#c0caf5";
      cursorText = "#1a1b26";
      selectionFg = "#c0caf5";
      selectionBg = "#24283b";
      normal = {
        black = "#1a1b26";
        red = "#f7768e";
        green = "#9ece6a";
        yellow = "#bb9af7";
        blue = "#7aa2f7";
        magenta = "#bb9af7";
        cyan = "#7aa2f7";
        white = "#c0caf5";
      };
      bright = {
        black = "#353d57";
        red = "#f7768e";
        green = "#9ece6a";
        yellow = "#bb9af7";
        blue = "#7aa2f7";
        magenta = "#bb9af7";
        cyan = "#7aa2f7";
        white = "#c0caf5";
      };
    };
  };
in
lib.mkIf (profileLevel.guiBase && isLinux) {
  ## niri spawns noctalia with spawn-at-startup; keep the systemd user unit off
  ## so the compositor does not end up with two shell instances.
  programs.noctalia = {
    enable = true;
    settings = {
      theme = {
        sync_color_scheme = false;
        mode = "dark";
        source = "custom";
        custom_palette = "TokyoNightStorm";
        builtin = "Noctalia";
        community_palette = "Oxocarbon";
        pure_black_dark = false;
        wallpaper_scheme = "m3-content";
        templates.builtin_ids = [ "sway" ];
      };

      accessibility = {
        high_contrast = false;
        ui_scale = 1.0;
      };

      audio = {
        enable_overdrive = false;
        enable_sounds = false;
        sound_volume = 0.5;
      };

      backdrop = {
        enabled = false;
        blur_intensity = 0.13;
        tint_intensity = 0.63;
      };

      ## v4's simple bar: launcher/workspaces/system readings on the left, a
      ## centered clock, and status controls on the right. Plugin widgets are
      ## deliberately left out of this migration.
      bar = {
        order = [ "default" ];
        default = {
          enabled = true;
          auto_hide = false;
          background_opacity = 0.4;
          border = "outline_variant";
          border_width = 0.0;
          capsule = false;
          capsule_opacity = 0.81;
          center = [ "date" ];
          concave_edge_corners = true;
          font_scale = 1.08;
          margin_edge = 0;
          margin_ends = 0;
          padding = 4;
          position = "top";
          radius = 12;
          reserve_space = true;
          shadow = true;
          show_on_workspace_switch = true;
          start = [
            "launcher"
            "workspaces"
            "ribbon"
            "cat"
            "cpu"
            "temp"
            "ram"
            "network_rx"
            "network_tx"
            "active_window"
            "media"
          ];
          thickness = 34;
          widget_spacing = 7;
          end = [
            "lyrics"
            "tray"
            "clipboard"
            "notifications"
            "network"
            "bluetooth"
            "volume"
            "brightness"
            "battery"
            "control-center"
          ];
        };
      };

      battery.warning_threshold = 20;

      brightness = {
        enable_ddcutil = true;
        minimum_brightness = 0.0;
        sync_all_monitors = false;
      };

      control_center = {
        sidebar = "compact";
        sidebar_section = "compact";
        show_session_button = true;
        show_shortcut_labels = true;
        width = 700;
        shortcuts = [
          { type = "wifi"; }
          { type = "bluetooth"; }
          { type = "caffeine"; }
          { type = "nightlight"; }
          { type = "notification"; }
          { type = "power_profile"; }
        ];
      };

      desktop_widgets = {
        enabled = true;
        schema_version = 2;
        widget_order = [ "fancy_audio" ];
        grid = {
          cell_size = 16;
          major_interval = 4;
          visible = true;
        };
        ## Native v5 port of the v4 fancy-audiovisualizer plugin: circular
        ## bars/rings overlay on the DP-3 bottom-right corner. Position and
        ## tuning folded from the desktop-widgets editor.
        widget.fancy_audio = {
          type = "fancy_audio_visualizer";
          output = "DP-3";
          cx = 2220.0;
          cy = 1206.0;
          box_width = 208.0;
          box_height = 208.0;
          rotation = 0.0;
          settings = {
            background = false;
            visualization_mode = "bars_rings";
            sensitivity = 1.5;
            rotation_speed = 0.5;
            bar_width = 0.6;
            ring_opacity = 0.2;
            inner_diameter = 0.55;
            bloom_intensity = 0.5;
            fade_when_idle = true;
            primary_color = "primary";
            secondary_color = "secondary";
          };
        };
      };

      dock = {
        enabled = true;
        auto_hide = false;
        smart_auto_hide = true;
        background_opacity = 0.6;
        position = "bottom";
        launcher_position = "none";
        pinned = [ ];
        show_dots = false;
        reserve_space = false;
      };

      location = {
        address = "qingdao";
        auto_locate = false;
      };

      lockscreen = {
        enabled = true;
        blur_intensity = 0.0;
        blurred_desktop = false;
        fingerprint = true;
        lock_before_suspend = true;
        monitors = [ ];
        tint_intensity = 0.0;
      };

      nightlight = {
        enabled = false;
        force = false;
        temperature_day = 6500;
        temperature_night = 4000;
      };

      notification = {
        enable_daemon = true;
        background_opacity = 0.7;
        layer = "top";
        monitors = [ ];
        position = "top_right";
      };

      osd = {
        enabled = true;
        background_opacity = 0.9;
        position = "top_right";
        position_vertical = "top_right";
      };

      shell = {
        clipboard_auto_paste = "off";
        clipboard_enabled = true;
        font_family = "Adwaita Sans";
        time_format = "{:%H:%M}";
        date_format = "%m/%d";
        telemetry_enabled = false;
        button_borders = false;
        card_borders = false;
        input_borders = false;
        popup_borders = false;

        animation = {
          enabled = true;
          speed = 1.0;
        };

        launcher = {
          default_view = "all";
          app_grid = false;
          auto_paste = "off";
          categories = true;
          compact = false;
          show_icons = true;
          sort_by_usage = true;
        };

        panel = {
          borders = false;
          control_center_placement = "attached";
          launcher_placement = "floating";
          launcher_position = "center";
          session_placement = "attached";
          wallpaper_placement = "attached";
          transparency_mode = "solid";
        };

        screen_corners.enabled = false;

        session = {
          grid = false;
          show_shortcuts = true;
          actions = [
            {
              action = "lock";
              countdown_seconds = 10.0;
              enabled = true;
              shortcut = "1";
              variant = "default";
            }
            {
              action = "logout";
              countdown_seconds = 10.0;
              enabled = true;
              shortcut = "2";
              variant = "default";
            }
            {
              action = "lock_and_suspend";
              countdown_seconds = 10.0;
              enabled = true;
              shortcut = "3";
              variant = "default";
            }
            {
              action = "reboot";
              countdown_seconds = 10.0;
              enabled = true;
              shortcut = "4";
              variant = "default";
            }
            {
              action = "shutdown";
              countdown_seconds = 10.0;
              enabled = true;
              shortcut = "5";
              variant = "destructive";
            }
          ];
        };
      };

      system.monitor = {
        enabled = true;
        cpu_usage_activity_threshold = 80.0;
        cpu_usage_critical_threshold = 90.0;
        cpu_temp_activity_threshold = 80.0;
        cpu_temp_critical_threshold = 90.0;
        disk_used_pct_activity_threshold = 80.0;
        disk_used_pct_critical_threshold = 90.0;
        ram_pct_activity_threshold = 80.0;
        ram_pct_critical_threshold = 90.0;
        swap_pct_activity_threshold = 80.0;
        swap_pct_critical_threshold = 90.0;
      };

      widget = {
        active_window = {
          type = "active_window";
          icon_size = 14.0;
          max_length = 160.0;
          min_length = 0.0;
          title_scroll = "always";
        };

        date = {
          type = "clock";
          format = "{:%H:%M %m/%d}";
          font_family = "Maple Mono NF CN SemiBold";
          ## Right-click the clock to open the lunar-calendar month panel.
          actions.right = "panel-toggle cwhirly/lunar-calendar:panel";
        };

        media = {
          type = "media";
          art_size = 16.0;
          max_length = 145.0;
          min_length = 0.0;
          title_scroll = "always";
          hide_when_no_media = true;
          show_progress = true;
        };

        ## Community lyrics plugin bar widget (h465855hgg/lyrics:lyrics); the
        ## plugin's own defaults apply for sources, translation and animation.
        lyrics = {
          type = "h465855hgg/lyrics:lyrics";
          hide_when_no_lyrics = true;
        };

        ## niri-ribbon: scrolling-layout viewport indicator; the secondary-colored
        ## segment marks the focused column inside the viewport.
        ribbon = {
          type = "luochen1990/niri-ribbon:ribbon";
          show_active_window = true;
          thickness = 6.0;
          gaps = 2.0;
          viewport_color = "secondary";
          active_window_color = "primary";
        };

        cat = {
          type = "dotnetrob/cat:cat";
          cat_color_mode = "custom";
          cat_color = "on_surface_variant";
          cat_size = 28;
          walk_threshold = 12;
        };

        tray = {
          type = "tray";
          capsule = true;
          capsule_opacity = 0.5;
          capsule_radius = 4;
        };

        battery.show_label = true;

        cpu = {
          type = "sysmon";
          stat = "cpu_usage";
          visualization = "none";
          label_min_width = 25;
        };

        ram = {
          type = "sysmon";
          stat = "ram_used";
          visualization = "none";
          label_min_width = 50;
        };

        temp = {
          type = "sysmon";
          stat = "cpu_temp";
          visualization = "none";
          label_min_width = 25;
        };

        network_rx = {
          type = "sysmon";
          stat = "net_rx";
          visualization = "none";
          label_min_width = 40;
          network_speed_compact = true;
        };

        network_tx = {
          type = "sysmon";
          stat = "net_tx";
          visualization = "none";
          label_min_width = 40;
          network_speed_compact = true;
        };

        network.show_label = false;
      };

      wallpaper = {
        enabled = true;
        directory = "${config.home.homeDirectory}/Pictures/Wallpapers";
        fill_color = "#000000";
        fill_mode = "crop";
        per_monitor_directories = false;
        transition = [
          "fade"
          "disc"
          "stripes"
          "wipe"
          "honeycomb"
        ];
        transition_duration = 1500.0;
        transition_on_startup = true;
        automation = {
          enabled = true;
          interval_seconds = 1800;
          order = "random";
          recursive = true;
        };
      };

      ## Community plugins replace the retired v4 QML plugins. Declaring any
      ## [[plugins.source]] replaces the default official+community
      ## pair, so both built-in git sources are re-declared here.
      plugins = {
        enabled = [
          "dotnetrob/cat"
          "h465855hgg/lyrics"
          "aabidk20/yt-music"
          "luochen1990/niri-ribbon"
          "cwhirly/lunar-calendar"
          "muhammadessam/network-control"
          "raycursive/niri-displays"
          "baizhu/input-echo-bar"
          "ashur-d/nvim-projects"
          "samuelskovbakke/calculator-plus"
          "tordex/processes"
          "noctalia/wallhaven"
        ];
        source = [
          {
            name = "official";
            kind = "git";
            location = "https://github.com/noctalia-dev/official-plugins";
            enabled = true;
          }
          {
            name = "community";
            kind = "git";
            location = "https://github.com/noctalia-dev/community-plugins";
            enabled = true;
          }
          ## Self-written or forked v5 plugins land in plugins-v5/, one dir per plugin.
          {
            name = "mine";
            kind = "path";
            location = "~/.config/noctalia/plugins-v5";
            enabled = true;
          }
        ];
      };
    };

    customPalettes.TokyoNightStorm = {
      dark = tokyoNightStorm;
      light = tokyoNightStorm;
    };
  };

  ## The `mine` path source points at plugins-v5; make sure the directory
  ## exists even though no plugins are deployed there yet.
  home.activation.noctaliaPluginsDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${pkgs.coreutils}/bin/mkdir -p "${config.xdg.configHome}/noctalia/plugins-v5"
  '';
}
