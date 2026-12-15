{ buildGoModule, fetchzip }:

let
  rev = "cb561ee34eab39eff456ff037b6491bab064c40e";
in
buildGoModule {
  pname = "odak";
  version = "0-unstable-2026-09-29";
  src = fetchzip {
    url = "https://codeload.github.com/zcag/odak/tar.gz/${rev}";
    extension = "tar.gz";
    hash = "sha256-t+oX8pxHk8WqYhktjifl7QghTQbGM0om+MdiDKBq3oQ=";
  };
  vendorHash = "sha256-n8ihtSoSORhMxURyTCMM8WZ/QGwSnQSkYU5FmGarIag=";
  patches = [ ./odak-local.patch ];
  # The upstream port flag binds every interface. Keep personal tasks local.
  postPatch = ''
    cp ${./odak-capture.go} cmd/capture.go
    substituteInPlace cmd/root.go \
      --replace-fail 'case "add":' $'case "capture":\n\t\trunCapture(args[1:])\n\tcase "add":'
    substituteInPlace cmd/server.go \
      --replace-fail 'addr := ":" + *port' 'addr := "127.0.0.1:" + *port'
  '';
  ldflags = [ "-s" "-w" "-X main.Version=${rev}" ];
  meta = {
    homepage = "https://github.com/zcag/odak";
    mainProgram = "odak";
  };
}
