{ pkgs, lib, host-info, ... }:

let
  composeCleanup = pkgs.writeShellApplication {
    name = "docker-compose-morning-stop";
    runtimeInputs = [ pkgs.coreutils pkgs.docker pkgs.systemd pkgs.util-linux ];
    text = builtins.readFile ./compose-morning-stop.sh;
  };
in lib.mkIf (lib.elem host-info.preferred_wm [ "cosmic" "sway" ]) {
  systemd.user.services.docker-compose-morning-stop = {
    Unit = {
      Description = "Stop yesterday's local Docker Compose stacks once each morning";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe composeCleanup;
      TimeoutStartSec = "5min";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.timers.docker-compose-morning-stop = {
    Unit = {
      Description = "Stop Docker Compose stacks at 08:00 or catch up after login/wake";
      PartOf = [ "graphical-session.target" ];
    };
    Timer = {
      OnCalendar = "*-*-* 08:00:00";
      AccuracySec = "1s";
      Persistent = true;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
