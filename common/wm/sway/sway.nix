{ pkgs, lib, nixosConfig, ... }:

lib.mkIf (nixosConfig.host-info.preferred_wm == "sway") {
  home.packages = with pkgs; [
    foot
    wayvnc
    wl-clipboard
    wl-clipboard-x11
  ];
  home.file.".config/foot/foot.ini".source = ./foot.ini;
  home.file.".config/workspaces.sh".source = ./workspaces.sh;
  home.file.".config/organizeOutputs.sh".source = ./organizeOutputs.sh;
  home.file.".config/switchWorkspace.sh".source = ./switchWorkspace.sh;
  home.file.".config/context-terminal.py".source = ./context-terminal.py;
  systemd.user.services.sway-workspace-icons = {
    Unit = {
      Description = "Show application icons on Sway workspaces";
      PartOf = [ "sway-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.python3.withPackages (ps: [ ps.i3ipc ])}/bin/python3 -I ${./workspace-icons.py}";
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "sway-session.target" ];
  };

  xfconf= {
    enable = true;
    settings = {
      # https://gitlab.xfce.org/xfce/thunar/-/blob/master/thunar/thunar-preferences.c
      thunar = {
        "misc-full-path-in-window-title" = true;
      };
    };
  };
  dconf = {
      enable = true;
      settings = {
        "org/gnome/desktop/default-applications/terminal" = {
          exec = "alacritty";
          exec-arg = "-e";
        };
        "org/virt-manager/virt-manager/connections" = {
          autoconnect = ["qemu:///system"];
          uris = ["qemu:///system"];
        };
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
        };
      };
    };
  wayland.windowManager.sway = import ./sway_config.nix { inherit lib; } // {
    package = nixosConfig.programs.sway.package;
  };
}
