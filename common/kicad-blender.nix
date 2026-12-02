# Import from configuration.nix as ./common/kicad-blender.nix.
{ pkgs, ... }:
let
  kicad = pkgs.kicad; # Full package: scripting and official 3D models enabled.
  pcbnew = "${kicad.src}/${pkgs.python3.sitePackages}";
  models = "${kicad.libraries.packages3d}/share/kicad/3dmodels";
  python = pkgs.writeShellScriptBin "kicad-python" ''
    export PYTHONPATH="${pcbnew}''${PYTHONPATH:+:$PYTHONPATH}"
    exec ${pkgs.python3}/bin/python3 "$@"
  '';
  runtime = {
    cli = "${kicad}/bin/kicad-cli";
    python = "${python}/bin/kicad-python";
    inherit pcbnew models;
  };
in
{
  environment.systemPackages = [ kicad pkgs.python3 python ];
  home-manager.users.flow = {
    xdg.configFile."kicad-direct-import/runtime.json".text = builtins.toJSON runtime;
    home.sessionVariables = builtins.listToAttrs (map (name: {
      inherit name;
      value = models;
    }) ([ "KISYS3DMOD" ] ++ map (version: "KICAD${toString version}_3DMODEL_DIR") [ 6 7 8 9 10 ]));
  };
}
