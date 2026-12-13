{ pkgs }:
pkgs.faugus-launcher.overrideAttrs (old: {
  patches = (old.patches or []) ++ [ ./faugus-steam.patch ];
  # Let the tray render Faugus's supplied color or monochrome pixmap directly.
  postPatch = (old.postPatch or "") + ''
    substituteInPlace faugus/tray_sni.py \
      --replace-fail 'self.icon_name = APP_ID if not mono_icon else ""' 'self.icon_name = ""'
  '';
})
