args@{ config, ... }:

let
  kyriaSource = args.kyriaSource or (builtins.fetchGit {
    url = "https://github.com/SMFloris/vial-kyria.git";
    ref = "master";
    rev = "01249da288b961f0b8091dd7dbd25b0f3cfc396f";
  });
  colors = {
    blue = "#005aff";
    orange = "#ff9600";
    purple = "#b400ff";
    green = "#00ff3c";
    cyan = "#00ffff";
    danger = "#2244FF";
    red = "#ff0000";
    white = "#ffffff";
    pink = "#ff0078";
    lightBlue = "#92dce5";
    crimson = "#af1b3f";
    yellow = "#ead637";
    plum = "#473144";
    forest = "#2b590f";
    lime = "#4fea55";
  };
in
{
  imports = [ "${kyriaSource}/kyria/nix/module.nix" ];

  services.kyria-layer = {
    enable = true;
    user = "flow";
    pollIntervalMs = 50;
    applet = {
      enable = config.host-info.preferred_wm == "cosmic";
      installToPanel = true;
      panel = "Panel";
    };
    # Lighting and layer names are controlled here; firmware only displays frames.
    layers = {
      "0" = {
        name = "Typing";
        underglow = { color = colors.blue; brightness = 50; };
        keys."*" = { color = colors.blue; brightness = 150; };
      };

      "1" = {
        name = "Numbers";
        underglow = { color = colors.orange; brightness = 128; };
        keys = {
          "*" = { color = colors.orange; brightness = 8; };
          G = { color = colors.lightBlue; brightness = 255; };
          H = { color = colors.lightBlue; brightness = 255; };
          F = { color = colors.crimson; brightness = 255; };
          J = { color = colors.crimson; brightness = 255; };
          D = { color = colors.yellow; brightness = 255; };
          K = { color = colors.yellow; brightness = 255; };
          S = { color = colors.plum; brightness = 255; };
          L = { color = colors.plum; brightness = 255; };
          A = { color = colors.forest; brightness = 255; };
          Semicolon = { color = colors.forest; brightness = 255; };
        };
      };

      "2" = {
        name = "COSMIC";
        underglow = { color = colors.purple; brightness = 128; };
        keys = {
          "*" = { color = colors.purple; brightness = 8; };
          Q = { color = colors.danger; brightness = 255; };
          G = { color = colors.lightBlue; brightness = 255; };
          H = { color = colors.lightBlue; brightness = 255; };
          F = { color = colors.crimson; brightness = 255; };
          J = { color = colors.crimson; brightness = 255; };
          D = { color = colors.yellow; brightness = 255; };
          K = { color = colors.yellow; brightness = 255; };
          S = { color = colors.plum; brightness = 255; };
          L = { color = colors.plum; brightness = 255; };
          A = { color = colors.forest; brightness = 255; };
          Semicolon = { color = colors.forest; brightness = 255; };
          N = { color = colors.lime; brightness = 255; };
          M = { color = colors.lime; brightness = 255; };
          Comma = { color = colors.lime; brightness = 255; };
          Period = { color = colors.lime; brightness = 255; };
        };
      };

      "3" = {
        name = "Navigation";
        underglow = { color = colors.green; brightness = 128; };
        keys = {
          "*" = { color = colors.green; brightness = 8; };
          H = { color = colors.lime; brightness = 255; };
          J = { color = colors.lime; brightness = 255; };
          K = { color = colors.lime; brightness = 255; };
          L = { color = colors.lime; brightness = 255; };
        };
      };

      "4" = {
        name = "Editor";
        underglow = { color = colors.cyan; brightness = 128; };
        keys."*" = { color = colors.cyan; brightness = 8; };
      };

      "5" = {
        name = "Function";
        underglow = { color = colors.red; brightness = 128; };
        keys."*" = { color = colors.red; brightness = 8; };
      };

      "6" = {
        name = "Settings";
        underglow = { color = colors.white; brightness = 128; };
        keys."*" = { color = colors.white; brightness = 8; };
      };

      "7" = {
        name = "Spare";
        underglow = { color = colors.pink; brightness = 128; };
        keys."*" = { color = colors.pink; brightness = 8; };
      };
    };
  };
}
