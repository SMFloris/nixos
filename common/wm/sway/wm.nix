{ config, lib, pkgs, ... }:

let
  sessionTarget = "sway-session.target";
  fontPath = config.programs.xwayland.defaultFontPath;
  xwaylandForSway = pkgs.writeShellScript "sway-xwayland" ''
    exec ${lib.getExe config.programs.xwayland.package} ${lib.optionalString (fontPath != "") "-fp ${lib.escapeShellArg fontPath}"} "$@"
  '';
in

lib.mkIf (config.host-info.preferred_wm == "sway") {
  # Apply the system font path at startup so XWayland uses the cached binary.
  programs.xwayland.package = pkgs.xwayland;
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    extraOptions = lib.optionals (config.host-info.gpu == "nvidia") [ "--unsupported-gpu" ];
    extraSessionCommands = ''
      export WLR_XWAYLAND=${xwaylandForSway}
    '';
  };

  programs.dux-shell = {
    enable = true;
    systemd.target = sessionTarget;
  };

  programs.dux-files = {
    enable = true;
    portal.enable = true;
    systemd = {
      enable = true;
      target = sessionTarget;
    };
  };
  xdg.mime.defaultApplications."inode/directory" = "dev.duxlabs.files.desktop";
  xdg.portal.config.sway."org.freedesktop.impl.portal.FileChooser" = [ "dfiles" ];
  programs.firefox.preferences."widget.use-xdg-desktop-portal.file-picker" = 1;

  programs.dux-calendar = {
    enable = true;
    systemd = {
      enable = true;
      target = sessionTarget;
    };
  };

  programs.dux-search = {
    enable = true;
    systemd.target = sessionTarget;
  };
  services.fprintd = {
    enable = true;
    enablePam = false;
  };
  services.power-profiles-daemon.enable = true;
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "Alacritty.desktop" ];
  };
  environment.sessionVariables = {
    TERMINAL = "alacritty";
    QT_QPA_PLATFORMTHEME = "gtk3";
    QT_QPA_PLATFORMTHEME_QT6 = "gtk3";
    QT_PLUGIN_PATH = "${pkgs.qt6.qtbase}/${pkgs.qt6.qtbase.qtPluginPrefix}";
  };
  home-manager.users.flow = { config, ... }: {
    xdg.configFile."dsearch/config.toml".source = (pkgs.formats.toml { }).generate "dsearch.toml" {
      listen_addr = "127.0.0.1:43654";
      index_paths = [{
        path = config.home.homeDirectory;
        max_depth = 0;
        exclude_hidden = true;
      }];
    };
  };

  environment.systemPackages = with pkgs; [ adw-gtk3 dux-gop khal kdePackages.breeze-icons qt6.qtbase ];

  services.displayManager = {
    defaultSession = "sway";
    dux-greeter = {
      enable = true;
      compositor.name = "sway";
    };
  };
}
