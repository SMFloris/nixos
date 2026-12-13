{ config, pkgs, lib, nixpkgs-unstable, ... }:

lib.mkIf (config.host-info.preferred_wm == "cosmic") {
  # Keep the COSMIC session, greeter, portal, and apps on the same release.
  nixpkgs.overlays = [
    (_final: _prev: {
      inherit (nixpkgs-unstable)
        cosmic-app-library
        cosmic-applets
        cosmic-bg
        cosmic-comp
        cosmic-edit
        cosmic-files
        cosmic-greeter
        cosmic-icons
        cosmic-idle
        cosmic-initial-setup
        cosmic-launcher
        cosmic-monitor
        cosmic-notifications
        cosmic-osd
        cosmic-osk
        cosmic-panel
        cosmic-player
        cosmic-randr
        cosmic-reader
        cosmic-screenshot
        cosmic-session
        cosmic-settings
        cosmic-settings-daemon
        cosmic-sound-theme
        cosmic-store
        cosmic-term
        cosmic-viewer
        cosmic-wallpapers
        cosmic-workspaces-epoch
        pop-launcher
        xdg-desktop-portal-cosmic
        ;
    })
  ];

  # Enable the COSMIC login manager
  services.displayManager.cosmic-greeter.enable = true;

  # Enable the COSMIC desktop environment
  services.desktopManager.cosmic.enable = true;

  services.system76-scheduler.enable = true;

  environment.sessionVariables.COSMIC_DATA_CONTROL_ENABLED = 1;

  programs.firefox.preferences = {
    # disable libadwaita theming for Firefox
    "widget.gtk.libadwaita-colors.enabled" = false;
  };

  environment.systemPackages = with pkgs; [
    ristretto
  ];
}
