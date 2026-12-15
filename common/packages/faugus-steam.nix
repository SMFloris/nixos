{ pkgs }:
pkgs.faugus-launcher.overrideAttrs (old: {
  patches = (old.patches or []) ++ [ ./faugus-steam.patch ];
  # Let the tray render Faugus's supplied color or monochrome pixmap directly.
  postPatch = (old.postPatch or "") + ''
    cp ${./faugus-steam-art.py} faugus/steam_art.py
    cp ${./faugus-detection.py} faugus/detection.py
    substituteInPlace faugus/meson.build --replace-fail "'launcher.py'," "'launcher.py', 'steam_art.py', 'detection.py',"
    substituteInPlace faugus/launcher.py \
      --replace-fail "@artPython@" "${pkgs.python3.withPackages (ps: [ ps.pillow ])}/bin/python3" \
      --replace-fail "@steamArt@" "${./faugus-steam-art.py}"
    substituteInPlace faugus/tray_sni.py \
      --replace-fail 'self.icon_name = APP_ID if not mono_icon else ""' 'self.icon_name = ""'
  '';
})
