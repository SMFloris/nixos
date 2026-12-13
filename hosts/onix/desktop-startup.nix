{ config, ... }:

{
  services.displayManager.autoLogin.enable = false;

  programs.firefox.preferences."browser.startup.page" = 3;

  home-manager.users.flow.xdg.configFile."autostart/firefox.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Firefox
    Exec=${config.programs.firefox.finalPackage}/bin/firefox
    Terminal=false
    X-GNOME-Autostart-enabled=true
  '';
}
