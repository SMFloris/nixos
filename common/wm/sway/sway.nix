{ pkgs, lib, nixosConfig, ... }:

lib.mkIf (nixosConfig.host-info.preferred_wm == "sway") {
  home.packages = with pkgs; [
    foot
    wayvnc
    wl-clipboard
    wl-clipboard-x11
  ];
  home.file.".config/foot/foot.ini".source = ./foot.ini;
  home.file.".config/openTerminal.sh".source = ./openTerminal.sh;
  home.file.".config/organizeOutputs.sh".source = ./organizeOutputs.sh;
  home.file.".config/switchWorkspace.sh".source = ./switchWorkspace.sh;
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
